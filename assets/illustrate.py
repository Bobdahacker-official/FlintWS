"""Reprint Atlantic's two posters with Pillow, NumPy and URW Base 35."""
from math import sin, cos, pi
from pathlib import Path
from random import Random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageColor

OUT = Path(__file__).parent
TYPE = Path("/usr/share/fonts/opentype/urw-base35")
INK, SEA, GOLD, CREAM, RED = "#0C2438", "#1A495A", "#F3BE6B", "#FFF2CE", "#BE5241"
rng = Random(1919)


class Print:
    def __init__(self, size, scale, stops):
        self.size, self.s = size, scale
        xp, palette = zip(*stops)
        channels = zip(*(ImageColor.getrgb(c) for c in palette))
        yy = np.arange(size[1] * scale) / scale
        bands = np.stack([np.interp(yy, xp, c) for c in channels], axis=1)
        self.image = Image.fromarray(bands.astype(np.uint8)[:, None]).resize(tuple(n*scale for n in size))
        self.pen = ImageDraw.Draw(self.image)

    def path(self, vertices):
        return [(round(x * self.s), round(y * self.s)) for x, y in vertices]

    def poly(self, color, *vertices):
        self.pen.polygon(self.path(vertices), fill=color)

    def line(self, color, width, *vertices):
        self.pen.line(self.path(vertices), fill=color, width=max(1, round(width * self.s)), joint="curve")

    def oval(self, color, x, y, rx, ry, width=None):
        box = self.path([(x - rx, y - ry), (x + rx, y + ry)])
        if width:
            self.pen.ellipse(box, outline=color, width=round(width * self.s))
        else:
            self.pen.ellipse(box, fill=color)

    def type(self, x, y, word, size, spacing, color, face="P052-Roman"):
        font = ImageFont.truetype(str(TYPE / (face + ".otf")), self.s * size)
        widths = [font.getlength(c) for c in word]
        space = self.s * spacing
        px = self.s * x - (sum(widths) + (len(word) - 1) * space) / 2
        for char, advance in zip(word, widths):
            self.pen.text((px, self.s * y), char, fill=color, font=font, anchor="ls")
            px += advance + space

    def export(self, name):
        pixels = np.asarray(self.image.resize(self.size, Image.Resampling.LANCZOS), dtype=float)
        grain = np.random.default_rng(17).normal(0, 2.85, pixels.shape[:2])
        plate = np.clip(pixels + grain[:, :, None], 0, 255).astype(np.uint8)
        Image.fromarray(plate).save(OUT / f"atlantic-{name}.png", optimize=True)


def beacon(p, cx, cy, s):
    def points(*pts):
        return [(cx + x * s, cy + y * s) for x, y in pts]

    def shape(c, *pts):
        p.poly(c, *points(*pts))

    def line(c, n, *pts):
        p.line(c, s * n, *points(*pts))

    line(INK, 3, (0, -58), (0, -20))
    p.oval(GOLD, cx, cy - 56 * s, 3 * s, 3 * s)
    shape(INK, (-39, -19), (0, -42), (39, -19), (25, -16), (25, 21), (-25, 21), (-25, -16))
    shape(RED, (-34, -21), (0, -41), (-11, -21))
    shape(GOLD, (-20, -13), (20, -13), (20, 16), (-20, 16))
    p.oval(CREAM, cx, cy, s * 11, s * 11)
    for i in (-13, 13):
        line(INK, 2, (i, -15), (i, 16))
    shape(CREAM, (-24, 30), (24, 30), (43, 208), (-43, 208))
    shape(RED, (-28, 68), (28, 68), (33, 114), (-33, 114))
    shape("#D9A368", (-43, 208), (-24, 30), (-16, 30), (-26, 208))
    shape("#94A1A2", (15, 30), (24, 30), (43, 208), (17, 208))
    shape("#8C3937", (16, 68), (28, 68), (33, 114), (17, 114))
    shape(INK, (-38, 17), (38, 17), (38, 24), (25, 33), (-25, 33), (-38, 24))
    line(INK, 2, (-38, 16), (-38, 4), (38, 4), (38, 16))
    for i in (-36, -27, 27, 36):
        line(INK, 1.4, (i, 4), (i, 18))
    for y in (47, 85, 133, 181):
        w, h = (9, 26) if y == 181 else (4, 13)
        shape(INK, (-w, y), (w, y), (w, y + h), (-w, y + h))
        p.oval(INK, cx, cy + s * y, s * w, s * w)


def gull(p, x, y, s, c):
    p.poly(c, (x - s, y), (x - .53*s, y - .09*s), (x, y + .1*s),
           (x + .53*s, y - .21*s), (x + s, y - .24*s), (x + .6*s, y - .12*s),
           (x, y + .32*s), (x - .49*s, y + .03*s))


def banner():
    p = Print((1920, 1080), 2, [(0, "#092638"), (360, "#215061"), (525, "#AD7770"),
        (641, "#FC9A62"), (709, "#FFD98B"), (710, "#7D9896"), (800, "#42707C"), (1080, INK)])
    for i in range(120):
        x, y = rng.randrange(1920), rng.randrange(280)
        r = rng.uniform(.55, 1.65)
        if x > 1140 or y < 110:
            p.oval("#D4CAAF", x, y, r, r)
    p.oval("#FFDA8B", 1455, 516, 167, 167)
    for i in range(48):
        y = rng.randrange(476, 695)
        x, w = rng.randrange(1920), rng.randrange(40, 500)
        p.poly(rng.choice(["#F4A46A", "#FFCB7F", "#DD8365"]), (x, y), (x + w, y + 2),
               (x + w * .45, y + rng.randrange(3, 15)), (x + w * .15, y + 5))
    p.poly("#996563", (0, 617), (116, 609), (272, 645), (421, 654), (524, 681),
           (688, 692), (838, 666), (911, 674), (973, 697), (1086, 708), (0, 710))
    p.poly("#6F6062", (0, 647), (153, 640), (387, 704), (546, 710), (0, 710))
    p.poly("#634D52", (1088, 710), (1212, 670), (1238, 675), (1344, 648),
           (1576, 645), (1920, 557), (1920, 710))
    for i in range(1550):
        x, y = rng.randrange(1920), rng.randrange(712, 1082)
        w = (y - 550) * rng.uniform(.04, .26)
        color = rng.choice(["#4D7A83", "#214858", "#2A596B", "#95AC9B"]) if y < 881 else rng.choice([SEA, INK, "#42707C"])
        if abs(x - 1455) < rng.gauss(78, 93):
            color = rng.choice([GOLD, "#FFE19C", "#FF9063"])
        p.poly(color, (x - w, y), (x, y - rng.uniform(1, (y-520)*.014)), (x + w, y), (x, y + 1))
    for x, y, s in [(1245, 213, 28), (1340, 178, 21), (1197, 291, 15), (1389, 437, 17), (1327, 470, 9)]:
        gull(p, x, y, s, CREAM if y < 400 else INK)
    p.poly("#F5BB72", (1595, 229), (1255, 288), (1595, 241))
    beacon(p, 1604, 232, 1.68)
    p.poly(CREAM, (1660, 572), (1660, 514), (1726, 466), (1793, 514), (1793, 572))
    p.poly("#A17F67", (1793, 514), (1877, 514), (1877, 572), (1793, 572))
    p.poly(INK, (1648, 516), (1726, 459), (1815, 459), (1887, 516), (1786, 516), (1726, 474), (1666, 516))
    for x in range(1682, 1880, 39):
        p.line(INK, 23, (x, 523), (x, 550))
        p.line(GOLD, 15, (x, 526), (x, 546))
        p.line(INK, 2, (x, 524), (x, 546))
    for x in [1444, 1470, 1489, 1819, 1866, 1882, 1910]:
        h = rng.randrange(56, 153) + (85 if x > 1800 else 0)
        for j in range(6):
            y, w = 575 - (1 - j * .14) * h, h * (.08 + .02 * j)
            p.poly(INK, (x, y), (x - w, y + h * .34), (x + w, y + h * .34))
    p.poly(INK, (1242, 713), (1326, 681), (1372, 632), (1444, 599), (1484, 558),
           (1523, 568), (1640, 552), (1784, 565), (1919, 527), (1920, 732), (1593, 709))
    for x, y in [(1344, 677), (1412, 627), (1521, 578), (1760, 614), (1842, 588), (1603, 638)]:
        p.poly(SEA, (x - 45, y + 40), (x, y), (x + 105, y - 7), (x + 24, y + 6), (x + 12, y + 31))
    for x, y, s in [(776, 786, 1), (1015, 740, .42), (125, 742, .32)]:
        p.line(INK, 3*s, (x, y), (x, y - 165*s))
        p.poly(CREAM, (x - 6*s, y - 22*s), (x - 6*s, y - 160*s), (x - 93*s, y - 22*s))
        p.poly(GOLD, (x + 7*s, y - 107*s), (x + 7*s, y - 23*s), (x + 63*s, y - 23*s))
        p.poly(INK, (x - 94*s, y - 10*s), (x + 74*s, y - 10*s), (x + 58*s, y + 6*s), (x - 76*s, y + 6*s))
    # Dining terrace
    for x in range(-30, 2000, 210):
        p.line(INK, 17, (x, 871), (x, 1080))
    p.line(INK, 26, (0, 866), (1920, 866))
    p.line(GOLD, 5, (0, 851), (1920, 851))
    p.oval("#B8553A", 433, 1117, 762, 178)
    p.oval("#F1B370", 433, 1112, 760, 173)
    p.oval(INK, 722, 1034, 225, 48)
    p.oval(CREAM, 722, 1025, 225, 49)
    p.oval("#D8955A", 722, 1023, 181, 32, 5)
    p.oval(INK, 722, 1023, 164, 27, 2.5)
    p.poly(SEA, (559, 1036), (696, 998), (841, 1018), (705, 1049))
    p.poly(INK, (559, 1036), (841, 1018), (705, 1049))
    p.line(GOLD, 16, (678, 1002), (695, 1045))
    for x, y in [(441, 990), (568, 960)]:
        p.oval(INK, x, y, 46, 7)
        p.line(INK, 6, (x, y), (x, y - 101))
        p.poly("#AF624C", (x - 50, y - 176), (x + 50, y - 176), (x + 38, y - 126), (x, y - 106), (x - 38, y - 126))
        p.line(CREAM, 5, (x - 41, y - 209), (x - 49, y - 134), (x - 33, y - 114), (x, y - 100), (x, y - 5))
        p.line(INK, 5, (x + 41, y - 209), (x + 49, y - 134), (x + 33, y - 114), (x, y - 100))
        p.oval(CREAM, x, y - 209, 42, 6, 3)
        p.oval(GOLD, x, y - 176, 48, 5, 3)
    p.oval(INK, 211, 966, 100, 16)
    p.poly(INK, (121, 968), (107, 711), (211, 632), (315, 711), (301, 968))
    p.poly(GOLD, (123, 722), (196, 722), (196, 943), (138, 943))
    p.poly("#DD8248", (211, 722), (297, 722), (283, 943), (211, 943))
    p.line(GOLD, 4, (106, 710), (315, 710))
    p.oval(INK, 211, 627, 24, 33, 10)
    for x in (170, 243):
        p.oval(CREAM, x, 851, 13, 36)
    for x, y in [(594, 112), (558, 131), (630, 131)]:
        p.poly(GOLD, (x, y - 16), (x + 4, y - 4), (x + 14, y), (x + 4, y + 4), (x, y + 16),
               (x - 4, y + 4), (x - 14, y), (x - 4, y - 4))
    p.type(598, 320, "ATLANTIC", 180, 4, CREAM)
    p.type(598, 419, "RESTAURANT", 46, 21, GOLD, "NimbusSans-Bold")
    p.line(GOLD, 3, (131, 401), (292, 401))
    p.line(GOLD, 3, (898, 401), (1059, 401))
    p.export("banner")


def icon():
    p = Print((512, 512), 5, [(0, "#1D4457"), (348, INK)])
    for radius, width in [(238, 5), (226, 1.5)]:
        p.oval(GOLD, 256, 256, radius, radius, width)
    p.oval("#EE9459", 256, 251, 143, 143)
    p.oval(GOLD, 256, 251, 117, 117)
    for j in range(13):
        a = (j / 12 - 1) * pi
        def tick(r):
            return 256 + r*cos(a), 251 + r*sin(a)
        p.line(GOLD, 3, tick(159), tick(172 if j % 3 else 192))
    p.poly(CREAM, (248, 132), (119, 174), (240, 144))
    gull(p, 338, 202, 22, INK)
    gull(p, 367, 180, 13, INK)
    beacon(p, 256, 136, .88)
    p.poly(INK, (110, 346), (95, 301), (178, 324), (226, 306), (316, 310), (366, 298),
           (413, 314), (400, 365), (352, 414), (158, 414))
    for j in range(3):
        y = 304 + 17*j
        p.poly([CREAM, "#57B8BF", GOLD][j], *[(x, y + 9*sin(x/21+j)) for x in range(74, 438)],
               *[(x, y + 7 + 7*sin(x/21+j+.5)) for x in range(437, 73, -1)])
    p.type(256, 403, "ATLANTIC", 50, 1, CREAM, "P052-Bold")
    p.type(256, 433, "RESTAURANT", 13, 4, GOLD, "NimbusSans-Bold")
    p.export("icon")


if __name__ == "__main__":
    banner()
    icon()
