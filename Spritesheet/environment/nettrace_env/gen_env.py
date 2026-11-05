"""NetTrace: Campus Reboot - environment generator (props, buildings, campus, rooms, exports)."""
import json
import math
import os
import sys
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw

import envlib as E
from envlib import (Scene, hx, mix, ramp, tone, dk, lt, hn, GROUND, PROPS, lighting)

OUT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/nettrace_env"
os.makedirs(OUT, exist_ok=True)

WARM = (255, 214, 140)
SKY = (140, 200, 255)


def prop(name, sx=1, sy=1):
    def deco(fn):
        PROPS[name] = (fn, (sx, sy))
        return fn
    return deco


# ============================================================ props
@prop("desk", 2, 1)
def p_desk(sc, gx, gy, o):
    sx, sy = o.get("sx", 2), o.get("sy", 1)
    c = o.get("color", (160, 112, 80))
    for ex in (0.06, sx - 0.2):
        sc.box(gx + ex, gy + 0.1, 0.14, sy - 0.2, 18, 0, color=dk(c, 0.2))
    sc.box(gx + 0.02, gy + 0.04, sx - 0.04, sy - 0.08, 4, 18, color=c, tt=3.0)


@prop("chair", 1, 1)
def p_chair(sc, gx, gy, o):
    c = o.get("color", (70, 84, 128))
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 11, 5, 70)
    sc.box(gx + .43, gy + .43, .14, .14, 8, 0, color=(60, 60, 80), outline=False)
    sc.box(gx + .22, gy + .22, .56, .56, 4, 8, color=c)
    if o.get("back", True):
        if o.get("face", "SE") == "SE":
            sc.box(gx + .2, gy + .18, .56, .1, 14, 12, color=dk(c, .15))
        else:
            sc.box(gx + .18, gy + .2, .1, .56, 14, 12, color=dk(c, .15))


def screen(pl, u, v, w, h, kind="ui", col=(70, 150, 230)):
    pl.rect(u - 1, u + w + 1, v - 1, v + h + 1, (30, 30, 46))
    pl.rect(u, u + w, v, v + h, mix(col, (10, 14, 30), .6), True)
    for i in range(int(h) // 3):
        ww = 3 + int(hn(u, i, int(v)) * (w - 6))
        pl.rect(u + 2, u + 2 + ww, v + h - 3 - i * 3, v + h - 2 - i * 3, mix(col, (255, 255, 255), .3 + .4 * hn(i, u)), True)
    if kind == "bad":
        pl.rect(u + w / 2 - 2, u + w / 2 + 2, v + 3, v + h - 3, (230, 70, 70), True)


@prop("pc", 1, 1)
def p_pc(sc, gx, gy, o):
    z = o.get("z", 0)
    face = o.get("face", "L")
    col = o.get("col", (70, 150, 230))
    kind = o.get("kind", "ui")
    sc.box(gx + .38, gy + .38, .24, .24, 3, z, color=(52, 54, 72), outline=False)
    if face == "L":
        sc.box(gx + .12, gy + .4, .76, .12, 15, z + 3, color=(58, 60, 82))
        screen(sc.planeL(gx + .12, gy + .52, z + 3), 3, 2, 21 * 1.6 / 1.6, 11, kind, col)
        sc.box(gx + .2, gy + .62, .6, .22, 1.5, z, color=(160, 166, 188), outline=False)
    else:
        sc.box(gx + .4, gy + .12, .12, .76, 15, z + 3, color=(58, 60, 82))
        screen(sc.planeR(gx + .52, gy + .88, z + 3), 3, 2, 21, 11, kind, col)
        sc.box(gx + .62, gy + .2, .22, .6, 1.5, z, color=(160, 166, 188), outline=False)


# ---- networking devices: each kind has its own colour, shape and label so they read at a glance
DEV = {"sw": ((52, 118, 196), "SW"), "rt": ((232, 128, 52), "RT"), "fw": ((176, 50, 58), "FW"),
       "srv": ((52, 56, 78), ""), "pp": ((150, 158, 178), "PP")}


def put_text(sc, x, y, s, c, emit=False):
    for i, ch in enumerate(s):
        for r, row in enumerate(E.FONT.get(ch.upper(), E.FONT[" "])):
            for cc, bit in enumerate(row):
                if bit == "1":
                    sc.setpx(int(x + i * 4 + cc), int(y + r), c, emit)


def dev_face(pl, kind, u, v, w, h, label=None, on=True, down=False):
    c, lab = DEV[kind]
    if label is None:
        label = lab
    pl.rect(u, u + w, v, v + h, dk(c, .4))
    pl.rect(u + 1, u + w - 1, v + 1, v + h - 1, c)
    pl.rect(u + 1, u + w - 1, v + h - 2, v + h - 1, lt(c, .35))
    big = h >= 10
    x = u + 3
    if kind == "fw":
        for i, (dx, hh) in enumerate([(0, 3), (1, 5), (2, 4)]):
            pl.rect(x + dx, x + dx + 1, v + 2, v + 2 + hh, (255, 214, 70) if hh > 3 else (255, 140, 50), on)
        x += 5
    if label:
        tw = E.text_w(label)
        if big:
            pl.rect(x - 1, x + tw + 1, v + 2, v + 9, (240, 240, 250))
            pl.text(x, v + 3, label, (40, 40, 70))
        else:
            pl.text(x, v + 1, label, (250, 244, 232))
        x += tw + 3
    pitch = 4 if big else 3
    ph = 4 if big else 3
    py = v + (2 if big else 1)
    if kind in ("sw", "rt", "fw", "pp"):
        n = max(0, (u + w - 2 - x) // pitch)
        for i in range(n):
            px = x + i * pitch
            if kind == "pp":
                pl.rect(px, px + 2, py, py + ph, (40, 42, 58))
                pl.rect(px, px + 2, py + ph, py + ph + 1, [(230, 80, 80), (90, 200, 120), (90, 150, 240), (240, 200, 80)][i % 4])
                continue
            pc = (24, 24, 36)
            if kind == "rt":
                pc = (255, 214, 70) if i == 0 else (90, 170, 255)
            pl.rect(px, px + 2, py, py + ph, pc, kind == "rt" and on)
            led = (255, 80, 70) if (down and i % 3 == 0) else ((110, 255, 150) if hn(i, u, v) > .2 else (70, 90, 80))
            pl.rect(px, px + 1, py + ph, py + ph + 1, led if on else (60, 70, 70), on)
    elif kind == "srv":
        for i in range(3):
            pl.rect(x + i * 6, x + i * 6 + 5, v + 1, v + h - 2, (150, 156, 180))
            pl.rect(x + i * 6, x + i * 6 + 1, v + h - 3, v + h - 2, (110, 255, 150) if on else (70, 80, 80), on)


@prop("switch", 2, 1)
def p_switch(sc, gx, gy, o):
    z = o.get("z", 0)
    sx = o.get("sx", 2)
    sc.box(gx + .06, gy + .22, sx - .12, .62, 11, z, color=DEV["sw"][0], tt=3.0)
    dev_face(sc.planeL(gx + .06, gy + .84, z), "sw", 1, 1, int((sx - .12) * 32) - 2, 9, "SWITCH", down=o.get("down", False))


@prop("router", 2, 1)
def p_router(sc, gx, gy, o):
    z = o.get("z", 0)
    sx = o.get("sx", 2)
    sc.box(gx + .2, gy + .24, sx - .4, .6, 12, z, color=DEV["rt"][0], tt=3.0)
    for ax in (gx + .35, gx + sx - .55):
        x, y = sc.P(ax, gy + .35, z + 12)
        for i in range(20):
            sc.setpx(int(x - i // 8), int(y - i), (48, 50, 70))
            sc.setpx(int(x - i // 8 + 1), int(y - i), (96, 100, 128))
        sc.setpx(int(x - 2), int(y - 20), (120, 255, 160), True)
    dev_face(sc.planeL(gx + .2, gy + .84, z), "rt", 1, 1, int((sx - .4) * 32) - 2, 10, "ROUTER", down=o.get("down", False))


@prop("firewall", 2, 1)
def p_firewall(sc, gx, gy, o):
    z = o.get("z", 0)
    sc.box(gx + .2, gy + .24, 1.6, .6, 12, z, color=DEV["fw"][0], tt=3.0)
    dev_face(sc.planeL(gx + .2, gy + .84, z), "fw", 1, 1, 49, 10, "FIREWALL")


@prop("patch", 2, 1)
def p_patch(sc, gx, gy, o):
    z = o.get("z", 0)
    sc.box(gx + .1, gy + .3, 1.8, .5, 9, z, color=DEV["pp"][0], tt=3.0)
    pl = sc.planeL(gx + .1, gy + .8, z)
    pl.rect(0, 57, 0, 9, dk(DEV["pp"][0], .4))
    pl.rect(1, 56, 1, 8, DEV["pp"][0])
    for r in range(2):
        for i in range(12):
            pl.rect(3 + i * 4 + r * 0, 5 + i * 4, 1 + r * 3, 3 + r * 3, (36, 38, 52))
            pl.rect(3 + i * 4, 5 + i * 4, 3 + r * 3, 4 + r * 3 - (1 if r else 0), [(230, 80, 80), (90, 200, 120), (90, 150, 240), (240, 200, 80)][(i + r) % 4])


@prop("ap", 1, 1)
def p_ap(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5, o.get("z", 0))
    sc.shadow_ellipse(px, py, 9, 4, 70)
    for y in range(30):
        sc.setpx(int(px), int(py - y), (70, 72, 96))
    sc.blob(px, py - 32, 12, 5, (236, 238, 248), 1.1)
    sc.blob(px, py - 33, 8, 3, (190, 196, 222), 1.0, rim=False)
    sc.setpx(int(px), int(py - 33), (120, 255, 160), True)
    for k, r in enumerate((6, 10, 14)):
        for a in range(-50, 51, 6):
            sc.setpx(int(px + r * math.sin(math.radians(a))), int(py - 38 - r * math.cos(math.radians(a)) * .9),
                     (110, 200, 255), True)
    put_text(sc, px - 4, py - 22, "AP", (250, 244, 232))


@prop("rack", 1, 1)
def p_rack(sc, gx, gy, o):
    h = o.get("h", 88)
    c = (46, 50, 76)
    sc.box(gx + .05, gy + .05, .9, .9, h, 0, color=c, tt=2.4)
    pl = sc.planeL(gx + .05, gy + .95, 0)
    pr = sc.planeR(gx + .95, gy + .95, 0)
    units = o.get("units", [])
    on = not o.get("dark")
    n = int((h - 11) / 8)
    pl.rect(2, 27, 1, h - 1, (26, 28, 44))
    for i in range(n):
        v = 3 + i * 8
        k = units[i] if i < len(units) else None
        if k:
            dev_face(pl, k, 3, v, 23, 7, None, on, down=o.get("down", False) and k == "sw")
        else:
            pl.rect(3, 26, v + 3, v + 4, (34, 36, 56))
    if o.get("plate"):
        pl.rect(3, 26, h - 9, h - 2, (240, 240, 250))
        pl.text(5, h - 8, o["plate"][:5], (40, 40, 70))
    for i in range(1, n):
        pr.rect(3, 24, i * 8, i * 8 + 1, (30, 32, 52))


@prop("counter", 3, 1)
def p_counter(sc, gx, gy, o):
    sx, sy = o.get("sx", 3), o.get("sy", 1)
    c = (172, 120, 84)
    sc.box(gx, gy, sx, sy, 28, 0, color=dk(c, .18), tl=1.4)
    sc.box(gx - .03, gy - .03, sx + .06, sy + .06, 4, 28, color=lt(c, .25), tt=3.0)
    pl = sc.planeL(gx, gy + sy, 0)
    for i in range(int(sx)):
        pl.rect(i * 32 + 6, i * 32 + 26, 4, 22, dk(c, .3))
        pl.rect(i * 32 + 7, i * 32 + 25, 5, 21, dk(c, .05))
    if o.get("label"):
        pl.rect(30, 66, 10, 20, (232, 224, 200))
        pl.text(32, 12, o["label"][:8], (60, 50, 70))


@prop("bench", 2, 1)
def p_bench(sc, gx, gy, o):
    sx, sy = o.get("sx", 2), o.get("sy", 1)
    c = o.get("color", (84, 98, 140))
    sc.box(gx + .1, gy + .25, sx - .2, sy - .5, 6, 10, color=c)
    for ex in (.15, sx - .3):
        sc.box(gx + ex, gy + .3, .12, sy - .6, 10, 0, color=(52, 54, 76), outline=False)


@prop("plant", 1, 1)
def p_plant(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 11, 5, 70)
    sc.box(gx + .3, gy + .3, .4, .4, 11, 0, color=(176, 104, 84))
    for i, (dx, dy, r) in enumerate([(-5, -22, 7), (5, -25, 7), (0, -31, 7), (-8, -16, 5), (8, -17, 5)]):
        sc.blob(px + dx, py + dy, r + 1, r, (74 + i * 6, 140 - i * 4, 82), 1.0)


@prop("cabinet", 1, 1)
def p_cabinet(sc, gx, gy, o):
    c = o.get("color", (130, 134, 160))
    sc.box(gx + .08, gy + .1, .84, .8, 52, 0, color=c)
    pl = sc.planeL(gx + .08, gy + .9, 0)
    pl.rect(2, 25, 4, 49, dk(c, .25))
    pl.rect(3, 24, 5, 48, dk(c, .08))
    pl.rect(3, 24, 26, 27, dk(c, .35))
    pl.rect(12, 16, 36, 38, (230, 230, 240))
    pl.rect(12, 16, 14, 16, (230, 230, 240))


@prop("crate", 1, 1)
def p_crate(sc, gx, gy, o):
    c = (176, 138, 96)
    sc.box(gx + .1, gy + .1, .8, .8, 20, o.get("z", 0), color=c)
    pl = sc.planeL(gx + .1, gy + .9, o.get("z", 0))
    pl.rect(2, 24, 8, 9, dk(c, .3))
    pl.rect(2, 24, 15, 16, dk(c, .3))
    if o.get("label"):
        pl.rect(4, 22, 3, 8, (236, 230, 206))
        pl.text(5, 3, o["label"][:4], (150, 50, 50))


@prop("printer", 1, 1)
def p_printer(sc, gx, gy, o):
    z = o.get("z", 0)
    sc.box(gx + .15, gy + .2, .7, .6, 9, z, color=(214, 214, 228))
    sc.box(gx + .2, gy + .25, .6, .5, 2, z + 9, color=(180, 184, 204), outline=False)
    pl = sc.planeL(gx + .15, gy + .8, z)
    pl.rect(3, 19, 3, 5, (40, 44, 60))
    pl.rect(16, 18, 6, 7, (120, 255, 150), True)


@prop("ac", 1, 1)
def p_ac(sc, gx, gy, o):
    sc.box(gx + .05, gy + .1, .9, .8, 40, 0, color=(206, 208, 224))
    pl = sc.planeL(gx + .05, gy + .9, 0)
    for i in range(6):
        pl.rect(4, 24, 6 + i * 5, 8 + i * 5, (110, 116, 140))
    pl.rect(20, 22, 36, 37, (255, 150, 90), True)


@prop("ups", 1, 1)
def p_ups(sc, gx, gy, o):
    sc.box(gx + .15, gy + .15, .7, .7, 26, 0, color=(52, 56, 84))
    pl = sc.planeL(gx + .15, gy + .85, 0)
    pl.rect(3, 19, 14, 20, (30, 32, 50))
    pl.rect(4, 14, 15, 19, (110, 255, 150), True)
    pl.rect(16, 18, 6, 8, (255, 190, 90), True)


@prop("coffee", 1, 1)
def p_coffee(sc, gx, gy, o):
    z = o.get("z", 0)
    sc.box(gx + .3, gy + .3, .4, .4, 12, z, color=(190, 70, 70))
    sc.box(gx + .4, gy + .4, .2, .2, 4, z + 12, color=(240, 240, 250), outline=False)
    pl = sc.planeL(gx + .3, gy + .7, z)
    pl.rect(7, 11, 3, 5, (255, 190, 90), True)


@prop("cart", 1, 1)
def p_cart(sc, gx, gy, o):
    sc.box(gx + .15, gy + .15, .7, .7, 2, 6, color=(150, 156, 178))
    sc.box(gx + .15, gy + .15, .7, .7, 2, 18, color=(150, 156, 178))
    for ex, ey in ((.15, .15), (.78, .15), (.15, .78), (.78, .78)):
        sc.box(gx + ex, gy + ey, .07, .07, 20, 0, color=(110, 116, 140), outline=False)
    sc.box(gx + .25, gy + .25, .3, .3, 5, 20, color=(200, 90, 90), outline=False)
    sc.box(gx + .55, gy + .4, .25, .3, 4, 8, color=(90, 120, 190), outline=False)


@prop("server_unit", 1, 1)
def p_server_unit(sc, gx, gy, o):
    z = o.get("z", 0)
    sc.box(gx + .1, gy + .2, .8, .6, 14, z, color=(60, 64, 94))
    pl = sc.planeL(gx + .1, gy + .8, z)
    pl.rect(2, 22, 6, 8, (28, 30, 46))
    pl.rect(3, 6, 10, 11, (110, 255, 150), True)
    pl.rect(8, 11, 10, 11, (255, 190, 90), True)


@prop("trash", 1, 1)
def p_trash(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 9, 4, 70)
    sc.box(gx + .3, gy + .3, .4, .4, 14, 0, color=(84, 120, 110))


@prop("tree", 1, 1)
def p_tree(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    s = o.get("s", 1.0)
    sc.shadow_ellipse(px + 14, py + 2, 26 * s, 8 * s, 75)
    trunk = (112, 78, 66)
    for y in range(int(46 * s)):
        w = 4 + (3 if y < 8 else 0)
        for x in range(-w // 2, w // 2 + 1):
            sc.setpx(int(px + x), int(py - y), tone(ramp(trunk), 2 + (-0.5 if x < 0 else 0.6) + (hn(x, y) - .5) * .5))
    seed = int(gx * 7 + gy * 13)
    lean = o.get("lean", 0)
    cols = [(60, 112, 82), (72, 126, 84), (86, 138, 82), (66, 120, 90)]
    spots = [(-14, -46, 18, 14), (14, -46, 18, 14), (0, -58, 20, 16), (-8, -72, 15, 12), (10, -70, 14, 11),
             (0, -86, 12, 9)]
    for i, (dx, dy, rx, ry) in enumerate(spots):
        sc.blob(px + (dx + lean * -dy / 30) * s, py + dy * s, rx * s, ry * s, cols[(i + seed) % 4], 1.15)


@prop("bush", 1, 1)
def p_bush(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .6)
    sc.shadow_ellipse(px + 6, py + 1, 16, 5, 70)
    for i, (dx, dy, r) in enumerate([(-8, -8, 9), (6, -9, 10), (-1, -15, 9)]):
        sc.blob(px + dx, py + dy, r, r * .8, (70 + i * 8, 126, 82), 1.1)


@prop("lamp", 1, 1)
def p_lamp(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 7, 3, 70)
    for y in range(58):
        for x in (-1, 0):
            sc.setpx(int(px + x), int(py - y), (46, 48, 68) if x == 0 else (80, 84, 108))
    for x in range(-5, 6):
        sc.setpx(int(px + x), int(py - 59), (46, 48, 68))
    for x in range(-4, 5):
        for y in (60, 61):
            sc.setpx(int(px + x), int(py - y), (255, 236, 170), True)
    on = o.get("on", True)
    if on:
        sc.lights.append((px, py - 60, 54, (255, 190, 100), .5))


@prop("bench_o", 2, 1)
def p_bench_o(sc, gx, gy, o):
    c = (150, 104, 74)
    sc.box(gx + .1, gy + .3, 1.8, .4, 5, 10, color=c)
    sc.box(gx + .1, gy + .22, 1.8, .1, 10, 12, color=dk(c, .1))
    for ex in (.2, 1.6):
        sc.box(gx + ex, gy + .35, .1, .3, 10, 0, color=(54, 56, 78), outline=False)


@prop("branch", 2, 1)
def p_branch(sc, gx, gy, o):
    px, py = sc.P(gx + 1, gy + .5)
    sc.shadow_ellipse(px + 4, py + 2, 28, 6, 60)
    c = (108, 78, 62)
    for i in range(-30, 31):
        y = py - 3 + int(i * .3) - int(2 * math.sin(i * .15))
        for k in range(3):
            sc.setpx(int(px + i), y - k, tone(ramp(c), 1.4 + k * .8))
    for i, (dx, dy) in enumerate([(-18, -7), (-5, -8), (10, -5), (20, -3), (-26, -2)]):
        sc.blob(px + dx, py + dy, 7, 4, (74 + i * 6, 122, 76), 1.0)
    for i in range(4):
        sc.setpx(int(px - 12 + i * 4), int(py - 6 - (i % 2)), (150, 98, 60))


@prop("wetsign", 1, 1)
def p_wetsign(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 8, 3, 60)
    for y in range(22):
        w = 2 + y // 3
        for x in range(-w, w + 1):
            c = (255, 214, 70) if x > -w else (200, 160, 40)
            if y < 21:
                sc.setpx(int(px + x), int(py - y), tone(ramp((244, 200, 60)), 2.2 + (0.5 if x < 0 else -0.4)))
    for i in range(5):
        sc.setpx(int(px - 2 + i), int(py - 12 + (i % 2)), (60, 50, 90))
    sc.setpx(int(px), int(py - 8), (60, 50, 90))


@prop("flag", 1, 1)
def p_flag(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 7, 3, 60)
    for y in range(120):
        sc.setpx(int(px), int(py - y), (200, 202, 220))
    sc.blob(px, py - 122, 3, 3, (240, 214, 120), 1.0)
    for y in range(100, 118):
        for x in range(1, 22):
            wv = int(math.sin(x * .45) * 1.5)
            c = (70, 100, 190) if y > 108 else (200, 70, 80)
            sc.setpx(int(px + x), int(py - y + wv), tone(ramp(c), 2.2 - 0.5 * ((x % 8) > 4)))


@prop("banner", 2, 1)
def p_banner(sc, gx, gy, o):
    """Torn banner lying on the ground."""
    px, py = sc.P(gx + 1, gy + .5)
    for x in range(-24, 25):
        for y in range(-5, 6):
            if abs(y) <= 5 - abs(x) // 10 and hn(x, y, 3) > .12 + (0.5 if abs(x) > 20 else 0):
                c = (214, 84, 96) if y > -2 else (240, 224, 190)
                sc.setpx(int(px + x), int(py + y + int(x * .25)), tone(ramp(c), 2.0 + (hn(x, y) - .5)))
    for i in range(7):
        sc.setpx(int(px - 24 + i * 8), int(py - 8), (240, 224, 190))


@prop("cone", 1, 1)
def p_cone(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 8, 3, 60)
    for y in range(16):
        w = 6 - y * 6 // 17
        for x in range(-w, w + 1):
            c = (255, 255, 255) if y in (6, 7, 8) else (244, 120, 50)
            sc.setpx(int(px + x), int(py - y), tone(ramp(c), 2 + (0.6 if x < 0 else -0.3)))


@prop("crate_big", 2, 1)
def p_crate_big(sc, gx, gy, o):
    p_crate(sc, gx, gy, {"label": o.get("label", "")})
    p_crate(sc, gx + 1, gy, {"label": o.get("label", "")})


@prop("table", 2, 1)
def p_table(sc, gx, gy, o):
    sx, sy = o.get("sx", 2), o.get("sy", 1)
    c = (150, 150, 176)
    sc.box(gx + .1, gy + .1, sx - .2, sy - .2, 3, 20, color=lt(c, .1), tt=3.0)
    for ex, ey in ((.12, .12), (sx - .24, .12), (.12, sy - .24), (sx - .24, sy - .24)):
        sc.box(gx + ex, gy + ey, .1, .1, 20, 0, color=dk(c, .3), outline=False)


@prop("projector", 1, 1)
def p_projector(sc, gx, gy, o):
    z = o.get("z", 0)
    sc.box(gx + .25, gy + .25, .5, .5, 7, z, color=(224, 224, 238))
    sc.box(gx + .55, gy + .62, .12, .1, 4, z + 3, color=(40, 40, 60), outline=False)


@prop("whiteboard_stand", 2, 1)
def p_ws(sc, gx, gy, o):
    sc.box(gx + .2, gy + .4, .1, .1, 50, 0, color=(110, 116, 140), outline=False)
    sc.box(gx + 1.7, gy + .4, .1, .1, 50, 0, color=(110, 116, 140), outline=False)
    sc.box(gx + .1, gy + .35, 1.8, .1, 34, 16, color=(236, 238, 248))


@prop("cable_roll", 1, 1)
def p_cable_roll(sc, gx, gy, o):
    px, py = sc.P(gx + .5, gy + .5)
    sc.shadow_ellipse(px, py, 8, 3, 60)
    for r in range(8, 3, -1):
        sc.blob(px, py - 5, r, r * .5, (60, 110, 190) if r % 2 else (50, 90, 170), 1.0, rim=False)
    sc.blob(px, py - 6, 3, 1.5, (24, 24, 40), 1.0, rim=False)


@prop("console_desk", 3, 1)
def p_console_desk(sc, gx, gy, o):
    p_desk(sc, gx, gy, {"sx": 3, "sy": 1, "color": (96, 100, 132)})


# ------------------------------------------------------------ floor cables (ground layer)
def floor_cable(sc, pts, col=(60, 140, 230), z=0, w=2):
    path = [sc.P(x, y, z) for x, y in pts]
    for i in range(len(path) - 1):
        sc.d.line([path[i], path[i + 1]], fill=dk(col, .45) + (255,), width=w + 1)
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]
        sc.d.line([(a[0], a[1] - 1), (b[0], b[1] - 1)], fill=col + (255,), width=w)


# ============================================================ wall decals
def window(pl, u, v, w, h, lit=False, taped=False):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (60, 56, 88))
    for i in range(h):
        t = i / max(1, h - 1)
        c = mix((255, 216, 150), (255, 170, 100), t) if lit else mix((150, 176, 214), (92, 108, 160), t)
        pl.rect(u, u + w, v + h - 1 - i, v + h - i, c, lit)
    for i in range(min(w, h) // 2):
        if not lit:
            pl.px(u + 2 + i, v + h - 3 - i, (214, 230, 250))
    pl.rect(u + w // 2, u + w // 2 + 1, v, v + h, (60, 56, 88))
    pl.rect(u, u + w, v + h // 2, v + h // 2 + 1, (60, 56, 88))
    if taped:
        tc = (232, 224, 196)
        pl.line(u, v, u + w, v + h, tc)
        pl.line(u + 1, v, u + w + 1, v + h, tc)
        pl.line(u, v + h, u + w, v, tc)
        pl.line(u + 1, v + h, u + w + 1, v, tc)


def door(pl, u, v, w, h, c=(120, 80, 72), glass=True, label=None):
    pl.rect(u - 2, u + w + 2, v, v + h + 2, (50, 44, 70))
    for i in range(h):
        pl.rect(u, u + w, v + i, v + i + 1, tone(ramp(c), 2.0 + (0.3 if i > h * .6 else 0) + (hn(i, int(u)) - .5) * .2))
    if glass:
        pl.rect(u + 4, u + w - 4, v + h - 26, v + h - 6, (160, 190, 224))
        pl.rect(u + 4, u + w // 2 - 1, v + h - 26, v + h - 6, (190, 214, 240))
    pl.rect(u + w - 5, u + w - 3, v + h // 2 - 2, v + h // 2 + 3, (240, 214, 120))
    if label:
        pl.rect(u + 4, u + w - 4, v + h - 36, v + h - 30, (230, 224, 200))
        pl.text(u + 6, v + h - 35, label[:6], (60, 50, 80))


def board_osi(pl, u, v, w=60, h=62):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (90, 70, 70))
    pl.rect(u, u + w, v, v + h, (240, 238, 232))
    labels = [("7 APP", (214, 84, 96)), ("6 PRES", (230, 140, 80)), ("5 SESS", (236, 200, 90)),
              ("4 TRANS", (110, 190, 100)), ("3 NET", (80, 170, 200)), ("2 LINK", (96, 120, 214)),
              ("1 PHYS", (150, 100, 200))]
    for i, (t, c) in enumerate(labels):
        y = v + h - 8 - i * 8
        pl.rect(u + 3, u + w - 3, y, y + 7, c)
        pl.text(u + 5, y + 1, t, (255, 255, 255))


def board_topo(pl, u, v, w=64, h=44):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (90, 70, 70))
    pl.rect(u, u + w, v, v + h, (240, 238, 232))
    nodes = [(8, 8), (8, 28), (32, 18), (56, 8), (56, 28)]
    for a, b in ((0, 2), (1, 2), (2, 3), (2, 4)):
        pl.line(u + nodes[a][0] + 3, v + nodes[a][1] + 3, u + nodes[b][0] + 3, v + nodes[b][1] + 3, (60, 70, 120))
    for i, (x, y) in enumerate(nodes):
        c = (96, 120, 214) if i == 2 else (110, 190, 100)
        pl.rect(u + x - 1, u + x + 7, v + y - 1, v + y + 7, c)
        pl.rect(u + x + 1, u + x + 5, v + y + 1, v + y + 5, (255, 255, 255))
    pl.text(u + 3, v + h - 7, "TOPO", (60, 50, 80))


def board_status(pl, u, v, w=56, h=40, down=True):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (40, 40, 60))
    pl.rect(u, u + w, v, v + h, (20, 24, 40), True)
    pl.text(u + 3, v + h - 8, "STATUS", (200, 220, 255), 1, True)
    for i, n in enumerate(["IT", "LAB", "SRV", "NOC"]):
        y = v + h - 16 - i * 7
        pl.text(u + 3, y, n, (180, 190, 220), 1, True)
        c = (255, 80, 70) if down or i == 3 else (110, 255, 150)
        pl.rect(u + w - 12, u + w - 6, y, y + 5, c, True)


def board_notice(pl, u, v, w=56, h=40):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (110, 78, 60))
    pl.rect(u, u + w, v, v + h, (190, 150, 106))
    for i, (x, y, ww, hh, c) in enumerate([(4, 20, 16, 16, (250, 250, 240)), (24, 18, 14, 18, (255, 240, 150)),
                                           (40, 22, 12, 14, (180, 220, 250)), (8, 2, 14, 14, (250, 190, 190)),
                                           (28, 4, 20, 12, (250, 250, 240))]):
        pl.rect(u + x, u + x + ww, v + y, v + y + hh, c)
        for k in range(3):
            pl.rect(u + x + 2, u + x + ww - 2, v + y + hh - 4 - k * 4, v + y + hh - 3 - k * 4, (150, 150, 160))
        pl.px(u + x + ww // 2, v + y + hh - 1, (220, 60, 60))


def board_poster(pl, u, v, w=34, h=44, c=(86, 130, 214), title="NET"):
    pl.rect(u - 1, u + w + 1, v - 1, v + h + 1, (60, 50, 80))
    pl.rect(u, u + w, v, v + h, c)
    pl.rect(u + 4, u + w - 4, v + 18, v + h - 4, lt(c, .4))
    pl.blob(0, 0, 1, 1, c) if False else None
    pl.text(u + 4, v + 6, title[:6], (255, 255, 255))
    pl.rect(u + 4, u + w - 4, v + 2, v + 3, (255, 255, 255))


def board_cli(pl, u, v, w=64, h=42):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (40, 40, 58))
    pl.rect(u, u + w, v, v + h, (8, 14, 18), True)
    for i, t in enumerate(["> IPCONFIG", "> PING 10.0.0.1", "> TRACERT", "> _"]):
        pl.text(u + 3, v + h - 9 - i * 8, t, (110, 255, 150), 1, True)


def board_map(pl, u, v, w=56, h=40):
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (90, 70, 70))
    pl.rect(u, u + w, v, v + h, (200, 216, 190))
    pl.rect(u, u + w, v + 16, v + 22, (130, 130, 150))
    for i in range(3):
        pl.rect(u + 5 + i * 17, u + 15 + i * 17, v + 26, v + 36, (150, 120, 130))
        pl.rect(u + 5 + i * 17, u + 15 + i * 17, v + 4, v + 14, (150, 120, 130))
    pl.rect(u + 6, u + 8, v + 28, v + 30, (255, 80, 70))


def monitor_wall(pl, u, v, cols=4, rows=2, w=26, h=16, down=True):
    pl.rect(u - 3, u + cols * (w + 3) + 1, v - 3, v + rows * (h + 3) + 1, (36, 36, 54))
    for r in range(rows):
        for c in range(cols):
            col = (255, 90, 80) if (down and (r + c) % 3 != 1) else (80, 170, 255)
            screen(pl, u + c * (w + 3), v + r * (h + 3), w, h, "ui", col)


def clock(pl, u, v, r=8):
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            d = math.hypot(x, y)
            if d <= r:
                pl.px(u + x, v + y, (60, 50, 80) if d > r - 1.5 else (246, 242, 230))
    pl.px(u, v, (60, 50, 80))
    pl.line(u, v, u, v + r - 3, (60, 50, 80))
    pl.line(u, v, u + 3, v, (60, 50, 80))


def sign_plate(pl, u, v, text, c=(230, 224, 200), tc=(60, 50, 90), scale=1):
    w = E.text_w(text, scale) + 6
    pl.rect(u - 1, u + w + 1, v - 1, v + 5 * scale + 5, dk(c, .5))
    pl.rect(u, u + w, v, v + 5 * scale + 4, c)
    pl.text(u + 3, v + 2, text, tc, scale)
    return w


# ============================================================ buildings
STYLES = {
    "IT": dict(color=(92, 108, 156), trim=(54, 66, 112), name="IT BUILDING", extra="antenna"),
    "BFPT": dict(color=(222, 206, 170), trim=(80, 142, 100), name="BFPT", extra="stack"),
    "BTLED": dict(color=(176, 96, 88), trim=(90, 58, 70), name="BTLED", extra="plain"),
    "REG": dict(color=(212, 180, 134), trim=(130, 90, 70), name="REGISTRAR", extra="plain"),
    "ADMIN": dict(color=(204, 206, 222), trim=(86, 96, 140), name="ADMIN", extra="flag"),
    "INSTR": dict(color=(78, 150, 160), trim=(40, 84, 104), name="INSTRUCTORS", extra="dish"),
}
FH, PL, ROOF = 72, 6, 5
LIT_WIN = {"IT": {(0, 2), (1, 1), (3, 0), (4, 1)}, "BFPT": {(1, 0), (3, 1)}, "BTLED": {(0, 0), (2, 1), (4, 0)},
           "REG": {(2, 0), (4, 1)}, "ADMIN": {(0, 1), (1, 0), (3, 0)}, "INSTR": {(1, 1), (2, 0), (3, 1), (4, 0)}}


def draw_building(sc, bx, by, key, face):
    S = STYLES[key]
    c, trim = S["color"], S["trim"]
    H = PL + FH * 2
    sc.shade_poly([sc.P(bx + 5, by), sc.P(bx + 5, by + 5), sc.P(bx + 8.2, by + 5), sc.P(bx + 8.2, by)], 62)
    sc.box(bx - .08, by - .08, 5.16, 5.16, PL, 0, color=dk(c, .25), tt=2.4)

    def pat_l(u, v):
        dt = 0.0
        if abs(v - (PL + FH)) < 3 or v < PL + 4:
            return (-0.6, trim)
        return (dt + ((int(u) // 8 + int(v) // 6) % 2) * 0.04, None)

    sc.box(bx, by, 5, 5, H, PL, color=c, pl=pat_l, pr=pat_l)
    lit = LIT_WIN[key]
    for side, plane in (("L", sc.planeL(bx, by + 5, PL)), ("R", sc.planeR(bx + 5, by + 5, PL))):
        for fl in range(2):
            for k in range(5):
                if side == face and k == 2 and fl == 0:
                    continue
                if side == face and k == 2 and fl == 1:
                    pass
                seed = (k, fl) if side == "L" else (k + 7, fl)
                taped = hn(k, fl, 77 + (side == "R")) > .74
                window(plane, 8 + k * 32, 22 + fl * FH, 16, 28, lit=((k, fl) in lit and side == "R") or ((k, fl) in lit and side == "L"), taped=taped)
        pl = plane
        pl.rect(0, 160, FH - 3, FH, trim)  # floor band
        pl.rect(0, 160, 0, 3, trim)
    # door
    dp = sc.planeL(bx, by + 5, PL) if face == "L" else sc.planeR(bx + 5, by + 5, PL)
    door(dp, 66, 0, 28, 62, (118, 80, 76))
    # sign above door
    w = E.text_w(S["name"], 2)
    sign_u = 80 - w // 2 - 3
    dp.rect(sign_u - 1, sign_u + w + 7, 76, 90, dk(trim, .4))
    dp.rect(sign_u, sign_u + w + 6, 77, 89, trim)
    dp.text(sign_u + 3, 79, S["name"], (250, 236, 200), 2, True)
    # awning over door (torn)
    aw = (178, 78, 84) if key in ("BFPT", "REG") else (84, 98, 150)
    if face == "L":
        sc.box(bx + 1.7, by + 5, 1.6, .5, 3, PL + 63, color=aw)
    else:
        sc.box(bx + 5, by + 1.7, .5, 1.6, 3, PL + 63, color=aw)
    # roof slab
    sc.box(bx - .12, by - .12, 5.24, 5.24, ROOF, PL + H, color=dk(c, .1), tt=2.8)
    z = PL + H + ROOF
    P = sc.P
    ex = S["extra"]
    if ex in ("antenna", "dish"):
        for dx, h in ((1.0, 40), (1.5, 28)):
            x, y = P(bx + dx + .5, by + 1, z)
            for i in range(h):
                sc.setpx(int(x), int(y - i), (60, 62, 84))
            for i in range(-4, 5):
                sc.setpx(int(x + i), int(y - h), (60, 62, 84))
            sc.setpx(int(x), int(y - h - 1), (255, 90, 80), True)
        x, y = P(bx + 3.6, by + 3.2, z)
        sc.blob(x, y - 16, 15, 11, (226, 228, 240), 1.2)
        sc.blob(x + 2, y - 15, 11, 7, (156, 160, 190), 1.0, rim=False)
        for i in range(12):
            sc.setpx(int(x), int(y - i), (90, 92, 112))
    if ex == "stack":
        x, y = P(bx + 3.2, by + 2.2, z)
        for yy in range(34):
            for xx in range(-6, 7):
                sc.setpx(int(x + xx), int(y - yy), tone(ramp((190, 150, 130)), 2 + (xx / 12) * -1.4 + (hn(xx, yy) - .5) * .3))
        sc.blob(x, y - 35, 8, 3, (96, 70, 80), 1.0, rim=False)
        sc.box(bx + 1, by + 1.2, 1.2, 1.0, 8, z, color=(150, 156, 176))
    if ex == "flag":
        sc.box(bx + 2, by + 2, 1, 1, 12, z, color=dk(c, .2))
    if key in ("INSTR",):
        sc.box(bx + .8, by + 3.2, 1.6, 1.4, 2, z, color=(60, 120, 190), outline=False)  # tarp
        sc.box(bx + .8, by + 3.2, .2, 1.4, 5, z, color=(60, 120, 190), outline=False)


def building_fp(bx, by):
    return (bx, by, bx + 5, by + 5)


# ============================================================ campus
GW, GH = 26, 22
BLDG = [("IT", 2, 2, "L"), ("BFPT", 10, 2, "L"), ("BTLED", 18, 2, "L"),
        ("REG", 2, 14, "L"), ("ADMIN", 10, 14, "L"), ("INSTR", 18, 14, "L")]


def campus_ground():
    g = [["grass" if hn(x, y, 1) > .45 else "grass2" for x in range(GW)] for y in range(GH)]
    for y in range(GH):
        for x in range(GW):
            if 9 <= y <= 12:
                g[y][x] = "asphalt_line" if y == 11 else "asphalt"
            elif y in (8, 13):
                g[y][x] = "path"
    for key, bx, by, face in BLDG:
        yy = by + 5
        for x in (bx + 2, bx + 3):
            for y in range(yy, yy + 2):
                g[y][x] = "path"
        for x in range(bx + 1, bx + 5):
            g[yy][x] = "path"
    for x in (8, 9, 16, 17, 24):
        for y in list(range(0, 8)) + list(range(13, 22)):
            if g[y][x] in ("grass", "grass2"):
                g[y][x] = "path"
    # plaza in the middle of the road crossing on the sidewalk
    for x in range(11, 15):
        g[8][x] = "plaza"
        g[13][x] = "plaza"
    # typhoon aftermath puddles
    for (x, y) in [(4, 8), (11, 9), (6, 12), (19, 12), (21, 13), (9, 7), (14, 8), (3, 13), (12, 10), (20, 8), (9, 17), (4, 20), (13, 20)]:
        k = g[y][x]
        if k in ("path", "plaza", "wet"):
            g[y][x] = "puddle_path"
        elif k.startswith("asphalt"):
            g[y][x] = "puddle_asphalt"
    # wet patches / dirt
    for (x, y) in [(5, 13), (8, 8), (16, 13), (22, 8), (12, 13)]:
        if g[y][x] == "path":
            g[y][x] = "wet"
    for (x, y) in [(1, 6), (24, 5), (0, 20), (15, 19), (22, 21), (7, 20)]:
        g[y][x] = "dirt"
    return g


def build_campus():
    W, Hh = 1700, 1100
    ox, oy = 22 * 32 + 90, 230
    # sky background
    sky = np.zeros((Hh, W, 3), dtype=np.float32)
    top, mid, bot = np.array([62, 58, 128]), np.array([226, 124, 128]), np.array([255, 196, 140])
    for y in range(Hh):
        t = y / Hh
        c = top * (1 - t / .55) + mid * (t / .55) if t < .55 else mid * (1 - (t - .55) / .45) + bot * ((t - .55) / .45)
        sky[y, :, :] = c
    bg = Image.fromarray(sky.astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(bg)
    for i in range(40):  # stars
        x, y = int(hn(i, 1) * W), int(hn(i, 2) * 220)
        d.point((x, y), fill=(255, 244, 220, 255))
    for i, (cx, cy, w) in enumerate([(220, 120, 160), (600, 70, 220), (1040, 140, 180), (1400, 80, 150), (120, 330, 120), (1560, 260, 120)]):
        for k in range(5):
            ex = cx + (k - 2) * w // 5
            ey = cy + (k % 2) * 8
            d.ellipse([ex - w // 3, ey - 14, ex + w // 3, ey + 14], fill=(255, 190, 170, 120))
            d.ellipse([ex - w // 4, ey - 18, ex + w // 4, ey + 6], fill=(255, 220, 200, 90))
    sky = bg
    sc = Scene(W, Hh, ox, oy)
    # diorama slab
    SL = 36
    for (a, b, c0, c1, tn) in ((sc.P(0, GH), sc.P(GW, GH), 0, 0, 1.2), (sc.P(GW, GH), sc.P(GW, 0), 0, 0, 0.8)):
        pass
    L = [sc.P(0, GH), sc.P(GW, GH), (sc.P(GW, GH)[0], sc.P(GW, GH)[1] + SL), (sc.P(0, GH)[0], sc.P(0, GH)[1] + SL)]
    Rr = [sc.P(GW, GH), sc.P(GW, 0), (sc.P(GW, 0)[0], sc.P(GW, 0)[1] + SL), (sc.P(GW, GH)[0], sc.P(GW, GH)[1] + SL)]
    # left face is the plane y=GH ; right face x=GW
    for pts, t0 in ((L, 1.3), (Rr, .8)):
        def sh(x, y, t0=t0):
            return tone(ramp((110, 80, 70)), t0 + (hn(x // 3, y // 2) - .5) * .4 - (0.3 if (y % 9) < 1 else 0))
        sc.fill_poly(pts, sh)
    g = campus_ground()
    for y in range(GH):
        for x in range(GW):
            sc.tile(x, y, g[y][x])
    # tile border highlight on slab top edge
    sc.d.line([sc.P(0, GH), sc.P(GW, GH), sc.P(GW, 0)], fill=(60, 40, 70, 255), width=1)
    meta = {"grid": [GW, GH], "ground": g, "buildings": [], "props": [], "spawn_points": [], "doors": []}
    for key, bx, by, face in BLDG:
        sc.add(building_fp(bx, by), 0, lambda key=key, bx=bx, by=by, face=face: draw_building(sc, bx, by, key, face),
               tag={"type": "building_" + key.lower(), "gx": bx, "gy": by, "sx": 5, "sy": 5, "z": 0})
        meta["buildings"].append({"id": key, "name": STYLES[key]["name"], "gx": bx, "gy": by, "w": 5, "h": 5,
                                  "door_face": face, "floors": 2, "rooms_per_floor": 3})

    def put(name, gx, gy, **o):
        sc.place(name, gx, gy, **o)
        meta["props"].append({"type": name, "gx": gx, "gy": gy})

    # trees & bushes
    trees = [(0, 0), (0, 3), (1, 7), (7, 1), (7, 6), (9, 3), (15, 1), (15, 6), (17, 4), (25, 1), (25, 4), (25, 7),
             (0, 14), (0, 18), (1, 21), (7, 15), (7, 19), (9, 17), (15, 16), (15, 20), (17, 18), (25, 14), (25, 19), (13, 21), (21, 21)]
    for i, (x, y) in enumerate(trees):
        if g[y][x] in ("grass", "grass2", "dirt"):
            put("tree", x, y, s=0.95 + .15 * hn(x, y, 3), lean=(-1 if hn(x, y, 8) > .5 else 1) * 6 * (hn(x, y, 9) > .6))
    for (x, y) in [(1, 8), (7, 8), (15, 8), (21, 8), (25, 8), (5, 13), (9, 13), (15, 13), (22, 13), (7, 20), (15, 21), (23, 21), (1, 7), (24, 7), (1, 19), (25, 19)]:
        if g[y][x] in ("grass", "grass2"):
            put("bush", x, y)
    for (x, y) in [(1, 8), (6, 8), (10, 8), (15, 8), (20, 8), (25, 8), (3, 13), (8, 13), (13, 13), (18, 13), (23, 13), (1, 20), (9, 20), (17, 20), (25, 20)]:
        put("lamp", x, y)
    put("bench_o", 12, 13)
    put("bench_o", 4, 13)
    put("bench_o", 20, 8)
    put("flag", 13, 20)
    put("branch", 5, 8)
    put("branch", 18, 8)
    put("branch", 0, 17)
    put("branch", 16, 16)
    put("branch", 22, 20)
    put("banner", 11, 11)
    put("banner", 21, 12)
    put("banner", 5, 20)
    put("wetsign", 5, 7)
    put("wetsign", 17, 7)
    put("wetsign", 13, 20)
    put("cone", 12, 9)
    put("cone", 14, 12)
    put("cone", 3, 9)
    put("trash", 11, 13)
    put("crate", 10, 7)
    # characters are NOT drawn: suggested spawn tiles only
    for cid, x, y, dd in [("marco", 4, 8, "NE"), ("player", 12, 10, "NE"), ("tonyo", 13, 12, "SW"),
                          ("gil", 20, 8, "SE"), ("ping", 9, 8, "SW"), ("jay", 4, 21, "SE"),
                          ("cora", 9, 16, "NE")]:
        meta["spawn_points"].append({"id": cid, "gx": x, "gy": y, "dir": dd})
    # leaves on ground (drawn before flush so they stay below objects)
    for i in range(500):
        x = int(hn(i, 5) * GW)
        y = int(hn(i, 6) * GH)
        px, py = sc.P(x + hn(i, 7), y + hn(i, 8))
        col = [(188, 140, 70), (150, 108, 58), (112, 150, 78), (210, 170, 90)][i % 4]
        sc.setpx(int(px), int(py), col)
        if i % 3 == 0:
            sc.setpx(int(px) + 1, int(py), dk(col, .25))
    ground = sc.im.copy()
    cap = []
    sc.flush(cap)
    for key, bx, by, face in BLDG:
        for k in range(5):
            if hn(k, bx, by) > .55:
                x, y = sc.P(bx + 5, by + 1 + k, 50)
                sc.lights.append((x + 4, y + 20, 38, (255, 190, 110), .2))
    for b in meta["buildings"]:
        meta["doors"].append({"rect": [b["gx"] + 2, b["gy"] + 5, 1.6, 1.4], "building": b["id"],
                              "to": "rooms/it_help_desk" if b["id"] == "IT" else None,
                              "spawn_there": [2.0, 2.0], "note": "None = room not built yet"})
    pack = dict(ground=ground, cap=cap, sky=sky, sc=sc, ambient=(0.80, 0.74, 1.0), vign=.28)
    full = sky.copy()
    full.alpha_composite(sc.im)
    sc.im = full
    im = lighting(sc, ambient=pack["ambient"], vignette=pack["vign"])
    return im, meta, pack


# ============================================================ rooms (16 x 13 tiles)
RW, RD, RH = 16, 13, 96
ROOM_W, ROOM_H = 1088, 660


def floor_cable(sc, pts, col=(60, 140, 230), z=0, w=2):
    path = [sc.P(x, y, z) for x, y in pts]
    targets = [sc.d]
    if getattr(sc, "floor_im", None) is not None:
        targets.append(ImageDraw.Draw(sc.floor_im))
    for d in targets:
        for i in range(len(path) - 1):
            d.line([path[i], path[i + 1]], fill=dk(col, .45) + (255,), width=w + 1)
        for i in range(len(path) - 1):
            a, b = path[i], path[i + 1]
            d.line([(a[0], a[1] - 1), (b[0], b[1] - 1)], fill=col + (255,), width=w)


def room_scene(floor):
    sc = Scene(ROOM_W, ROOM_H, RD * 32 + 80, 130)
    SL = 14
    pL, pR, pB = sc.P(0, RD), sc.P(RW, RD), sc.P(RW, 0)
    sc.fill_poly([pL, pR, (pR[0], pR[1] + SL), (pL[0], pL[1] + SL)], lambda x, y: tone(ramp((96, 84, 120)), 1.3 + (hn(x // 3, y) - .5) * .3))
    sc.fill_poly([pR, pB, (pB[0], pB[1] + SL), (pR[0], pR[1] + SL)], lambda x, y: tone(ramp((96, 84, 120)), .8 + (hn(x // 3, y) - .5) * .3))
    for y in range(RD):
        for x in range(RW):
            sc.tile(x, y, floor)
    sc.floor_im = None
    return sc


def draw_walls(sc, wall, trim, left_feats, right_feats):
    sc.floor_im = sc.im.copy()                      # floor + slab only (cables are added later)
    real = (sc.im, sc.px, sc.d, sc.emit, sc.ep)
    sc.im = Image.new("RGBA", (sc.W, sc.H), (0, 0, 0, 0))
    sc.px, sc.d = sc.im.load(), ImageDraw.Draw(sc.im)
    sc.emit = Image.new("L", (sc.W, sc.H), 0)
    sc.ep = sc.emit.load()

    def wpat(u, v):
        if v < 5:
            return (-.7, trim)
        if v < 28:
            return (-.38, None)
        if abs(v - 28) < 1.5:
            return (.5, trim)
        return (0, None)

    sc.box(-.3, -.3, .3, .3, RH, 0, color=dk(wall, .1))
    sc.box(-.3, 0, .3, RD, RH, 0, color=wall, pl=wpat, pr=wpat, tr=1.4, tl=1.3)
    sc.box(0, -.3, RW, .3, RH, 0, color=wall, pl=wpat, pr=wpat, tl=2.0, tr=1.0)
    for f in left_feats:
        f(sc.planeR(0, RD, 0))
    for f in right_feats:
        f(sc.planeL(0, 0, 0))
    layer, lemit = sc.im, sc.emit
    sc.im, sc.px, sc.d, sc.emit, sc.ep = real
    sc.walls = (layer, lemit)
    sc.im.alpha_composite(layer)
    sc.emit.paste(lemit, (0, 0), layer.getchannel("A"))


def L_u(gy):
    return (RD - gy) * 32


def R_u(gx):
    return gx * 32


def board_legend(pl, u, v):
    """Device key: how to tell switch / router / firewall / access point apart."""
    w, h = 70, 50
    pl.rect(u - 2, u + w + 2, v - 2, v + h + 2, (40, 40, 60))
    pl.rect(u, u + w, v, v + h, (236, 238, 248))
    pl.text(u + 3, v + h - 8, "DEVICE KEY", (60, 50, 90))
    rows = [("sw", "SWITCH"), ("rt", "ROUTER"), ("fw", "FIREWALL"), ("ap", "ACCESS PT")]
    for i, (k, name) in enumerate(rows):
        y = v + h - 19 - i * 10
        if k == "ap":
            pl.rect(u + 3, u + 17, y, y + 4, (190, 196, 222))
            pl.rect(u + 9, u + 11, y + 4, y + 8, (110, 200, 255))
        else:
            c = DEV[k][0]
            pl.rect(u + 3, u + 17, y, y + 6, dk(c, .4))
            pl.rect(u + 4, u + 16, y + 1, y + 5, c)
            if k == "rt":
                pl.rect(u + 5, u + 6, y + 6, y + 10, (60, 62, 84))
                pl.rect(u + 14, u + 15, y + 6, y + 10, (60, 62, 84))
        pl.text(u + 21, y + 1, name, (60, 50, 90))


def finish_room(sc, ambient=(0.88, 0.84, 1.0), lights=(), vign=.35):
    cap = []
    sc.flush(cap)
    for (gx, gy, z, col, r, k) in lights:
        x, y = sc.P(gx, gy, z)
        sc.lights.append((x, y, r * 1.25, col, k))
    pack = dict(floor=sc.floor_im, walls=sc.walls, cap=cap, sc=sc, ambient=ambient, vign=vign)
    bg = Image.new("RGBA", (sc.W, sc.H), (28, 20, 48, 255))
    bg.alpha_composite(sc.im)
    sc.im = bg
    return lighting(sc, ambient=ambient, vignette=vign), pack


def rack_units(i, row):
    net = [["pp", "rt", "fw", "sw", "sw", "pp", "srv"], ["pp", "sw", "sw", "sw", "sw", "pp", "srv"],
           ["pp", "sw", "sw", "pp", "sw", "sw", "srv"], ["pp", "rt", "sw", "sw", "pp", "srv", "srv"],
           ["pp", "sw", "pp", "sw", "pp", "sw", "srv"]]
    if row == 0 and i < 5:
        return net[i]
    return ["srv"] * (6 + i % 3) + ["sw"]


def build_rooms():
    out, metas = {}, {}

    def put(sc, meta, name, gx, gy, **o):
        sc.place(name, gx, gy, **o)

    def spawn(meta, cid, gx, gy, d="SE"):
        meta["spawn_points"].append({"id": cid, "gx": gx, "gy": gy, "dir": d})

    def mk(rid, name, floor, owner, lesson, door_gx, **kw):
        meta = {"id": rid, "name": name, "floor": floor, "size": [RW, RD], "owner": owner, "lesson": lesson,
                "spawn_points": [{"id": "player_start", "gx": door_gx + .5, "gy": 2.0, "dir": "SE"}],
                "doors": [{"rect": [door_gx - .1, 0, 1.3, 1.6], "to": "campus", "spawn_there": [4.5, 8.5]}], **kw}
        return room_scene(floor), meta

    def done(sc, meta, **kw):
        im, pack = finish_room(sc, **kw)
        out[meta["id"]] = (im, pack)
        metas[meta["id"]] = meta

    def lw(*items):
        return list(items)

    # ---------------------------------------------------------------- 1 Help Desk Lobby
    sc, meta = mk("it_help_desk", "HELP DESK LOBBY", "vinyl", "bea", "Intro: what is a network, symptoms of the outage", 1.5)
    draw_walls(sc, (178, 170, 200), (96, 90, 140),
               [lambda p: window(p, L_u(11.6) - 8, 40, 20, 30, True, True),
                lambda p: window(p, L_u(9.2) - 8, 40, 20, 30, True, False),
                lambda p: board_poster(p, L_u(6.8) - 12, 36, 34, 44, (86, 130, 214), "WIFI"),
                lambda p: window(p, L_u(4.6) - 8, 40, 20, 30, True, False),
                lambda p: window(p, L_u(2.4) - 8, 40, 20, 30, False, True)],
               [lambda p: door(p, R_u(1.5), 0, 30, 64, (120, 84, 80), True, "IT"),
                lambda p: board_notice(p, R_u(3.6), 34),
                lambda p: clock(p, R_u(5.9) + 8, 66),
                lambda p: board_status(p, R_u(6.9), 34, 56, 40, True),
                lambda p: board_map(p, R_u(9.2), 34),
                lambda p: sign_plate(p, R_u(11.6), 62, "HELP DESK", (230, 224, 200)),
                lambda p: board_poster(p, R_u(13.4), 36, 34, 44, (214, 110, 90), "HELP")])
    put(sc, meta, "counter", 5, 6, sx=5, sy=1, label="BEA")
    put(sc, meta, "pc", 5, 6, z=32, face="L", kind="bad", col=(255, 90, 80))
    put(sc, meta, "coffee", 8, 6, z=32)
    put(sc, meta, "printer", 9, 6, z=32)
    put(sc, meta, "table", 11, 1, sx=2, sy=1)
    put(sc, meta, "router", 11, 1, z=23)
    put(sc, meta, "ap", 14, 3)
    put(sc, meta, "bench", 2, 10, sx=2, sy=1)
    put(sc, meta, "bench", 6, 10, sx=2, sy=1)
    put(sc, meta, "bench", 10, 10, sx=2, sy=1)
    put(sc, meta, "bench", 13, 7, sx=2, sy=1)
    put(sc, meta, "plant", 0, 12)
    put(sc, meta, "plant", 15, 12)
    put(sc, meta, "plant", 0, 7)
    put(sc, meta, "plant", 15, 9)
    put(sc, meta, "wetsign", 8, 11)
    put(sc, meta, "trash", 14, 11)
    put(sc, meta, "cart", 14, 5)
    put(sc, meta, "cabinet", 0, 0)
    put(sc, meta, "ac", 15, 0)
    spawn(meta, "bea", 7, 5, "SW")
    done(sc, meta, lights=[(7, 6, 60, (255, 220, 150), 230, .4), (12, 1, 50, (255, 190, 120), 140, .2), (4, 10, 20, (255, 220, 170), 160, .16)])

    # ---------------------------------------------------------------- 2 Computer Lab 1
    sc, meta = mk("it_computer_lab1", "COMPUTER LAB 1", "labtile", "dodong", "Devices and links: PC, switch, cable, NIC", 1.2)
    draw_walls(sc, (150, 170, 200), (70, 96, 140),
               [lambda p: window(p, L_u(11.6) - 8, 40, 20, 30, True, True),
                lambda p: window(p, L_u(9.4) - 8, 40, 20, 30, True, False),
                lambda p: board_topo(p, L_u(6.6) - 10, 36, 64, 44),
                lambda p: window(p, L_u(4.0) - 8, 40, 20, 30, True, False),
                lambda p: window(p, L_u(2.0) - 8, 40, 20, 30, False, True)],
               [lambda p: door(p, R_u(1.2), 0, 30, 64, (110, 84, 90), True, "LAB 1"),
                lambda p: board_osi(p, R_u(3.0), 26, 60, 62),
                lambda p: clock(p, R_u(5.8) + 8, 70),
                lambda p: board_cli(p, R_u(6.8), 34, 64, 42),
                lambda p: board_legend(p, R_u(9.4), 30),
                lambda p: sign_plate(p, R_u(12.2), 66, "COMP LAB 1", (230, 224, 200))])
    for r, gy in enumerate((2, 5, 8)):
        for cx in (1, 5, 9):
            ok = (r + cx) % 3
            put(sc, meta, "desk", cx, gy, sx=2, sy=1)
            put(sc, meta, "pc", cx, gy, z=22, face="L", col=(80, 150, 230) if ok else (255, 90, 80), kind="ui" if ok else "bad")
            put(sc, meta, "pc", cx + 1, gy, z=22, face="L", col=(80, 200, 160))
            put(sc, meta, "chair", cx, gy + 1)
            put(sc, meta, "chair", cx + 1, gy + 1)
    put(sc, meta, "table", 13, 2, sx=2, sy=1)
    put(sc, meta, "switch", 13, 2, z=23)
    put(sc, meta, "table", 13, 5, sx=2, sy=1)
    put(sc, meta, "router", 13, 5, z=23)
    put(sc, meta, "ap", 14, 8)
    put(sc, meta, "cart", 14, 10)
    put(sc, meta, "cable_roll", 12, 11)
    put(sc, meta, "whiteboard_stand", 4, 11, sx=2, sy=1)
    put(sc, meta, "plant", 0, 12)
    put(sc, meta, "plant", 15, 12)
    put(sc, meta, "cabinet", 0, 0)
    put(sc, meta, "ac", 15, 0)
    floor_cable(sc, [(1.5, 4.5), (12.6, 4.5), (12.6, 2.7), (13.2, 2.7)], (255, 170, 80))
    floor_cable(sc, [(1.5, 7.5), (12.6, 7.5), (12.6, 5.7), (13.2, 5.7)], (70, 150, 230))
    floor_cable(sc, [(1.5, 10.6), (12.0, 10.6)], (110, 220, 150))
    floor_cable(sc, [(12.6, 2.7), (12.6, 5.7)], (255, 90, 80))
    spawn(meta, "dodong", 12, 8, "SW")
    done(sc, meta, lights=[(7, 6, 70, (255, 230, 170), 320, .3)])

    # ---------------------------------------------------------------- 3 Server Room
    sc, meta = mk("it_server_room", "SERVER ROOM", "raised", "marco", "Servers, racks, switches and the dead uplink", 1.2)
    draw_walls(sc, (116, 124, 156), (50, 56, 96),
               [lambda p: board_status(p, L_u(11.4) - 10, 34, 56, 40, True),
                lambda p: board_cli(p, L_u(8.4) - 10, 34, 64, 42),
                lambda p: board_notice(p, L_u(5.4) - 10, 34, 56, 40),
                lambda p: board_status(p, L_u(2.8) - 10, 34, 56, 40, True)],
               [lambda p: door(p, R_u(1.2), 0, 30, 64, (86, 90, 126), False, "SRV"),
                lambda p: sign_plate(p, R_u(3.4), 66, "SERVER ROOM", (255, 214, 120)),
                lambda p: board_legend(p, R_u(5.8), 30),
                lambda p: clock(p, R_u(8.6) + 8, 70),
                lambda p: board_status(p, R_u(9.6), 34, 56, 40, True),
                lambda p: board_cli(p, R_u(11.8), 34, 64, 42)])
    for i, gx in enumerate(range(3, 13)):
        put(sc, meta, "rack", gx, 1, units=rack_units(i, 0), plate="R%d" % (i + 1), dark=(gx == 6), down=(gx == 3))
    for i, gx in enumerate(range(3, 13)):
        put(sc, meta, "rack", gx, 9, units=rack_units(i, 1), plate="R%d" % (i + 11))
    put(sc, meta, "table", 3, 5, sx=2, sy=1)
    put(sc, meta, "router", 3, 5, z=23)
    put(sc, meta, "table", 6, 5, sx=2, sy=1)
    put(sc, meta, "switch", 6, 5, z=23, down=True)
    put(sc, meta, "table", 9, 5, sx=2, sy=1)
    put(sc, meta, "firewall", 9, 5, z=23)
    put(sc, meta, "table", 12, 5, sx=2, sy=1)
    put(sc, meta, "patch", 12, 5, z=23)
    put(sc, meta, "ups", 15, 3)
    put(sc, meta, "ups", 15, 4)
    put(sc, meta, "ac", 15, 11)
    put(sc, meta, "server_unit", 0, 4)
    put(sc, meta, "crate", 0, 8, label="CBL")
    put(sc, meta, "crate", 0, 9, label="PSU")
    put(sc, meta, "cart", 1, 11)
    put(sc, meta, "cable_roll", 14, 8)
    floor_cable(sc, [(4.0, 4.4), (4.0, 3.2), (10.5, 3.2)], (70, 150, 230))
    floor_cable(sc, [(7.0, 4.4), (7.0, 3.2)], (255, 80, 70))
    floor_cable(sc, [(5.0, 6.8), (5.0, 8.2), (11.5, 8.2)], (255, 190, 90))
    floor_cable(sc, [(10.0, 6.8), (10.0, 8.2)], (110, 220, 150))
    spawn(meta, "marco", 8, 3, "SW")
    done(sc, meta, ambient=(0.74, 0.76, 1.0),
         lights=[(8, 5, 20, (90, 150, 255), 340, .38), (6.5, 1, 40, (255, 120, 90), 170, .25)])

    # ---------------------------------------------------------------- 4 Model Room
    sc, meta = mk("it_model_room", "MODEL ROOM", "carpet", "elena", "OSI & TCP/IP models, encapsulation", 1.2)
    draw_walls(sc, (190, 176, 198), (110, 84, 130),
               [lambda p: window(p, L_u(11.8) - 8, 40, 20, 30, True, False),
                lambda p: board_osi(p, L_u(9.4) - 22, 26, 60, 62),
                lambda p: board_topo(p, L_u(6.2) - 20, 36, 64, 44),
                lambda p: window(p, L_u(3.8) - 8, 40, 20, 30, True, False),
                lambda p: window(p, L_u(1.8) - 8, 40, 20, 30, True, False)],
               [lambda p: door(p, R_u(1.2), 0, 30, 64, (130, 88, 100), True, "MODEL"),
                lambda p: screen(p, R_u(3.0), 30, 96, 52, "ui", (90, 170, 240)),
                lambda p: clock(p, R_u(6.8) + 8, 60),
                lambda p: board_notice(p, R_u(7.8), 34),
                lambda p: board_legend(p, R_u(10.0), 30),
                lambda p: sign_plate(p, R_u(12.6), 68, "MODEL ROOM", (230, 224, 200))])
    for gy in (3, 6, 9):
        for gx in (3, 7, 11):
            put(sc, meta, "table", gx, gy, sx=2, sy=1)
            put(sc, meta, "chair", gx, gy + 1)
            put(sc, meta, "chair", gx + 1, gy + 1)
    put(sc, meta, "projector", 7, 1)
    put(sc, meta, "whiteboard_stand", 0, 11, sx=2, sy=1)
    put(sc, meta, "ap", 14, 5)
    put(sc, meta, "plant", 15, 0)
    put(sc, meta, "plant", 0, 0)
    put(sc, meta, "plant", 15, 12)
    put(sc, meta, "plant", 0, 8)
    put(sc, meta, "cabinet", 15, 9)
    put(sc, meta, "trash", 14, 12)
    spawn(meta, "elena", 1, 4, "SE")
    done(sc, meta, ambient=(0.9, 0.84, 1.0), lights=[(8, 6, 60, (255, 226, 170), 340, .3), (5, 0, 40, (130, 190, 255), 190, .25)])

    # ---------------------------------------------------------------- 5 Console Room
    sc, meta = mk("it_console_room", "CONSOLE ROOM", "wood", "marco", "CLI basics: ipconfig, ping, tracert", 1.2)
    draw_walls(sc, (126, 120, 150), (60, 56, 96),
               [lambda p: window(p, L_u(11.8) - 8, 40, 20, 30, False, True),
                lambda p: board_cli(p, L_u(9.0) - 12, 34, 64, 42),
                lambda p: board_map(p, L_u(6.4) - 12, 34, 56, 40),
                lambda p: window(p, L_u(3.6) - 8, 40, 20, 30, False, True)],
               [lambda p: door(p, R_u(1.2), 0, 30, 64, (96, 84, 100), False, "CLI"),
                lambda p: monitor_wall(p, R_u(3.0), 30, 4, 2, 26, 16, True),
                lambda p: clock(p, R_u(7.4) + 8, 66),
                lambda p: board_cli(p, R_u(8.4), 34, 64, 42),
                lambda p: board_legend(p, R_u(11.0), 30),
                lambda p: sign_plate(p, R_u(13.6), 66, "CONSOLE", (230, 224, 200))])
    put(sc, meta, "console_desk", 5, 1, sx=5, sy=1)
    for i in range(5):
        put(sc, meta, "pc", 5 + i, 1, z=22, face="L", col=(110, 255, 150), kind="ui")
    put(sc, meta, "chair", 6, 2)
    put(sc, meta, "chair", 8, 2)
    put(sc, meta, "desk", 2, 7, sx=2, sy=1)
    put(sc, meta, "pc", 2, 7, z=22, face="L", col=(80, 200, 160))
    put(sc, meta, "chair", 2, 8)
    put(sc, meta, "desk", 7, 7, sx=2, sy=1)
    put(sc, meta, "switch", 7, 7, z=22)
    put(sc, meta, "desk", 11, 7, sx=2, sy=1)
    put(sc, meta, "router", 11, 7, z=22)
    put(sc, meta, "chair", 11, 8)
    put(sc, meta, "rack", 14, 2, h=72, units=["pp", "sw", "sw", "rt", "srv"], plate="R1")
    put(sc, meta, "rack", 14, 4, h=72, units=["pp", "sw", "fw", "srv", "srv"], plate="R2")
    put(sc, meta, "cabinet", 0, 4)
    put(sc, meta, "cable_roll", 0, 2)
    put(sc, meta, "plant", 15, 12)
    put(sc, meta, "plant", 0, 12)
    put(sc, meta, "ap", 14, 10)
    floor_cable(sc, [(7.0, 3.0), (7.0, 5.5), (14.4, 5.5)], (80, 200, 160))
    floor_cable(sc, [(8.0, 6.9), (8.0, 5.5)], (70, 150, 230))
    floor_cable(sc, [(12.0, 6.9), (12.0, 5.5)], (255, 170, 80))
    spawn(meta, "marco", 8, 4, "SW")
    done(sc, meta, ambient=(0.76, 0.78, 1.0), lights=[(7.5, 1.2, 40, (110, 255, 160), 280, .26), (9, 7, 30, (255, 190, 90), 170, .2)])

    # ---------------------------------------------------------------- 6 NOC Office (Checkpoint 1)
    sc, meta = mk("it_noc_office", "NOC OFFICE", "carpet", "marco", "Checkpoint 1 - bring the IT Building network online", 1.2,
                  checkpoint="CHECKPOINT 1: WAKE THE IT BUILDING")
    draw_walls(sc, (110, 116, 150), (44, 50, 90),
               [lambda p: window(p, L_u(11.8) - 8, 40, 20, 30, False, True),
                lambda p: board_status(p, L_u(9.2) - 12, 34, 56, 40, True),
                lambda p: board_topo(p, L_u(6.4) - 12, 34, 64, 44),
                lambda p: window(p, L_u(3.4) - 8, 40, 20, 30, False, True),
                lambda p: window(p, L_u(1.6) - 8, 40, 20, 30, False, True)],
               [lambda p: door(p, R_u(1.2), 0, 30, 64, (80, 84, 120), True, "NOC"),
                lambda p: monitor_wall(p, R_u(3.0), 28, 5, 2, 26, 16, True),
                lambda p: clock(p, R_u(8.4) + 8, 70),
                lambda p: board_legend(p, R_u(9.4), 30),
                lambda p: sign_plate(p, R_u(12.0), 64, "WAKE THE IT BUILDING", (255, 120, 100))])
    for gy in (4, 8):
        for gx in (1, 5, 9):
            put(sc, meta, "desk", gx, gy, sx=2, sy=1)
            put(sc, meta, "pc", gx, gy, z=22, face="L", col=(255, 90, 80), kind="bad")
            put(sc, meta, "pc", gx + 1, gy, z=22, face="L", col=(255, 190, 90))
            put(sc, meta, "chair", gx, gy + 1)
            put(sc, meta, "chair", gx + 1, gy + 1)
    put(sc, meta, "rack", 14, 1, dark=True, units=["pp", "sw", "sw", "rt", "srv", "srv", "srv"], plate="R1")
    put(sc, meta, "rack", 14, 2, dark=True, units=["pp", "sw", "fw", "srv", "srv", "srv", "srv"], plate="R2")
    put(sc, meta, "ups", 14, 4)
    put(sc, meta, "server_unit", 14, 7)
    put(sc, meta, "table", 2, 11, sx=2, sy=1)
    put(sc, meta, "router", 2, 11, z=23, down=True)
    put(sc, meta, "table", 5, 11, sx=2, sy=1)
    put(sc, meta, "switch", 5, 11, z=23, down=True)
    put(sc, meta, "table", 8, 11, sx=2, sy=1)
    put(sc, meta, "firewall", 8, 11, z=23)
    put(sc, meta, "table", 11, 11, sx=2, sy=1)
    put(sc, meta, "coffee", 11, 11, z=23)
    put(sc, meta, "ap", 14, 11)
    put(sc, meta, "cabinet", 0, 0)
    put(sc, meta, "plant", 0, 12)
    put(sc, meta, "trash", 15, 12)
    floor_cable(sc, [(2.0, 10.6), (2.0, 7.4), (13.4, 7.4), (13.4, 3.0)], (255, 80, 70))
    spawn(meta, "marco", 7, 2, "SE")
    spawn(meta, "player_after_intro", 12, 9, "NW")
    done(sc, meta, ambient=(0.72, 0.72, 1.0), lights=[(6, 0.5, 40, (255, 90, 80), 300, .32), (7, 6, 40, (255, 190, 120), 300, .22)])
    return out, metas


# ============================================================ layered export (Flame / Flutter)
NONSOLID = {"branch", "banner", "wetsign", "cable_roll", "cone", "chair", "ap_dummy"}
SMALL = {"tree", "lamp", "bush", "plant", "trash", "ap", "cart", "ups", "coffee"}


def apply_ambient(rgba, emit, ambient):
    a = np.asarray(rgba, dtype=np.float32)
    rgb = a[..., :3] / 255.0
    em = np.asarray(emit, dtype=np.float32)[..., None] / 255.0
    out = rgb * np.array(ambient, dtype=np.float32) * (1 - em) + rgb * em
    res = np.dstack([np.clip(out, 0, 1) * 255, a[..., 3]]).astype(np.uint8)
    return Image.fromarray(res, "RGBA")


def light_overlay(W, H, lights):
    acc = np.zeros((H, W, 3), dtype=np.float32)
    for (x, y, r, col, k) in lights:
        x0, x1 = max(0, int(x - r)), min(W, int(x + r) + 1)
        y0, y1 = max(0, int(y - r)), min(H, int(y + r) + 1)
        if x1 <= x0 or y1 <= y0:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d2 = ((xx - x) ** 2 + ((yy - y) * 1.5) ** 2) / (r * r)
        f = np.clip(1 - d2, 0, 1) ** 2 * k
        acc[y0:y1, x0:x1] += f[..., None] * (np.array(col, dtype=np.float32) / 255.0)
    rgb = np.clip(acc, 0, 1)
    al = rgb.max(axis=2)
    straight = rgb / np.maximum(al[..., None], 1e-4)
    return Image.fromarray(np.dstack([straight * 255, al * 255]).astype(np.uint8), "RGBA")


def vignette_overlay(W, H, amount):
    yy, xx = np.mgrid[0:H, 0:W]
    rr = ((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2
    a = np.clip(amount * np.clip(rr - 0.25, 0, 1.2), 0, 1)
    return Image.fromarray(np.dstack([np.zeros((H, W, 3)), a * 255]).astype(np.uint8), "RGBA")


def pack_atlas(items, maxw=2048):
    order = sorted(range(len(items)), key=lambda i: -items[i].size[1])
    x = y = rowh = 0
    pos = {}
    for i in order:
        w, h = items[i].size
        if x + w + 2 > maxw:
            x, y, rowh = 0, y + rowh + 2, 0
        pos[i] = (x, y)
        x += w + 2
        rowh = max(rowh, h)
    atlas = Image.new("RGBA", (maxw, y + rowh + 2), (0, 0, 0, 0))
    for i, p in pos.items():
        atlas.paste(items[i], p)
    return atlas, pos


def export_map(folder, mid, kind, grid, pack, meta, extra_layers, tile_kinds=None, ground_kind=None, bounds=None):
    os.makedirs(folder, exist_ok=True)
    sc = pack["sc"]
    W, H, ox, oy = sc.W, sc.H, sc.ox, sc.oy
    amb = pack["ambient"]
    layers = []

    def save(name, im, prio, blend="normal"):
        im.save(os.path.join(folder, name))
        layers.append({"name": name[:-4], "image": name, "x": 0, "y": 0, "priority": prio, "blend": blend})

    for (name, im, prio) in extra_layers:          # already lit, e.g. background / floor / ground / walls
        save(name, im, prio)
    sprites, ids = [], []
    for (tag, fp, z, pri, rgba, emit, (x, y)) in pack["cap"]:
        sprites.append(apply_ambient(rgba, emit, amb))
        ids.append((tag, fp, z, pri, x, y))
    atlas, pos = pack_atlas(sprites)
    atlas.save(os.path.join(folder, "objects.png"))
    objs, solids = [], []
    for i, (tag, fp, z, pri, x, y) in enumerate(ids):
        t = tag["type"]
        solid = (t not in NONSOLID) and tag.get("z", 0) == 0
        rect = [fp[0], fp[1], fp[2], fp[3]]
        if t in SMALL:
            rect = [fp[0] + .3, fp[1] + .3, fp[2] - .3, fp[3] - .3]
        objs.append({"name": t, "x": x, "y": y, "w": sprites[i].size[0], "h": sprites[i].size[1],
                     "atlas": {"x": pos[i][0], "y": pos[i][1], "w": sprites[i].size[0], "h": sprites[i].size[1]},
                     "footprint": [round(v, 3) for v in fp], "z": z, "priority": 10 + 4 * pri, "solid": solid})
        if solid:
            solids.append([round(v, 3) for v in rect])
    save("lights.png", light_overlay(W, H, sc.lights), 100000, "plus")
    save("vignette.png", vignette_overlay(W, H, pack["vign"]), 100001)
    data = {"id": mid, "kind": kind, "tile": [64, 32], "grid": list(grid), "origin": [ox, oy], "size": [W, H],
            "iso": {"screen_x": "origin_x + (gx - gy) * 32", "screen_y": "origin_y + (gx + gy) * 16"},
            "layers": sorted(layers, key=lambda l: l["priority"]), "objects": objs, "collision": solids,
            "bounds": bounds or [0, 0, grid[0], grid[1]], "doors": meta.get("doors", []),
            "spawn_points": meta.get("spawn_points", []),
            "characters_note": "No characters are baked in. Add yours as components and set priority = IsoMap.priorityFor(gx, gy)."}
    for k in ("name", "owner", "lesson", "checkpoint", "floor"):
        if k in meta:
            data[k] = meta[k]
    json.dump(data, open(os.path.join(folder, "map.json"), "w"), indent=1)
    # Tiled (.tmj): image layers carry the baked art, tile layer carries the ground type
    gid = {k: i + 1 for i, k in enumerate(tile_kinds)}
    gw, gh = grid
    tdata = [gid[k] for row in ground_kind for k in row]
    imgs = [{"id": 10 + i, "name": l["name"], "type": "imagelayer", "image": l["image"], "offsetx": gh * 32 - ox, "offsety": -oy,
             "x": 0, "y": 0, "visible": True, "opacity": 1,
             "properties": [{"name": "blend", "type": "string", "value": l["blend"]}]} for i, l in enumerate(data["layers"])]
    tmj = {"type": "map", "version": "1.10", "tiledversion": "1.10", "orientation": "isometric", "renderorder": "right-down",
           "width": gw, "height": gh, "tilewidth": 64, "tileheight": 32, "infinite": False, "nextlayerid": 100, "nextobjectid": 2000,
           "tilesets": [{"firstgid": 1, "source": "../tileset_ground.tsj" if kind == "campus" else "../../tileset_ground.tsj"}],
           "layers": [{"id": 1, "name": "ground_type", "type": "tilelayer", "width": gw, "height": gh, "data": tdata, "visible": False, "opacity": 1, "x": 0, "y": 0}] + imgs +
                     [{"id": 50, "name": "collision", "type": "objectgroup", "draworder": "topdown",
                       "objects": [{"id": 300 + i, "name": "solid", "type": "collision", "x": r[0] * 32, "y": r[1] * 32,
                                    "width": (r[2] - r[0]) * 32, "height": (r[3] - r[1]) * 32} for i, r in enumerate(solids)]},
                      {"id": 51, "name": "doors", "type": "objectgroup", "objects": [
                          {"id": 900 + i, "name": str(d.get("to")), "type": "door", "x": d["rect"][0] * 32, "y": d["rect"][1] * 32,
                           "width": d["rect"][2] * 32, "height": d["rect"][3] * 32} for i, d in enumerate(data["doors"])]},
                      {"id": 52, "name": "spawn_points", "type": "objectgroup", "objects": [
                          {"id": 1000 + i, "name": s["id"], "type": "spawn", "point": True, "x": s["gx"] * 32, "y": s["gy"] * 32}
                          for i, s in enumerate(data["spawn_points"])]}]}
    json.dump(tmj, open(os.path.join(folder, mid + ".tmj"), "w"), indent=1)
    return data


def export_all(kinds):
    camp, cmeta, cp = build_campus()
    camp.save(os.path.join(OUT, "campus_preview.png"))
    sc = cp["sc"]
    amb = cp["ambient"]
    sky = cp["sky"]
    z0 = Image.new("L", (sc.W, sc.H), 0)
    ground = apply_ambient(cp["ground"], z0, amb)
    export_map(os.path.join(OUT, "campus"), "campus", "campus", (GW, GH), cp, cmeta,
               [("background.png", sky, -100), ("ground.png", ground, 0)], kinds, cmeta["ground"])
    rooms, rmeta = build_rooms()
    for rid, (im, pack) in rooms.items():
        sc = pack["sc"]
        amb = pack["ambient"]
        z0 = Image.new("L", (sc.W, sc.H), 0)
        floor = apply_ambient(pack["floor"], z0, amb)
        walls = apply_ambient(pack["walls"][0], pack["walls"][1], amb)
        fk = rmeta[rid]["floor"]
        export_map(os.path.join(OUT, "rooms", rid), rid, "room", (RW, RD), pack, rmeta[rid],
                   [("background.png", Image.new("RGBA", (sc.W, sc.H), (28, 20, 48, 255)), -100), ("floor.png", floor, 0), ("walls.png", walls, 1)],
                   kinds, [[fk] * RW for _ in range(RD)])
        im.save(os.path.join(OUT, "rooms", rid, "preview.png"))
        im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(OUT, "rooms", rid, "preview_3x.png"))
    return rooms


# ============================================================ shared exports
def export_tileset():
    kinds = list(GROUND.keys())
    cols = 8
    rows = (len(kinds) + cols - 1) // cols
    atlas = Image.new("RGBA", (cols * 64, rows * 32), (0, 0, 0, 0))
    for i, k in enumerate(kinds):
        sc = Scene(64, 32, 32, 0)
        sc.tile(0, 0, k)
        atlas.paste(sc.im, ((i % cols) * 64, (i // cols) * 32))
    atlas.save(os.path.join(OUT, "tileset_ground.png"))
    tsj = {"name": "nettrace_ground", "image": "tileset_ground.png", "imagewidth": cols * 64, "imageheight": rows * 32,
           "tilewidth": 64, "tileheight": 32, "columns": cols, "tilecount": len(kinds), "margin": 0, "spacing": 0,
           "tiledversion": "1.10", "type": "tileset", "version": "1.10", "objectalignment": "bottom",
           "tileoffset": {"x": 0, "y": 0}, "grid": {"orientation": "isometric", "width": 64, "height": 32},
           "tiles": [{"id": i, "type": k} for i, k in enumerate(kinds)]}
    json.dump(tsj, open(os.path.join(OUT, "tileset_ground.tsj"), "w"), indent=1)
    return kinds


def export_props():
    sprites = {}
    for n in PROPS:
        sc = Scene(240, 240, 120, 170)
        dsx, dsy = PROPS[n][1]
        o = {}
        if n in ("pc", "coffee", "printer", "projector"):
            sc.box(0, 0, 1, 1, 22, 0, color=(160, 112, 80))
            o = {"z": 22, "face": "L"}
        if n in ("switch", "router", "firewall", "patch"):
            sc.box(0, 0, 2, 1, 22, 0, color=(160, 112, 80))
            o = {"z": 22}
        sc.place(n, 0, 0, **o)
        sc.flush()
        bb = sc.im.getbbox()
        if bb:
            sprites[n] = (sc.im.crop(bb), bb, dsx, dsy)
    names = list(sprites)
    atlas, pos = pack_atlas([sprites[n][0] for n in names], 1024)
    meta = {}
    for i, n in enumerate(names):
        im, bb, dsx, dsy = sprites[n]
        meta[n] = {"x": pos[i][0], "y": pos[i][1], "w": im.size[0], "h": im.size[1],
                   "origin_x": 120 - bb[0], "origin_y": 170 - bb[1], "footprint": [dsx, dsy]}
    atlas.save(os.path.join(OUT, "props_atlas.png"))
    json.dump({"image": "props_atlas.png", "sprites": meta}, open(os.path.join(OUT, "props_atlas.json"), "w"), indent=1)


def main():
    os.makedirs(OUT, exist_ok=True)
    kinds = export_tileset()
    rooms = export_all(kinds)
    export_props()
    ids = list(rooms)
    w, h = rooms[ids[0]][0].size
    sheet = Image.new("RGB", (w * 3, h * 2))
    for i, k in enumerate(ids):
        sheet.paste(rooms[k][0], ((i % 3) * w, (i // 3) * h))
    sheet.save(os.path.join(OUT, "rooms_preview.png"))
    print("done", OUT)


if __name__ == "__main__":
    main()
