# Millimetres. Origin at front left of the carrier. z=0 is top of solder mask.
W, D = 114, 96
mounts = [(5, 5), (109, 5), (5, 91), (109, 91)]
# designator, marking, centre x, centre y, centre z, width, depth, height
ports = [
    ("J1", "USB 3", 18, 6, 8, 15, 17, 16),
    ("J2", "USB 2", 41, 6, 8, 15, 17, 16),
    ("J3", "DATA", 62, 3, 1.8, 10, 11, 3.6),
    ("J4", "microSD", 84, 6, 1, 15, 16, 2),
    ("J5", "PD IN", 16, 93, 1.8, 10, 11, 3.6),
    ("J6", "HDMI 0", 38, 91, 3.4, 15, 15, 6.8),
    ("J7", "HDMI 1", 63, 91, 3.4, 15, 15, 6.8),
    ("J8", "2.5G", 91, 88, 7, 17, 21, 14),
]
buttons = [
    ("SW1", "PWR", 20, 5),
    ("SW2", "RESET", 37, 2.5),
    ("SW3", "MASK", 50, 2.5),
    ("SW4", "REC", 63, 2.5),
]
# Envelope models are used for clearance, not land patterns.
parts = ports + [
    ("M1", "CM3588", 59, 47, 5.8, 65, 55, 1.6),
    ("U1", "XIAO", 13, 42, 4, 18, 22, 8),
    ("J9", "GPIO", 106, 48, 5, 5.1, 50.8, 10),
    ("BT1", "RTC", 99, 15, 3, 14, 14, 6),
    ("U2", "HUB", 28, 17, 0.7, 6, 4, 1.4),
    ("U3", "PD", 16, 81, 0.7, 5, 5, 1.4),
    ("J10", "NVMe", 55, 42, -5.1, 80, 22, 3.4),
    ("J11", "AX210", 74, 74, -5, 30, 22, 3),
    ("U4", "5V", 14, 66, 2, 12, 12, 4),
    ("U5", "3V3", 97, 58, 2, 10, 11, 4),
]
for i, (_, _, x, y, z, w, d, h) in enumerate(parts):
    for _, _, a, b, c, l, m, n in parts[:i]:
        assert any(
            abs(u - v) >= (s + t) * 0.5
            for u, v, s, t in [(x, a, w, l), (y, b, d, m), (z, c, h, n)]
        ), parts[i][0]
for bank in [ports[:4], ports[4:]]:
    for left, right in zip(bank, bank[1:]):
        assert right[2] - left[2] - (right[5] + left[5]) / 2 >= 7
