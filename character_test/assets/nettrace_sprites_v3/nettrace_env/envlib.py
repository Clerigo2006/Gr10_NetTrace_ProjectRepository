"""NetTrace: Campus Reboot - isometric environment library (core).

2:1 isometric, tile = 64x32 px.  Light comes from the top-left; shadows lean
purple, highlights lean warm (same rules as the character sprites).
"""
import heapq
import math
import os

import numpy as np
from PIL import Image, ImageDraw

HX, HY = 32, 16
CHAR_DIR = os.environ.get("CHAR_DIR", "/home/claude/nettrace_sprites_v3")


# ------------------------------------------------------------------ colour
def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


_r = {}


def ramp(c):
    c = tuple(c)
    if c not in _r:
        _r[c] = [mix(c, (36, 22, 78), 0.58), mix(c, (62, 42, 112), 0.30), c,
                 mix(c, (255, 228, 170), 0.24), mix(c, (255, 243, 205), 0.52)]
    return _r[c]


def tone(r, t):
    t = max(0.0, min(4.0, t))
    i = int(t)
    if i >= 4:
        return r[4]
    return mix(r[i], r[i + 1], t - i)


def dk(c, t=0.3):
    return mix(c, (36, 22, 78), t)


def lt(c, t=0.3):
    return mix(c, (255, 236, 190), t)


def hn(x, y, s=0):
    n = (int(x) * 374761393 + int(y) * 668265263 + int(s) * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


# ------------------------------------------------------------------ pixel font (3x5)
FONT = {
    "A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"], "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"], "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"], "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"], "J": ["001", "001", "001", "101", "010"],
    "K": ["101", "101", "110", "101", "101"], "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"], "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"], "P": ["110", "101", "110", "100", "100"],
    "Q": ["010", "101", "101", "110", "011"], "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"], "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"], "V": ["101", "101", "101", "101", "010"],
    "W": ["101", "101", "111", "111", "101"], "X": ["101", "101", "010", "101", "101"],
    "Y": ["101", "101", "010", "010", "010"], "Z": ["111", "001", "010", "100", "111"],
    "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
    "2": ["110", "001", "010", "100", "111"], "3": ["110", "001", "010", "001", "110"],
    "4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "110", "001", "110"],
    "6": ["011", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "110"],
    ".": ["000", "000", "000", "000", "010"], "-": ["000", "000", "111", "000", "000"],
    ">": ["100", "010", "001", "010", "100"], "#": ["101", "111", "101", "111", "101"],
    ":": ["000", "010", "000", "010", "000"], "!": ["010", "010", "010", "000", "010"],
    "/": ["001", "001", "010", "100", "100"], "?": ["110", "001", "010", "000", "010"],
    " ": ["000", "000", "000", "000", "000"],
}


def text_w(s, scale=1):
    return len(s) * 4 * scale - scale


# ------------------------------------------------------------------ plane (decals on a wall face)
class Plane:
    """A vertical plane.  u runs along the plane in screen pixels, v is height in pixels."""

    def __init__(self, sc, x0, y0, sl):
        self.sc, self.x0, self.y0, self.sl = sc, x0, y0, sl

    def at(self, u, v):
        return int(round(self.x0 + u)), int(math.floor(self.y0 + self.sl * u - v + 0.5))

    def px(self, u, v, c, emit=False):
        x, y = self.at(u, v)
        self.sc.setpx(x, y, c, emit)

    def rect(self, u0, u1, v0, v1, c, emit=False):
        for u in range(int(u0), int(u1)):
            for v in range(int(v0), int(v1)):
                x, y = self.at(u, v)
                self.sc.setpx(x, y, c, emit)

    def line(self, u0, v0, u1, v1, c, emit=False):
        n = int(max(abs(u1 - u0), abs(v1 - v0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            self.px(round(u0 + (u1 - u0) * t), round(v0 + (v1 - v0) * t), c, emit)

    def text(self, u, v, s, c, scale=1, emit=False):
        x = 0
        for ch in s:
            g = FONT.get(ch.upper(), FONT[" "])
            for r, row in enumerate(g):
                for cc, bit in enumerate(row):
                    if bit == "1":
                        self.rect(u + (x + cc) * scale, u + (x + cc + 1) * scale,
                                  v + (4 - r) * scale, v + (5 - r) * scale, c, emit)
            x += 4


# ------------------------------------------------------------------ scene
class Scene:
    def __init__(self, w, h, ox, oy, bg=None):
        self.W, self.H, self.ox, self.oy = w, h, ox, oy
        self.im = bg.convert("RGBA") if bg is not None else Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.im.load()
        self.emit = Image.new("L", (w, h), 0)
        self.ep = self.emit.load()
        self.d = ImageDraw.Draw(self.im)
        self.q = []
        self.lights = []

    # --- geometry
    def P(self, gx, gy, z=0):
        return (self.ox + (gx - gy) * HX, self.oy + (gx + gy) * HY - z)

    def planeL(self, gx, gy, z=0):
        x, y = self.P(gx, gy, z)
        return Plane(self, x, y, 0.5)

    def planeR(self, gx, gy, z=0):
        x, y = self.P(gx, gy, z)
        return Plane(self, x, y, -0.5)

    def setpx(self, x, y, c, emit=False):
        if 0 <= x < self.W and 0 <= y < self.H:
            self.px[x, y] = (c[0], c[1], c[2], 255)
            self.ep[x, y] = 255 if emit else 0

    def fill_poly(self, pts, shader):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0, y0 = int(math.floor(min(xs))), int(math.floor(min(ys)))
        x1, y1 = int(math.ceil(max(xs))), int(math.ceil(max(ys)))
        m = Image.new("L", (x1 - x0 + 2, y1 - y0 + 2), 0)
        ImageDraw.Draw(m).polygon([(px - x0, py - y0) for px, py in pts], fill=255)
        mp = m.load()
        for yy in range(y1 - y0 + 2):
            for xx in range(x1 - x0 + 2):
                if mp[xx, yy]:
                    x, y = x0 + xx, y0 + yy
                    if 0 <= x < self.W and 0 <= y < self.H:
                        c = shader(x, y)
                        self.px[x, y] = (c[0], c[1], c[2], 255)
                        self.ep[x, y] = 0

    def shade_poly(self, pts, alpha=70, col=(24, 14, 52)):
        """Translucent ground shadow."""
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0, y0 = max(0, int(min(xs)) - 1), max(0, int(min(ys)) - 1)
        x1, y1 = min(self.W, int(max(xs)) + 2), min(self.H, int(max(ys)) + 2)
        if x1 <= x0 or y1 <= y0:
            return
        layer = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon([(px - x0, py - y0) for px, py in pts], fill=col + (alpha,))
        region = self.im.crop((x0, y0, x1, y1))
        self.im.paste(Image.alpha_composite(region, layer), (x0, y0))

    def shadow_ellipse(self, x, y, rx, ry, alpha=80):
        pts = [(x + rx * math.cos(a / 8 * math.pi), y + ry * math.sin(a / 8 * math.pi)) for a in range(16)]
        self.shade_poly(pts, alpha)

    # --- boxes
    def box(self, gx, gy, sx, sy, h, z=0, color=(150, 150, 170), top=None, left=None, right=None,
            pt=None, pl=None, pr=None, outline=True, tt=2.8, tl=2.0, tr=1.0):
        A = self.P(gx, gy, z + h)
        B = self.P(gx + sx, gy, z + h)
        C = self.P(gx + sx, gy + sy, z + h)
        D = self.P(gx, gy + sy, z + h)
        B0 = self.P(gx + sx, gy, z)
        C0 = self.P(gx + sx, gy + sy, z)
        D0 = self.P(gx, gy + sy, z)
        rt, rl, rr = ramp(top or color), ramp(left or color), ramp(right or color)
        wL, wR = sx * HX, sy * HX

        def shT(x, y):
            a = (x + .5 - A[0]) / HX
            b = (y + .5 - A[1]) / HY
            X, Y = (a + b) / 2, (b - a) / 2
            t, base = tt, None
            if pt:
                dt, base = pt(X, Y, x, y)
                t += dt
            if X < 0.06:
                t += 0.5
            elif Y < 0.06:
                t += 0.2
            elif X > sx - 0.06 or Y > sy - 0.06:
                t -= 0.4
            t += (hn(x, y) - .5) * 0.16
            return tone(ramp(base) if base else rt, t)

        def shL(x, y):
            u = x + .5 - D0[0]
            v = (D0[1] + .5 * (x + .5 - D0[0])) - (y + .5)
            t, base = tl, None
            if pl:
                dt, base = pl(u, v)
                t += dt
            if u > wL - 1.6:
                t += 0.55
            elif u < 1.6:
                t += 0.3
            if v > h - 1.6:
                t += 0.5
            t += (hn(x, y, 1) - .5) * 0.2
            return tone(ramp(base) if base else rl, t)

        def shR(x, y):
            u = x + .5 - C0[0]
            v = (C0[1] - .5 * (x + .5 - C0[0])) - (y + .5)
            t, base = tr, None
            if pr:
                dt, base = pr(u, v)
                t += dt
            if u < 1.6:
                t -= 0.3
            elif u > wR - 1.6:
                t += 0.2
            if v > h - 1.6:
                t += 0.3
            t += (hn(x, y, 2) - .5) * 0.2
            return tone(ramp(base) if base else rr, t)

        self.fill_poly([D0, C0, C, D], shL)
        self.fill_poly([C0, B0, B, C], shR)
        self.fill_poly([A, B, C, D], shT)
        if outline:
            oc = dk(color, 0.55) + (255,)
            self.d.line([A, B, B0, C0, D0, D, A], fill=oc, width=1)

    # --- ground tile
    def tile(self, gx, gy, kind, z=0):
        fn, base = GROUND[kind]
        r = ramp(base)
        A = self.P(gx, gy, z)
        B = self.P(gx + 1, gy, z)
        C = self.P(gx + 1, gy + 1, z)
        D = self.P(gx, gy + 1, z)

        def sh(x, y):
            a = (x + .5 - A[0]) / HX
            b = (y + .5 - A[1]) / HY
            X, Y = (a + b) / 2, (b - a) / 2
            dt, bc = fn(X, Y, x, y, gx, gy)
            return tone(ramp(bc) if bc else r, 2.4 + dt + (hn(x, y) - .5) * 0.2)

        self.fill_poly([A, B, C, D], sh)

    # --- organic blob (foliage etc.)
    def blob(self, cx, cy, rx, ry, base, form=1.1, rim=True):
        r = ramp(base)
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x + .5 - cx) / rx, (y + .5 - cy) / ry
                q = nx * nx + ny * ny
                if q <= 1.0:
                    t = 2 + (-0.6 * nx - 0.75 * ny) * form + (hn(x, y, 5) - .5) * 0.7
                    if rim and q > 0.80:
                        t -= 0.35 if (nx + ny) > 0 else -0.1
                    self.setpx(x, y, tone(r, t))

    # --- queue / depth sort
    def add(self, fp, z, fn, tag=None):
        self.q.append((fp, z, fn, tag))

    def place(self, name, gx, gy, **o):
        fn, (dsx, dsy) = PROPS[name]
        sx, sy = o.get("sx", dsx), o.get("sy", dsy)
        self.add((gx, gy, gx + sx, gy + sy), o.get("z", 0), lambda: fn(self, gx, gy, o), tag={"type": name, "gx": gx, "gy": gy, "sx": sx, "sy": sy, "z": o.get("z", 0)})

    def char(self, cid, gx, gy, d="SE", frame=0):
        im = load_char(cid, d, frame)
        px, py = self.P(gx + .5, gy + .5, 0)
        self.add((gx + .3, gy + .3, gx + .7, gy + .7), 0, lambda: self.blit(im, int(round(px - 24)), int(round(py - 66))))

    def blit(self, img, x, y):
        w, h = img.size
        sx0, sy0 = max(0, -x), max(0, -y)
        sx1, sy1 = min(w, self.W - x), min(h, self.H - y)
        if sx1 <= sx0 or sy1 <= sy0:
            return
        part = img.crop((sx0, sy0, sx1, sy1))
        region = self.im.crop((x + sx0, y + sy0, x + sx1, y + sy1))
        self.im.paste(Image.alpha_composite(region, part), (x + sx0, y + sy0))
        ep = self.ep
        for yy in range(sy1 - sy0):
            for xx in range(sx1 - sx0):
                ep[x + sx0 + xx, y + sy0 + yy] = 0

    def flush(self, capture=None):
        """Draw queued items in depth order.  If `capture` is a list, every item is rendered on its own
        transparent layer first; (tag, fp, z, priority, rgba, emit, (x, y)) is appended, then it is composited."""
        items = self.q
        n = len(items)
        eps = 1e-6

        def behind(a, b):
            return a[2] <= b[0] + eps or a[3] <= b[1] + eps

        indeg = [0] * n
        out = [[] for _ in range(n)]
        for i in range(n):
            fa, za = items[i][0], items[i][1]
            for j in range(n):
                if i == j:
                    continue
                fb, zb = items[j][0], items[j][1]
                overlap = fa[0] < fb[2] - eps and fb[0] < fa[2] - eps and fa[1] < fb[3] - eps and fb[1] < fa[3] - eps
                if overlap:
                    if za < zb - eps or (abs(za - zb) <= eps and i < j):
                        out[i].append(j)
                        indeg[j] += 1
                elif behind(fa, fb) and not behind(fb, fa):
                    out[i].append(j)
                    indeg[j] += 1
        heap = [(items[i][0][0] + items[i][0][1], i) for i in range(n) if indeg[i] == 0]
        heapq.heapify(heap)
        order, seen = [], set()
        while heap:
            _, i = heapq.heappop(heap)
            order.append(i)
            seen.add(i)
            for j in out[i]:
                indeg[j] -= 1
                if indeg[j] == 0:
                    heapq.heappush(heap, (items[j][0][0] + items[j][0][1], j))
        rest = sorted((i for i in range(n) if i not in seen), key=lambda i: items[i][0][2] + items[i][0][3])
        for pri, i in enumerate(order + rest):
            if capture is None:
                items[i][2]()
                continue
            real = (self.im, self.px, self.d, self.emit, self.ep)
            self.im = Image.new("RGBA", (self.W, self.H), (0, 0, 0, 0))
            self.px = self.im.load()
            self.d = ImageDraw.Draw(self.im)
            self.emit = Image.new("L", (self.W, self.H), 0)
            self.ep = self.emit.load()
            items[i][2]()
            layer, lemit = self.im, self.emit
            self.im, self.px, self.d, self.emit, self.ep = real
            bb = layer.getbbox()
            if bb:
                capture.append((items[i][3], items[i][0], items[i][1], pri, layer.crop(bb), lemit.crop(bb), (bb[0], bb[1])))
                self.im.alpha_composite(layer)
                self.emit.paste(lemit, (0, 0), layer.getchannel('A'))
        self.q = []


_cc = {}


def load_char(cid, d, frame=0):
    key = (cid, d, frame)
    if key not in _cc:
        sh = Image.open(os.path.join(CHAR_DIR, cid + ".png")).convert("RGBA")
        row = ["SE", "SW", "NE", "NW"].index(d)
        _cc[key] = sh.crop((frame * 48, row * 72, frame * 48 + 48, row * 72 + 72))
    return _cc[key]


# ------------------------------------------------------------------ ground patterns
def g_grass(X, Y, x, y, gx, gy):
    dt = (hn(x // 2, y // 2, gx * 31 + gy) - .5) * 0.7
    b = hn(x, y, 7)
    if b > 0.95:
        dt += 0.9
    elif b < 0.05:
        dt -= 0.9
    if hn(x, y, 13) > 0.9935:
        return (0, (152, 100, 62))
    if hn(x, y, 17) > 0.9975:
        return (0, (206, 196, 120))
    return (dt, None)


def g_path(X, Y, x, y, gx, gy):
    dt = (hn(x // 2, y // 2, 3) - .5) * 0.4
    if X < 0.045 or Y < 0.045:
        dt -= 0.9
    elif abs(X - .5) < .02 or abs(Y - .5) < .02:
        dt -= 0.45
    if hn(x, y, 5) > 0.99:
        dt += 0.7
    if hn(x, y, 19) > 0.995:
        return (0, (150, 98, 60))
    return (dt, None)


def g_wet(X, Y, x, y, gx, gy):
    dt, b = g_path(X, Y, x, y, gx, gy)
    if abs((X + Y) - 1.0 - 0.3 * math.sin(gx + gy)) < 0.08:
        dt += 0.6
    return (dt - 0.2, b)


def g_asph(X, Y, x, y, gx, gy):
    dt = (hn(x // 2, y // 2, 3) - .5) * 0.45
    if hn(x, y, 5) > 0.985:
        dt += 0.7
    if hn(x, y, 21) > 0.996:
        return (0, (150, 98, 60))
    return (dt, None)


def g_asph_line(X, Y, x, y, gx, gy):
    if Y < 0.07 and int(X * 4) % 2 == 0:
        return (1.2, (214, 204, 150))
    return g_asph(X, Y, x, y, gx, gy)


def g_plaza(X, Y, x, y, gx, gy):
    dt, b = g_path(X, Y, x, y, gx, gy)
    if (X > .5) ^ (Y > .5):
        return (dt - 0.15, (176, 150, 140))
    return (dt, (190, 166, 150))


def g_dirt(X, Y, x, y, gx, gy):
    return ((hn(x // 2, y // 2, 8) - .5) * 0.8 + (0.6 if hn(x, y, 9) > 0.97 else 0), None)


def g_vinyl(X, Y, x, y, gx, gy):
    dt = ((int(X * 2) + int(Y * 2)) % 2) * 0.3 - 0.15 + (hn(x // 2, y // 2, 4) - .5) * 0.12
    if X < 0.03 or Y < 0.03:
        dt -= 0.8
    return (dt, None)


def g_lab(X, Y, x, y, gx, gy):
    dt = (hn(x // 2, y // 2, 6) - .5) * 0.15
    fx, fy = (X * 2) % 1, (Y * 2) % 1
    if fx < 0.05 or fy < 0.05:
        dt -= 0.8
    if abs((X + Y) - 1.0) < 0.12:
        dt += 0.3
    return (dt, None)


def g_carpet(X, Y, x, y, gx, gy):
    return ((hn(x, y, 2) - .5) * 0.9, None)


def g_raised(X, Y, x, y, gx, gy):
    dt = 0.0
    fx, fy = (X * 2) % 1, (Y * 2) % 1
    if fx < 0.05 or fy < 0.05:
        dt -= 1.1
    elif 0.2 < fx < 0.8 and 0.2 < fy < 0.8 and x % 3 == 0 and y % 2 == 0:
        dt -= 0.65
    return (dt + (hn(x // 2, y // 2, 4) - .5) * 0.15, None)


def g_wood(X, Y, x, y, gx, gy):
    p = int(Y * 4)
    fy = (Y * 4) % 1
    dt = (hn(p, gx, 3) - .5) * 0.7
    if fy < 0.07:
        dt -= 0.9
    if abs(((X + p * 0.37) % 1.0) - 0.0) < 0.025 or abs(((X + p * 0.37) % 1.0) - 1.0) < 0.025:
        dt -= 0.7
    return (dt + (hn(x // 3, y, 7) - .5) * 0.2, None)


def make_puddle(under):
    def f(X, Y, x, y, gx, gy):
        cx = .5 + (hn(gx, gy, 41) - .5) * .2
        cy = .5 + (hn(gx, gy, 42) - .5) * .2
        d = math.hypot(X - cx, Y - cy)
        r = .34 + (hn(gx, gy, 43) - .5) * .1 + .035 * math.sin(X * 11 + Y * 5 + gx)
        if d < r - .05:
            dt = 0.25 + (0.5 - Y) * 0.7
            if abs(X + Y - 1.05) < 0.05:
                dt += 0.9
            return (dt, (122, 140, 196))
        if d < r:
            return (-0.3, (76, 84, 126))
        return GROUND[under][0](X, Y, x, y, gx, gy)
    return f


GROUND = {
    "grass": (g_grass, (84, 122, 80)), "grass2": (g_grass, (96, 128, 76)),
    "path": (g_path, (150, 152, 170)), "wet": (g_wet, (110, 116, 144)),
    "asphalt": (g_asph, (78, 78, 98)), "asphalt_line": (g_asph_line, (78, 78, 98)),
    "plaza": (g_plaza, (182, 158, 146)), "dirt": (g_dirt, (118, 92, 74)),
    "vinyl": (g_vinyl, (206, 205, 218)), "labtile": (g_lab, (140, 164, 184)),
    "carpet": (g_carpet, (60, 74, 104)), "carpet2": (g_carpet, (96, 66, 82)),
    "raised": (g_raised, (112, 122, 148)), "wood": (g_wood, (150, 104, 74)),
}
GROUND["puddle_path"] = (make_puddle("path"), (150, 152, 170))
GROUND["puddle_asphalt"] = (make_puddle("asphalt"), (78, 78, 98))


# ------------------------------------------------------------------ lighting
def lighting(sc, ambient=(0.82, 0.78, 1.0), vignette=0.3, light_scale=1.0):
    im = np.asarray(sc.im.convert("RGB"), dtype=np.float32) / 255.0
    em = np.asarray(sc.emit, dtype=np.float32)[..., None] / 255.0
    base = im * np.array(ambient, dtype=np.float32)
    out = base * (1 - em) + im * em
    H, W = im.shape[:2]
    for (x, y, r, col, k) in sc.lights:
        x0, x1 = max(0, int(x - r)), min(W, int(x + r) + 1)
        y0, y1 = max(0, int(y - r)), min(H, int(y + r) + 1)
        if x1 <= x0 or y1 <= y0:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d2 = ((xx - x) ** 2 + ((yy - y) * 1.5) ** 2) / (r * r)
        f = np.clip(1 - d2, 0, 1) ** 2 * k * light_scale
        out[y0:y1, x0:x1] += f[..., None] * (np.array(col, dtype=np.float32) / 255.0)
    if vignette:
        yy, xx = np.mgrid[0:H, 0:W]
        rr = ((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2
        out *= (1 - vignette * np.clip(rr - 0.25, 0, 1.2))[..., None]
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGB")


PROPS = {}
