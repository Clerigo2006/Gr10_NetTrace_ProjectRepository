"""Ground tileset: 64x32 diamond tiles painted with a per-pixel (u, v) function.

u runs along gx inside the tile, v runs along gy. Both lie in [0, 1).
"""
import math
import random

import numpy as np
from PIL import Image

TILE_W, TILE_H = 64, 32

GRASS_BASE = (94, 152, 70)
GRASS_DARK = (74, 124, 58)
ASPHALT = (76, 78, 84)
LINE_W = (232, 232, 224)
LINE_Y = (236, 196, 72)
SIDEWALK = (196, 192, 182)
PAVER = (188, 156, 124)
FIELD_A = (88, 160, 70)
FIELD_B = (80, 150, 64)
COURT = (186, 104, 70)
COURT_IN = (64, 112, 156)
SOIL = (104, 74, 52)
TRACK = (176, 92, 70)

KINDS = [
    'grass_a', 'grass_b', 'grass_c', 'grass_dark',
    'asphalt', 'asphalt_line_x', 'asphalt_line_y', 'asphalt_edge',
    'sidewalk', 'pavers', 'pavers_b',
    'field_a', 'field_b', 'field_line_x', 'field_line_y', 'field_line_xy',
    'court', 'court_line_x', 'court_line_y', 'court_in',
    'parking', 'parking_stall_x', 'parking_stall_y',
    'crosswalk_x', 'crosswalk_y',
    'soil_red', 'soil_yellow', 'soil', 'track', 'grass_flowers',
    'asphalt_manhole',
]
IDX = {k: i for i, k in enumerate(KINDS)}


def _noise(rng, base, amt):
    f = rng.uniform(1 - amt, 1 + amt)
    return tuple(max(0, min(255, int(c * f))) for c in base)


def _shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def _paint_grass(kind, u, v, px, py, rng, sheet, cx, cy):
    """Paints seamless grass base, upright blade tufts, clover, and wildflowers."""
    base = GRASS_DARK if kind == 'grass_dark' else GRASS_BASE
    tile = np.zeros((TILE_H, TILE_W, 4), dtype=np.uint8)
    valid = np.zeros((TILE_H, TILE_W), dtype=bool)
    for y in range(TILE_H):
        for x in range(TILE_W):
            dx = (x + 0.5) - 32
            dy = (y + 0.5)
            uu = (dx / 32 + dy / 16) / 2
            vv = (dy / 16 - dx / 32) / 2
            if -0.03 <= uu <= 1.03 and -0.03 <= vv <= 1.03:
                uu_c = max(0.0, min(0.999, uu))
                vv_c = max(0.0, min(0.999, vv))
                valid[y, x] = True
                # Gentle interior texture while keeping diamond borders seamless
                edge = min(uu_c, 1 - uu_c, vv_c, 1 - vv_c)
                jitter = 0.025 if edge > 0.10 else 0.005
                col = _noise(rng, base, jitter)
                if kind == 'grass_dark' and edge > 0.06 and rng.random() < 0.08:
                    col = rng.choice([(66, 110, 50), (88, 134, 62), (96, 84, 56)])
                tile[y, x] = (*col, 255)

    tuft_count = {'grass_a': 5, 'grass_b': 7, 'grass_c': 9, 'grass_dark': 6,
                  'grass_flowers': 7}[kind]
    sun_lime = (122, 178, 84) if kind != 'grass_dark' else (96, 146, 68)
    deep_sh = (72, 122, 54) if kind != 'grass_dark' else (54, 96, 42)
    soil_dot = (106, 92, 62)

    for _ in range(tuft_count):
        tx = rng.randint(10, TILE_W - 11)
        ty = rng.randint(7, TILE_H - 6)
        if not valid[ty, tx]:
            continue
        # Root shadow + 2-3 px angled blades
        if ty + 1 < TILE_H and valid[ty + 1, tx]:
            tile[ty + 1, tx] = (*deep_sh, 255)
        for bx, by in ((tx, ty), (tx - 1, max(0, ty - 1)), (tx + 1, max(0, ty - 1)),
                       (tx, max(0, ty - 2))):
            if 0 <= bx < TILE_W and 0 <= by < TILE_H and valid[by, bx]:
                tile[by, bx] = (*sun_lime, 255)

    # Small clover / soil flecks
    for _ in range(3):
        fx = rng.randint(12, TILE_W - 13)
        fy = rng.randint(8, TILE_H - 7)
        if valid[fy, fx]:
            c = soil_dot if rng.random() < 0.35 else _shade(base, 0.85)
            tile[fy, fx] = (*c, 255)

    if kind == 'grass_flowers':
        for _ in range(4):
            fx = rng.randint(14, TILE_W - 15)
            fy = rng.randint(9, TILE_H - 8)
            if not valid[fy, fx]:
                continue
            petal = rng.choice([(248, 244, 218), (242, 206, 78), (232, 134, 152)])
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if 0 <= fx + dx < TILE_W and 0 <= fy + dy < TILE_H and valid[fy + dy, fx + dx]:
                    tile[fy + dy, fx + dx] = (*petal, 255)
            tile[fy, fx] = (232, 182, 52, 255)

    sheet[cy:cy + TILE_H, cx:cx + TILE_W] = tile


def _paint(kind, u, v, rng, px, py):
    if kind.startswith('asphalt') or kind.startswith('parking') or kind.startswith('crosswalk'):
        col = _noise(rng, ASPHALT, 0.065)
        # Mineral aggregate flecks
        r = rng.random()
        if r < 0.04:
            col = (94, 96, 102)
        elif r < 0.08:
            col = (60, 62, 68)
        # Subtle darkened wheel wear bands along traffic lanes
        if kind in ('asphalt', 'asphalt_line_x', 'asphalt_line_y', 'asphalt_manhole'):
            if abs(v - 0.28) < 0.06 or abs(v - 0.72) < 0.06 or \
                    abs(u - 0.28) < 0.06 or abs(u - 0.72) < 0.06:
                col = _shade(col, 0.94)
        if kind == 'asphalt_edge' and (u < 0.05 or v < 0.05):
            return LINE_W
        if kind == 'asphalt_line_x' and abs(v - 0.5) < 0.045 and (u < 0.55):
            return LINE_Y
        if kind == 'asphalt_line_y' and abs(u - 0.5) < 0.045 and (v < 0.55):
            return LINE_Y
        if kind == 'parking_stall_x' and abs(v - 0.025) < 0.04:
            return LINE_W
        if kind == 'parking_stall_y' and abs(u - 0.025) < 0.04:
            return LINE_W
        if kind == 'crosswalk_x' and (int(v * 6) % 2 == 0) and 0.12 < u < 0.88:
            return LINE_W
        if kind == 'crosswalk_y' and (int(u * 6) % 2 == 0) and 0.12 < v < 0.88:
            return LINE_W
        if kind == 'asphalt_manhole':
            du = u - 0.5
            dv = v - 0.5
            dist = math.hypot(du, dv)
            if 0.20 < dist <= 0.24:
                return (52, 54, 60)
            if dist <= 0.20:
                if (int((u + 1) * 16) + int((v + 1) * 16)) % 2 == 0:
                    return (92, 96, 104)
                return (62, 66, 72)
        return col

    if kind == 'sidewalk':
        # Beveled concrete slab joints: sunlit top-left highlight, shaded bottom-right groove
        if u < 0.04 or v < 0.04:
            return (156, 152, 142)
        if (0.04 <= u < 0.08) or (0.04 <= v < 0.08):
            return (214, 210, 200)
        if abs(u - 0.5) < 0.025 or abs(v - 0.5) < 0.025:
            return (172, 168, 158)
        col = _noise(rng, SIDEWALK, 0.035)
        if rng.random() < 0.03:
            col = _shade(col, 0.88)
        return col

    if kind in ('pavers', 'pavers_b'):
        # Running-bond staggered brickwork (offset alternate rows by 0.5 brick)
        bv = int(v * 4)
        fv = v * 4 - bv
        u_shift = (u * 3 + (0.5 if bv % 2 == 1 else 0.0))
        bu = int(u_shift)
        fu = u_shift - bu
        if fv < 0.11 or fu < 0.09:
            return (138, 114, 92) if kind == 'pavers' else (146, 142, 134)
        if fv < 0.18 or fu < 0.16:
            return (208, 180, 148) if kind == 'pavers' else (212, 208, 198)
        if kind == 'pavers':
            palette = [(188, 152, 120), (178, 142, 110), (196, 162, 130), (172, 138, 108)]
        else:
            palette = [(198, 194, 184), (186, 182, 172), (206, 202, 192), (178, 174, 164)]
        base = palette[(bu * 7 + bv * 13) % len(palette)]
        col = _noise(rng, base, 0.035)
        if rng.random() < 0.02:
            col = (116, 138, 86) if kind == 'pavers' else (150, 148, 140)
        return col

    if kind.startswith('field'):
        base = FIELD_A if kind != 'field_b' else FIELD_B
        if kind in ('field_line_x', 'field_line_xy') and abs(v - 0.5) < 0.055:
            return LINE_W
        if kind in ('field_line_y', 'field_line_xy') and abs(u - 0.5) < 0.055:
            return LINE_W
        col = _noise(rng, base, 0.04)
        if rng.random() < 0.04:
            col = _shade(base, 1.09)
        return col

    if kind.startswith('court'):
        base = COURT_IN if kind == 'court_in' else COURT
        if kind == 'court_line_x' and abs(v - 0.5) < 0.055:
            return LINE_W
        if kind == 'court_line_y' and abs(u - 0.5) < 0.055:
            return LINE_W
        return _noise(rng, base, 0.03)

    if kind in ('soil_red', 'soil_yellow', 'soil'):
        if kind != 'soil':
            # Pixel flower bush clusters arranged in 2x2 tidy garden clumps
            cu = (u * 2.5) % 1.0 - 0.5
            cv = (v * 2.5) % 1.0 - 0.5
            r2 = cu * cu + cv * cv
            if r2 < 0.14:
                if r2 < 0.05 and rng.random() < 0.72:
                    return rng.choice([(226, 62, 68), (242, 92, 92)]) if kind == 'soil_red' \
                        else rng.choice([(242, 198, 56), (250, 222, 98)])
                return rng.choice([(58, 126, 52), (76, 148, 64), (44, 102, 42)])
        col = _noise(rng, SOIL, 0.10)
        if rng.random() < 0.06:
            col = (82, 58, 40)
        return col

    if kind == 'track':
        return _noise(rng, TRACK, 0.05)

    return (255, 0, 255)


def build_tileset():
    cols = 8
    rows = (len(KINDS) + cols - 1) // cols
    sheet = np.zeros((rows * TILE_H, cols * TILE_W, 4), dtype=np.uint8)
    for i, kind in enumerate(KINDS):
        rng = random.Random(i * 31 + 7)
        cx, cy = (i % cols) * TILE_W, (i // cols) * TILE_H
        if kind in ('grass_a', 'grass_b', 'grass_c', 'grass_dark', 'grass_flowers'):
            _paint_grass(kind, 0, 0, 0, 0, rng, sheet, cx, cy)
            continue
        for py in range(TILE_H):
            for px in range(TILE_W):
                dx = (px + 0.5) - 32
                dy = (py + 0.5)
                u = (dx / 32 + dy / 16) / 2
                v = (dy / 16 - dx / 32) / 2
                if -0.03 <= u <= 1.03 and -0.03 <= v <= 1.03:
                    u_c = max(0.0, min(0.999, u))
                    v_c = max(0.0, min(0.999, v))
                    c = _paint(kind, u_c, v_c, rng, px, py)
                    sheet[cy + py, cx + px] = (*c[:3], 255)
    return Image.fromarray(sheet, 'RGBA'), cols
