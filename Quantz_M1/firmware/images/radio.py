PAGE = '<!doctype html>\n<html lang="en">\n<meta charset="utf-8">\n<meta name="viewport" content="width=device-width,initial-scale=1">\n<title>Quantz M1 · Wireless setup</title>\n<style>\n*{box-sizing:border-box}body{margin:auto;padding:30px 20px 60px;max-width:620px;color:#eaf3f7;background:#101922;font:16px/1.5 system-ui,sans-serif}\nheader,section,.row{display:flex;align-items:center;gap:12px}header{letter-spacing:.16em;font-size:13px;font-weight:bold}\nsmall{color:#adbdca}h1{font-size:32px;letter-spacing:-.04em;margin:34px 0 6px}section,form{background:#1b2936;border:1px solid #334354;border-radius:18px;padding:21px;margin:18px 0}\nsection{justify-content:space-between}button,input{font:inherit;border:0;border-radius:9px;padding:12px}button{font-weight:650;cursor:pointer;background:#8ce9ce;color:#102821}\nbutton:disabled{opacity:.55}input{width:100%;margin:7px 0 18px;background:#101922;border:1px solid #445968;color:white}\n.alt{background:#304556;color:#eef5fa}#message{color:#8ce9ce;min-height:24px;overflow-wrap:anywhere}\n#list button{display:flex;justify-content:space-between;gap:12px;width:100%;margin-bottom:6px;text-align:left;overflow-wrap:anywhere}\n#list small{white-space:nowrap}#list{max-height:240px;overflow:auto;margin:12px 0}p{margin:6px 0}label{font-weight:550}\n</style>\n<header><svg width="34" height="28" viewBox="0 0 36 28"><path d="M1 9 10 1H26L35 9 18 27Z" fill="#8ce9ce"/><path d="M1 9H35M10 1 18 27 26 1M12 9 18 1 24 9" fill="none" stroke="#101922" stroke-width="1.4"/></svg> QUANTZ M1 <small>REV F</small></header>\n<h1>Wireless setup</h1>\n<small id="radio">Connecting to your board…</small>\n<section><div><b>Wi-Fi</b><p id="state"></p></div><button id="scan" class="alt">Scan</button></section>\n<form id="join">\n<div id="list"></div>\n<label>2.4 GHz network<input id="ssid" maxlength="32" required placeholder="Choose a network or enter its name"></label>\n<label>Password<input id="key" type="password" autocomplete="off" maxlength="64" placeholder="Leave blank for an open network"></label>\n<div class="row"><button>Connect &amp; save</button><button type="button" id="forget" class="alt">Forget</button></div>\n</form>\n<section><div><b>Bluetooth LE</b><p id="ble"></p></div><button class="alt" id="toggle">Enable</button></section>\n<div id="message" role="status"></div>\n<small>This setup network closes after ten minutes. If Wi-Fi changes channels, reconnect to the Quantz hotspot. The board saves credentials only after joining.</small>\n<script>\nconst el=id=>document.getElementById(id), message=text=>el(\'message\').textContent=text\nlet enabled=false,busy=false\nasync function call(action,args){\n if(busy)return\n busy=true\n document.querySelectorAll(\'button\').forEach(b=>b.disabled=true)\n try{\n  const response=await fetch(\'/api\',{method:\'POST\',headers:{\'Content-Type\':\'application/json\',\'X-Quantz\':\'@TOKEN@\'},body:JSON.stringify([action,args])})\n  if(!response.ok)throw Error(\'Reconnect to the setup network and reload this page.\')\n  const r=await response.json()\n  if(r.error)throw Error(r.error)\n  if(action===\'status\'){\n   el(\'radio\').textContent=r.radio\n   el(\'state\').textContent=r.joining?\'Joining…\':r.ip?\'Connected · \'+r.ip:\'Disconnected\'\n   enabled=r.ble\n   el(\'ble\').textContent=enabled?\'Enabled · \'+r.clients+\' connected\':\'Disabled\'\n   el(\'toggle\').textContent=enabled?\'Disable\':\'Enable\'\n  }else if(action===\'scan\'){\n   el(\'list\').replaceChildren()\n   for(const [hex,channel,dbm] of r.networks){\n    if(!hex)continue\n    const name=new TextDecoder().decode(Uint8Array.from(hex.match(/../g),v=>parseInt(v,16)))\n    const b=document.createElement(\'button\'),signal=document.createElement(\'small\')\n    b.type=\'button\';b.className=\'alt\';b.textContent=name;signal.textContent=dbm+\' dBm\'\n    b.append(signal);b.onclick=()=>{el(\'ssid\').value=name;el(\'key\').focus()};el(\'list\').append(b)\n   }\n   message(r.networks.length?\'Select a network above.\':\'No networks found.\')\n  }else message(action===\'join\'?\'Connection requested. Watch the Wi-Fi status.\':\'Settings updated.\')\n }catch(e){message(e.message||\'Connection interrupted.\')}\n finally{busy=false;document.querySelectorAll(\'button\').forEach(b=>b.disabled=false)}\n}\nel(\'join\').onsubmit=e=>{e.preventDefault();call(\'join\',[el(\'ssid\').value,el(\'key\').value]);el(\'key\').value=\'\'}\nel(\'scan\').onclick=()=>call(\'scan\')\nel(\'toggle\').onclick=()=>call(enabled?\'ble off\':\'ble on\')\nel(\'forget\').onclick=()=>call(\'forget\')\ncall(\'status\');setInterval(()=>call(\'status\'),3500)\n</script>\n</html>\n'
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


import os
import select


class Portal:
    def __init__(self):
        self.ap = network.WLAN(network.WLAN.IF_AP)
        self.listener = None
        self.key = hexlify(os.urandom(10)).decode()
        self.token = hexlify(os.urandom(16)).decode()
        self.started = time.ticks_ms()
        try:
            self.ap.active(True)
            self.ap.config(ssid=NAME, security=network.WLAN.SEC_WPA2, key=self.key, max_clients=1)
            self.ip = self.ap.ifconfig()[0]
            self.listener = socket.socket()
            self.listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            self.listener.bind((self.ip, 80))
            self.listener.listen(1)
            self.poller = select.poll()
            self.poller.register(self.listener, select.POLLIN)
        except Exception:
            self.close()
            raise

    def close(self):
        if self.listener:
            self.listener.close()
        self.ap.active(False)

    def handle(self, radio, message):
        meta, body = message.split(b"\r\n\r\n", 1)
        lines = meta.decode().split("\r\n")
        headers = {}
        for line in lines[1:]:
            name, value = line.split(":", 1)
            headers[name.lower()] = value.strip()
        if headers.get("host") not in (self.ip, self.ip + ":80"):
            raise ValueError()
        if lines[0] == "GET / HTTP/1.1":
            return "text/html", PAGE.replace("@TOKEN@", self.token)
        if (lines[0] != "POST /api HTTP/1.1" or headers.get("x-quantz") != self.token
                or headers.get("content-type") != "application/json" or "transfer-encoding" in headers
                or int(headers["content-length"]) != len(body) or len(body) > 512):
            raise ValueError()
        action, args = json.loads(body.decode())
        if action == "join":
            action = "join " + json.dumps(args)
        elif action not in ("scan", "status", "forget", "ble on", "ble off"):
            raise ValueError()
        return "application/json", json.dumps(radio.command(action))

    def tick(self, radio):
        if time.ticks_diff(time.ticks_ms(), self.started) >= 600000:
            self.close()
            radio.portal = None
            return
        if not self.poller.poll(0):
            return
        client, address = self.listener.accept()
        try:
            client.settimeout(1)
            if not address[0].startswith(self.ip.rsplit(".", 1)[0] + "."):
                return
            data = b""
            start = time.ticks_ms()
            while len(data) < 3072 and time.ticks_diff(time.ticks_ms(), start) < 1800:
                chunk = client.recv(512)
                if not chunk:
                    return
                data += chunk
                if b"\r\n\r\n" in data:
                    head, body = data.split(b"\r\n\r\n", 1)
                    length = 0
                    for line in head.lower().split(b"\r\n"):
                        if line.startswith(b"content-length:"):
                            length = int(line.split(b":", 1)[1])
                    if length > 512:
                        return
                    if len(body) >= length:
                        mime, result = self.handle(radio, data)
                        client.write(("HTTP/1.1 200 OK\r\nContent-Type: " + mime +
                                      "; charset=utf-8\r\nCache-Control: no-store\r\nX-Frame-Options: DENY\r\n"
                                      "Connection: close\r\n\r\n").encode())
                        client.write(result.encode())
                        return
        except (ValueError, TypeError, IndexError, KeyError, RuntimeError, OSError):
            try:
                client.write(b"HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n")
            except OSError:
                pass
        finally:
            client.close()


def save_network(args):
    with open("network.tmp", "w") as out:
        out.write(json.dumps(args))
    os.rename("network.tmp", "station.json")


class Radio:
    def __init__(self):
        self.wifi = network.WLAN(network.WLAN.IF_STA)
        self.ble = bluetooth.BLE()
        self.clients = set()
        self.advertise = False
        self.latest = b""
        self.portal = None
        self.candidate = None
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
                if self.candidate:
                    save_network(self.candidate)
                self.candidate = None
                self.join_started = None
            elif time.ticks_diff(time.ticks_ms(), self.join_started) >= 30000:
                self.wifi.disconnect()
                self.candidate = None
                self.join_started = None

    def status(self):
        connected = self.wifi.isconnected()
        return {
            "radio": NAME,
            "slot": getattr(self, "slot", "dev"),
            "ip": self.wifi.ifconfig()[0] if connected else None,
            "wifi": self.wifi.status() if self.wifi.active() else "off",
            "joining": self.join_started is not None,
            "ble": self.ble.active(),
            "clients": len(self.clients),
        }

    def command(self, line):
        if line == "setup":
            if self.portal:
                self.portal.close()
                self.portal = None
            self.portal = Portal()
            return {"ssid": NAME, "key": self.portal.key, "url": "http://" + self.portal.ip, "seconds": 600}
        if line == "setup off":
            if self.portal:
                self.portal.close()
                self.portal = None
            return {"setup": False}
        if line == "forget":
            if "station.json" in os.listdir():
                os.remove("station.json")
            return self.command("leave")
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
            self.candidate = args
            self.join_started = time.ticks_ms()
            return {"joining": True}
        if line == "leave":
            self.candidate = None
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


def run(heartbeat=None, slot="dev"):
    # Use UART1 on non-strapping pins. Leave ROM UART0 and native USB available.
    port = machine.UART(1, UART_RATE, tx=4, rx=5, rxbuf=2048, timeout=0)
    radio = Radio()
    radio.slot = slot
    try:
        with open("station.json") as src:
            radio.command("join " + src.read())
        radio.candidate = None
    except (ValueError, OSError, TypeError, RuntimeError):
        pass
    buf = bytearray()
    invalid = False
    last = time.ticks_ms()
    while True:
        try:
            radio.tick()
            if radio.portal:
                radio.portal.tick(radio)
            if heartbeat:
                heartbeat()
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
