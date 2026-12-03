"""Isometric pixel-art primitives for the NetTrace map generator.

Grid convention (matches lib/flame/iso_map_component.dart):
    screen_x = ox + (gx - gy) * 32
    screen_y = oy + (gx + gy) * 16
One tile equals one metre. Heights use PX_PER_M screen pixels per metre.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw

TW, TH = 64, 32
PX_PER_M = 42


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(v)))


def shade(c, f):
    if len(c) == 4:
        return (clamp(c[0] * f), clamp(c[1] * f), clamp(c[2] * f), c[3])
    return (clamp(c[0] * f), clamp(c[1] * f), clamp(c[2] * f), 255)


def mix(a, b, t):
    return tuple(clamp(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def rgba(c):
    return c if len(c) == 4 else (c[0], c[1], c[2], 255)


def m(meters):
    """Metres to screen pixels (vertical)."""
    return int(round(meters * PX_PER_M))


# ---------------------------------------------------------------------------
# Flat face textures (drawn axis-aligned, then sheared into iso space)
# ---------------------------------------------------------------------------

def tex(w, h, color):
    return Image.new('RGBA', (max(1, int(w)), max(1, int(h))), rgba(color))


def tex_noise(w, h, color, amount=0.06, seed=1):
    rng = np.random.default_rng(int(seed * 100))
    base = np.array(rgba(color), dtype=np.float32)
    arr = np.tile(base, (max(1, int(h)), max(1, int(w)), 1))
    n = rng.uniform(1 - amount, 1 + amount, size=arr.shape[:2])
    arr[..., :3] *= n[..., None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGBA')


def tex_brick(w, h, brick, mortar, bw=8, bh=3, seed=3):
    img = tex(w, h, mortar)
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    row = 0
    y = 0
    while y < h:
        off = (bw // 2) if row % 2 else 0
        x = -off
        while x < w:
            f = rng.uniform(0.88, 1.08)
            d.rectangle([x, y, x + bw - 2, y + bh - 2], fill=shade(brick, f))
            x += bw
        y += bh
        row += 1
    return img


def tex_siding(w, h, color, step=4):
    img = tex(w, h, color)
    d = ImageDraw.Draw(img)
    for y in range(step - 1, int(h), step):
        d.line([(0, y), (w, y)], fill=shade(color, 0.86))
    return img


# ---------------------------------------------------------------------------
# Canvas wrapper
# ---------------------------------------------------------------------------

class Iso:
    def __init__(self, img, ox, oy):
        self.img = img
        self.ox = ox
        self.oy = oy
        self.draw = ImageDraw.Draw(img)

    def s(self, gx, gy, h=0.0):
        return (self.ox + (gx - gy) * 32.0, self.oy + (gx + gy) * 16.0 - h)

    def si(self, gx, gy, h=0.0):
        x, y = self.s(gx, gy, h)
        return (int(round(x)), int(round(y)))

    def poly(self, pts, fill=None, outline=None):
        p = [self.s(*pt) for pt in pts]
        self.draw.polygon(p, fill=rgba(fill) if fill else None,
                          outline=rgba(outline) if outline else None)

    def line(self, pts, color, width=1):
        p = [self.si(*pt) for pt in pts]
        self.draw.line(p, fill=rgba(color), width=width)

    def diamond(self, x0, y0, x1, y1, h, fill, outline=None):
        self.poly([(x0, y0, h), (x1, y0, h), (x1, y1, h), (x0, y1, h)], fill, outline)

    # Faces --------------------------------------------------------------
    def _composite(self, arr, X, Y):
        layer = Image.fromarray(arr, 'RGBA')
        self.img.alpha_composite(layer, dest=(int(X), int(Y))) if X >= 0 and Y >= 0 else \
            self._composite_clip(layer, int(X), int(Y))

    def _composite_clip(self, layer, X, Y):
        cx = max(0, -X)
        cy = max(0, -Y)
        if cx >= layer.width or cy >= layer.height:
            return
        layer = layer.crop((cx, cy, layer.width, layer.height))
        self.img.alpha_composite(layer, dest=(X + cx, Y + cy))

    def face_x(self, x0, x1, y, h0, h1, texture):
        """Face on plane gy=y spanning gx x0..x1 (faces south-west, the left visible side)."""
        w = int(round((x1 - x0) * 32))
        hh = int(round(h1 - h0))
        if w <= 0 or hh <= 0:
            return
        t = texture if isinstance(texture, Image.Image) else tex(w, hh, texture)
        t = t.resize((w, hh), Image.NEAREST) if t.size != (w, hh) else t
        src = np.array(t)
        out = np.zeros((hh + w // 2 + 2, w, 4), dtype=np.uint8)
        for c in range(w):
            o = c // 2
            out[o:o + hh, c] = src[:, c]
        X, Y = self.si(x0, y, h1)
        self._composite(out, X, Y)

    def face_y(self, y0, y1, x, h0, h1, texture):
        """Face on plane gx=x spanning gy y0..y1 (faces south-east, the right visible side).
        Texture column 0 sits at the y1 end (screen left)."""
        w = int(round((y1 - y0) * 32))
        hh = int(round(h1 - h0))
        if w <= 0 or hh <= 0:
            return
        t = texture if isinstance(texture, Image.Image) else tex(w, hh, texture)
        t = t.resize((w, hh), Image.NEAREST) if t.size != (w, hh) else t
        src = np.array(t)
        out = np.zeros((hh + w // 2 + 2, w, 4), dtype=np.uint8)
        for c in range(w):
            o = (w - 1 - c) // 2
            out[o:o + hh, c] = src[:, c]
        X, _ = self.si(x, y1, h1)
        _, Y = self.si(x, y0, h1)
        self._composite(out, X, Y)

    def box(self, x0, y0, x1, y1, h0, h1, top, left, right, edge=None):
        """Solid box. `left` paints the gy=y1 face, `right` paints the gx=x1 face."""
        self.face_x(x0, x1, y1, h0, h1, left)
        self.face_y(y0, y1, x1, h0, h1, right)
        if top is not None:
            self.diamond(x0, y0, x1, y1, h1, top)
        if edge:
            self.line([(x0, y1, h1), (x1, y1, h1), (x1, y0, h1)], edge)
            self.line([(x1, y1, h0), (x1, y1, h1)], edge)

    def shadow(self, x0, y0, x1, y1, alpha=60, grow=0.15):
        layer = Image.new('RGBA', self.img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        pts = [self.s(x0 - grow * 0.3, y0 + grow), self.s(x1 + grow, y0 + grow),
               self.s(x1 + grow, y1 + grow), self.s(x0 - grow * 0.3, y1 + grow)]
        d.polygon(pts, fill=(10, 20, 15, alpha))
        self.img.alpha_composite(layer)


def outline_alpha(img, color=(24, 20, 30, 255), only_outer=True):
    """Adds a one-pixel dark silhouette outline around opaque pixels."""
    arr = np.array(img)
    a = arr[..., 3] > 40
    grown = a.copy()
    grown[1:, :] |= a[:-1, :]
    grown[:-1, :] |= a[1:, :]
    grown[:, 1:] |= a[:, :-1]
    grown[:, :-1] |= a[:, 1:]
    edge = grown & ~a
    arr[edge] = color
    return Image.fromarray(arr, 'RGBA')


def crop_alpha(img, pad=1):
    bbox = img.getbbox()
    if bbox is None:
        return img.crop((0, 0, 1, 1)), (0, 0)
    x0, y0, x1, y1 = bbox
    x0 = max(0, x0 - pad)
    y0 = max(0, y0 - pad)
    x1 = min(img.width, x1 + pad)
    y1 = min(img.height, y1 + pad)
    return img.crop((x0, y0, x1, y1)), (x0, y0)


# ---------------------------------------------------------------------------
# Tiny pixel font (3x5) for signs and labels
# ---------------------------------------------------------------------------

_FONT = {
    'A': '010101111101101', 'B': '110101110101110', 'C': '011100100100011',
    'D': '110101101101110', 'E': '111100110100111', 'F': '111100110100100',
    'G': '011100101101011', 'H': '101101111101101', 'I': '111010010010111',
    'J': '001001001101010', 'K': '101101110101101', 'L': '100100100100111',
    'M': '101111111101101', 'N': '110101101101101', 'O': '010101101101010',
    'P': '110101110100100', 'Q': '010101101110011', 'R': '110101110101101',
    'S': '011100010001110', 'T': '111010010010010', 'U': '101101101101111',
    'V': '101101101101010', 'W': '101101111111101', 'X': '101101010101101',
    'Y': '101101010010010', 'Z': '111001010100111', '0': '111101101101111',
    '1': '010110010010111', '2': '110001010100111', '3': '110001010001110',
    '4': '101101111001001', '5': '111100110001110', '6': '011100111101111',
    '7': '111001010010010', '8': '111101111101111', '9': '111101111001110',
    '-': '000000111000000', '.': '000000000000010', ' ': '000000000000000',
    '/': '001001010100100', ':': '000010000010000', "'": '010010000000000',
    '&': '010101010101011',
}


def text_width(s, scale=1):
    return (len(s) * 4 - 1) * scale


def draw_text(img, x, y, s, color, scale=1):
    d = ImageDraw.Draw(img)
    cx = x
    for ch in s.upper():
        g = _FONT.get(ch, _FONT[' '])
        for i, bit in enumerate(g):
            if bit == '1':
                px = cx + (i % 3) * scale
                py = y + (i // 3) * scale
                d.rectangle([px, py, px + scale - 1, py + scale - 1], fill=rgba(color))
        cx += 4 * scale


# ---------------------------------------------------------------------------
# Atlas packing (shelf packer)
# ---------------------------------------------------------------------------

def pack(sprites, max_w=2048):
    """sprites: list of PIL images. Returns (atlas, [(x, y)])."""
    order = sorted(range(len(sprites)), key=lambda i: -sprites[i].height)
    pos = [None] * len(sprites)
    x = y = shelf_h = 0
    width = max(max_w, max((s.width for s in sprites), default=1))
    for i in order:
        s = sprites[i]
        if x + s.width > width:
            x = 0
            y += shelf_h + 1
            shelf_h = 0
        pos[i] = (x, y)
        x += s.width + 1
        shelf_h = max(shelf_h, s.height)
    total_h = y + shelf_h + 1
    atlas = Image.new('RGBA', (width, max(1, total_h)), (0, 0, 0, 0))
    for i, s in enumerate(sprites):
        atlas.alpha_composite(s, dest=pos[i])
    return atlas, pos


# ---------------------------------------------------------------------------
# Depth ordering consistent with IsoMapComponent.priorityFor
# ---------------------------------------------------------------------------

def depth_sort(objs):
    """objs: list of dicts with 'footprint' [x0,y0,x1,y1] and screen 'x','y','w','h'.
    Assigns 'priority' in steps of 10 so the player can slot between objects."""
    n = len(objs)
    rects = [(o['x'], o['y'], o['x'] + o['w'], o['y'] + o['h']) for o in objs]

    def before(a, b):
        A = objs[a]['footprint']
        B = objs[b]['footprint']
        ab_x = A[2] <= B[0] + 1e-6
        ab_y = A[3] <= B[1] + 1e-6
        ba_x = B[2] <= A[0] + 1e-6
        ba_y = B[3] <= A[1] + 1e-6
        if (ab_x or ab_y) and not (ba_x or ba_y):
            return True
        return False

    edges = [[] for _ in range(n)]
    indeg = [0] * n
    # spatial bucketing on screen rects to limit pair checks
    cell = 256
    buckets = {}
    for i, r in enumerate(rects):
        for bx in range(int(r[0] // cell), int(r[2] // cell) + 1):
            for by in range(int(r[1] // cell), int(r[3] // cell) + 1):
                buckets.setdefault((bx, by), []).append(i)
    seen = set()
    for lst in buckets.values():
        for ii in range(len(lst)):
            for jj in range(ii + 1, len(lst)):
                a, b = lst[ii], lst[jj]
                key = (a, b) if a < b else (b, a)
                if key in seen:
                    continue
                seen.add(key)
                ra, rb = rects[a], rects[b]
                if ra[2] <= rb[0] or rb[2] <= ra[0] or ra[3] <= rb[1] or rb[3] <= ra[1]:
                    continue
                if before(a, b):
                    edges[a].append(b)
                    indeg[b] += 1
                elif before(b, a):
                    edges[b].append(a)
                    indeg[a] += 1

    def depth(i):
        f = objs[i]['footprint']
        return (f[2] + f[3], f[0] + f[1])

    import heapq
    heap = [(depth(i), i) for i in range(n) if indeg[i] == 0]
    heapq.heapify(heap)
    order = []
    done = [False] * n
    while len(order) < n:
        if not heap:
            # cycle fallback: pick the shallowest unfinished node
            rest = [i for i in range(n) if not done[i]]
            i = min(rest, key=depth)
            indeg[i] = 0
            heapq.heappush(heap, (depth(i), i))
        _, i = heapq.heappop(heap)
        if done[i]:
            continue
        done[i] = True
        order.append(i)
        for j in edges[i]:
            indeg[j] -= 1
            if indeg[j] == 0 and not done[j]:
                heapq.heappush(heap, (depth(j), j))
    for rank, i in enumerate(order):
        objs[i]['priority'] = 10 + rank * 10
    return objs
