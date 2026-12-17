"""Parallel, fixed-input data compression workload. Compare identical software on C1 and Pi."""

import argparse, hashlib, json, multiprocessing as mp, os, platform, statistics, time, zlib
from pathlib import Path


def load(cpu, start, duration, out):
    os.sched_setaffinity(0, {cpu})
    data = hashlib.shake_256(b"Quantz-C1-v1").digest(131072)
    chunk = b"".join(data[i : i + 4096] * 2 for i in range(0, len(data), 4096))
    start.wait()
    until = time.monotonic() + duration
    count = 0
    while time.monotonic() < until:
        compressed = zlib.compress(chunk, 6)
        if count % 64 == 0 and zlib.decompress(compressed) != chunk:
            raise RuntimeError("data mismatch")
        count += 1
    out.put((cpu, count * len(chunk) / 1048576))


def read_meter():
    try:
        return json.loads(Path("/run/c1/status.json").read_text())
    except (OSError, ValueError):
        return {}


def efficiency(before, after, start, end, mib):
    """Use the counter delta only if both samples span the same continuous interval."""
    try:
        a, b = before["energy"], after["energy"]
        t0, t1 = before["measured_at"], after["measured_at"]
        coverage = b["seconds"] - a["seconds"]
        joules = b["joules"] - a["joules"]
        if not (
            0 <= start - t0 <= 3
            and 0 <= end - t1 <= 3
            and t1 > start
            and coverage >= 10
            and joules > 0
            and a["gaps"] == b["gaps"]
            and abs(coverage - (t1 - t0)) < 0.005
            and before["watts"]
            and after["watts"]
        ):
            return None
        # Match the throughput interval using time-weighted measured mean power.
        mean = joules / coverage
        return dict(
            mean_w=round(mean, 3),
            sampled_s=round(coverage, 3),
            mib_per_joule=round(mib / (end - start) / mean, 4),
        )
    except (KeyError, TypeError, ZeroDivisionError):
        return None


def run(seconds, workers):
    start = mp.Barrier(len(workers) + 1, timeout=30)
    out = mp.Queue()
    jobs = [mp.Process(target=load, args=(cpu, start, seconds, out)) for cpu in workers]
    for job in jobs:
        job.start()
    try:
        before = read_meter()
        start.wait()
        t = time.monotonic()
        result = dict(out.get(timeout=seconds + 15) for job in jobs)
        end = time.monotonic()
        elapsed = end - t
        after = read_meter()
    finally:
        for job in jobs:
            job.join(2)
            if job.is_alive():
                job.terminate()
                job.join()
            assert job.exitcode == 0
    return dict(
        efficiency=efficiency(before, after, t, end, sum(result.values())),
        total_mib_s=round(sum(result.values()) / elapsed, 2),
        workers={c: round(m / elapsed, 2) for c, m in result.items()},
    )


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--seconds", type=int, default=1800)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--baseline", type=Path)
    args = p.parse_args()
    cpus = sorted(os.sched_getaffinity(0))
    if args.seconds < 1:
        p.error("positive duration required")
    result = dict(
        protocol="C1-deflate-1",
        seconds=args.seconds,
        cpus=cpus,
        zlib=zlib.ZLIB_RUNTIME_VERSION,
        arch=platform.machine(),
        kernel=platform.release(),
        samples=[],
    )
    window = min(30, args.seconds)
    for i in range(0, args.seconds, window):
        item = run(min(window, args.seconds - i), cpus)
        status = Path("/run/c1/status.json")
        if status.exists():
            item["board"] = json.loads(status.read_text())
        result["samples"].append(item)
        print(i, item["total_mib_s"], "MiB/s", flush=True)
    rates = [s["total_mib_s"] for s in result["samples"]]
    result["median"] = statistics.median(rates)
    efficiencies = [
        s["efficiency"]["mib_per_joule"] for s in result["samples"] if s["efficiency"]
    ]
    if efficiencies:
        result["median_mib_per_joule"] = statistics.median(efficiencies)
        result["metered_windows"] = len(efficiencies)
    n = max(1, len(rates) // 5)
    result["retention"] = statistics.median(rates[-n:]) / statistics.median(rates[:n])
    if args.baseline:
        base = json.loads(args.baseline.read_text())
        if (
            any(result[k] != base[k] for k in ("seconds", "protocol", "zlib", "arch"))
            or len(base["cpus"]) != 4
            or len(cpus) != 8
        ):
            p.error("compare matching 4-core and 8-core runs")
        result["speedup"] = result["median"] / base["median"]
    args.output.write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    main()
