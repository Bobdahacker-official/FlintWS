"""Compare complete input-power traces for a fixed workload on two boards."""

import argparse
import csv
import json
import math
from pathlib import Path


def summarize(path, max_gap):
    previous = None
    joules = 0
    peak = 0
    count = 0
    with path.open(encoding="utf-8-sig", newline="") as stream:
        samples = csv.DictReader(stream)
        if samples.fieldnames != ["seconds", "volts", "amps"]:
            raise ValueError(f"{path} needs columns seconds,volts,amps")
        for row in samples:
            count += 1
            try:
                now, voltage, current = map(float, row.values())
            except (TypeError, ValueError) as error:
                raise ValueError(
                    f"{path} row {samples.line_num} has invalid data"
                ) from error
            watts = voltage * current
            if not (
                math.isfinite(now)
                and math.isfinite(watts)
                and now >= 0
                and voltage > 0
                and current >= 0
            ):
                raise ValueError(
                    f"{path} row {samples.line_num} has invalid power or time"
                )
            peak = max(peak, watts)
            if previous is None:
                start = now
            else:
                before, last_watts = previous
                dt = now - before
                if not 0 < dt <= max_gap:
                    raise ValueError(
                        f"{path} row {samples.line_num} has a timestamp gap or reversal"
                    )
                joules += dt * (last_watts + watts) / 2
            previous = now, watts
    if count < 2 or not 0 < joules < math.inf:
        raise ValueError(f"{path} needs at least two samples and positive total energy")
    seconds = now - start
    return dict(
        samples=count,
        seconds=seconds,
        joules=joules,
        mean_w=joules / seconds,
        peak_w=peak,
    )


def compare(m1, c1, work_units, max_gap):
    if not (0 < work_units < math.inf and 0 < max_gap < math.inf):
        raise ValueError("work units and maximum gap must be finite and positive")
    a, b = (summarize(path, max_gap) for path in (m1, c1))
    for board in [a, b]:
        board["work_per_joule"] = work_units / board["joules"]
        board["work_per_second"] = work_units / board["seconds"]
    return dict(
        m1=a,
        c1=b,
        c1_efficiency_ratio=a["joules"] / b["joules"],
        c1_speed_ratio=a["seconds"] / b["seconds"],
        c1_power_ratio=b["mean_w"] / a["mean_w"],
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("m1", type=Path)
    parser.add_argument("c1", type=Path)
    parser.add_argument(
        "--work-units",
        type=float,
        required=True,
        help="Identical amount of useful work completed by each board",
    )
    parser.add_argument(
        "--max-gap",
        type=float,
        default=0.25,
        help="Largest allowed sample interval in seconds",
    )
    args = parser.parse_args()
    try:
        print(
            json.dumps(
                compare(args.m1, args.c1, args.work_units, args.max_gap),
                indent=2,
                allow_nan=False,
            )
        )
    except (ValueError, OSError) as error:
        parser.error(str(error))
