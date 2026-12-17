"""Quantz board manager. The control loop runs independently of browser requests."""

import shutil, hmac, json, os, re, signal, ssl, subprocess, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

SYS = Path("/sys")
DATA = Path("/persist/c1")
RUN = Path("/run/c1")
CONFIG = DATA / "settings.json"
DEFAULT = dict(mode="adaptive", floor=35, limit=28, hz=1000, duty=0)
stop = threading.Event()
lock = threading.Lock()
actions = threading.Lock()
settings = DEFAULT.copy()
health = {}
secret = ""


def valid(cfg):
    return (
        cfg.keys() == DEFAULT.keys()
        and cfg["mode"] in ("adaptive", "balanced", "multicore", "quiet")
        and all(
            type(cfg[k]) is int and lo <= cfg[k] <= hi
            for k, lo, hi in [
                ("floor", 25, 100),
                ("limit", 10, 40),
                ("hz", 100, 100000),
                ("duty", 0, 100),
            ]
        )
    )


def atomic(path, val):
    tmp = path.with_suffix(".new")
    with tmp.open("w") as f:
        os.fchmod(f.fileno(), 0o600)
        json.dump(val, f)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp, path)


def read(path, default=""):
    try:
        return path.read_text().strip()
    except OSError:
        return default


def temperature():
    values = []
    for z in (SYS / "class/thermal").glob("thermal_zone*"):
        if any(
            key in read(z / "type").lower()
            for key in ("soc", "package", "cpu", "bigcore", "littlecore")
        ):
            raw = read(z / "temp")
            if raw.isdigit() and 0 < int(raw) < 130000:
                values.append(int(raw) // 1000)
    return max(values, default=None)


class Energy:
    """Integrate the measured input rail only over continuous valid readings."""

    def __init__(self):
        self.previous = None
        self.joules = 0.0
        self.seconds = 0.0
        self.gaps = 0

    def record(self, now, watts):
        if self.previous is not None:
            before, last = self.previous
            dt = now - before
            if 0 < dt <= 5 and watts is not None:
                self.joules += (watts + last) * dt / 2
                self.seconds += dt
            else:
                self.gaps += 1
        self.previous = (now, watts) if watts is not None else None
        return dict(
            joules=round(self.joules, 4),
            seconds=round(self.seconds, 4),
            gaps=self.gaps,
            average_w=round(self.joules / self.seconds, 2) if self.seconds else None,
        )


class Budget:
    def __init__(self):
        self.ceiling = 100

    def step(self, cfg, temp, watts, stall):
        if temp is None or temp >= 85 or stall or watts is None:
            self.ceiling = 50
        elif temp >= 79 or (watts is not None and watts > cfg["limit"]):
            self.ceiling = max(50, self.ceiling - 10)
        elif temp <= 73 and watts is not None and watts < cfg["limit"] - 1:
            self.ceiling = min(100, self.ceiling + 5)
        return min(
            self.ceiling,
            {"adaptive": 100, "quiet": 65, "balanced": 90, "multicore": 100}[
                cfg["mode"]
            ],
        )


def apply(cap, mode):
    result = []
    for p in sorted((SYS / "devices/system/cpu/cpufreq").glob("policy*")):
        try:
            top = int(read(p / "cpuinfo_max_freq"))
            bottom = int(read(p / "cpuinfo_min_freq"))
            steps = [int(x) for x in read(p / "scaling_available_frequencies").split()]
            target = max(bottom, top * cap // 100)
            if steps:
                target = max((f for f in steps if f <= target), default=min(steps))
            governors = read(p / "scaling_available_governors").split()
            pref = ["schedutil", "ondemand", "performance"]
            if mode == "multicore":
                pref = ["performance", "schedutil", "ondemand"]
            gov = next((g for g in pref if g in governors), None)
            if read(p / "scaling_max_freq") != str(target):
                (p / "scaling_max_freq").write_text(str(target))
            if gov and gov != read(p / "scaling_governor"):
                (p / "scaling_governor").write_text(gov)
            result.append(
                dict(
                    cores=read(p / "affected_cpus"),
                    mhz=int(read(p / "scaling_cur_freq", "0")) // 1000,
                    cap=target // 1000,
                    governor=read(p / "scaling_governor"),
                )
            )
        except (OSError, ValueError) as exc:
            result.append(dict(error=str(exc)))
    return result


class Utilization:
    """CPU delta between controller ticks, available RAM and persistent volume use."""

    def __init__(self):
        self.last = None

    def sample(self, proc=Path("/proc"), volume=Path("/persist")):
        result = dict(usage=None, memory=None, disk=None, uptime=None)
        try:
            fields = list(map(int, read(proc / "stat").splitlines()[0].split()[1:9]))
            tick = sum(fields), fields[3] + fields[4]
            if self.last and tick[0] > self.last[0]:
                idle = (tick[1] - self.last[1]) / (tick[0] - self.last[0])
                result["usage"] = round(100 * (1 - min(1, max(0, idle))), 1)
            self.last = tick
            mem = {
                row.split(":")[0]: int(row.split()[1])
                for row in read(proc / "meminfo").splitlines()
            }
            result["memory"] = round(
                100 * (1 - mem["MemAvailable"] / mem["MemTotal"]), 1
            )
            result["uptime"] = int(float(read(proc / "uptime").split()[0]))
            disk = shutil.disk_usage(volume)
            result["disk"] = round(100 * disk.used / disk.total, 1)
        except (ValueError, IndexError, KeyError, ZeroDivisionError, OSError):
            pass
        return result


def identity():
    sn = read(DATA / "serial")
    return {
        "model": "C1",
        "serial": sn,
        "name": read(DATA / "name", "Quantz-" + sn),
        "studio": 1,
    }


def control():
    import serial

    link = None
    meter = Utilization()
    budget = Budget()
    energy = Energy()
    started = time.monotonic()
    try:
        while not stop.is_set():
            now = time.monotonic()
            with lock:
                cfg = settings.copy()
            temp = temperature()
            sample = {}
            try:
                if not link:
                    link = serial.Serial(
                        "/dev/c1-mcu",
                        115200,
                        timeout=1.4,
                        write_timeout=0.5,
                        exclusive=True,
                    )
                link.reset_input_buffer()
                frame = dict(
                    v=1,
                    cpu=temp if temp is not None else 110,
                    floor=cfg["floor"],
                    arm=now - started > 45,
                    hz=cfg["hz"],
                    duty=cfg["duty"],
                )
                link.write(json.dumps(frame).encode() + b"\n")
                msg = json.loads(link.readline(400))
                if msg.get("model") != "C1" or msg["v"] != 1:
                    raise ValueError()
                sample = {
                    k: msg[k]
                    for k in (
                        "fan",
                        "rpm",
                        "mv",
                        "ma",
                        "sink",
                        "stall",
                        "armed",
                        "tripped",
                    )
                }
                if not all(
                    v is None or type(v) in (int, bool) for v in sample.values()
                ):
                    raise ValueError()
            except (
                OSError,
                ValueError,
                AttributeError,
                TypeError,
                KeyError,
                serial.SerialException,
            ):
                if link:
                    link.close()
                link = None
                sample = {}
            watts = (
                round(sample["ma"] * sample["mv"] / 1e6, 2)
                if type(sample.get("ma")) is int
                and sample["ma"] > 0
                and type(sample.get("mv")) is int
                and sample["mv"] > 0
                else None
            )
            reading = time.monotonic()
            energy_status = energy.record(reading, watts)
            cap = budget.step(cfg, temp, watts, sample.get("stall", True))
            clusters = apply(cap, cfg["mode"])
            status = dict(
                **meter.sample(),
                cores=read(SYS / "devices/system/cpu/online"),
                cpu=temp,
                cap=cap,
                watts=watts,
                measured_at=reading,
                energy=energy_status,
                controller=sample,
                clusters=clusters,
                load=os.getloadavg()[0],
            )
            with lock:
                health.update(status)
            atomic(RUN / "status.json", status)
            stop.wait(max(0.1, 2 - (time.monotonic() - now)))
    finally:
        if link:
            link.write(b'{"v":1,"cpu":110,"floor":100,"arm":false}\n')
            link.flush()
            link.close()


def command(*args, timeout=45):
    subprocess.run(
        args,
        timeout=timeout,
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def join_wifi(ssid, password):
    # Credentials are written directly to a private NM keyfile, never to argv.
    import uuid

    if not isinstance(ssid, str) or not 1 <= len(ssid.encode()) <= 32 or "\x00" in ssid:
        raise ValueError()
    if not isinstance(password, str) or not re.fullmatch(r"[ -~]{8,63}", password):
        raise ValueError()
    ident = str(uuid.uuid4())
    path = Path("/etc/NetworkManager/system-connections") / (
        "c1-" + ident + ".nmconnection"
    )
    encoded = ";".join(str(b) for b in ssid.encode()) + ";"
    psk = password.replace(chr(92), chr(92) * 2).replace(" ", chr(92) + "s")
    with path.open("x") as f:
        os.fchmod(f.fileno(), 0o600)
        f.write(
            f"[connection]\nid=c1-{ident}\nuuid={ident}\ntype=wifi\nautoconnect-priority=50\n"
            f"[wifi]\nmode=infrastructure\nssid={encoded}\n[wifi-security]\nkey-mgmt=wpa-psk\npsk={psk}\n"
            "[ipv4]\nmethod=auto\n[ipv6]\nmethod=auto\n"
        )

    def activate():
        time.sleep(2)
        try:
            command("nmcli", "connection", "load", str(path))
            command("nmcli", "-w", "35", "connection", "up", "uuid", ident)
        except (OSError, subprocess.SubprocessError):
            path.unlink(missing_ok=True)
            command("nmcli", "connection", "reload")
            command("nmcli", "connection", "up", "C1-Setup")

    threading.Thread(target=activate, daemon=True).start()


class Handler(BaseHTTPRequestHandler):
    def setup(self):
        self.request.settimeout(10)
        super().setup()

    def handle(self):
        try:
            super().handle()
        except (ConnectionError, ssl.SSLError, TimeoutError):
            return

    def reply(self, code, data):
        html = isinstance(data, bytes)
        body = data if html else json.dumps(data).encode()
        self.send_response(code)
        self.send_header(
            "Content-Type", "text/html; charset=utf-8" if html else "application/json"
        )
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header(
            "Content-Security-Policy",
            "default-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'",
        )
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/favicon.ico":
            return self.reply(200, b"")
        if self.path != "/":
            return self.reply(404, {})
        self.reply(200, Path(__file__).with_name("index.html").read_bytes())

    def do_POST(self):
        if not secret or not hmac.compare_digest(
            self.headers.get("Authorization", "").encode(),
            ("Bearer " + secret).encode(),
        ):
            return self.reply(403, {})
        try:
            n = int(self.headers.get("Content-Length", 0))
            if not 1 <= n <= (400000 if self.path == "/studio/display" else 2048):
                raise ValueError()
            req = json.loads(self.rfile.read(n))
            if not isinstance(req, dict):
                raise ValueError()
            if self.path == "/status":
                with lock:
                    data = dict(**health, **identity(), settings=settings.copy())
                return self.reply(200, data)
            with actions:
                if self.path == "/studio/name":
                    name = req.get("name")
                    if (
                        not isinstance(name, str)
                        or not name.isprintable()
                        or not 1 <= len(name.strip()) <= 48
                    ):
                        raise ValueError()
                    temp = DATA / "name.tmp"
                    temp.write_text(name.strip())
                    os.replace(temp, DATA / "name")
                elif self.path == "/studio/display":
                    source = req.get("source")
                    if not isinstance(source, str) or len(source.encode()) > 65536:
                        raise ValueError()
                    atomic(DATA / "display.json", source)
                elif self.path == "/studio/read":
                    return self.reply(
                        200, {"source": json.loads(read(DATA / "display.json", '""'))}
                    )
                elif self.path == "/settings" and valid(req):
                    atomic(CONFIG, req)
                    with lock:
                        settings.update(req)
                elif self.path == "/wifi":
                    join_wifi(req["ssid"], req["password"])
                elif self.path == "/docker":
                    command("systemctl", "start", "--no-block", "c1-docker.service")
                elif self.path == "/poweroff" and req.get("confirm") == "shutdown":
                    command("systemctl", "poweroff", "--no-block")
                else:
                    raise ValueError()
            self.reply(200, {"accepted": True})
        except (ValueError, TypeError, KeyError):
            self.reply(400, {})
        except (OSError, subprocess.SubprocessError):
            self.reply(503, {})


class Display(Handler):
    # The desktop can only read the public presentation on loopback.
    def do_POST(self):
        self.reply(405, {})

    def do_GET(self):
        if self.headers.get("Host") != "127.0.0.1:8765":
            return self.reply(403, {})
        if self.path == "/":
            return self.reply(
                200, Path(__file__).with_name("display.html").read_bytes()
            )
        if self.path != "/state":
            return self.reply(404, {})
        with lock:
            data = {**identity(), **health}
        self.reply(
            200,
            {"source": json.loads(read(DATA / "display.json", '""')), "metrics": data},
        )

    def log_message(self, *args):
        pass


def main():
    global secret
    secret = (DATA / "token").read_text().strip()
    if len(secret) < 24:
        raise ValueError("Run provisioning first")
    if CONFIG.exists():
        cfg = json.loads(CONFIG.read_text())
        if valid(cfg):
            settings.update(cfg)
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(DATA / "cert.pem", DATA / "key.pem")
    server = ThreadingHTTPServer(("", 8443), Handler)
    server.socket = tls.wrap_socket(
        server.socket, server_side=True, do_handshake_on_connect=False
    )
    server.timeout = 0.5
    thread = threading.Thread(target=control, daemon=True)
    requested = [False]

    def shutdown(*args):
        requested[0] = True
        stop.set()

    signal.signal(signal.SIGTERM, shutdown)
    thread.start()
    try:
        display = ThreadingHTTPServer(("127.0.0.1", 8765), Display)
        threading.Thread(target=display.serve_forever, daemon=True).start()
    except OSError as exc:
        print("Display unavailable", exc, flush=True)
    try:
        while thread.is_alive() and not stop.is_set():
            server.handle_request()
    finally:
        stop.set()
        server.server_close()
        thread.join(4)
    return 1 if not thread.is_alive() and not requested[0] else 0


if __name__ == "__main__":
    raise SystemExit(main())
