"""Builds all 48 room interiors with real-scale furniture and network gear.

Structure per room:
  floor.png  floor tiles (priority 0) plus a low front curb (cutaway view)
  walls.png  two back walls (gy = 0 and gx = 0) with doors, windows and decor
  objects.png furniture atlas, depth sorted
Doors: rooms open to their hall through the back wall at gx = 1.6.
Halls carry one door per room on the back wall, stairs at the right end,
and the 1F hall has the campus exit on the front edge.
"""
import json
import os
import random

import numpy as np
from PIL import Image, ImageDraw

import campus as C
import props as P
from iso import Iso, draw_text, m, rgba, shade, tex_noise, text_width
from scene import Scene

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
META = C.META
WALL_H = m(3.0)
ROOM_DOOR_X = 1.6

THEMES = {
    'it':    dict(wall=(206, 216, 228), base=(40, 60, 110), accent=(40, 90, 170), sign='BSIT'),
    'reg':   dict(wall=(236, 228, 204), base=(50, 90, 160), accent=(50, 90, 160), sign='REGISTRAR'),
    'bfpt':  dict(wall=(214, 228, 212), base=(60, 110, 70), accent=(70, 140, 80), sign='BFPT'),
    'btled': dict(wall=(232, 236, 234), base=(40, 120, 130), accent=(60, 150, 160), sign='BTLED'),
    'instr': dict(wall=(232, 218, 196), base=(120, 50, 44), accent=(150, 60, 50), sign='FACULTY'),
    'admin': dict(wall=(238, 226, 200), base=(110, 76, 48), accent=(200, 160, 60), sign='ADMIN'),
}

BUILDING_OF = {'it': 'bsit', 'btled': 'btled', 'bfpt': 'bfpt', 'instr': 'faculty',
               'admin': 'admin', 'reg': 'registrar'}


def prefix(rid):
    return rid.split('_')[0]


# ---------------------------------------------------------------------------
# Floors
# ---------------------------------------------------------------------------

def floor_kind(rid):
    if '_hall_' in rid:
        return 'terrazzo'
    if any(k in rid for k in ('server', 'closet', 'noc', 'console', 'transport', 'services')):
        return 'raised'
    if any(k in rid for k in ('reyes', 'conference', 'defense', 'accounting')):
        return 'carpet' if 'defense' in rid or 'conference' in rid else 'wood'
    if any(k in rid for k in ('processing', 'packaging', 'repair', 'workshop', 'mailroom')):
        return 'epoxy'
    if any(k in rid for k in ('cold', 'qc_lab', 'sensor')):
        return 'white'
    return 'vinyl'


def paint_floor(sc, kind, theme):
    img = Image.new('RGBA', (sc.width, sc.height), (0, 0, 0, 0))
    ys, xs = np.mgrid[0:sc.height, 0:sc.width].astype(np.float32)
    dx = (xs + 0.5 - sc.ox) / 32.0
    dy = (ys + 0.5 - sc.oy) / 16.0
    gx = (dx + dy) / 2.0
    gy = (dy - dx) / 2.0
    inside = (gx >= 0) & (gy >= 0) & (gx < sc.gw) & (gy < sc.gh)
    rng = np.random.default_rng(7)
    noise = rng.uniform(0.96, 1.04, size=gx.shape)
    col = np.zeros(gx.shape + (3,), dtype=np.float32)

    def setc(mask, c):
        col[mask] = np.array(c, dtype=np.float32)

    if kind == 'terrazzo':
        setc(inside, (214, 206, 190))
        seam = ((gx % 1.0) < 0.04) | ((gy % 1.0) < 0.04)
        setc(inside & seam, (176, 168, 152))
        speck = rng.random(gx.shape) < 0.05
        setc(inside & speck & ~seam, (160, 150, 140))
        border = (gy % 1.0 < 0.5) & ((np.floor(gx) + np.floor(gy)) % 6 == 0)
        setc(inside & border & ~seam, shade(theme['accent'], 1.3)[:3])
    elif kind == 'vinyl':
        chk = ((np.floor(gx * 2) + np.floor(gy * 2)) % 2) == 0
        setc(inside & chk, (226, 226, 220))
        setc(inside & ~chk, (196, 198, 196))
    elif kind == 'raised':
        setc(inside, (170, 174, 180))
        seam = ((gx / 0.6) % 1.0 < 0.06) | ((gy / 0.6) % 1.0 < 0.06)
        setc(inside & seam, (120, 124, 132))
        perf = ((np.floor(gx / 0.6) + np.floor(gy / 0.6) * 3) % 5 == 0) & \
            (((gx * 10) % 1 < 0.5) & ((gy * 10) % 1 < 0.5))
        setc(inside & perf & ~seam, (130, 134, 142))
    elif kind == 'wood':
        plank = np.floor(gy * 5)
        off = (plank % 3) * 0.7
        joint = ((gx + off) % 2.1) < 0.03
        base = np.where((plank % 2)[..., None] == 0, [[176, 126, 80]], [[164, 116, 72]])
        col[inside] = base[inside]
        setc(inside & (((gy * 5) % 1.0) < 0.08), (130, 90, 56))
        setc(inside & joint, (130, 90, 56))
    elif kind == 'carpet':
        setc(inside, (84, 96, 130))
        tile = ((np.floor(gx / 0.5) + np.floor(gy / 0.5)) % 2) == 0
        setc(inside & tile, (90, 102, 138))
    elif kind == 'epoxy':
        setc(inside, (150, 170, 160))
        edge = (gx < 0.25) | (gy < 0.25) | (gx > sc.gw - 0.25) | (gy > sc.gh - 0.25)
        stripe = ((gx + gy) * 3 % 1.0) < 0.5
        setc(inside & edge & stripe, (230, 190, 50))
        setc(inside & edge & ~stripe, (40, 40, 40))
    elif kind == 'white':
        setc(inside, (232, 236, 238))
        seam = ((gx / 0.5) % 1.0 < 0.06) | ((gy / 0.5) % 1.0 < 0.06)
        setc(inside & seam, (200, 206, 210))

    # Subtle radial overhead fluorescent light pools across larger rooms
    cx_grid = np.linspace(2.5, sc.gw - 2.5, max(2, int(sc.gw // 6)))
    cy_grid = np.linspace(2.0, sc.gh - 2.0, max(1, int(sc.gh // 5)))
    light_boost = np.ones_like(gx)
    for lx in cx_grid:
        for ly in cy_grid:
            d2 = (gx - lx) ** 2 + (gy - ly) ** 2
            light_boost = np.maximum(light_boost, 1.0 + 0.07 * np.exp(-d2 / 5.5))

    # Wall ambient occlusion gradient within 0.55 m of back walls
    ao = np.ones_like(gx)
    ao = np.minimum(ao, 0.80 + 0.20 * np.clip(gx / 0.55, 0.0, 1.0))
    ao = np.minimum(ao, 0.80 + 0.20 * np.clip(gy / 0.55, 0.0, 1.0))

    col *= (noise * light_boost * ao)[..., None]
    arr = np.zeros(gx.shape + (4,), dtype=np.uint8)
    arr[..., :3] = np.clip(col, 0, 255).astype(np.uint8)
    arr[..., 3] = np.where(inside, 255, 0)
    return Image.fromarray(arr, 'RGBA')


def front_curb(img, sc, gap=None):
    """Low cut wall along the two front edges. gap = (x0, x1) opening on the gy = H edge."""
    iso = Iso(img, sc.ox, sc.oy)
    cap = (70, 72, 80)
    side = (110, 112, 120)
    W, H = sc.gw, sc.gh
    segs = [(0, W)] if gap is None else [(0, gap[0]), (gap[1], W)]
    for a, b in segs:
        if b - a > 0.01:
            iso.box(a, H, b, H + 0.25, 0, 8, cap, side, shade(side, 0.8))
    iso.box(W, -0.25, W + 0.25, H + 0.25, 0, 8, cap, side, shade(side, 0.8))


# ---------------------------------------------------------------------------
# Walls
# ---------------------------------------------------------------------------

def wall_texture(length, theme, seed):
    w = int(round(length * 32))
    t = tex_noise(w, WALL_H, theme['wall'], 0.025, seed)
    d = ImageDraw.Draw(t)
    # Subtle lower-wall wainscot tone + chair rail molding + ceiling cornice
    rail_y = WALL_H - m(1.0)
    d.rectangle([0, rail_y + 2, w, WALL_H - 7], fill=rgba(shade(theme['wall'], 0.94)))
    d.rectangle([0, rail_y, w, rail_y + 1], fill=rgba(shade(theme['wall'], 1.06)))
    d.line([(0, rail_y + 2), (w, rail_y + 2)], fill=rgba(shade(theme['wall'], 0.78)))
    d.rectangle([0, WALL_H - 6, w, WALL_H - 1], fill=rgba(theme['base']))
    d.rectangle([0, 0, w, 4], fill=rgba(shade(theme['wall'], 0.78)))
    return t


def paint_door(t, x_m, label, theme, kind='door'):
    d = ImageDraw.Draw(t)
    cx = int(x_m * 32)
    if kind in ('elevator_up', 'elevator_down'):
        up = kind == 'elevator_up'
        dw = 54
        dh = m(2.2)
        x0 = cx - dw // 2
        y0 = WALL_H - dh

        # Outer brushed-steel surround frame recessed into back wall
        d.rectangle([x0 - 5, y0 - 22, x0 + dw + 4, WALL_H - 1],
                    fill=rgba((118, 128, 142)), outline=rgba((44, 50, 62)))
        d.rectangle([x0 - 4, y0 - 21, x0 + dw + 3, WALL_H - 2],
                    outline=rgba((172, 182, 196)))
        d.rectangle([x0 - 3, y0 - 20, x0 + dw + 2, y0 - 18],
                    fill=rgba(theme['accent']))

        # Transom digital floor display bezel above twin doors
        d.rectangle([cx - 17, y0 - 16, cx + 17, y0 - 3],
                    fill=rgba((17, 24, 39)), outline=rgba((52, 64, 82)))
        floor_here = '1F' if up else '2F'
        draw_text(t, cx - 13, y0 - 14, floor_here, (56, 232, 255), 2)
        ax = cx + 5
        if up:
            d.polygon([(ax + 4, y0 - 14), (ax + 8, y0 - 6), (ax, y0 - 6)],
                      fill=rgba((243, 168, 51)))
        else:
            d.polygon([(ax + 4, y0 - 6), (ax + 8, y0 - 14), (ax, y0 - 14)],
                      fill=rgba((243, 168, 51)))

        # Recessed jamb and twin glass-and-stainless sliding elevator doors
        d.rectangle([x0, y0, x0 + dw - 1, WALL_H - 1], fill=rgba((42, 48, 58)))
        for lx0, lx1 in ((x0 + 2, cx - 1), (cx + 1, x0 + dw - 3)):
            glass_bot = y0 + 48
            # Upper frosted glass panel with subtle interior light gradient
            d.rectangle([lx0, y0 + 2, lx1, glass_bot], fill=rgba((192, 214, 230)))
            d.rectangle([lx0, glass_bot - 12, lx1, glass_bot],
                        fill=rgba((168, 192, 212)))
            d.line([(lx0 + 3, y0 + 5), (lx0 + 11, y0 + 13)],
                   fill=rgba((232, 244, 252)))
            d.line([(lx0 + 2, glass_bot - 12), (lx1 - 2, glass_bot - 12)],
                   fill=rgba((120, 146, 170)))
            # Mid horizontal mullion rail and brushed stainless lower panel
            d.rectangle([lx0, glass_bot + 1, lx1, glass_bot + 3],
                        fill=rgba((96, 106, 120)))
            d.rectangle([lx0, glass_bot + 4, lx1, WALL_H - 12],
                        fill=rgba((164, 176, 190)))
            d.rectangle([lx0 + 2, glass_bot + 6, lx0 + 5, WALL_H - 13],
                        fill=rgba((196, 208, 220)))
            d.rectangle([lx0, WALL_H - 11, lx1, WALL_H - 1],
                        fill=rgba((122, 132, 146)))

        # Wall-mounted call-button faceplate on right jamb
        bx0 = x0 + dw + 7
        bx1 = bx0 + 13
        by0 = y0 + 36
        by1 = by0 + 28
        d.rectangle([bx0, by0, bx1, by1], fill=rgba((142, 152, 166)),
                    outline=rgba((44, 50, 62)))
        d.rectangle([bx0 + 1, by0 + 1, bx1 - 1, by1 - 1],
                    outline=rgba((186, 194, 206)))
        up_lit = (243, 168, 51) if up else (98, 108, 122)
        dn_lit = (56, 232, 255) if not up else (98, 108, 122)
        d.rectangle([bx0 + 3, by0 + 5, bx1 - 3, by0 + 11], fill=rgba(up_lit),
                    outline=rgba((52, 58, 70)))
        d.rectangle([bx0 + 3, by0 + 16, bx1 - 3, by0 + 22], fill=rgba(dn_lit),
                    outline=rgba((52, 58, 70)))
        return

    dw = 32 if kind == 'door' else 40
    dh = m(2.1)
    x0 = cx - dw // 2
    y0 = WALL_H - dh
    d.rectangle([x0 - 4, y0 - 4, x0 + dw + 3, WALL_H - 1], fill=rgba((238, 236, 228)))
    d.rectangle([x0 - 1, y0 - 1, x0 + dw, WALL_H - 1], fill=rgba((86, 62, 42)))
    if kind == 'door':
        d.rectangle([x0, y0, x0 + dw - 1, WALL_H - 1], fill=rgba((142, 96, 60)))
        d.rectangle([x0 + 3, y0 + 4, x0 + dw - 4, y0 + 33], outline=rgba((110, 72, 44)))
        d.rectangle([x0 + 6, y0 + 7, x0 + dw - 7, y0 + 30], fill=rgba((136, 184, 214)))
        d.line([(x0 + 8, y0 + 9), (x0 + 14, y0 + 15)], fill=rgba((214, 238, 250)))
        d.rectangle([x0 + 4, y0 + 38, x0 + dw - 5, WALL_H - 8], outline=rgba((110, 72, 44)))
        d.rectangle([x0 + dw - 6, y0 + dh // 2, x0 + dw - 4, y0 + dh // 2 + 2],
                    fill=rgba((230, 210, 120)))
    else:
        d.rectangle([x0, y0, x0 + dw - 1, WALL_H - 1], fill=rgba((40, 44, 50)))
    if label:
        lw = text_width(label) + 6
        lx = cx - lw // 2
        ly = y0 - 14
        d.rectangle([lx, ly, lx + lw, ly + 9], fill=rgba(theme['accent']))
        draw_text(t, lx + 3, ly + 2, label, (255, 255, 255))


def paint_window(t, x_m, w_m=1.4):
    d = ImageDraw.Draw(t)
    x0 = int(x_m * 32)
    ww = int(w_m * 32)
    y0 = WALL_H - m(2.3)
    hh = m(1.2)
    d.rectangle([x0 - 2, y0 - 2, x0 + ww + 1, y0 + hh + 1], fill=rgba((238, 238, 234)))
    d.rectangle([x0, y0, x0 + ww - 1, y0 + hh // 2], fill=rgba((138, 194, 234)))
    d.rectangle([x0, y0 + hh // 2, x0 + ww - 1, y0 + hh - 1], fill=rgba((88, 152, 88)))
    # Inner window frame recess shadow & diagonal pane shine
    d.line([(x0, y0), (x0 + ww - 1, y0)], fill=rgba((70, 96, 118)))
    d.line([(x0, y0), (x0, y0 + hh - 1)], fill=rgba((70, 96, 118)))
    d.line([(x0 + ww // 2, y0), (x0 + ww // 2, y0 + hh)], fill=rgba((240, 240, 236)))
    d.line([(x0 + 3, y0 + 3), (x0 + 13, y0 + 13)], fill=rgba((214, 238, 250)))
    d.rectangle([x0 - 3, y0 + hh, x0 + ww + 2, y0 + hh + 2], fill=rgba((210, 210, 204)))
    d.line([(x0 - 2, y0 + hh + 3), (x0 + ww + 1, y0 + hh + 3)], fill=rgba((172, 174, 178)))


def paint_board(t, x_m, w_m, kind='white'):
    d = ImageDraw.Draw(t)
    x0 = int(x_m * 32)
    ww = int(w_m * 32)
    y0 = WALL_H - m(2.2)
    hh = m(1.1)
    if kind == 'white':
        d.rectangle([x0 - 2, y0 - 2, x0 + ww + 1, y0 + hh + 1], fill=rgba((150, 154, 160)))
        d.rectangle([x0, y0, x0 + ww - 1, y0 + hh - 1], fill=rgba((246, 246, 244)))
        rng = random.Random(x0)
        for k in range(4):
            y = y0 + 8 + k * 9
            d.line([(x0 + 6, y), (x0 + 6 + rng.randint(20, ww - 14), y)],
                   fill=rgba(rng.choice([(40, 80, 180), (200, 50, 40), (40, 40, 40)])))
        d.rectangle([x0 + 4, y0 + hh, x0 + ww - 4, y0 + hh + 2], fill=rgba((120, 124, 130)))
    elif kind == 'cork':
        d.rectangle([x0 - 2, y0 - 2, x0 + ww + 1, y0 + hh + 1], fill=rgba((120, 84, 50)))
        d.rectangle([x0, y0, x0 + ww - 1, y0 + hh - 1], fill=rgba((196, 156, 104)))
        rng = random.Random(x0 + 3)
        for k in range(6):
            px = x0 + 4 + rng.randint(0, max(1, ww - 18))
            py = y0 + 4 + rng.randint(0, hh - 16)
            d.rectangle([px, py, px + 12, py + 10],
                        fill=rgba(rng.choice([(250, 250, 240), (250, 230, 120), (180, 220, 250)])))
    elif kind == 'topology':
        d.rectangle([x0 - 2, y0 - 2, x0 + ww + 1, y0 + hh + 1], fill=rgba((60, 64, 70)))
        d.rectangle([x0, y0, x0 + ww - 1, y0 + hh - 1], fill=rgba((246, 246, 244)))
        cx = x0 + ww // 2
        nodes = [(cx, y0 + 8), (cx - 20, y0 + 22), (cx + 20, y0 + 22), (cx - 30, y0 + 36),
                 (cx - 10, y0 + 36), (cx + 10, y0 + 36), (cx + 30, y0 + 36)]
        for a, b in ((0, 1), (0, 2), (1, 3), (1, 4), (2, 5), (2, 6)):
            d.line([nodes[a], nodes[b]], fill=rgba((40, 80, 180)))
        for i, (nx, ny) in enumerate(nodes):
            c = (40, 140, 90) if i == 0 else ((200, 120, 40) if i < 3 else (60, 60, 70))
            d.rectangle([nx - 3, ny - 2, nx + 3, ny + 2], fill=rgba(c))


def paint_extras(t, length, rng, theme, avoid):
    """Clock, AC unit, fire extinguisher, poster at free spots along a wall."""
    d = ImageDraw.Draw(t)

    def free(x0, x1):
        return all(x1 < a or x0 > b for a, b in avoid)

    x = length - 1.6
    if free(x - 0.6, x + 0.6):
        # split-type aircon high on the wall
        px = int(x * 32)
        d.rectangle([px - 14, 10, px + 14, 20], fill=rgba((246, 246, 246)))
        d.line([(px - 12, 18), (px + 12, 18)], fill=rgba((180, 180, 180)))
        avoid.append((x - 0.6, x + 0.6))
    x = length / 2 + 0.7
    if free(x - 0.2, x + 0.2):
        px = int(x * 32)
        d.ellipse([px - 5, 14, px + 5, 24], fill=rgba((250, 250, 250)), outline=rgba((40, 40, 40)))
        d.line([(px, 19), (px, 15)], fill=rgba((40, 40, 40)))
        d.line([(px, 19), (px + 3, 19)], fill=rgba((40, 40, 40)))
    x = 0.6
    if free(x - 0.3, x + 0.3):
        px = int(x * 32)
        d.rectangle([px - 2, WALL_H - 30, px + 2, WALL_H - 18], fill=rgba((210, 40, 40)))
        d.rectangle([px - 1, WALL_H - 32, px + 1, WALL_H - 30], fill=rgba((40, 40, 40)))


def build_walls(sc, rid, theme, back_doors, left_windows=True, boards=None, stairs_sign=None):
    """back_doors: list of (x_m, label, kind)."""
    img = Image.new('RGBA', (sc.width, sc.height), (0, 0, 0, 0))
    iso = Iso(img, sc.ox, sc.oy)
    W, H = sc.gw, sc.gh
    rng = random.Random(hash(rid) & 0xffff)
    back = wall_texture(W, theme, 3)
    avoid = []
    for x, label, kind in back_doors:
        paint_door(back, x, label, theme, kind)
        if kind.startswith('elevator'):
            avoid.append((x - 1.5, x + 1.8))
        else:
            avoid.append((x - 0.9, x + 0.9))
    for (x, w, kind) in (boards or []):
        paint_board(back, x, w, kind)
        avoid.append((x - 0.2, x + w + 0.2))
    if stairs_sign:
        sx, label = stairs_sign
        lw = text_width(label, 2) + 8
        dd = ImageDraw.Draw(back)
        px = int(sx * 32) - lw // 2
        dd.rectangle([px, 16, px + lw, 30], fill=rgba((40, 140, 80)))
        draw_text(back, px + 4, 19, label, (255, 255, 255), 2)
        avoid.append((sx - 1.5, sx + 1.5))
    paint_extras(back, W, rng, theme, avoid)
    left = wall_texture(H, theme, 5)
    if left_windows:
        x = 1.0
        while x + 1.4 < H - 0.6:
            paint_window(left, x)
            x += 3.0
    # caps (wall thickness) then faces
    iso.diamond(-0.3, -0.3, W + 0.25, 0, WALL_H, (88, 90, 98))
    iso.diamond(-0.3, 0, 0, H + 0.25, WALL_H, (88, 90, 98))
    iso.face_x(0, W, 0, 0, WALL_H, back)
    iso.face_y(0, H, 0, 0, WALL_H, P._shaded(left, 0.86))
    # wall end faces at the front cut
    iso.face_y(-0.3, 0, W + 0.25, 0, WALL_H, (120, 122, 130))
    iso.face_x(-0.3, 0, H + 0.25, 0, WALL_H, (140, 142, 150))
    return img


# ---------------------------------------------------------------------------
# Placement with overlap guard
# ---------------------------------------------------------------------------

class Room:
    def __init__(self, sc):
        self.sc = sc
        self.taken = []
        self.keep = []

    def keepout(self, x0, y0, x1, y1):
        self.keep.append((x0, y0, x1, y1))

    def fits(self, x0, y0, x1, y1, clearance=0.05):
        W, H = self.sc.gw, self.sc.gh
        if x0 < 0.05 or y0 < 0.05 or x1 > W - 0.05 or y1 > H - 0.05:
            return False
        for a in self.taken + self.keep:
            if x0 < a[2] + clearance and x1 > a[0] - clearance and \
                    y0 < a[3] + clearance and y1 > a[1] - clearance:
                return False
        return True

    def put(self, prop, x, y, name=None, key=None, solid=None, clearance=0.05):
        fw, fh = prop.fw, prop.fh
        if not self.fits(x, y, x + fw, y + fh, clearance):
            return None
        self.taken.append((x, y, x + fw, y + fh))
        return self.sc.place(prop, x, y, name=name, cache_key=key, solid=solid)

    def put_pair(self, desk_prop, chair_prop, x, y, gap=0.05):
        """Desk facing sw with a chair in front of it (toward +gy)."""
        o = self.put(desk_prop, x, y)
        if o and chair_prop is not None:
            cx = x + desk_prop.fw / 2 - chair_prop.fw / 2
            self.put(chair_prop, cx, y + desk_prop.fh + gap, key='chair_' + chair_prop.name)
        return o


# ---------------------------------------------------------------------------
# Furnishing recipes
# ---------------------------------------------------------------------------

def furnish(rid, room, W, H, theme):
    """Returns a list of wall boards [(x, width, kind)]."""
    boards = []
    r = room
    if '_hall_' in rid:
        for x in range(4, W - 5, 6):
            if abs((x + 0.8) - W / 2) > 2.6:
                r.put(_hall_bench(), x, H - 1.8, key='hbench')
        r.put(P.plant(), 0.3, H - 1.0, key='plant')
        r.put(P.water_dispenser('se'), 0.25, 3.0, key='water')
        r.put(P.trash_bin(), W - 0.6, H - 0.8, key='trash')
        if prefix(rid) == 'it':
            r.put(P.locker('se', 4), 0.2, 4.5, key='locker_se4')
        boards.append((7.6, 2.2, 'cork'))
        return boards

    if any(k in rid for k in ('server_room', 'server_closet')):
        pod_count = min(5, max(2, int((W - 6.0) // 0.72)))
        for idx in range(pod_count):
            r.put(P.rack('sw'), 4.0 + idx * 0.72, 0.3, key='rack_full')
        if H >= 9:
            for idx in range(pod_count):
                r.put(P.rack('sw', units=P.RACK_IDF), 4.0 + idx * 0.72, 3.6, key='rack_idf')
        r.put(P.shelf_metal('sw', 1.2), W - 2.8, 0.25, key='shelf_sw')
        r.put(P.ups_unit('se'), 0.25, 3.0, key='ups_se')
        r.put(P.machine('se', 1.0, 0.75, (220, 224, 230), 'crac'), 0.25, 4.4, key='crac')
        r.put_pair(P.pc_desk('sw'), P.chair('sw'), W - 2.6, H - 2.8)
        r.put(P.cabinet('se'), 0.25, H - 1.6, key='cabinet_se')
        r.put(P.cart('sw'), W - 4.4, H - 2.0, key='cart')
        r.put(P.crate('sw', 'crate'), W - 1.2, 1.2, key='crate')
        return boards

    if 'wiring_closet' in rid:
        r.put(P.wall_rack('sw'), 3.4, 0.2, key='wallrack')
        r.put(P.rack('sw', units=P.RACK_IDF), 4.6, 0.3, key='rack_idf')
        r.put(P.boxstack('se'), 0.3, 3.0, key='boxstack_se')
        r.put(P.cart('sw'), W - 1.6, H - 1.5, key='cart')
        r.put(P.shelf_metal('se', 1.2), 0.3, H - 2.6, key='shelf_se')
        return boards

    if any(k in rid for k in ('computer_lab', 'case_lab', 'teaching_lab', 'model_room',
                              'math_lab', 'security_lab')):
        boards.append((W / 2 - 1.2, 2.4, 'white' if 'math' in rid or 'model' in rid else 'topology'))
        r.put(P.desk('sw', 1.4, 0.7), W / 2 - 0.7, 1.4, key='tdesk')
        r.put(P.wall_rack('sw'), W - 1.4, 0.2, key='wallrack')
        seats = 3 if W >= 16 else 2
        bench_w = 0.8 * seats
        cols = max(1, int((W - 2.5) // (bench_w + 1.2)))
        rows = max(1, int((H - 4.2) // 2.0))
        x_start = (W - cols * (bench_w + 1.2) + 1.2) / 2
        for ry in range(rows):
            for cx in range(cols):
                bx = x_start + cx * (bench_w + 1.2)
                by = 3.2 + ry * 2.0
                if r.put(P.lab_bench('sw', seats), bx, by, key=f'lab{seats}'):
                    for s in range(seats):
                        r.put(P.stool('sw'), bx + 0.22 + s * 0.8, by + 0.75, key='stool')
        r.put(P.printer('se'), 0.3, 2.8, key='printer_se')
        return boards

    if any(k in rid for k in ('noc_office', 'console_room', 'security_ops', 'security_office')):
        r.put(P.noc_wall('sw', 3 if W >= 16 else 2), 3.4, 0.2, key=f'noc{3 if W >= 16 else 2}')
        r.put(P.rack('sw'), W - 1.2, 0.3, key='rack_full')
        for i, x in enumerate((3.6, 5.8, 8.0, 10.2)):
            if x + 1.2 < W - 1.5:
                r.put_pair(P.pc_desk('sw'), P.chair('sw'), x, 3.2)
        if 'security' in rid:
            r.put(P.cctv_desk('sw'), 3.6, H - 2.4, key='cctv')
        if rid == 'instr_security_ops':
            r.put(P.router_stand('sw', name='router'), W - 2.4, H - 1.8, key='rogue_rig')
        r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
        r.put(P.plant(), 0.3, H - 1.0, key='plant')
        return boards

    if 'help_desk' in rid:
        r.put(P.helpdesk_counter('sw'), 3.6, 2.0, key='helpdesk')
        r.put(P.rack('sw', units=P.RACK_IDF), W - 1.2, 0.3, key='rack_idf')
        r.put(P.shelf_metal('sw', 1.2), 3.6, 0.2, key='shelf_sw')
        r.put(P.printer('sw'), 5.2, 0.4, key='printer')
        r.put(P.sofa('sw', 2.0), 3.0, H - 1.6, key='sofa2')
        r.put(P.sofa('sw', 2.0), 6.0, H - 1.6, key='sofa2')
        r.put(P.plant(), 0.3, H - 1.0, key='plant')
        r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
        boards.append((W - 4.5, 1.8, 'cork'))
        return boards

    if 'front_counter' in rid or 'enrollment' in rid:
        r.put(P.counter('sw', min(W - 6.0, 8.0)), 3.4, 3.4, key='counter')
        x = 3.6
        while x + 1.2 < W - 1.5:
            r.put(P.pc_desk('sw'), x, 0.5, key='pcdesk')
            x += 2.0
        r.put(P.cabinet('se'), 0.3, 2.6, key='cabinet_se')
        x = 3.0
        while x + 0.55 < W - 1.0:
            r.put(P.armchair('sw'), x, H - 2.2, key='armchair')
            x += 0.9
        r.put(P.water_dispenser('se'), 0.3, H - 1.2, key='water')
        boards.append((W - 3.5, 2.0, 'cork'))
        return boards

    if 'records' in rid or 'archive' in rid:
        for row, y in enumerate([0.2] + [2.6 + 2.2 * i for i in range(int((H - 4) // 2.2))]):
            x = 3.4
            while x + 0.9 < W - 0.4:
                r.put(P.bookshelf('sw', 0.9, (150, 154, 160), 'cabinet', files=True), x, y,
                      key='files')
                x += 1.0
        r.put(P.table('sw', 1.6, 0.8, (180, 140, 90), 'desk'), 0.6, H - 2.0, key='rtable')
        r.put(P.cart('se', 'files_cart'), 0.3, 3.0, key='filescart_se')
        return boards

    if 'conference' in rid or 'defense' in rid:
        boards.append((W / 2 - 1.2, 2.4, 'white'))
        r.put(P.projector_screen('sw', 2.2), W / 2 - 1.1, 0.4, key='screen')
        tw = min(W - 6.0, 5.0)
        tx = W / 2 - tw / 2
        if 'defense' in rid:
            r.put(P.table('sw', tw, 0.8, (120, 84, 52), 'panel_table'), tx, 2.4, key='panel')
            for i in range(int(tw // 1.0)):
                r.put(P.chair('sw', (120, 40, 40)), tx + 0.25 + i * 1.0, 1.85, key='chair_red_back')
            r.put(P.podium('sw'), 2.4, 3.0, key='podium')
            x = 3.0
            while x + 0.55 < W - 1.0:
                r.put(P.armchair('sw'), x, H - 2.0, key='armchair')
                x += 0.9
        else:
            r.put(P.table('sw', tw, 1.2), tx, H / 2 - 0.6, key='ctable')
            for i in range(int(tw // 0.9)):
                r.put(P.chair('sw', (60, 60, 70)), tx + 0.2 + i * 0.9, H / 2 + 0.7, key='chair_c')
        r.put(P.plant(), 0.3, H - 1.0, key='plant')
        r.put(P.cabinet('se', name='cabinet'), 0.3, 3.0, key='cabinet_se')
        return boards

    if 'reyes' in rid or 'accounting' in rid or 'design_studio' in rid or 'mailroom' in rid:
        if 'mailroom' in rid:
            r.put(P.counter('sw', 4.0, glass=False), 3.4, 3.2, key='counter4')
            x = 3.4
            while x + 1.2 < W - 0.5:
                r.put(P.shelf_metal('sw', 1.2), x, 0.2, key='shelf_sw')
                x += 1.4
            r.put(P.cart('sw'), W - 2.0, H - 1.6, key='cart')
            r.put(P.boxstack('se'), 0.3, 3.0, key='boxstack_se')
            return boards
        if 'reyes' in rid:
            r.put(P.desk('sw', 1.8, 0.8, (110, 70, 40), pc=True), W / 2 - 0.9, 2.2, key='exec')
            r.put(P.chair('sw', (60, 40, 30)), W / 2 - 0.25, 1.6, key='chair_exec')
            r.put(P.bookshelf('sw', 1.4), 3.4, 0.2, key='book14')
            r.put(P.bookshelf('sw', 1.4), W - 2.0, 0.2, key='book14')
            r.put(P.sofa('sw', 2.0, (90, 60, 50)), 2.6, H - 1.6, key='sofa_exec')
            r.put(P.plant(), W - 0.8, H - 1.0, key='plant')
            r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
            return boards
        x = 3.6
        for row in range(int((H - 3) // 2.6)):
            x = 3.6
            while x + 1.2 < W - 0.8:
                r.put_pair(P.pc_desk('sw'), P.chair('sw'), x, 1.0 + row * 2.6)
                x += 2.2
        r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
        r.put(P.cabinet('se'), 0.3, 3.6, key='cabinet_se')
        r.put(P.printer('se'), 0.3, H - 1.4, key='printer_se')
        if 'design' in rid:
            boards.append((W / 2 - 1.0, 2.0, 'cork'))
        return boards

    # ---------------- BFPT plant rooms ----------------
    if 'processing' in rid or 'packaging' in rid:
        r.put(P.conveyor('sw', min(W - 7, 6.0)), 3.6, 3.0, key='conveyor')
        r.put(P.machine('sw', 1.4, 0.8), 3.6, 0.3, key='machine')
        r.put(P.machine('sw', 1.4, 0.8, (200, 120, 60), 'sealer'), 5.6, 0.3, key='sealer')
        r.put(P.steel_table('sw', 2.0, 0.8), 3.6, H - 2.0, key='steel2')
        r.put(P.steel_table('sw', 2.0, 0.8), 6.4, H - 2.0, key='steel2')
        r.put(P.wall_rack('sw'), W - 1.4, 0.2, key='wallrack')
        r.put(P.boxstack('se'), 0.3, 3.0, key='boxstack_se')
        r.put(P.crate('se', 'crate'), 0.3, 4.0, key='crate_se')
        r.put(P.pc_desk('sw'), W - 2.4, H - 2.2, key='pcdesk')
        return boards
    if 'cold' in rid or 'qc_lab' in rid:
        x = 3.6
        while x + 1.2 < W * 0.6:
            r.put(P.freezer('sw', 1.2), x, 0.3, key='freezer')
            x += 1.4
        r.put(P.steel_table('sw', 2.2, 0.8), 3.6, 3.4, key='steel22')
        r.put(P.wall_rack('sw'), W - 1.4, 0.2, key='wallrack')
        r.put(P.pc_desk('sw'), W - 2.6, H - 2.2, key='pcdesk')
        r.put(P.cart('se'), 0.3, 3.0, key='cart_se')
        return boards
    if 'sensor' in rid:
        r.put(P.noc_wall('sw', 2), 3.4, 0.2, key='noc2')
        r.put_pair(P.pc_desk('sw'), P.chair('sw'), 3.6, 3.0)
        r.put_pair(P.pc_desk('sw'), P.chair('sw'), 6.0, 3.0)
        r.put(P.rack('sw', units=P.RACK_IDF), W - 1.2, 0.3, key='rack_idf')
        r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
        return boards
    if 'repair_workshop' in rid or 'router_workshop' in rid:
        boards.append((W - 4.8, 2.2, 'topology'))
        r.put(P.workbench('sw'), 3.4, 0.25, key='workbench')
        if W > 12:
            r.put(P.workbench('sw', True, False), 5.6, 0.25, key='workbench_r')
        r.put(P.rack('sw', units=P.RACK_IDF), W - 1.2, 0.3, key='rack_idf')
        r.put(P.router_stand('sw', burnt='router' in rid), 4.0, 3.4,
              key='router_burnt' if 'router' in rid else 'router_ok')
        r.put(P.router_stand('sw'), 5.2, 3.4, key='router_ok')
        r.put_pair(P.pc_desk('sw'), P.chair('sw'), W - 3.4, 3.4)
        r.put(P.steel_table('sw', 2.0, 0.8), 4.0, H - 2.6, key='steel2')
        r.put(P.shelf_metal('se', 1.2), 0.25, 3.0, key='shelf_se')
        r.put(P.boxstack('se'), 0.25, 4.6, key='boxstack_se')
        r.put(P.cart('sw'), W - 2.4, H - 1.8, key='cart')
        r.put(P.locker('se', 2), 0.25, H - 1.6, key='locker_se2')
        r.put(P.stool('sw'), 4.0, 1.2, key='stool')
        return boards
    if 'transport' in rid or 'services' in rid:
        r.put(P.rack('sw'), 3.6, 0.3, key='rack_full')
        r.put(P.rack('sw'), 4.3, 0.3, key='rack_full')
        r.put(P.server_tower('sw'), 5.3, 0.6, key='tower')
        r.put(P.server_tower('sw'), 5.7, 0.6, key='tower')
        for x in (3.6, 6.0, 8.4):
            if x + 1.2 < W - 0.8:
                r.put_pair(P.pc_desk('sw'), P.chair('sw'), x, 3.4)
        boards.append((W - 4.0, 2.4, 'topology'))
        r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
        return boards

    # fallback office
    r.put_pair(P.pc_desk('sw'), P.chair('sw'), 3.6, 2.0)
    r.put(P.cabinet('se'), 0.3, 3.0, key='cabinet_se')
    return boards


def _hall_bench():
    import buildings as B
    return B.bench('sw')


# ---------------------------------------------------------------------------
# Room builder
# ---------------------------------------------------------------------------

def free_spot(sc, room, x, y, r=0.3):
    best = None
    for k in range(0, 60):
        for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1), (1, 1), (-1, 1), (1, -1),
                       (-1, -1)):
            gx, gy = x + dx * k * 0.25, y + dy * k * 0.25
            if 0.6 < gx < sc.gw - 0.6 and 0.6 < gy < sc.gh - 0.6 and not sc.blocked(gx, gy, 0.3):
                ok = all(not (a[0] - r < gx < a[2] + r and a[1] - r < gy < a[3] + r)
                         for a in room.keep)
                if ok:
                    return [round(gx, 2), round(gy, 2)]
    return best or [x, y]


def build_room(rid, out_root, links):
    meta = META[rid]
    W, H = C.room_dims(rid)
    pre = prefix(rid)
    theme = THEMES[pre]
    sc = Scene(W, H, top_margin=WALL_H + 40, side_margin=48, bottom_margin=48)
    sc.bounds = [0.3, 0.3, W - 0.3, H - 0.3]
    room = Room(sc)
    is_hall = '_hall_' in rid
    back_doors = []
    gap = None
    stairs_sign = None

    if is_hall:
        rooms = [d for d in meta['doors'] if d['to'] and d['to'].startswith('rooms/')
                 and '_hall_' not in d['to']]
        stairs = [d for d in meta['doors'] if d['to'] and '_hall_' in d['to']]
        exits = [d for d in meta['doors'] if d['to'] == 'campus']
        n = len(rooms)
        usable = W - 6.5
        for i, d in enumerate(rooms):
            x = round(2.4 + usable * (i + 0.5) / n, 2)
            target = d['to'].replace('rooms/', '')
            back_doors.append((x, d['label'], 'door'))
            room.keepout(x - 0.9, 0, x + 0.9, 2.2)
            sc.doors.append({'rect': [x - 0.6, 0.0, 1.2, 0.9], 'to': d['to'], 'label': d['label'],
                             'spawn_there': [ROOM_DOOR_X, 1.6], 'arrive_at': 'from_' + rid})
            sc.spawns.append({'id': 'from_' + target, 'gx': x, 'gy': 1.6, 'dir': 'SE'})
            links[target] = {'hall': rid, 'x': x}
        for d in stairs:
            up = '2f' in d['to']
            ex = round(W - 2.0, 2)
            back_doors.append((ex, None, 'elevator_up' if up else 'elevator_down'))
            sc.place(
                P.elevator_sill('sw', W=1.9, D=0.45),
                round(ex - 0.95, 2),
                0.02,
                cache_key='elevator_sill',
            )
            room.keepout(ex - 1.4, 0.0, W, 2.2)
            other = d['to'].replace('rooms/', '')
            ow, oh = C.room_dims(other)
            sc.doors.append({
                'rect': [round(ex - 0.9, 2), 0.0, 1.8, 0.9],
                'to': d['to'],
                'label': 'ELEVATOR ' + ('2F' if up else '1F'),
                'spawn_there': [round(ow - 2.0, 2), 1.6],
                'arrive_at': 'from_' + rid,
                'type': 'elevator',
            })
            sc.spawns.append({
                'id': 'from_' + other,
                'gx': ex,
                'gy': 1.6,
                'dir': 'SE',
            })
        for d in exits:
            bid = BUILDING_OF[pre]
            _, outside = C.entrance(bid)
            gx0, gx1 = W / 2 - 1.0, W / 2 + 1.0
            gap = (gx0, gx1)
            room.keepout(gx0 - 0.4, H - 2.4, gx1 + 0.4, H)
            sc.doors.append({'rect': [gx0, H - 0.9, 2.0, 0.9], 'to': 'campus', 'label': 'EXIT',
                             'spawn_there': outside, 'arrive_at': 'from_' + rid})
            sc.spawns.append({'id': 'from_campus', 'gx': round(W / 2, 2), 'gy': round(H - 1.4, 2),
                              'dir': 'NE'})
            sc.place(P.doormat('sw', 2.0, 0.9), gx0, H - 0.95, cache_key='mat')
    else:
        hall = [d for d in meta['doors'] if d['to']][0]
        back_doors.append((ROOM_DOOR_X, meta['doors'][0]['label'] if False else None, 'door'))
        room.keepout(ROOM_DOOR_X - 1.0, 0, ROOM_DOOR_X + 1.0, 2.4)
        hall_id = hall['to'].replace('rooms/', '')
        sc.doors.append({'rect': [ROOM_DOOR_X - 0.6, 0.0, 1.2, 0.9], 'to': hall['to'],
                         'label': hall['label'] or 'HALL',
                         'spawn_there': None, 'arrive_at': 'from_' + rid, '_hall': hall_id})
        sc.spawns.append({'id': 'from_' + hall_id, 'gx': ROOM_DOOR_X, 'gy': 1.6, 'dir': 'SE'})
        # keep a walking aisle from the door into the room while leaving left wall (0..1.1) open
        room.keepout(0.9, 0.0, 3.1, 2.6)
        room.keepout(1.15, 2.6, 2.95, H)

    boards = furnish(rid, room, W, H, theme)

    # NPCs
    npc_spots = []
    for i, npc in enumerate(meta['npcs']):
        want = (W * 0.55 + i * 1.4, H * 0.62) if not is_hall else (6 + i * 3, H * 0.6)
        spot = free_spot(sc, room, *want)
        npc_spots.append(spot)
        sc.spawns.append({'id': npc['id'], 'gx': spot[0], 'gy': spot[1], 'dir': npc['dir'],
                          'sprite_id': npc['sprite_id']})
        room.keepout(spot[0] - 0.4, spot[1] - 0.4, spot[0] + 0.4, spot[1] + 0.4)

    first = sc.spawns[0] if sc.spawns else {'gx': ROOM_DOOR_X, 'gy': 1.6}
    sc.spawns.insert(0, {'id': 'player_start', 'gx': first['gx'], 'gy': first['gy'], 'dir': 'SE'})

    # images
    out = os.path.join(out_root, rid)
    os.makedirs(out, exist_ok=True)
    for fn in os.listdir(out):
        os.remove(os.path.join(out, fn))
    floor = paint_floor(sc, floor_kind(rid), theme)
    front_curb(floor, sc, gap)
    if is_hall:
        _paint_hall_signs(floor, sc, rid, theme)
    floor.save(os.path.join(out, 'floor.png'), optimize=True)
    walls = build_walls(sc, rid, theme, back_doors, left_windows=True, boards=boards,
                        stairs_sign=stairs_sign)
    walls.save(os.path.join(out, 'walls.png'), optimize=True)
    layers = [
        {'name': 'floor', 'image': 'floor.png', 'x': 0, 'y': 0, 'priority': 0},
        {'name': 'walls', 'image': 'walls.png', 'x': 0, 'y': 1, 'priority': 1},
    ]
    layers[1]['y'] = 0
    if not sc.objects:
        sc.place(P.plant(), W - 0.8, H - 0.8, cache_key='plant')
    return sc, out, layers, meta


def _paint_hall_signs(img, sc, rid, theme):
    """Floor wayfinding: building and floor label painted near the entrance side."""
    name = META[rid]['name']
    lab = name.split(' - ')[-1] if ' - ' in name else name
    del lab


def build_white_room(out_root):
    """Builds the White Room zero-background orientation tutorial room."""
    rid = 'tutorial_white_room'
    W, H = 14, 12
    theme = dict(wall=(244, 248, 253), base=(176, 212, 236), accent=(56, 189, 248), sign='WHITE ROOM')
    sc = Scene(W, H, top_margin=WALL_H + 40, side_margin=48, bottom_margin=48)
    sc.bounds = [0.3, 0.3, W - 0.3, H - 0.3]
    room = Room(sc)

    gate_x = 7.0
    back_doors = [(gate_x, 'MAIN GATE', 'door')]
    room.keepout(gate_x - 1.2, 0.0, gate_x + 1.2, H - 0.4)
    sc.doors.append({
        'rect': [gate_x - 0.8, 0.0, 1.6, 1.0],
        'to': 'campus',
        'label': 'OROQUIETA MAIN GATE',
        'spawn_there': [59.5, 94.8],
        'arrive_at': 'from_white_room',
    })

    # Supply cabinet on the left and practice rack on the right
    r = room
    r.put(P.cabinet('se'), 2.2, 4.4, key='cabinet_se')
    r.put(P.rack('sw', units=P.RACK_IDF), 10.6, 4.4, key='rack_idf')
    r.keepout(2.0, 4.0, 11.4, 7.6)

    sc.spawns = [
        {'id': 'player_start', 'gx': 7.0, 'gy': 9.4, 'dir': 'NE'},
        {'id': 'ping', 'gx': 5.2, 'gy': 5.6, 'dir': 'SE', 'sprite_id': 'ping'},
    ]

    # Pure bright white isometric grid with cyan step-1 target ring at (7.0, 6.2)
    floor = Image.new('RGBA', (sc.width, sc.height), (0, 0, 0, 0))
    ys, xs = np.mgrid[0:sc.height, 0:sc.width].astype(np.float32)
    dx = (xs + 0.5 - sc.ox) / 32.0
    dy = (ys + 0.5 - sc.oy) / 16.0
    gx = (dx + dy) / 2.0
    gy = (dy - dx) / 2.0
    inside = (gx >= 0) & (gy >= 0) & (gx < sc.gw) & (gy < sc.gh)
    col = np.zeros(gx.shape + (3,), dtype=np.float32)
    col[inside] = np.array([245.0, 248.0, 253.0], dtype=np.float32)
    grid_line = ((gx % 1.0) < 0.05) | ((gy % 1.0) < 0.05)
    col[inside & grid_line] = np.array([200.0, 228.0, 244.0], dtype=np.float32)
    d2 = (gx - 7.0) ** 2 + (gy - 6.2) ** 2
    ring = (d2 >= 0.42) & (d2 <= 0.78)
    inner_dot = d2 <= 0.14
    col[inside & ring] = np.array([56.0, 232.0, 255.0], dtype=np.float32)
    col[inside & inner_dot] = np.array([243.0, 168.0, 51.0], dtype=np.float32)

    arr = np.zeros(gx.shape + (4,), dtype=np.uint8)
    arr[..., :3] = np.clip(col, 0, 255).astype(np.uint8)
    arr[..., 3] = np.where(inside, 255, 0)
    floor = Image.fromarray(arr, 'RGBA')
    front_curb(floor, sc, None)

    out = os.path.join(out_root, rid)
    os.makedirs(out, exist_ok=True)
    for fn in os.listdir(out):
        os.remove(os.path.join(out, fn))
    floor.save(os.path.join(out, 'floor.png'), optimize=True)
    walls = build_walls(sc, rid, theme, back_doors, left_windows=False, boards=[(3.4, 2.2, 'topology')])
    walls.save(os.path.join(out, 'walls.png'), optimize=True)
    layers = [
        {'name': 'floor', 'image': 'floor.png', 'x': 0, 'y': 0, 'priority': 0},
        {'name': 'walls', 'image': 'walls.png', 'x': 0, 'y': 0, 'priority': 1},
    ]
    bad = sc.reach_check(
        [sc.spawns[0]['gx'], sc.spawns[0]['gy']],
        [(d['label'], d['rect'][0] + d['rect'][2] / 2, d['rect'][1] + d['rect'][3] / 2) for d in sc.doors] +
        [(s['id'], s['gx'], s['gy']) for s in sc.spawns],
        step=0.25,
    )
    sc.finalize(out, layers=layers, group_files={'props': 'objects.png'}, extra={
        'id': rid, 'kind': 'room', 'name': 'WHITE ROOM ORIENTATION', 'building': 'TUTORIAL',
        'floor_level': '1F', 'owner': 'ping', 'lesson': 'Zero-background orientation and first ping',
    })
    return bad


def build_all(out_root):
    links = {}
    built = []
    halls = [r for r in META if '_hall_' in r]
    others = [r for r in META if '_hall_' not in r]
    for rid in halls + others:
        built.append((rid,) + build_room(rid, out_root, links))
    report = {}
    keys = {}
    for rid, sc, out, layers, meta in built:
        for d in sc.doors:
            if '_hall' in d:
                hid = d.pop('_hall')
                x = links.get(rid, {}).get('x', 4.0)
                d['spawn_there'] = [x, 1.6]
                del hid
        bad = sc.reach_check([sc.spawns[0]['gx'], sc.spawns[0]['gy']],
                             [(d['label'], d['rect'][0] + d['rect'][2] / 2,
                               d['rect'][1] + d['rect'][3] / 2) for d in sc.doors] +
                             [(s['id'], s['gx'], s['gy']) for s in sc.spawns], step=0.25)
        blocked = [s['id'] for s in sc.spawns if sc.blocked(s['gx'], s['gy'])]
        if bad or blocked:
            report[rid] = {'unreachable': bad, 'blocked': blocked}
        sc.finalize(out, layers=layers, group_files={'props': 'objects.png'}, extra={
            'id': rid, 'kind': 'room', 'name': meta['name'], 'building': meta['building'],
            'floor_level': meta['floor_level'], 'owner': meta['owner'], 'lesson': meta['lesson'],
        })
        if not os.path.exists(os.path.join(out, 'objects.png')):
            Image.new('RGBA', (1, 1)).save(os.path.join(out, 'objects.png'))
        keys[rid] = [ROOM_DOOR_X, 1.6]
    white_bad = build_white_room(out_root)
    if white_bad:
        report['tutorial_white_room'] = {'unreachable': white_bad, 'blocked': []}
    return report, keys


if __name__ == '__main__':
    import sys
    out_root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'assets', 'images', 'rooms')
    rep, keys = build_all(out_root)
    print('rooms built:', len(keys))
    print('problems:', json.dumps(rep, indent=1))
