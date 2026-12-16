import csv, json, os, sys, tempfile, time, unittest, threading, http.client
from pathlib import Path
from unittest.mock import patch

root = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(root / d) for d in ("OS", "Firmware", "Hardware")]
import c1, layout
from policy import Supervisor


class Controller(unittest.TestCase):
    def test_links(self):
        m = Supervisor()
        self.assertFalse(m.tick(0, None, 800))
        self.assertEqual(m.fan, 100)
        m.heartbeat(0, 30, 40, True)
        self.assertFalse(m.tick(1, 25, 850))
        self.assertLess(m.fan, 100)
        m.tick(2, None, 900)
        self.assertEqual(m.fan, 100)
        m.tick(3, 25, 0)
        m.tick(8, 25, 0)
        self.assertTrue(m.stall)
        self.assertEqual(m.fan, 100)
        m.tick(9, 25, 800)
        self.assertFalse(m.stall)
        self.assertEqual(m.fan, 100)
        self.assertTrue(m.tick(90, 25, 800))
        self.assertFalse(m.tick(180, 25, 1000))
        m.heartbeat(181, 45, 50, False)
        self.assertFalse(m.tick(300, 25, 1000))
        with self.assertRaises(ValueError):
            m.heartbeat(310, 20, -1, True)

    def test_hot(self):
        m = Supervisor()
        for i in range(50):
            m.heartbeat(i, 34, 35, True)
            m.tick(i, 23, 1000)
        self.assertEqual(m.fan, 35)
        m.heartbeat(52, 81, 35, True)
        m.tick(52, 55, 950)
        self.assertEqual(m.fan, 100)

    def test_limits(self):
        p = c1.Budget()
        self.assertEqual(p.step(c1.DEFAULT, 60, 15, False), 100)
        self.assertEqual(p.step(c1.DEFAULT, 60, 32, False), 90)
        self.assertEqual(p.step(c1.DEFAULT, 60, 15, False), 95)
        self.assertEqual(p.step(c1.DEFAULT, None, None, False), 50)
        self.assertEqual(p.step(c1.DEFAULT, 30, 5, True), 50)
        self.assertFalse(c1.valid(dict(c1.DEFAULT, limit=500)))

    def test_clusters(self):
        with tempfile.TemporaryDirectory() as d, patch.object(c1, "SYS", Path(d)):
            for n, cores in [(0, "0 1 2 3"), (4, "4 5"), (6, "6 7")]:
                p = Path(d) / "devices/system/cpu/cpufreq" / f"policy{n}"
                p.mkdir(parents=True)
                for key, val in dict(
                    cpuinfo_max_freq="1800000",
                    cpuinfo_min_freq="400000",
                    scaling_available_frequencies="400000 900000 1400000 1800000",
                    scaling_available_governors="performance schedutil",
                    affected_cpus=cores,
                    scaling_cur_freq="1400000",
                ).items():
                    (p / key).write_text(val)
            self.assertEqual([x["cap"] for x in c1.apply(90, "balanced")], [1400] * 3)
            self.assertEqual((p / "scaling_governor").read_text(), "schedutil")
            self.assertEqual([x["cap"] for x in c1.apply(100, "multicore")], [1800] * 3)
            self.assertEqual((p / "scaling_governor").read_text(), "performance")

    def test_heartbeat_on_serial(self):
        import serial

        class Link:
            def __init__(self, *args, **kwargs):
                self.mcu = Supervisor()

            def reset_input_buffer(self):
                pass

            def write(self, data):
                f = json.loads(data)
                self.mcu.heartbeat(0, f["cpu"], f["floor"], f["arm"])
                self.mcu.tick(1, 48, 1750)

            def readline(self, n):
                c1.stop.set()
                return json.dumps(
                    dict(
                        v=1,
                        model="C1",
                        fan=self.mcu.fan,
                        rpm=1750,
                        mv=12000,
                        ma=1500,
                        sink=48,
                        stall=False,
                        tripped=False,
                        armed=False,
                    )
                )

            def flush(self):
                pass

            def close(self):
                pass

        with tempfile.TemporaryDirectory() as d, patch.object(
            c1, "SYS", Path(d)
        ), patch.object(c1, "RUN", Path(d)), patch.object(
            serial, "Serial", Link
        ), patch.object(
            c1, "temperature", return_value=59
        ), patch.object(
            c1, "stop", threading.Event()
        ):
            c1.control()
            s = json.loads((Path(d) / "status.json").read_text())
            self.assertEqual(s["watts"], 18)
            self.assertEqual(s["controller"]["fan"], 96)

    def test_contacts(self):
        with open(root / "Hardware/contacts.csv") as f:
            rows = list(csv.reader(f))[1:]
        self.assertEqual(len({(s, p) for s, p, _, _ in rows}), 400)
        nets = [n for _, _, _, n in rows]
        for lane in range(4):
            for tx in ["TX", "RX"]:
                for sign in "PN":
                    self.assertEqual(nets.count(f"N{lane}_{tx}_{sign}"), 1)
        with open(root / "Hardware/gpio.csv") as f:
            header = list(csv.reader(f))[1:]
        self.assertEqual(len(header), 40)
        for _, name in header:
            if name.startswith("GPIO"):
                self.assertEqual(nets.count(name), 1)

    def test_api(self):
        srv = c1.ThreadingHTTPServer(("127.0.0.1", 0), c1.Handler)
        thread = threading.Thread(target=srv.serve_forever, daemon=True)
        thread.start()

        def post(path, obj, token="testkey"):
            conn = http.client.HTTPConnection(*srv.server_address, timeout=3)
            conn.request(
                "POST", path, json.dumps(obj), {"Authorization": "Bearer " + token}
            )
            reply = conn.getresponse()
            reply.read()
            conn.close()
            return reply.status

        try:
            with tempfile.TemporaryDirectory() as d, patch.object(
                c1, "CONFIG", Path(d) / "settings.json"
            ), patch.object(c1, "secret", "testkey"), patch.object(
                c1, "settings", c1.DEFAULT.copy()
            ):
                self.assertEqual(post("/settings", {}, "bad"), 403)
                self.assertEqual(post("/settings", dict(c1.DEFAULT, floor=-1)), 400)
                self.assertEqual(post("/settings", dict(c1.DEFAULT, floor=45)), 200)
                self.assertEqual(json.loads(c1.CONFIG.read_text())["floor"], 45)
                self.assertEqual(post("/poweroff", {}), 400)
                self.assertEqual(post("/wifi", dict(ssid="bad", password="123")), 400)
        finally:
            srv.shutdown()
            srv.server_close()


if __name__ == "__main__":
    unittest.main()
