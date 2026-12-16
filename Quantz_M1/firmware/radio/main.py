"""Quantz radio service. USB serial/JTAG remains available for recovery."""
import bluetooth
import json
import machine
import network
import socket
import time
from binascii import hexlify

UART_RATE = 115200
NAME = "Quantz-" + hexlify(machine.unique_id()[-3:]).decode()
SERVICE = bluetooth.UUID("6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
RX = bluetooth.UUID("6E400002-B5A3-F393-E0A9-E50E24DCCA9E")
TX = bluetooth.UUID("6E400003-B5A3-F393-E0A9-E50E24DCCA9E")
CONNECT, DISCONNECT, WRITE = 1, 2, 3


class Radio:
    def __init__(self):
        self.wifi = network.WLAN(network.WLAN.IF_STA)
        self.ble = bluetooth.BLE()
        self.clients = set()
        self.advertise = False
        self.latest = b""
        self.join_started = None
        self.wifi.active(False)

    def event(self, event, data):
        if event == CONNECT:
            self.clients.add(data[0])
        elif event == DISCONNECT:
            self.clients.discard(data[0])
            self.advertise = True
        elif event == WRITE and data[1] == self.rx:
            # BLE writes are data only. Never pass them to the command parser.
            self.latest = self.ble.gatts_read(self.rx)

    def start_ble(self):
        if not self.ble.active():
            self.ble.active(True)
            self.ble.config(gap_name=NAME)
            self.ble.irq(self.event)
            service = (SERVICE, (
                (RX, bluetooth.FLAG_WRITE | bluetooth.FLAG_WRITE_NO_RESPONSE),
                (TX, bluetooth.FLAG_NOTIFY | bluetooth.FLAG_READ),
            ))
            ((self.rx, self.tx),) = self.ble.gatts_register_services((service,))
            self.ble.gatts_set_buffer(self.rx, 20)
            self.latest = b""
        self.advertise = not self.clients
        self.tick()
        return {"ble": NAME, "clients": len(self.clients)}

    def tick(self):
        if self.advertise and self.ble.active() and not self.clients:
            name = NAME.encode()
            payload = b"\x02\x01\x06" + bytes((len(name) + 1, 9)) + name
            self.ble.gap_advertise(150000, adv_data=payload, resp_data=b"\x11\x07" + bytes(SERVICE))
            self.advertise = False
        if self.join_started is not None:
            if self.wifi.isconnected():
                self.join_started = None
            elif time.ticks_diff(time.ticks_ms(), self.join_started) >= 30000:
                self.wifi.disconnect()
                self.join_started = None

    def status(self):
        connected = self.wifi.isconnected()
        return {
            "radio": NAME,
            "ip": self.wifi.ifconfig()[0] if connected else None,
            "wifi": self.wifi.status() if self.wifi.active() else "off",
            "joining": self.join_started is not None,
            "ble": self.ble.active(),
            "clients": len(self.clients),
        }

    def command(self, line):
        if line == "status":
            return self.status()
        if line == "scan":
            if self.join_started is not None:
                return {"error": "join in progress"}
            self.wifi.active(True)
            rows = sorted(self.wifi.scan(), key=lambda row: row[3], reverse=True)
            return {"networks": [[hexlify(ssid).decode(), channel, rssi, auth]
                                 for ssid, _, channel, rssi, auth, _ in rows[:16]]}
        if line.startswith("join "):
            args = json.loads(line[5:])
            if not isinstance(args, list) or len(args) != 2 or not all(isinstance(x, str) for x in args):
                return {"error": "expected two JSON strings"}
            ssid, key = args
            if not 1 <= len(ssid.encode()) <= 32 or len(key.encode()) > 64 or "\x00" in ssid + key:
                return {"error": "invalid credentials format"}
            self.wifi.active(True)
            self.wifi.disconnect()
            self.wifi.config(reconnects=3)
            self.wifi.connect(ssid, key)
            self.join_started = time.ticks_ms()
            return {"joining": True}
        if line == "leave":
            self.join_started = None
            if self.wifi.active():
                self.wifi.disconnect()
                self.wifi.active(False)
            return {"wifi": "off"}
        if line.startswith("dns "):
            if not self.wifi.isconnected():
                return {"error": "offline"}
            return {"address": socket.getaddrinfo(line[4:], 80, socket.AF_INET)[0][-1][0]}
        if line == "ble on":
            return self.start_ble()
        if line == "ble off":
            self.advertise = False
            self.ble.active(False)
            self.clients.clear()
            self.latest = b""
            return {"ble": False}
        if line == "ble read":
            return {"hex": hexlify(self.latest).decode()}
        if line.startswith("ble send "):
            value = line[9:].encode()
            if not self.ble.active() or not 1 <= len(value) <= 20:
                return {"error": "enable BLE and send 1-20 bytes"}
            self.ble.gatts_write(self.tx, value)
            for client in tuple(self.clients):
                self.ble.gatts_notify(client, self.tx, value)
            return {"bytes": len(value), "clients": len(self.clients)}
        return {"error": "unknown command"}


def run():
    # Use UART1 on non-strapping pins. Leave ROM UART0 and native USB available.
    port = machine.UART(1, UART_RATE, tx=4, rx=5, rxbuf=2048, timeout=0)
    radio = Radio()
    buf = bytearray()
    invalid = False
    last = time.ticks_ms()
    while True:
        try:
            radio.tick()
            if time.ticks_diff(time.ticks_ms(), last) > 1000:
                buf = bytearray()
                invalid = False
            chunk = port.read(128)
            if not chunk:
                time.sleep_ms(5)
                continue
            last = time.ticks_ms()
            for byte in chunk:
                if byte == 10:
                    try:
                        reply = {"error": "bad frame"} if invalid else radio.command(bytes(buf).decode())
                    except (ValueError, TypeError, OSError, RuntimeError, IndexError):
                        reply = {"error": "invalid request or radio unavailable"}
                    buf = bytearray()
                    invalid = False
                    port.write(json.dumps(reply) + "\r\n")
                elif byte < 32 or len(buf) >= 255:
                    invalid = True
                elif not invalid:
                    buf.append(byte)
        except OSError:
            time.sleep_ms(100)


if __name__ == "__main__":
    run()
