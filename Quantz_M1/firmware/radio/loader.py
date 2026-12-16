"""MicroPython main.py. Consume trial ticket before importing any new code."""
import machine
import os
import time


def read(name, default):
    try:
        with open(name) as source:
            return source.read().strip()
    except OSError:
        return default


def boot():
    current = read("active", "a")
    trial = read("pending", "")
    use_trial = trial in ("a", "b") and trial != current
    if trial:
        os.remove("pending")
    slot = trial if use_trial else current
    wdt = machine.WDT(timeout=30000)
    start = time.ticks_ms()
    def heartbeat():
        nonlocal use_trial
        if use_trial and time.ticks_diff(time.ticks_ms(), start) >= 6000:
            with open("active.tmp", "w") as out:
                out.write(slot)
            os.rename("active.tmp", "active")
            use_trial = False
        wdt.feed()
    try:
        __import__("radio_" + slot).run(heartbeat, slot)
    except Exception:
        if use_trial:
            machine.reset()
        raise


boot()
