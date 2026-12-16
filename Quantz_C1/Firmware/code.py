"""Seeed XIAO RP2040, CircuitPython 10. Data frames are newline-delimited JSON."""

import analogio
import board
import busio
import countio
import digitalio
import json
import math
import microcontroller
import pwmio
import time
import usb_cdc
import watchdog
from policy import Supervisor


def gate(pin):
    obj = digitalio.DigitalInOut(pin)
    obj.switch_to_output(value=False)
    return obj


# Both outputs drive 2N7002 gates. Low or disconnected releases the line.
reset = gate(board.D2)
fan = pwmio.PWMOut(board.D1, frequency=25000, duty_cycle=0)
tach = countio.Counter(board.D3, edge=countio.Edge.FALL)
probe = analogio.AnalogIn(board.D0)
aux = pwmio.PWMOut(board.D6, frequency=1000, variable_frequency=True, duty_cycle=0)
i2c = busio.I2C(board.D5, board.D4, frequency=100000)
port = usb_cdc.data
port.timeout = 0
port.write_timeout = 0.05
ctrl = Supervisor()
microcontroller.watchdog.timeout = 6
microcontroller.watchdog.mode = watchdog.WatchDogMode.RESET


def meter():
    # INA226 bus register is 1.25 mV/bit, shunt 2.5 uV/bit, 5 mOhm Kelvin shunt.
    if not i2c.try_lock():
        return None, None
    try:
        buf = bytearray(2)
        i2c.writeto_then_readfrom(0x40, b"\x02", buf)
        mv = int.from_bytes(buf, "big") * 1.25
        i2c.writeto_then_readfrom(0x40, b"\x01", buf)
        raw = int.from_bytes(buf, "big")
        ma = (raw - 65536 if raw >= 32768 else raw) * 0.5
        return round(mv), round(ma)
    except OSError:
        return None, None
    finally:
        i2c.unlock()


def sink_temperature():
    adc = probe.value
    if not 200 < adc < 65335:
        return None
    # 10k pull-up to 3V3, 10k B3950 thermistor to GND.
    return round(1 / (1 / 298.15 + math.log(adc / (65535 - adc)) / 3950) - 273.15)


last = time.monotonic()
line = bytearray()
bad = False
while True:
    microcontroller.watchdog.feed()
    now = time.monotonic()
    for ch in port.read(128) or b"":
        if ch == 10:
            try:
                if not bad:
                    msg = json.loads(line.decode())
                    if msg["v"] == 1:
                        hz, duty = msg.get("hz", 1000), msg.get("duty", 0)
                        if not (100 <= hz <= 100000 and 0 <= duty <= 100):
                            raise ValueError()
                        ctrl.heartbeat(now, msg["cpu"], msg["floor"], msg["arm"])
                        if aux.frequency != int(hz):
                            aux.frequency = int(hz)
                        aux.duty_cycle = int(65535 * duty / 100)
            except (ValueError, KeyError, TypeError, OverflowError, UnicodeError):
                pass
            line = bytearray()
            bad = False
        elif len(line) >= 192:
            bad = True
        else:
            line.append(ch)
    if now - last >= 1:
        rpm = round(tach.count * 30 / (now - last))
        tach.reset()
        last = now
        sink = sink_temperature()
        if ctrl.tick(now, sink, rpm):
            reset.value = True
            time.sleep(0.15)
            reset.value = False
        if ctrl.last is None or now - ctrl.last > 8:
            aux.duty_cycle = 0
        fan.duty_cycle = int((100 - ctrl.fan) * 65535 / 100)
        mv, ma = meter()
        if port.connected:
            out = dict(
                v=1,
                model="C1",
                rpm=rpm,
                fan=ctrl.fan,
                sink=sink,
                mv=mv,
                ma=ma,
                stall=ctrl.stall,
                tripped=ctrl.fired,
                armed=ctrl.armed,
            )
            try:
                port.write((json.dumps(out) + "\n").encode())
            except OSError:
                pass
    time.sleep(0.02)
