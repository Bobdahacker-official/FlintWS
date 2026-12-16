"""Host tests for the deployed MicroPython service, with simulated radio drivers."""
import importlib.util
import json
from pathlib import Path
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch


def load_service():
    sta = Mock()
    sta.active.side_effect = lambda *args: power(sta, *args)
    sta.isconnected.return_value = False
    wlan = Mock(return_value=sta, IF_STA=0)
    ble = Mock()
    ble.active.side_effect = lambda *args: power(ble, *args)
    ble.gatts_register_services.return_value = ((1, 2),)
    drivers = {
        "network": SimpleNamespace(WLAN=wlan),
        "machine": SimpleNamespace(unique_id=lambda: bytes.fromhex("CAFE010203"), UART=Mock()),
        "bluetooth": SimpleNamespace(BLE=lambda: ble, UUID=lambda s: bytes.fromhex(s.replace("-", "")),
                                     FLAG_WRITE=8, FLAG_WRITE_NO_RESPONSE=4, FLAG_NOTIFY=16, FLAG_READ=2),
    }
    spec = importlib.util.spec_from_file_location("service", Path(__file__).parent / "radio/main.py")
    mod = importlib.util.module_from_spec(spec)
    with patch.dict("sys.modules", drivers):
        spec.loader.exec_module(mod)
    mod.time = SimpleNamespace(ticks_ms=Mock(return_value=0), ticks_diff=lambda a, b: a-b)
    return mod


def power(device, *args):
    if args:
        device.enabled = args[0]
    return device.__dict__.get("enabled", False)


class ServiceTest(unittest.TestCase):
    def setUp(self):
        self.app = load_service()
        self.radio = self.app.Radio()
        self.command = self.radio.command

    def test_station_and_dns(self):
        self.assertEqual(self.command("status")["wifi"], "off")
        self.assertIn("error", self.command("dns example.org"))
        self.assertIn("error", self.command('join ["","wrong"]'))
        self.assertTrue(self.command('join ["test net","example key"]')["joining"])
        self.radio.wifi.connect.assert_called_once_with("test net", "example key")
        self.assertIn("error", self.command("scan"))
        self.radio.wifi.isconnected.return_value = True
        self.radio.wifi.ifconfig.return_value = ("192.0.2.10",)
        with patch.object(self.app, "save_network") as save:
            self.radio.tick()
            save.assert_called_once_with(["test net", "example key"])
        self.assertEqual(self.command("status")["ip"], "192.0.2.10")
        with patch.object(self.app.socket, "getaddrinfo", return_value=[(("192.0.2.1", 80),)]):
            self.assertEqual(self.command("dns example.org"), {"address": "192.0.2.1"})
        self.assertEqual(self.command("leave"), {"wifi": "off"})

    def test_join_timeout_and_scan_bounds(self):
        self.command('join ["test","key"]')
        self.app.time.ticks_ms.return_value = 30000
        self.radio.tick()
        self.assertFalse(self.command("status")["joining"])
        self.assertEqual(self.radio.wifi.disconnect.call_count, 2)
        self.radio.wifi.scan.return_value = [(b"\xff", b"", 1, i, 3, 0) for i in range(-90, -70)]
        networks = self.command("scan")["networks"]
        self.assertEqual(len(networks), 16)
        self.assertEqual(networks[0], ["ff", 1, -71, 3])

    def test_ble_mailbox_and_reconnect(self):
        ble = self.radio.ble
        self.assertIn("error", self.command("ble send abc"))
        self.assertEqual(self.command("ble on")["ble"], "Quantz-010203")
        self.assertLessEqual(len(ble.gap_advertise.call_args.kwargs["adv_data"]), 31)
        event = ble.irq.call_args.args[0]
        event(self.app.CONNECT, (7,))
        ble.gatts_read.return_value = b"ble off"
        event(self.app.WRITE, (7, 1))
        self.assertEqual(self.command("ble read")["hex"], b"ble off".hex())
        self.assertTrue(self.command("status")["ble"])
        self.assertIn("error", self.command("ble send " + "x"*21))
        self.assertEqual(self.command("ble send hello")["clients"], 1)
        ble.gatts_notify.assert_called_once_with(7, 2, b"hello")
        event(self.app.DISCONNECT, (7,))
        self.radio.tick()
        self.assertEqual(ble.gap_advertise.call_count, 2)
        self.command("ble off")
        self.assertEqual(self.command("ble read")["hex"], "")

    def test_serial_framing_recovers_after_bad_input(self):
        port = self.app.machine.UART.return_value
        port.read.side_effect = [b"st", b"atus\njoin bad\n", b"x"*128, b"y"*128,
                                 b"\nble\x00on\nstatus\n", KeyboardInterrupt]
        with self.assertRaises(KeyboardInterrupt):
            self.app.run()
        replies = [json.loads(c.args[0]) for c in port.write.call_args_list]
        self.assertEqual(replies[0]["radio"], "Quantz-010203")
        self.assertEqual(replies[-1], replies[0])
        self.assertEqual(sum("error" in r for r in replies), 3)


if __name__ == "__main__":
    unittest.main()
