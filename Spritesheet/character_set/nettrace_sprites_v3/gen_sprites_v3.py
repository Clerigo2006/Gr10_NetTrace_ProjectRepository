#!/usr/bin/env python3
"""NetTrace: Campus Reboot - character sprite generator v2 (semi-realistic).

48x72 frames, ~5.5-head proportions, shape-masked painting with 5-tone
hue-shifted ramps (purple shadows, warm highlights), top-left light.

Per character: <id>.png  (8 cols x 4 rows)  +  <id>.json
Columns: idle0, idle1, walk0..walk5.   Rows: SE, SW, NE, NW.
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

W, H = 48, 72
DIRS = ["SE", "SW", "NE", "NW"]
IDLE, WALK = 2, 6
COLS = IDLE + WALK
FEET = (24, 66)
OUTLINE = (38, 28, 52)
BAYER = ((0, 2), (3, 1))


# ------------------------------------------------------------------ colour
def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


_ramps = {}


def ramp(c):
    if c not in _ramps:
        _ramps[c] = [mix(c, (36, 22, 78), 0.58), mix(c, (62, 42, 112), 0.30), c,
                     mix(c, (255, 228, 170), 0.24), mix(c, (255, 243, 205), 0.52)]
    return _ramps[c]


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


# ------------------------------------------------------------------ masks
def ell(cx, cy, rx, ry):
    s = set()
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1.0:
                s.add((x, y))
    return s


def rect(x, y, w, h):
    return {(i, j) for j in range(int(y), int(y + h)) for i in range(int(x), int(x + w))}


def cap(p0, p1, r0, r1):
    (x0, y0), (x1, y1) = p0, p1
    dx, dy = x1 - x0, y1 - y0
    L2 = dx * dx + dy * dy or 1.0
    R = max(r0, r1) + 1
    s = set()
    for y in range(int(min(y0, y1) - R), int(max(y0, y1) + R) + 2):
        for x in range(int(min(x0, x1) - R), int(max(x0, x1) + R) + 2):
            px, py = x + .5, y + .5
            t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / L2))
            cx, cy = x0 + t * dx, y0 + t * dy
            r = r0 + (r1 - r0) * t
            if (px - cx) ** 2 + (py - cy) ** 2 <= r * r:
                s.add((x, y))
    return s


def poly(pts):
    im = Image.new("L", (W, H), 0)
    ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in pts], fill=255)
    p = im.load()
    return {(x, y) for y in range(H) for x in range(W) if p[x, y]}


def line(p0, p1, w=1):
    n = int(max(abs(p1[0] - p0[0]), abs(p1[1] - p0[1]))) + 1
    s = set()
    for i in range(n + 1):
        t = i / max(1, n)
        x = int(round(p0[0] + (p1[0] - p0[0]) * t))
        y = int(round(p0[1] + (p1[1] - p0[1]) * t))
        for dx in range(w):
            s.add((x + dx, y))
    return s


class Cv:
    def __init__(self):
        self.im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.px = self.im.load()
        self.layers = {}

    def set(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < W and 0 <= y < H:
            self.px[x, y] = (c[0], c[1], c[2], 255)

    def fill(self, mask, c):
        for x, y in mask:
            self.set(x, y, c)

    def paint(self, mask, base, form=0.8, name=None):
        if not mask:
            return
        if name:
            self.layers.setdefault(name, set()).update(mask)
        r = ramp(base)
        xs = [p[0] for p in mask]
        ys = [p[1] for p in mask]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        cxm, cym = (x0 + x1) / 2, (y0 + y1) / 2
        hw, hh = max(1, (x1 - x0) / 2), max(1, (y1 - y0) / 2)
        for (x, y) in mask:
            def o(dx, dy):
                return (x + dx, y + dy) not in mask
            tl = o(0, -1) or o(-1, 0)
            br = o(1, 0) or o(0, 1)
            if tl and br:
                t = 2.0
            elif tl:
                t = 3.1
            elif br:
                t = 0.9
            elif o(1, 1):
                t = 1.4
            elif o(2, 0) or o(0, 2):
                t = 1.7
            elif o(-1, -1):
                t = 2.6
            else:
                g = -0.6 * ((x - cxm) / hw) - 0.4 * ((y - cym) / hh)
                v = g * form * 2
                b = math.floor(v)
                f = v - b
                if f > 0.72 or (f > 0.28 and f > (BAYER[y % 2][x % 2] + 0.5) / 4):
                    b += 1
                t = 2 + b / 2
            self.set(x, y, tone(r, t))

    def dots(self, pts, c):
        for p in pts:
            self.set(p[0], p[1], c)

    def tint(self, mask, color, t, pat=None):
        for (x, y) in mask:
            if 0 <= x < W and 0 <= y < H and self.px[x, y][3] > 0:
                if pat is None or pat(x, y):
                    p = self.px[x, y]
                    self.px[x, y] = mix(p[:3], color, t) + (255,)

    def shadow(self, caster, receiver, offs=((0, 1),), t=0.34):
        hit = set()
        for (x, y) in caster:
            for dx, dy in offs:
                q = (x + dx, y + dy)
                if q in receiver and q not in caster:
                    hit.add(q)
        self.tint(hit, (40, 24, 84), t)


# ------------------------------------------------------------------ hair
def hair_cut_front(style, hy):
    """Forehead region that stays skin."""
    if style == "messy":
        return poly([(18.8, 12.6 + hy), (20.5, 10 + hy), (22, 12.2 + hy), (24.5, 9.4 + hy),
                     (26.5, 12.2 + hy), (28.6, 10 + hy), (30.4, 12.4 + hy), (30.6, 24 + hy), (18.8, 24 + hy)])
    if style == "curly":
        return poly([(19.6, 11.4 + hy), (22, 10.4 + hy), (26, 10.4 + hy), (29, 11.4 + hy),
                     (29.6, 24 + hy), (19.6, 24 + hy)])
    if style in ("long", "bun"):
        return poly([(18.9, 12.2 + hy), (21, 10.4 + hy), (24, 9.4 + hy), (27, 10.4 + hy),
                     (30.2, 12.6 + hy), (30.4, 24 + hy), (18.9, 24 + hy)])
    return poly([(18.6, 11 + hy), (21, 9.7 + hy), (25, 9.2 + hy), (30, 10.4 + hy),
                 (30.6, 24 + hy), (18.6, 24 + hy)])


def spikes(hy):
    return ell(19.5, 6.4 + hy, 2.6, 1.9) | ell(24.5, 5.1 + hy, 2.9, 2.1) | ell(29.6, 6.6 + hy, 2.5, 1.9)


def curly_mass(hy):
    return (ell(24, 10.6 + hy, 8.4, 6.4) | ell(17.4, 11.4 + hy, 3.3, 3.8) | ell(30.6, 11.4 + hy, 3.3, 3.8)
            | ell(20.4, 6.2 + hy, 3.4, 2.7) | ell(27.6, 6.2 + hy, 3.4, 2.7) | ell(24, 5.2 + hy, 3.3, 2.3))


def hair_len(c):
    return c.get("hairlen", 41.5)


def hair_behind(cv, c, hy):
    if c["hairstyle"] == "long":
        L = hair_len(c)
        m = poly([(16, 10 + hy), (32, 10 + hy), (33.6, L * 0.58), (33, L - 3.5), (30, L), (18, L), (15, L - 3.5),
                  (14.4, L * 0.58)])
        cv.paint(m, dk(hx(c["hair"]), 0.2), form=0.4)


def hair_front(cv, c, hy):
    hair = hx(c["hair"])
    st = c["hairstyle"]
    if st == "capped":
        side = (ell(24, 12 + hy, 7.4, 6.8) & (rect(16, 11 + hy, 3, 6) | rect(30, 11 + hy, 3, 6)))
        cv.paint(side, hair, form=0.3)
        capc = hx(c["cap"])
        crown = ell(24, 9.3 + hy, 8, 5.0) & {(x, y) for x in range(W) for y in range(0, int(11.4 + hy))}
        cv.paint(crown, capc, form=0.9)
        ball = c.get("captype") == "ball"
        brim = ell(28.2, 11.8 + hy, 6.2, 1.5) if ball else ell(27.4, 11.6 + hy, 7.0, 1.8)
        cv.paint(brim, dk(capc, 0.14), form=0.3)           # brim
        cv.shadow(brim, cv.layers.get("face", set()), ((0, 1), (0, 2)), 0.4)
        cv.dots([(24, 6 + hy), (24, 7 + hy), (24, 8 + hy), (21, 6 + hy), (27, 6 + hy)], dk(capc, 0.28))
        cv.set(24, 4 + hy, lt(capc, 0.35))
        if c.get("badge"):
            cv.fill(rect(26, 7 + hy, 3, 2), hx(c["badge"]))
            cv.set(26, 7 + hy, lt(hx(c["badge"]), 0.5))
        return
    if st == "curly":
        H_ = curly_mass(hy) - hair_cut_front(st, hy)
        cv.paint(H_, hair, form=0.4)
        cv.dots([(20, 7 + hy), (23, 6 + hy), (27, 7 + hy), (18, 11 + hy), (30, 10 + hy), (25, 4 + hy)], lt(hair, 0.28))
        cv.dots([(21, 9 + hy), (26, 9 + hy), (17, 13 + hy), (31, 13 + hy)], dk(hair, 0.4))
        return
    cap_ = ell(24, 12.2 + hy, 7.5, 7.1)
    if st == "messy":
        cap_ |= spikes(hy)
    if st == "bun":
        cap_ |= ell(24, 5.0 + hy, 4.2, 3.4)
    H_ = cap_ - hair_cut_front(st, hy)
    if st == "balding":
        H_ = H_ - ell(24, 8.6 + hy, 5.8, 3.8)
    cv.paint(H_, hair, form=0.5)
    cv.shadow(H_, cv.layers.get("face", set()), ((0, 1),), 0.28)
    if sum(hair) < 600 and st != "balding":
        cv.fill(H_ & (ell(22.5, 9.4 + hy, 6.2, 2.6) - ell(22.5, 10.8 + hy, 5.0, 2.0)), lt(hair, 0.3))
    if c.get("hairnet"):
        cv.tint(H_, (190, 226, 244), 0.32, lambda x, y: x % 2 == 0 and y % 2 == 0)
    if c.get("temples"):
        tc = hx(c["temples"])
        cv.paint(H_ & (rect(15, 9 + hy, 4, 9) | rect(30, 9 + hy, 4, 9)), tc, form=0.3)
    # strands
    cv.dots([(21, 7 + hy), (24, 6 + hy), (27, 7 + hy), (22, 9 + hy), (26, 8 + hy)], lt(hair, 0.22))
    cv.dots([(20, 9 + hy), (28, 9 + hy)], dk(hair, 0.35))
    if st == "bun":
        cv.dots([(22, 3 + hy), (23, 3 + hy), (24, 4 + hy)], lt(hair, 0.25))
        cv.dots([(21, 6 + hy), (27, 6 + hy), (24, 7 + hy)], dk(hair, 0.4))


def hair_curtains(cv, c, hy):
    if c["hairstyle"] != "long":
        return
    hair = hx(c["hair"])
    L = hair_len(c)
    ym = max(19.0, L - 11.5)
    left = poly([(16.2, 10 + hy), (18.8, 11 + hy), (18.4, L - 6.5), (15.8, L - 4), (14.6, ym), (15.2, 18)])
    right = poly([(29.4, 11 + hy), (31.8, 10 + hy), (32.8, 18), (33.4, ym), (32.2, L - 4), (29.6, L - 6.5)])
    cv.paint(left, hair, form=0.5)
    cv.paint(right, hair, form=0.5)
    cv.dots([(18, 16), (18, 24), (17, 30)], lt(hair, 0.22))
    cv.dots([(19, 20), (19, 28), (30, 22), (30, 30)], dk(hair, 0.35))


def hair_back(cv, c, hy):
    hair = hx(c["hair"])
    st = c["hairstyle"]
    B = ell(24, 13.5 + hy, 7.6, 8.3)
    if st == "balding":
        B = B - ell(24, 7.2 + hy, 6.0, 3.6)
    if st == "capped":
        capc = hx(c["cap"])
        cv.paint(B, hair, form=0.4)
        crown = ell(24, 9.6 + hy, 8, 5.4) & {(x, y) for x in range(W) for y in range(0, int(12.6 + hy))}
        cv.paint(crown, capc, form=0.9)
        cv.dots([(24, 6 + hy), (24, 7 + hy), (24, 8 + hy), (24, 9 + hy), (21, 6 + hy), (27, 6 + hy)], dk(capc, 0.28))
        cv.set(24, 4 + hy, lt(capc, 0.35))
        cv.fill(rect(21, 12 + hy, 7, 1), dk(capc, 0.2))      # adjuster strap
        cv.dots([(20, 15 + hy), (27, 16 + hy), (23, 18 + hy)], lt(hair, 0.25))
        cv.dots([(19, 17 + hy), (28, 14 + hy), (25, 19 + hy)], dk(hair, 0.35))
        return
    if st == "curly":
        m = curly_mass(hy) | ell(24, 13 + hy, 8.5, 8.4)
        cv.paint(m, hair, form=0.4)
        cv.dots([(20, 7 + hy), (23, 6 + hy), (27, 7 + hy), (18, 12 + hy), (30, 12 + hy), (22, 16 + hy), (26, 17 + hy)], lt(hair, 0.28))
        cv.dots([(21, 10 + hy), (26, 11 + hy), (19, 16 + hy), (29, 15 + hy), (24, 19 + hy)], dk(hair, 0.4))
        return
    if st == "messy":
        B |= spikes(hy) | ell(19.2, 20.4 + hy, 1.7, 1.3) | ell(28.6, 20.6 + hy, 1.7, 1.3)
    if st == "bun":
        B |= ell(24, 5.0 + hy, 4.2, 3.4)
    if st == "long":
        L = hair_len(c)
        B |= poly([(16.2, 9 + hy), (31.8, 9 + hy), (33, min(24, L * 0.58)), (32.5, L - 1.5), (30, L + 1.5),
                   (18, L + 1.5), (15.5, L - 1.5), (15, min(24, L * 0.58))])
    cv.paint(B, hair, form=0.5)
    if sum(hair) < 600 and st != "balding":
        cv.fill(B & (ell(23, 10.2 + hy, 6.0, 2.4) - ell(23, 11.4 + hy, 5.0, 1.8)), lt(hair, 0.3))
    cv.dots([(21, 7 + hy), (24, 6 + hy), (27, 8 + hy), (22, 11 + hy), (26, 12 + hy)], lt(hair, 0.22))
    cv.dots([(20, 14 + hy), (28, 15 + hy), (24, 17 + hy), (23, 20 + hy)], dk(hair, 0.35))
    if st == "long":
        for x in (18, 21, 24, 27, 30):
            cv.dots([(x, y) for y in range(19, int(L) - 1, 1) if (y + x) % 4], dk(hair, 0.4))
        cv.dots([(x, y) for (x, y) in [(19, 21), (19, 22), (20, 27), (20, 28), (25, 24), (26, 25), (22, 33), (23, 34),
                                       (28, 30)] if y < L - 1], lt(hair, 0.3))
    if c.get("temples"):
        cv.dots([(18, 12 + hy), (30, 12 + hy), (17, 14 + hy), (31, 14 + hy)], hx(c["temples"]))


# ------------------------------------------------------------------ head
def head_front(cv, c, hy):
    skin = hx(c["skin"])
    sk = ramp(skin)
    hair = hx(c["hair"])
    fem = c.get("fem", False)
    cv.paint(ell(17.6, 15 + hy, 1.5, 2.2), skin, form=0.2)
    cv.paint(ell(30.4, 15 + hy, 1.1, 2.0), dk(skin, 0.08), form=0.2)
    cv.set(17, 15 + hy, tone(sk, 1.0))
    face = ell(24, 14 + hy, 6.3, 7.4) | ell(24.3, 18 + hy, 5.0, 3.8)
    cv.paint(face, skin, form=1.0, name="face")
    if c.get("beard"):
        bm = face & rect(18, 18 + hy, 14, 6)
        cv.tint(bm, hx(c["beard"]), c.get("beard_t", 0.62), lambda x, y: y > 18 + hy or (x + y) % 2 == 0)
    if c.get("age"):
        cv.dots([(22, 11 + hy), (23, 11 + hy), (26, 11 + hy), (27, 11 + hy)], tone(sk, 1.5))
        cv.dots([(19, 15 + hy), (30, 15 + hy), (22, 18 + hy), (28, 18 + hy)], tone(sk, 1.4))
    brow = dk(hair, 0.15) if sum(hair) < 450 else dk(hair, 0.4)
    y = int(14 + hy)
    iris = hx(c.get("eye", "#3a2a24"))
    white = (236, 230, 232)
    lash = (40, 28, 40)
    # left (near) eye: 3px, right (far) eye: 3px, 3/4 view
    cv.dots([(20, y), (21, y), (22, y)], lash)
    cv.set(20, y + 1, white)
    cv.set(21, y + 1, iris)
    cv.set(22, y + 1, lt(iris, 0.5))
    cv.dots([(26, y), (27, y), (28, y)], lash)
    cv.set(26, y + 1, iris)
    cv.set(27, y + 1, lt(iris, 0.5))
    cv.set(28, y + 1, white)
    cv.dots([(20, y - 1), (21, y - 1), (22, y - 1), (26, y - 1), (27, y - 1), (28, y - 1)], tone(sk, 1.2))
    if fem:
        cv.dots([(19, y - 1), (29, y - 1)], lash)
    if not c.get("glasses"):
        cv.dots([(20, y - 2), (21, y - 2), (22, y - 2)], brow)
        cv.dots([(26, y - 2), (27, y - 2), (28, y - 2)], brow)
    # nose + mouth
    cv.dots([(25, 17 + hy), (25, 18 + hy)], tone(sk, 1.1))
    cv.set(24, 18 + hy, tone(sk, 1.7))
    cv.set(26, 18 + hy, tone(sk, 0.8))
    cv.set(24, 16 + hy, tone(sk, 2.9))
    cv.set(25, 22 + hy, tone(sk, 2.8))
    lip = mix(skin, (190, 78, 92), 0.7 if fem else 0.38)
    cv.dots([(24, 20 + hy), (25, 20 + hy), (26, 20 + hy)], lip)
    cv.dots([(23, 20 + hy), (27, 20 + hy)], tone(sk, 1.7))
    if fem:
        cv.set(25, 21 + hy, lt(lip, 0.25))
    blush = mix(skin, (236, 110, 120), 0.28)
    cv.dots([(20, 17 + hy), (29, 17 + hy)], blush)
    if c.get("mustache"):
        m = hx(c["mustache"])
        cv.dots([(22, 19 + hy), (23, 19 + hy), (24, 19 + hy), (26, 19 + hy), (27, 19 + hy), (28, 19 + hy),
                 (22, 20 + hy), (28, 20 + hy), (25, 19 + hy)], m)
    if c.get("glasses"):
        g = hx(c["glasses"])
        for x0 in (19, 25):
            cv.dots([(x0 + i, y - 1) for i in range(5)]
                    + [(x0, y), (x0, y + 1), (x0 + 4, y), (x0 + 4, y + 1)], g)
            cv.dots([(x0 + i, y + 2) for i in range(1, 4)], lt(g, 0.35))
        cv.set(24, y, g)
        cv.dots([(18, y), (30, y)], g)
        cv.set(22, y - 1, (236, 240, 250))   # lens glint


def head_back(cv, c, hy):
    skin = hx(c["skin"])
    cv.paint(ell(17.7, 15 + hy, 1.4, 2.1), skin, form=0.2)
    cv.paint(ell(30.3, 15 + hy, 1.4, 2.1), dk(skin, 0.08), form=0.2)
    cv.paint(ell(24, 14 + hy, 6.3, 7.4), skin, form=1.0)


def neck(cv, c, by, front):
    skin = hx(c["skin"])
    cv.paint(rect(22, 20 + by, 4, 5), dk(skin, 0.1), form=0.2)
    if front:
        cv.fill(rect(22, 22 + by, 4, 1), tone(ramp(skin), 0.8))


def headset(cv, c, hy, front):
    col = hx(c["headset"])
    pts = []
    for a in range(200, 341, 6):
        r = math.radians(a)
        pts.append((24 + 8.4 * math.cos(r), 12.6 + hy + 8.6 * math.sin(r)))
    band = set()
    for i in range(len(pts) - 1):
        band |= line(pts[i], pts[i + 1], 2)
    cv.paint(band, col, form=0.3)
    cv.paint(ell(16.6, 15.4 + hy, 2.0, 3.2), col, form=0.6)
    cv.paint(ell(31.6 if front else 31.4, 15.4 + hy, 1.7 if front else 2.0, 3.2), dk(col, 0.1), form=0.6)
    if front:
        cv.fill(line((16, 18 + hy), (17.5, 21.5 + hy)), (50, 40, 70))
        cv.fill(line((17.5, 21.5 + hy), (22, 22 + hy)), (50, 40, 70))
        cv.paint(ell(22.8, 22 + hy, 1.1, 1.0), lt(col, 0.2), form=0.2)


# ------------------------------------------------------------------ body
def torso_mask(sw, ww, hw, by):
    return (poly([(24 - sw, 24.5 + by), (24 + sw, 24.5 + by), (24 + sw - .4, 31 + by), (24 + ww, 39 + by),
                  (24 + hw, 45 + by), (24 - hw, 45 + by), (24 - ww, 39 + by), (24 - sw + .4, 31 + by)])
            | ell(24 - sw + 1.3, 26.2 + by, 2.7, 2.3) | ell(24 + sw - 1.3, 26.2 + by, 2.7, 2.3))


def outfit_front(cv, c, by, sw, ww, hw, T):
    top = hx(c["top"])
    o = c["outfit"]
    shade_top = mix(top, (40, 30, 70), 0.12)
    cv.paint(T, top, form=0.9)
    if o == "hoodie":
        cv.paint(poly([(19, 37 + by), (29, 37 + by), (30, 43 + by), (18, 43 + by)]) & T, shade_top, form=0.3)
        cv.paint(rect(17, 43 + by, 14, 2) & T, mix(top, (40, 30, 70), 0.22), form=0.2)
        cv.paint(ell(24, 25 + by, 5.8, 2.4), shade_top, form=0.3)
        cv.dots([(22, 27 + by), (22, 28 + by), (22, 29 + by), (26, 27 + by), (26, 28 + by), (26, 29 + by)], (240, 230, 212))
        return top, top
    if o == "vest":
        vest = hx(c["vest"])
        L = poly([(17, 25 + by), (22.6, 25 + by), (23.4, 44.5 + by), (17.4, 44.5 + by)]) & (T | rect(0, 0, 0, 0))
        R = poly([(25.4, 25 + by), (31, 25 + by), (30.6, 44.5 + by), (24.6, 44.5 + by)]) & T
        cv.paint(L, vest, form=0.8)
        cv.paint(R, vest, form=0.8)
        if c.get("tie"):
            tie = hx(c["tie"])
            cv.paint(rect(23, 26 + by, 2, 2), tie, form=0.2)
            cv.paint(poly([(23, 28 + by), (25, 28 + by), (25.7, 38 + by), (24, 41 + by), (22.3, 38 + by)]), tie,
                     form=0.6)
        cv.dots([(21, 25 + by), (22, 26 + by), (27, 25 + by), (26, 26 + by)], lt(top, 0.1))
        cv.dots([(19, 36 + by), (20, 36 + by)], dk(vest, 0.35))
        cv.dots([(18, 33 + by), (29, 33 + by)], lt(vest, 0.3))
        if c.get("suit"):
            cv.dots([(28, 32 + by), (29, 32 + by)], (244, 240, 232))
            cv.dots([(22, 26 + by), (21, 27 + by), (26, 26 + by), (27, 27 + by)], lt(vest, 0.35))
            return vest, vest
        if c.get("hivis"):
            for yy in (33, 40):
                cv.fill((L | R) & rect(0, yy + by, W, 2), (226, 232, 238))
            return top, top
        return top, hx(c["skin"])
    if o == "labcoat":
        coat = hx(c["coat"])
        cv.paint(poly([(23, 25 + by), (25, 25 + by), (25.5, 46 + by), (22.5, 46 + by)]), dk(top, 0.0), form=0.5)
        L = poly([(16.2, 25 + by), (22.6, 25 + by), (22, 48 + by), (15.4, 48 + by)])
        R = poly([(25.4, 25 + by), (31.8, 25 + by), (32.6, 48 + by), (26, 48 + by)])
        cv.paint(L, coat, form=0.8)
        cv.paint(R, coat, form=0.8)
        cv.paint(poly([(21, 25 + by), (23, 25 + by), (22.5, 29 + by)]), lt(coat, 0.2), form=0.1)
        cv.paint(poly([(27, 25 + by), (25, 25 + by), (25.5, 29 + by)]), lt(coat, 0.2), form=0.1)
        cv.paint(rect(17, 38 + by, 4, 4), dk(coat, 0.1), form=0.3)
        if c.get("stickers"):
            cv.dots([(18, 38 + by), (19, 39 + by)], hx("#e86b8b"))
            cv.dots([(20, 38 + by)], hx("#f2d05b"))
            cv.dots([(18, 41 + by), (19, 41 + by)], hx("#6fb7e8"))
            cv.dots([(28, 32 + by), (29, 32 + by), (28, 33 + by)], hx("#7bd18a"))
            cv.dots([(29, 35 + by)], hx("#e86b8b"))
        else:
            cv.dots([(18, 37 + by), (19, 38 + by)], (150, 170, 200))      # pen clip
        cv.dots([(22, 30 + by), (22, 34 + by), (22, 38 + by)], dk(coat, 0.3))
        return coat, coat
    if o == "cardigan":
        card = hx(c["cardi"])
        L = poly([(16.8, 25 + by), (22.4, 25 + by), (22.8, 44 + by), (17.2, 44 + by)]) & T
        R = poly([(25.6, 25 + by), (31.4, 25 + by), (30.8, 44 + by), (25.2, 44 + by)]) & T
        cv.paint(L, card, form=0.8)
        cv.paint(R, card, form=0.8)
        cv.dots([(22, 29 + by), (22, 33 + by), (22, 37 + by)], lt(card, 0.55))
        cv.dots([(21, 25 + by), (22, 25 + by), (26, 25 + by), (27, 25 + by)], lt(top, 0.2))
        cv.dots([(24, 26 + by), (24, 27 + by)], dk(top, 0.3))
        if c.get("skirt"):
            sk = hx(c["skirt"])
            cv.paint(poly([(18, 40 + by), (30, 40 + by), (34, 57), (14, 57)]), sk, form=0.7)
            for x in (19, 22, 25, 28):
                cv.dots([(x + (x - 24) * 0.25, y) for y in range(46, 57)], dk(sk, 0.28))
            cv.dots([(20, 48), (27, 50), (24, 53)], lt(sk, 0.18))
        return card, card
    if o == "overalls":
        den = hx(c["denim"])
        cv.paint(T, top, form=0.9)
        for (x, y) in T:
            if (x + y) % 4 == 0 or (x - y) % 7 == 0:
                cv.set(x, y, mix(top, (60, 20, 40), 0.14))
        cv.paint(T & rect(0, 40 + by, W, 8), den, form=0.7)
        cv.paint(poly([(19.4, 33 + by), (28.6, 33 + by), (29.4, 45 + by), (18.6, 45 + by)]), den, form=0.7)
        cv.paint(line((20, 33 + by), (19, 25.4 + by), 2), den, form=0.2)
        cv.paint(line((28, 33 + by), (29, 25.4 + by), 2), den, form=0.2)
        cv.paint(rect(22, 35 + by, 4, 3), dk(den, 0.14), form=0.2)
        cv.dots([(20, 33 + by), (29, 33 + by)], (232, 200, 90))
        cv.dots([(22, 36 + by), (25, 36 + by)], lt(den, 0.25))
        return top, hx(c["skin"])
    if o == "uniform":
        navy = dk(top, 0.38)
        cv.paint(rect(17, 25 + by, 4, 2), navy, form=0.2)
        cv.paint(rect(27, 25 + by, 4, 2), navy, form=0.2)
        cv.paint(rect(19, 31 + by, 4, 4), dk(top, 0.14), form=0.3)
        cv.paint(rect(26, 31 + by, 4, 4), dk(top, 0.14), form=0.3)
        cv.fill(rect(19, 31 + by, 4, 1), dk(top, 0.3))
        cv.fill(rect(26, 31 + by, 4, 1), dk(top, 0.3))
        b = hx(c["badge"])
        cv.fill(rect(20, 28 + by, 2, 2), b)
        cv.set(20, 28 + by, lt(b, 0.5))
        cv.fill(rect(26, 28 + by, 3, 1), (236, 232, 226))
        cv.paint(rect(17, 41 + by, 14, 2) & T, (34, 28, 44), form=0.2)
        cv.fill(rect(23, 41 + by, 2, 2), (214, 190, 110))
        cv.dots([(22, 25 + by), (21, 26 + by), (26, 25 + by), (27, 26 + by)], navy)
        cv.dots([(24, 27 + by), (24, 30 + by), (24, 34 + by), (24, 38 + by)], dk(top, 0.4))
        return top, top
    if o == "polo":
        cv.dots([(21, 25 + by), (22, 25 + by), (22, 26 + by), (23, 26 + by), (27, 25 + by), (26, 25 + by),
                 (26, 26 + by), (25, 26 + by)], lt(top, 0.2))
        cv.dots([(24, y + by) for y in range(27, 33)], dk(top, 0.3))
        cv.dots([(24, 28 + by), (24, 31 + by)], lt(top, 0.5))
        if c.get("patch"):
            cv.fill(rect(27, 29 + by, 3, 2), hx(c["patch"]))
        if c.get("pocket"):
            cv.paint(rect(19, 31 + by, 4, 4), dk(top, 0.12), form=0.2)
            cv.fill(rect(19, 31 + by, 4, 1), dk(top, 0.3))
        cv.paint(rect(17, 43 + by, 14, 2) & T, dk(top, 0.16), form=0.2)
        return top, hx(c["skin"]), "short"
    if o == "tee":
        cv.paint(ell(24, 25.2 + by, 3.6, 1.5), dk(top, 0.22), form=0.2)
        g = hx(c.get("graphic", "#f2f2ee"))
        cv.dots([(20, 31 + by), (21, 31 + by), (22, 31 + by), (20, 32 + by), (22, 32 + by), (20, 33 + by),
                 (22, 33 + by), (20, 34 + by), (21, 34 + by), (22, 34 + by), (26, 31 + by), (26, 32 + by),
                 (26, 33 + by), (26, 34 + by), (25, 32 + by)], g)
        return top, hx(c["skin"]), "short"
    if o == "barong":
        for (x, y) in T:
            if (19 <= x <= 21 or 27 <= x <= 29) and 28 + by <= y <= 44 + by:
                m = (x + y) % 3
                if m == 0:
                    cv.set(x, y, lt(top, 0.4))
                elif m == 1:
                    cv.set(x, y, dk(top, 0.1))
        cv.dots([(24, y + by) for y in range(27, 44)], dk(top, 0.22))
        cv.dots([(24, 29 + by), (24, 33 + by), (24, 37 + by), (24, 41 + by)], lt(top, 0.5))
        cv.dots([(21, 25 + by), (22, 26 + by), (27, 25 + by), (26, 26 + by), (22, 25 + by), (26, 25 + by)],
                lt(top, 0.3))
        cv.paint(rect(17, 43 + by, 14, 2) & T, dk(top, 0.14), form=0.2)
        return top, top
    return top, top


def outfit_back(cv, c, by, sw, ww, hw, T):
    top = hx(c["top"])
    o = c["outfit"]
    if o == "hoodie":
        cv.paint(T, top, form=0.9)
        cv.paint(ell(24, 28 + by, 5.4, 3.6), mix(top, (40, 30, 70), 0.14), form=0.4)
        cv.paint(rect(17, 43 + by, 14, 2) & T, mix(top, (40, 30, 70), 0.22), form=0.2)
        cv.dots([(24, 31 + by), (24, 32 + by)], dk(top, 0.4))
        return top, top
    if o == "vest":
        vest = hx(c["vest"])
        cv.paint(T, vest, form=0.9)
        cv.dots([(24, y) for y in range(28 + by, 44 + by)], dk(vest, 0.3))
        cv.fill(rect(22, 41 + by, 4, 1), (190, 190, 205))
        cv.dots([(21, 25 + by), (22, 25 + by), (26, 25 + by), (27, 25 + by)], hx(c["top"]))
        if c.get("suit"):
            return vest, vest
        if c.get("hivis"):
            cv.fill(T & rect(0, 33 + by, W, 2), (226, 232, 238))
            cv.fill(T & rect(0, 40 + by, W, 2), (226, 232, 238))
            return hx(c["top"]), hx(c["top"])
        return hx(c["top"]), hx(c["skin"])
    if o == "labcoat":
        coat = hx(c["coat"])
        cv.paint(T, coat, form=0.9)
        cv.paint(poly([(16.2, 25 + by), (31.8, 25 + by), (32.6, 48 + by), (15.4, 48 + by)]), coat, form=0.9)
        cv.dots([(24, y) for y in range(38 + by, 48 + by)], dk(coat, 0.35))
        cv.dots([(23, 29 + by), (25, 29 + by)], dk(coat, 0.2))
        return coat, coat
    if o == "cardigan":
        card = hx(c["cardi"])
        cv.paint(T, card, form=0.9)
        for x in (19, 22, 26, 29):
            cv.dots([(x, y) for y in range(28 + by, 43 + by, 2)], lt(card, 0.14))
        if c.get("skirt"):
            sk = hx(c["skirt"])
            cv.paint(poly([(18, 40 + by), (30, 40 + by), (34, 57), (14, 57)]), sk, form=0.7)
            for x in (19, 22, 25, 28):
                cv.dots([(x + (x - 24) * 0.25, y) for y in range(46, 57)], dk(sk, 0.28))
        return card, card
    if o == "overalls":
        den = hx(c["denim"])
        cv.paint(T, top, form=0.9)
        cv.paint(T & rect(0, 40 + by, W, 8), den, form=0.7)
        cv.paint(line((20, 25.4 + by), (27.6, 37 + by), 2), den, form=0.2)
        cv.paint(line((28, 25.4 + by), (20.4, 37 + by), 2), den, form=0.2)
        cv.paint(rect(26, 42 + by, 4, 3), dk(den, 0.14), form=0.2)
        cv.dots([(20, 25 + by), (29, 25 + by)], (232, 200, 90))
        return top, hx(c["skin"])
    if o == "uniform":
        navy = dk(top, 0.38)
        cv.paint(T, top, form=0.9)
        cv.paint(rect(17, 25 + by, 4, 2), navy, form=0.2)
        cv.paint(rect(27, 25 + by, 4, 2), navy, form=0.2)
        cv.fill(rect(19, 31 + by, 10, 2), (196, 200, 210))
        cv.dots([(21, 31 + by), (24, 31 + by), (27, 31 + by)], hx(c["badge"]))
        cv.paint(rect(17, 41 + by, 14, 2) & T, (34, 28, 44), form=0.2)
        cv.fill(rect(23, 41 + by, 2, 2), (214, 190, 110))
        return top, top
    if o == "polo":
        cv.paint(T, top, form=0.9)
        cv.dots([(x, 25 + by) for x in range(21, 28)], lt(top, 0.2))
        cv.paint(rect(17, 43 + by, 14, 2) & T, dk(top, 0.16), form=0.2)
        if c.get("patch"):
            cv.fill(rect(21, 30 + by, 6, 2), hx(c["patch"]))
        return top, hx(c["skin"]), "short"
    if o == "tee":
        cv.paint(T, top, form=0.9)
        cv.paint(rect(21, 24 + by, 6, 1), dk(top, 0.22), form=0.1)
        return top, hx(c["skin"]), "short"
    if o == "barong":
        cv.paint(T, top, form=0.9)
        for (x, y) in T:
            if 22 <= x <= 25 and 27 + by <= y <= 42 + by:
                m = (x + y) % 3
                if m == 0:
                    cv.set(x, y, lt(top, 0.4))
                elif m == 1:
                    cv.set(x, y, dk(top, 0.1))
        cv.paint(rect(17, 43 + by, 14, 2) & T, dk(top, 0.14), form=0.2)
        return top, top
    return top, top


def arms(cv, c, by, sw, P, sleeve, fore, short=False, T=None):
    skin = hx(c["skin"])
    allarms = set()
    for i, sx in enumerate((24 - sw + 0.4, 24 + sw - 0.4)):
        hxn, hyn = P["hands"][i]
        side = -1 if i == 0 else 1
        sh = (sx, 26.6 + by)
        el = (sx + side * 0.5 + hxn * 0.3, 34 + by + hyn * 0.5)
        wr = (sx + side * 0.9 + hxn, 41 + by + hyn)
        if short:
            mid = ((sh[0] + el[0]) / 2, (sh[1] + el[1]) / 2)
            cv.paint(cap(mid, el, 2.3, 2.2), skin, form=0.7)
            up = cap(sh, mid, 2.6, 2.4)
            cv.paint(up, sleeve, form=0.7)
            up |= cap(mid, el, 2.3, 2.2)
        else:
            up = cap(sh, el, 2.6, 2.2)
            cv.paint(up, sleeve, form=0.7)
        lo = cap(el, wr, 2.2, 1.8)
        cv.paint(lo, fore, form=0.7)
        cv.paint(ell(wr[0] + side * 0.2, wr[1] + 1.7, 1.9, 2.2), skin, form=0.5)
        cv.set(wr[0] - side * 0.2, wr[1] + 2.2, tone(ramp(skin), 0.9))
        cv.set(el[0] - side * 1.5, el[1], dk(fore, 0.3))
        allarms |= up | lo
    if T is not None:
        cv.shadow(allarms, T, ((1, 0), (1, 1)), 0.3)


def person(c, front, P):
    cv = Cv()
    by = P["by"]
    hy = by + P["hy"]
    fem, stocky = c.get("fem", False), c.get("stocky", False)
    sw = 6.4 if fem else 7.3
    ww = 4.6 if fem else 5.6
    hw = 6.6 if fem else 6.2
    if stocky:
        sw += 1.6
        ww += 1.8
        hw += 1.4
    if c.get("slim"):
        sw -= 0.7
        ww -= 0.6
        hw -= 0.5
    shoes = hx(c["shoes"])
    legc = hx(c.get("legs", c["pants"]))
    if front:
        hair_behind(cv, c, hy)
    for i, hxp in enumerate((24 - 3.3, 24 + 3.3)):
        fx, fy, lift = P["LR"][i]
        ax, ay = hxp + fx * 0.6, 62 + fy - lift
        cv.paint(cap((hxp, 41 + by), (ax, ay), 3.5 if not stocky else 3.9, 2.5), legc, form=0.7, name="legs")
        cv.dots([(hxp - 1.2, 52), (hxp - 0.2, 53)], dk(legc, 0.3))
        cv.dots([(hxp - 1.0, 50)], lt(legc, 0.2))
        cv.dots([(ax - 1.5, ay - 1), (ax + 1.5, ay - 1)], dk(legc, 0.25))
        shoe = ell(ax + 1.0, ay + 2.4, 3.9, 2.4) if front else ell(ax - 0.1, ay + 2.0, 3.4, 2.3)
        cv.paint(shoe, shoes, form=0.6)
        sole = {(x, y) for (x, y) in shoe if (x, y + 1) not in shoe}
        cv.fill(sole, mix(shoes, (30, 20, 50), 0.55) if sum(shoes) < 560 else (170, 160, 186))
        if front:
            cv.dots([(ax + 2, ay + 1), (ax + 3, ay + 1)], lt(shoes, 0.3))
    T = torso_mask(sw, ww, hw, by)
    if front:
        res = outfit_front(cv, c, by, sw, ww, hw, T)
        sleeve, fore, short = res[0], res[1], len(res) > 2
        cv.shadow(T, cv.layers.get("legs", set()), ((0, 1), (0, 2)), 0.32)
        if c.get("pouch"):
            pc = hx(c["pouch"])
            cv.paint(rect(28, 41 + by, 4, 5), pc, form=0.4)
            cv.dots([(28, 43 + by), (29, 43 + by), (30, 43 + by), (31, 43 + by)], dk(pc, 0.4))
            cv.set(30, 44 + by, (214, 190, 110))
        neck(cv, c, by, True)
        arms(cv, c, by, sw, P, sleeve, fore, short, T)
        if c.get("lanyard"):
            lc = hx(c["lanyard"])
            cv.fill(line((21, 24.5 + by), (23, 33 + by)), lc)
            cv.fill(line((27, 24.5 + by), (25, 33 + by)), lc)
            cv.fill(rect(22, 33 + by, 4, 5), (244, 240, 232))
            cv.fill(rect(22, 33 + by, 4, 1), lc)
            cv.dots([(23, 35 + by), (24, 35 + by)], hx(c["skin"]))
            cv.dots([(22, 37 + by), (25, 37 + by)], (150, 140, 165))
        if c.get("backpack"):
            pk = dk(hx(c["backpack"]), 0.18)
            cv.fill(line((19, 25.6 + by), (19.4, 38 + by), 2), pk)
            cv.fill(line((28, 25.6 + by), (28.4, 38 + by), 2), pk)
        if c.get("coil"):
            cc = hx(c["coil"])
            cv.paint(ell(16.4, 41 + by, 3.1, 3.1), cc, form=0.6)
            cv.fill(ell(16.4, 41 + by, 1.2, 1.2), dk(cc, 0.65))
        if c.get("necklace"):
            cv.dots([(22, 24 + by), (22, 25 + by), (23, 26 + by), (24, 26 + by), (25, 26 + by), (26, 25 + by),
                     (26, 24 + by)], hx(c["necklace"]))
        head_front(cv, c, hy)
        hair_front(cv, c, hy)
        hair_curtains(cv, c, hy)
        if c.get("headset"):
            headset(cv, c, hy, True)
    else:
        res = outfit_back(cv, c, by, sw, ww, hw, T)
        sleeve, fore, short = res[0], res[1], len(res) > 2
        cv.shadow(T, cv.layers.get("legs", set()), ((0, 1), (0, 2)), 0.32)
        if c.get("pouch"):
            pc = hx(c["pouch"])
            cv.paint(rect(28, 41 + by, 4, 5), pc, form=0.4)
            cv.dots([(28, 43 + by), (29, 43 + by), (30, 43 + by), (31, 43 + by)], dk(pc, 0.4))
        if c.get("backpack"):
            pk = hx(c["backpack"])
            pack = poly([(17, 26 + by), (31, 26 + by), (32.2, 40 + by), (31, 43.5 + by), (17, 43.5 + by), (15.8, 40 + by)])
            cv.paint(pack, pk, form=0.9)
            cv.paint(poly([(17, 26 + by), (31, 26 + by), (31.8, 31 + by), (16.2, 31 + by)]), lt(pk, 0.12), form=0.4)
            cv.paint(rect(19, 35 + by, 10, 6), dk(pk, 0.14), form=0.3)
            cv.dots([(x, 36 + by) for x in range(19, 29)], dk(pk, 0.4))
            cv.dots([(24, 31 + by), (24, 32 + by)], (232, 214, 150))
        neck(cv, c, by, False)
        arms(cv, c, by, sw, P, sleeve, fore, short, T)
        if c.get("lanyard"):
            cv.fill(rect(22, 24 + by, 5, 1), hx(c["lanyard"]))
        head_back(cv, c, hy)
        hair_back(cv, c, hy)
        if c.get("headset"):
            headset(cv, c, hy, False)
    return cv


# ------------------------------------------------------------------ cat
def chain(cv, pts, r0, r1, col, tipcol):
    n = len(pts) - 1
    for i in range(n):
        r = r0 + (r1 - r0) * i / max(1, n - 1)
        cv.paint(cap(pts[i], pts[i + 1], r, r), tipcol if i == n - 1 else col, form=0.5)


def cat(c, front, P):
    cv = Cv()
    by, tl = P["by"], P["tail"]
    fur, cream = hx(c["fur"]), hx(c["cream"])
    stripe, eye = hx(c["stripe"]), hx(c["eye"])
    pink = (232, 137, 154)
    furd = mix(fur, (60, 40, 110), 0.22)
    A = P["LR"][0]
    B = P["LR"][1]

    def leg(hip, st, col, r0=2.0):
        fx, fy, lift = st
        ft = (hip[0] + fx * 0.6, 63 + fy * 0.7 - lift * 0.7)
        cv.paint(cap(hip, ft, r0, 1.4), col, form=0.5)
        cv.paint(ell(ft[0] + (0.7 if front else 0.0), ft[1] + 0.9, 2.1, 1.2), cream, form=0.3)

    if front:
        pts = [(12.8, 51 + by), (9.8, 49.4 + by), (8.4, 45.6 + by), (9.4, 41.6 + by), (12.0, 39.4 + by)]
        pts = [(x + tl * k, y) for (x, y), k in zip(pts, (0, .4, .9, 1.4, 1.9))]
        chain(cv, pts, 1.8, 1.4, fur, stripe)
        leg((16.5, 54 + by), B, furd)
        leg((27.0, 54 + by), A, furd)
        body = ell(22, 51 + by, 9.6, 5.7)
        cv.paint(body, fur, form=0.8)
        for x in (14, 16.5, 19, 21.5, 24, 26.5):
            for (px, py) in line((x, 46 + by), (x + 0.7, 50 + by)) & body:
                cv.set(px, py, stripe)
        cv.paint(ell(23, 55.6 + by, 6.2, 1.5) & body, cream, form=0.3)
        leg((19.6, 54 + by), A, fur)
        cv.paint(ell(18, 52.6 + by, 4.2, 4.2), fur, form=0.8)
        leg((30.2, 54 + by), B, fur)
        cv.paint(ell(28.8, 51.6 + by, 4.4, 5.2), fur, form=0.8)
        cv.paint(ell(30.8, 53.8 + by, 2.4, 3.0), cream, form=0.3)
        cv.paint(poly([(30.6, 42.4 + by), (31.0, 37.4 + by), (34.4, 40.8 + by)]), furd, form=0.2)
        cv.paint(ell(33.5, 44.8 + by, 4.9, 4.3), fur, form=0.8)
        cv.paint(poly([(35.2, 40.6 + by), (38.4, 37.4 + by), (38.4, 43.4 + by)]), fur, form=0.2)
        cv.dots([(31, 40 + by), (37, 40 + by), (37, 41 + by)], pink)
        cv.paint(ell(36.7, 46.6 + by, 2.4, 1.8), cream, form=0.3)
        for ex in (33, 37):
            cv.set(ex, 43 + by, lt(eye, 0.2))
            cv.set(ex + 1, 43 + by, (30, 24, 40))
            cv.set(ex, 44 + by, eye)
            cv.set(ex + 1, 44 + by, dk(eye, 0.2))
        cv.dots([(38, 45 + by), (39, 45 + by)], pink)
        cv.dots([(37, 47 + by), (38, 47 + by)], dk(cream, 0.4))
        cv.dots([(33, 40 + by), (34, 41 + by), (35, 40 + by)], stripe)
        cv.dots([(40, 46 + by), (40, 48 + by)], mix(cream, (200, 190, 215), 0.5))
    else:
        head = ell(28.6, 44 + by, 4.2, 3.8)
        cv.paint(poly([(25.8, 41.6 + by), (26.2, 37 + by), (29.2, 40.2 + by)]), fur, form=0.2)
        cv.paint(poly([(29.8, 40.2 + by), (32.8, 37 + by), (33.2, 42.4 + by)]), furd, form=0.2)
        cv.paint(head, fur, form=0.8)
        cv.dots([(27, 41 + by), (29, 40 + by), (31, 41 + by)], stripe)
        body = ell(24, 52 + by, 8.2, 6.0)
        leg((19.5, 55 + by), A, fur, 2.6)
        leg((28.5, 55 + by), B, fur, 2.6)
        cv.paint(body, fur, form=0.8)
        for (px, py) in (line((17, 48.4 + by), (31, 48.4 + by)) | line((16.5, 51.6 + by), (31.5, 51.6 + by))
                         | line((17.5, 54.6 + by), (30.5, 54.6 + by))) & body:
            cv.set(px, py, stripe)
        cv.paint(ell(19.6, 56.2 + by, 3.4, 3.2), fur, form=0.8)
        cv.paint(ell(28.4, 56.2 + by, 3.4, 3.2), fur, form=0.8)
        pts = [(22.5, 52 + by), (19, 50 + by), (17.2, 46 + by), (18.2, 42 + by), (21, 40 + by)]
        pts = [(x + tl * k, y) for (x, y), k in zip(pts, (0, .3, .7, 1.1, 1.5))]
        chain(cv, pts, 1.9, 1.5, fur, stripe)
    return cv


# ------------------------------------------------------------------ frames
def pose_for(k, front):
    P = dict(by=0, hy=0, LR=[(0, 0, 0), (0, 0, 0)], hands=[(0, 0), (0, 0)], tail=0.0)
    if k < IDLE:
        if k == 1:
            P.update(by=-1, hy=0, hands=[(0, 1), (0, 1)], tail=1.0)
        return P
    w = k - IDLE
    ph = math.radians(w * 60 + 30)
    s, cc = math.sin(ph), math.cos(ph)
    d = 1 if front else -1
    lift_l, lift_r = round(max(0, s) * 3), round(max(0, -s) * 3)
    fy_l = -round(1.5 * cc) * d
    fx_l = -round(cc) * d
    P["by"] = -int(abs(s) * 1.9)
    P["LR"] = [(fx_l, fy_l, lift_l), (-fx_l, -fy_l, lift_r)]
    hl = round(2 * cc) * d
    P["hands"] = [(0, hl), (0, -hl)]
    P["tail"] = 1.3 * math.sin(ph * 1.0)
    return P


def render_frame(c, d, k):
    front = d in ("SE", "SW")
    P = pose_for(k, front)
    cv = cat(c, front, P) if c.get("cat") else person(c, front, P)
    src = cv.im
    sp = src.load()
    out = src.copy()
    op = out.load()
    for y in range(H):
        for x in range(W):
            if sp[x, y][3] == 0:
                for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < W and 0 <= ny < H and sp[nx, ny][3] > 0:
                        op[x, y] = mix(sp[nx, ny][:3], OUTLINE, 0.74) + (255,)
                        break
    base = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bp = base.load()
    for y in range(H):
        for x in range(W):
            if ((x + .5 - FEET[0]) / 11.5) ** 2 + ((y + .5 - 66.2) / 3.2) ** 2 <= 1.0:
                bp[x, y] = (30, 18, 50, 96)
    base.alpha_composite(out)
    if d in ("SW", "NW"):
        base = base.transpose(Image.FLIP_LEFT_RIGHT)
    return base


def build_sheet(c):
    sheet = Image.new("RGBA", (COLS * W, len(DIRS) * H), (0, 0, 0, 0))
    cache = {}
    for r, d in enumerate(DIRS):
        for k in range(COLS):
            sheet.paste(render_frame(c, d, k), (k * W, r * H))
    return sheet


def build_json(c):
    anims = {}
    for r, d in enumerate(DIRS):
        anims["idle_" + d] = {"row": r, "frames": list(range(IDLE)), "step_time": 0.7, "loop": True}
        anims["walk_" + d] = {"row": r, "frames": list(range(IDLE, COLS)), "step_time": 0.11, "loop": True}
    return {"character": c["id"], "display_name": c["name"], "role": ROLES.get(c["id"], ""), "frame_size": [W, H], "columns": COLS,
            "rows": len(DIRS), "sheet_size": [COLS * W, len(DIRS) * H], "anchor_feet": list(FEET),
            "directions": DIRS, "note": "SW and NW rows are horizontal mirrors of SE and NE.",
            "animations": anims}


# ------------------------------------------------------------------ cast
CHARS_V2 = [
    dict(id="player", name="Player (BSIT Intern)", skin="#d9a077", hair="#3b2a24", hairstyle="messy",
         top="#3f9ea0", pants="#4d5a8f", shoes="#efe6d8", outfit="hoodie", lanyard="#e0884a",
         backpack="#d9783c", eye="#3a2a24"),
    dict(id="marco", name="Engr. Marco Dela Cruz", skin="#b57a52", hair="#241d2a", hairstyle="short",
         temples="#aaa7b8", top="#efe9df", vest="#2c5a68", tie="#b8403c", pants="#38384e",
         shoes="#241c28", outfit="vest", glasses="#6a5a88", lanyard="#c0463f"),
    dict(id="bea", name="Ate Bea", fem=True, skin="#f1c9a4", hair="#3a2c4a", hairstyle="long",
         top="#9a86c9", pants="#6a7aa6", shoes="#efe6d8", outfit="hoodie", headset="#7fd8c0"),
    dict(id="dodong", name="Kuya Dodong", stocky=True, skin="#c58b5c", hair="#4e3324", hairstyle="curly",
         top="#e19a4a", coat="#f1ede5", pants="#9c8760", shoes="#463540", outfit="labcoat", stickers=True),
    dict(id="elena", name="Prof. Elena Cruz", fem=True, skin="#e6b48a", hair="#33252a", hairstyle="bun",
         temples="#bdb6c8", top="#eee2cf", cardi="#8a3a4e", skirt="#3d3858", legs="#352b45",
         pants="#352b45", shoes="#241c28", outfit="cardigan", glasses="#8a4a2e"),
    dict(id="tonyo", name="Mang Tonyo", stocky=True, skin="#bf8658", hair="#8e8b9b", hairstyle="capped",
         cap="#d8a23e", top="#c45e48", denim="#4a6896", pants="#4a6896", shoes="#573c30",
         outfit="overalls", mustache="#a6a2b2", coil="#e8863c", age=1),
    dict(id="gil", name="Kuya Gil", skin="#d9a077", hair="#241d2a", hairstyle="capped", cap="#2c3858",
         top="#5b7391", pants="#2c3649", shoes="#1c1724", outfit="uniform", mustache="#241d2a",
         badge="#e6c049"),
    dict(id="ping", name="Ping (campus cat)", cat=True, fur="#e59a4f", cream="#f7e3c3",
         stripe="#b8642c", eye="#7ed68a"),
]


NEW = [
    dict(id="liza", name="Prof. Liza Magsaysay", fem=True, skin="#e8b890", hair="#4a3a40", hairstyle="bun",
         hairnet=True, top="#4fb3a9", coat="#f3f0ea", pants="#4a4a5e", shoes="#f0ede8", outfit="labcoat",
         lanyard="#4fb3a9"),
    dict(id="rowena", name="Ma'am Rowena Pascual", fem=True, skin="#d9a47c", hair="#3b2a26", hairstyle="long",
         hairlen=34, top="#f1e6e0", cardi="#2f6f73", skirt="#2d2a40", legs="#3a3350", pants="#3a3350",
         shoes="#5a2f3a", outfit="cardigan"),
    dict(id="benjie", name="Sir Benjie Alcantara", skin="#c99068", hair="#2a2220", hairstyle="short",
         top="#6b7a86", pants="#4a4538", shoes="#3a2f2a", outfit="polo", lanyard="#e08a4e", pouch="#6a4a35",
         patch="#e8863c", beard="#2a2220", beard_t=0.38),
    dict(id="jay", name="Jay", slim=True, skin="#d9a47c", hair="#1f1a22", hairstyle="messy", top="#2e3a5c",
         graphic="#7bd18a", pants="#46506b", shoes="#e8e0d0", outfit="tee", glasses="#6a5aa0",
         backpack="#3a4a70"),
    dict(id="cora", name="Ate Cora Villanueva", fem=True, skin="#e0ae88", hair="#2f2228", hairstyle="long",
         hairlen=27, top="#f4efe6", cardi="#1f3a5c", skirt="#1f3a5c", legs="#b88a6c", pants="#b88a6c",
         shoes="#2a2230", outfit="cardigan", necklace="#f2ecf0"),
    dict(id="vic", name="Mr. Vic Ramos", skin="#c28a60", hair="#2b2430", hairstyle="short", temples="#9a98aa",
         glasses="#4a4a66", top="#7aa0c4", pants="#33364a", shoes="#2a2230", outfit="polo", lanyard="#c0463f",
         pocket=True),
    dict(id="alfonso", name="Dr. Alfonso Reyes", skin="#d4a07a", hair="#b4b2c0", hairstyle="short",
         top="#f4f1ea", vest="#34354a", tie="#7a2a3a", suit=True, pants="#2e2f42", shoes="#1e1822",
         outfit="vest", age=1),
    dict(id="grace", name="Ms. Grace Santos", fem=True, skin="#e8b48a", hair="#5a2e30", hairstyle="long",
         hairlen=27, top="#f0e8d8", cardi="#7a3f78", skirt="#3a3248", legs="#3a3248", pants="#3a3248",
         shoes="#2a2230", outfit="cardigan", glasses="#a0405a"),
    dict(id="jo", name="Engr. Jo", fem=True, skin="#c9906a", hair="#2a2224", hairstyle="capped", cap="#f2efe8",
         top="#7a8088", vest="#f08a2a", hivis=True, pants="#3e4250", shoes="#5a4632", outfit="vest"),
    dict(id="marissa", name="Prof. Marissa Lim", fem=True, skin="#efcfaa", hair="#1e1a24", hairstyle="long",
         hairlen=27, top="#e8eef2", cardi="#3d4a78", pants="#2b2f45", shoes="#2a2230", outfit="cardigan",
         glasses="#7a6a98"),
    dict(id="isidro", name="Prof. Isidro Navarro", skin="#c59468", hair="#b0aebd", hairstyle="balding",
         top="#f1e8d2", pants="#2f3040", shoes="#2a1f1c", outfit="barong", glasses="#5a4630",
         mustache="#b0aebd", age=1),
    dict(id="jessa", name="Jessa", fem=True, slim=True, skin="#cc9468", hair="#2a2024", hairstyle="long",
         hairlen=27, top="#e0685a", pants="#3a4466", shoes="#efe6d8", outfit="hoodie", lanyard="#4fb3a9"),
    dict(id="aileen", name="Ma'am Aileen Dizon", fem=True, skin="#dca680", hair="#4a2f2a", hairstyle="bun",
         top="#f3d9c8", cardi="#b9a07a", skirt="#4a4258", legs="#4a4258", pants="#4a4258", shoes="#6a4a3a",
         outfit="cardigan", necklace="#e8c24a"),
    dict(id="cesar", name="Sir Cesar", skin="#cd9770", hair="#241d20", hairstyle="messy", top="#4a4f62",
         pants="#2f3548", shoes="#e8e0d0", outfit="hoodie", glasses="#3b5fa0", beard="#2a2024", beard_t=0.5,
         lanyard="#4fb3a9"),
    dict(id="lito", name="Lito", slim=True, skin="#d8a078", hair="#2b2024", hairstyle="short", top="#5a9a6a",
         pants="#4b5068", shoes="#e8e0d0", outfit="polo", lanyard="#e0884a", pocket=True),
    dict(id="tomas", name="Mr. Tomas Dela Peña", skin="#c58c64", hair="#2a2224", hairstyle="capped",
         cap="#b83a40", captype="ball", top="#b83a40", patch="#f2f2ee", pants="#3a3d4c", shoes="#2f2622",
         outfit="polo", pouch="#4a3a30", mustache="#2a2224"),
]
CHARS = CHARS_V2 + NEW

ROLES = {
    "player": "Transferee BSIT student, the new intern (all buildings)",
    "marco": "Head of the IT Department and the player's mentor (IT Building; Defense Room)",
    "bea": "IT help-desk student assistant (IT Building, Day 1)",
    "dodong": "Lab technician who loves labeling things (IT Building)",
    "elena": "Networking 1 lecturer (IT Building, Instructor Building)",
    "tonyo": "Maintenance and cabling expert (BFPT Building)",
    "gil": "Campus security guard, partner in the Ghost hunt (Admin and Instructor Buildings)",
    "ping": "The campus cat that appears when a hint is requested",
    "liza": "Runs the BFPT food-processing labs (BFPT Building, Day 2)",
    "rowena": "BTLED instructor, addressing and subnetting (BTLED Building, Day 3)",
    "benjie": "Router technician (BTLED Building)",
    "jay": "BTLED student and math whiz (BTLED Building)",
    "cora": "The Registrar (Registrar Building, Day 4)",
    "vic": "The Registrar's IT officer (Registrar Building)",
    "alfonso": "Vice President for Administration (Admin Building, Day 5)",
    "grace": "Admin accounting head (Admin Building)",
    "jo": "Wireless contractor (Admin Building)",
    "marissa": "Networking 2 lecturer (Instructor Building, Day 6)",
    "isidro": "Senior network instructor who runs the final defense (Instructor Building)",
    "jessa": "Student technician (BFPT Sensor Control Room) - named in room headings only",
    "aileen": "Transport Room NPC (BTLED Building) - named in room headings only",
    "cesar": "Web administrator (BTLED Services Lab) - named in room headings only",
    "lito": "Student assistant (Registrar Records Room) - named in room headings only",
    "tomas": "ISP technician (Admin Mailroom) - named in room headings only",
}


# ------------------------------------------------------------------ previews
def font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def dusk(w, h):
    bg = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(bg)
    a, b = hx("#241f3a"), hx("#4b3f6b")
    for y in range(h):
        d.line([(0, y), (w, y)], fill=mix(a, b, y / max(1, h - 1)) + (255,))
    return bg


def tile(d, cx, cy, tw, th):
    pts = [(cx, cy - th // 2), (cx + tw // 2, cy), (cx, cy + th // 2), (cx - tw // 2, cy)]
    d.polygon(pts, fill=hx("#3a3358") + (255,), outline=hx("#5a4c80") + (255,))


def cast_preview(sheets, path, sc=3):
    cw, ch = 168, 232
    left, topm = 56, 54
    w, h = left + cw * len(CHARS), topm + ch * len(DIRS) + 8
    bg = dusk(w, h)
    d = ImageDraw.Draw(bg)
    f, sm = font(15), font(13)
    d.text((14, 14), "NetTrace: Campus Reboot - cast v2 (idle frame, 4 isometric directions)", fill=hx("#f0e6d2"), font=f)
    for r, dr in enumerate(DIRS):
        d.text((14, topm + r * ch + ch // 2), dr, fill=hx("#c9b9e8"), font=f)
        for i, c in enumerate(CHARS):
            cx = left + i * cw + cw // 2
            fy = topm + r * ch + ch - 38
            tile(d, cx, fy, 126, 62)
            fr = sheets[c["id"]].crop((0, r * H, W, r * H + H)).resize((W * sc, H * sc), Image.NEAREST)
            bg.alpha_composite(fr, (cx - W * sc // 2, fy - FEET[1] * sc + 3))
            if r == 0:
                t = c["name"].split(" (")[0]
                d.text((cx - d.textlength(t, font=sm) / 2, topm - 22), t, fill=hx("#f0e6d2"), font=sm)
    bg.convert("RGB").save(path)


def walk_gif(sheets, path, sc=2):
    cw, ch = 104, 150
    w, h = cw * len(CHARS), ch * len(DIRS)
    frames = []
    for k in range(WALK):
        bg = dusk(w, h)
        d = ImageDraw.Draw(bg)
        for r in range(len(DIRS)):
            for i, c in enumerate(CHARS):
                cx = i * cw + cw // 2
                fy = r * ch + ch - 30
                tile(d, cx, fy, 80, 40)
                fr = sheets[c["id"]].crop(((IDLE + k) * W, r * H, (IDLE + k + 1) * W, r * H + H)).resize((W * sc, H * sc), Image.NEAREST)
                bg.alpha_composite(fr, (cx - W * sc // 2, fy - FEET[1] * sc + 2))
        frames.append(bg.convert("RGB"))
    pal = frames[0].quantize(colors=220, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    q[0].save(path, save_all=True, append_images=q[1:], duration=120, loop=0)


def cast_preview2(sheets, chars, path, title, sc=3):
    cw, ch = 168, 232
    left, topm = 56, 54
    w, h = left + cw * len(chars), topm + ch * len(DIRS) + 8
    bg = dusk(w, h)
    d = ImageDraw.Draw(bg)
    f, sm = font(15), font(13)
    d.text((14, 14), title, fill=hx("#f0e6d2"), font=f)
    for r, dr in enumerate(DIRS):
        d.text((14, topm + r * ch + ch // 2), dr, fill=hx("#c9b9e8"), font=f)
        for i, c in enumerate(chars):
            cx = left + i * cw + cw // 2
            fy = topm + r * ch + ch - 38
            tile(d, cx, fy, 126, 62)
            fr = sheets[c["id"]].crop((0, r * H, W, r * H + H)).resize((W * sc, H * sc), Image.NEAREST)
            bg.alpha_composite(fr, (cx - W * sc // 2, fy - FEET[1] * sc + 3))
            if r == 0:
                t = c["name"].split(" (")[0]
                d.text((cx - d.textlength(t, font=sm) / 2, topm - 22), t, fill=hx("#f0e6d2"), font=sm)
    bg.convert("RGB").save(path)


def walk_gif2(sheets, path, sc=2):
    per = 8
    rows = [CHARS[i:i + per] for i in range(0, len(CHARS), per)]
    cw, ch = 104, 150
    w, h = cw * per, ch * len(rows)
    frames = []
    for k in range(WALK):
        bg = dusk(w, h)
        d = ImageDraw.Draw(bg)
        for r, row in enumerate(rows):
            for i, c in enumerate(row):
                cx = i * cw + cw // 2
                fy = r * ch + ch - 30
                tile(d, cx, fy, 80, 40)
                fr = sheets[c["id"]].crop(((IDLE + k) * W, 0, (IDLE + k + 1) * W, H)).resize((W * sc, H * sc), Image.NEAREST)
                bg.alpha_composite(fr, (cx - W * sc // 2, fy - FEET[1] * sc + 2))
        frames.append(bg.convert("RGB"))
    pal = frames[0].quantize(colors=220, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    q[0].save(path, save_all=True, append_images=q[1:], duration=120, loop=0)


def main(outdir):
    os.makedirs(outdir, exist_ok=True)
    sheets = {}
    for c in CHARS:
        sh = build_sheet(c)
        sheets[c["id"]] = sh
        sh.save(os.path.join(outdir, c["id"] + ".png"))
        with open(os.path.join(outdir, c["id"] + ".json"), "w") as f:
            json.dump(build_json(c), f, indent=2)
    groups = [("cast_preview_1_core.png", CHARS[0:8], "NetTrace cast v3 - part 1: Player, IT Building, BFPT, security, Ping"),
              ("cast_preview_2_staff.png", CHARS[8:16], "NetTrace cast v3 - part 2: BTLED, Registrar, Admin"),
              ("cast_preview_3_more.png", CHARS[16:24], "NetTrace cast v3 - part 3: Instructor Building and room-only NPCs")]
    for fn, chars, title in groups:
        cast_preview2(sheets, chars, os.path.join(outdir, fn), title)
    walk_gif2(sheets, os.path.join(outdir, "walk_preview.gif"))
    manifest = [{"id": c["id"], "name": c["name"], "role": ROLES.get(c["id"], ""),
                 "sheet": c["id"] + ".png", "json": c["id"] + ".json"} for c in CHARS]
    with open(os.path.join(outdir, "cast_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
    print("done:", ", ".join(sheets))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "out_v2")
