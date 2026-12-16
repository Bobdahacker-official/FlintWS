"""C1 thermal and restart policy, shared between CircuitPython and host tests."""


class Supervisor:
    def __init__(self):
        self.last = None
        self.armed = False
        self.temp = None
        self.floor = 30
        self.fan = 100
        self.since = None
        self.stall = False
        self.fired = False

    def heartbeat(self, now, temp, floor, armed):
        if not (
            isinstance(temp, int)
            and 0 <= temp <= 130
            and isinstance(floor, int)
            and 25 <= floor <= 100
            and type(armed) is bool
        ):
            raise ValueError("invalid heartbeat")
        self.last, self.temp, self.floor = now, temp, floor
        self.armed = armed
        if not armed:
            self.fired = False

    def tick(self, now, sink, rpm):
        age = 1e9 if self.last is None else now - self.last
        pulse = self.armed and not self.fired and age >= 90
        if pulse:
            self.fired = True
        # A missing or open thermistor, stalled fan or stale CPU sample fails high.
        if rpm < 250:
            if self.since is None:
                self.since = now
            self.stall = now - self.since >= 5
        else:
            self.since, self.stall = None, False
        if age > 8 or sink is None or self.stall:
            target = 100
        else:
            hot = max(self.temp, sink + 10)
            target = max(self.floor, min(100, 30 + max(0, hot - 45) * 3))
        self.fan = int(max(target, self.fan - 4))
        return pulse
