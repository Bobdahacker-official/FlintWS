"""Rev A edits on a 50 um grid. Keep the microSD spring area free of tracks."""

import heapq, math


def finish(ans, keys, records):
    lines = ans.splitlines()

    def edit(n, old, new):
        # A site must still match its net and both end points before editing.
        code = keys.index(n)
        for line in old:
            lines.remove(line.format(code))
        lines.extend(line.format(code) for line in new)

    # The USB4105 VBUS pads are stacked in the library. Merge coincident stubs.
    for x in (272, 368):
        edit("PD_IN", [f"T {{}} 0.48 0 {x} 1773 {x} 1754", f"V {{}} {x} 1754"], [])
    # Collapse short double transitions by continuing the incoming inner layer.
    for n, x, y, X, Y, layer in [
        ("FS3", 1023, 556, 1017, 562, 2),
        ("VBUS_SRC", 1248, 363, 1248, 356, 3),
        ("EN_SS2", 754, 731, 757, 734, 1),
    ]:
        edit(
            n,
            [f"V {{}} {x} {y}", f"T {{}} 0.1 0 {x} {y} {X} {Y}"],
            [f"T {{}} 0.1 {layer} {x} {y} {X} {Y}"],
        )
    edit(
        "GPIO0_C6", ["T {} 0.1 0 1891 427 1655 191", "T {} 0.1 0 1655 191 1461 385"], []
    )
    # Reconnect around the five DM3AT spring keepouts on F.Cu.
    blocked = set()

    def box(x, y, w, h):
        if x + w < 1340 or y + h < 65 or x - w > 2000 or y - h > 560:
            return
        for i in range(math.floor(x - w), math.ceil(x + w) + 1):
            for j in range(math.floor(y - h), math.ceil(y + h) + 1):
                blocked.add((i, j))

    for ref, p, n, x, y, w, h, drill, back in records:
        if (drill or not back) and n != "GPIO0_C6":
            box(x * 20, y * 20, w * 10 + 4, h * 10 + 4)
    for a, b, c, d in [
        (-7.225, -7.275, -6.475, -4.025),
        (-7.225, -2.825, -6.475, 0.775),
        (-6.125, -1.425, -5.425, 6.175),
        (2.925, 6.975, 5.475, 8.325),
        (-5.425, -2.725, 3.275, -1.125),
    ]:
        box(
            (83.25 + (a + c) / 2) * 20,
            (8.7 - (b + d) / 2) * 20,
            (c - a) * 10 + 2,
            (d - b) * 10 + 2,
        )
    for line in lines:
        op, key, *nums = line.split()
        if keys[int(key)] == "GPIO0_C6":
            continue
        if op == "V":
            box(*map(int, nums), 8, 8)
        elif op == "T" and nums[1] == "0":
            x, y, X, Y = map(int, nums[2:])
            if min(x, X) > 2000 or max(x, X) < 1340 or min(y, Y) > 560:
                continue
            steps = max(abs(X - x), abs(Y - y))
            r = float(nums[0]) * 10 + 3.6
            for i in range(steps + 1):
                box(
                    round(x + (X - x) * i / steps), round(y + (Y - y) * i / steps), r, r
                )
    start = (1891, 427)
    end = (1461, 385)
    queue = [(0, 0, start)]
    best = {start: 0}
    parent = {start: None}
    while queue:
        _, cost, v = heapq.heappop(queue)
        if v == end:
            break
        if cost != best[v]:
            continue
        for dx, dy in [
            (1, 0),
            (0, 1),
            (-1, 0),
            (0, -1),
            (1, 1),
            (1, -1),
            (-1, 1),
            (-1, -1),
        ]:
            x, y = v[0] + dx, v[1] + dy
            if not 1350 < x < 1990 or not 80 < y < 550 or (x, y) in blocked:
                continue
            score = (
                cost
                + (14 if dx * dy else 10)
                + (0 if parent[v] == (v[0] - dx, v[1] - dy) else 55)
            )
            if best.get((x, y), 1e9) <= score:
                continue
            best[x, y] = score
            parent[x, y] = v
            heapq.heappush(
                queue,
                (score + 12 * max(abs(x - end[0]), abs(y - end[1])), score, (x, y)),
            )
    v = end
    corner = end
    last = None
    while v != start:
        u = parent[v]
        direction = u[0] - v[0], u[1] - v[1]
        if last and last != direction:
            lines.append(
                f"T {keys.index('GPIO0_C6')} 0.1 0 {corner[0]} {corner[1]} {v[0]} {v[1]}"
            )
            corner = v
        last = direction
        v = u
    lines.append(
        f"T {keys.index('GPIO0_C6')} 0.1 0 {corner[0]} {corner[1]} {v[0]} {v[1]}"
    )
    return "\n".join(lines)
