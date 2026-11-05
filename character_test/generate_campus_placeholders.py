# -*- coding: utf-8 -*-
"""
NetTrace -- Open World Campus Map: Placeholder PNG Generator
============================================================
Generates color-blocked placeholder PNGs for the open_world_campus map
so you can test the layout in-game while final pixel art is being drawn.

Outputs (all 3840 x 2400 px):
  - ground.png      <- color-coded isometric zone map
  - background.png  <- dark storm-night sky gradient
  - lights.png      <- lamp glow halos (additive blend)
  - vignette.png    <- edge darkening overlay
  - objects.png     <- building label badges

Run from the character_test folder:
  python generate_campus_placeholders.py
"""

import os, math, random
from PIL import Image, ImageDraw, ImageFont

# ---------------------------------------------------------------------------
# Output path (relative to this script)
# ---------------------------------------------------------------------------
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(
    SCRIPT_DIR,
    "assets", "nettrace_sprites_v3",
    "nettrace_env", "open_world_campus"
)
os.makedirs(OUT_DIR, exist_ok=True)

# ---------------------------------------------------------------------------
# Map constants
# ---------------------------------------------------------------------------
GRID_W, GRID_H   = 60, 50
TILE_W, TILE_H   = 64, 32
IMG_W,  IMG_H    = 3840, 2400
ORIGIN_X, ORIGIN_Y = 1920, 400

# ---------------------------------------------------------------------------
# Isometric helpers
# ---------------------------------------------------------------------------
def iso_screen(gx, gy):
    """Grid coords -> screen (cx, cy) of tile center."""
    sx = ORIGIN_X + (gx - gy) * (TILE_W // 2)
    sy = ORIGIN_Y + (gx + gy) * (TILE_H // 2)
    return sx, sy

def zone_poly(gx1, gy1, gx2, gy2):
    """Return the 4 screen corners (TL, TR, BR, BL) of an iso rectangle."""
    tl = (ORIGIN_X + (gx1 - gy1) * 32, ORIGIN_Y + (gx1 + gy1) * 16)
    tr = (ORIGIN_X + (gx2 - gy1) * 32, ORIGIN_Y + (gx2 + gy1) * 16)
    br = (ORIGIN_X + (gx2 - gy2) * 32, ORIGIN_Y + (gx2 + gy2) * 16)
    bl = (ORIGIN_X + (gx1 - gy2) * 32, ORIGIN_Y + (gx1 + gy2) * 16)
    return [tl, tr, br, bl]

def zone_center(gx1, gy1, gx2, gy2):
    poly = zone_poly(gx1, gy1, gx2, gy2)
    cx = sum(p[0] for p in poly) // 4
    cy = sum(p[1] for p in poly) // 4
    return cx, cy

# ---------------------------------------------------------------------------
# Zone definitions  [gx1, gy1, gx2, gy2, fill_rgb, outline_rgb, label]
# ---------------------------------------------------------------------------
ZONES = [
    # Grass base (whole map -- drawn first)
    [0,  0,  60, 50, (30,  55, 30),  (25, 48, 25),  ""],

    # Roads and paths
    [24, 4,  36, 10, (55,  55, 70),  (45, 45, 60),  "Entrance Road"],
    [20, 10, 40, 24, (60,  58, 72),  (50, 48, 62),  "Central Plaza"],
    [16, 26, 44, 32, (50,  50, 65),  (40, 40, 55),  "Garden Path"],
    [0,  20, 10, 40, (28,  50, 28),  (22, 42, 22),  "Sports Area"],
    [44, 20, 60, 30, (40,  40, 48),  (32, 32, 40),  "Parking Lot"],

    # Buildings (drawn on top)
    [2,  2,  16, 14, (26,  42, 74),  (0,  200, 136), "IT Building (Day 1)"],
    [42, 2,  56, 14, (30,  60, 42),  (0,  170, 255), "BFPT Building (Day 2)"],
    [2,  32, 16, 44, (74,  56, 26),  (255,184,  0),  "BTLED Building (Day 3)"],
    [24, 36, 38, 48, (74,  42, 74),  (255,102,  0),  "Registrar Bldg (Day 4)"],
    [42, 32, 56, 44, (26,  60, 42),  (200,255,200),  "Admin Building (Day 5)"],
    [20, 44, 40, 50, (60,  26, 26),  (255,215,  0),  "Instructor Bldg (Day 6)"],

    # Main gate
    [26, 0,  34, 4,  (80,  70, 50),  (200,180,100),  "Main Gate (Spawn)"],
]

# Portal door markers  [gx, gy, label, color_rgb]
PORTALS = [
    [9,  14, "NOC Office",    (0, 255, 136)],
    [5,  14, "Computer Lab",  (0, 200, 255)],
    [12, 14, "Console Room",  (0, 160, 255)],
    [49, 14, "BFPT Lab",      (0, 220, 255)],
    [9,  44, "BTLED Class",   (255, 200, 0)],
    [31, 48, "Registrar",     (255, 120, 0)],
    [49, 44, "Admin DHCP",    (200, 255, 200)],
    [30, 50, "Instructor",    (255, 215, 0)],
]

# Ghost clue markers  [gx, gy, label]
GHOST_CLUES = [
    [8,  13, "GHOST Clue 1 / Terminal"],
    [48, 13, "GHOST Clue 2 / Sticky Note"],
    [49, 43, "GHOST Clue 3 / Monitor"],
    [25, 20, "GHOST Clue 4 / Trash Paper"],
    [25, 47, "GHOST Clue 5 / Terminal"],
]

# NPC spawn markers  [gx, gy, label, color_rgb]
NPC_SPAWNS = [
    [9,  15, "Engr. Marco",  (255, 180, 100)],
    [30, 17, "Ate Bea",      (255, 150, 200)],
    [22, 8,  "Kuya Dodong",  (200, 255, 150)],
    [44, 15, "Mang Tonyo",   (150, 255, 200)],
    [9,  33, "Prof. Elena",  (200, 150, 255)],
    [30, 1,  "Kuya Guard",   (255, 230, 100)],
]

# ---------------------------------------------------------------------------
# Font helper
# ---------------------------------------------------------------------------
def load_font(size):
    for path in [
        r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\segoeui.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
    ]:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()

FONT_SM  = load_font(13)
FONT_MED = load_font(16)
FONT_LG  = load_font(20)

def text_centered(draw, text, cx, cy, font, fill=(255, 255, 255), shadow=True):
    lines = text.split("\n")
    try:
        line_h = font.size + 4
    except AttributeError:
        line_h = 18
    total_h = len(lines) * line_h
    for i, line in enumerate(lines):
        try:
            bbox = draw.textbbox((0, 0), line, font=font)
            tw = bbox[2] - bbox[0]
        except AttributeError:
            tw = len(line) * 8
        x = cx - tw // 2
        y = cy - total_h // 2 + i * line_h
        if shadow:
            draw.text((x + 1, y + 1), line, font=font, fill=(0, 0, 0, 180))
        draw.text((x, y), line, font=font, fill=fill)

def draw_glow(draw, cx, cy, radius, color, intensity=120):
    steps = 10
    for i in range(steps, 0, -1):
        ri    = int(radius * i / steps)
        alpha = int(intensity * (1 - i / steps) ** 1.5)
        draw.ellipse([cx - ri, cy - ri, cx + ri, cy + ri],
                     fill=(*color, alpha))

# ===========================================================================
# 1. GROUND.PNG
# ===========================================================================
print("Generating ground.png ...")
ground = Image.new("RGBA", (IMG_W, IMG_H), (20, 36, 20, 255))
gd = ImageDraw.Draw(ground)

for (gx1, gy1, gx2, gy2, fill, outline, label) in ZONES:
    poly = zone_poly(gx1, gy1, gx2, gy2)
    gd.polygon(poly, fill=(*fill, 255))
    gd.line(poly + [poly[0]], fill=(*outline, 200), width=2)
    if label:
        cx, cy = zone_center(gx1, gy1, gx2, gy2)
        text_centered(gd, label, cx, cy, FONT_MED)

# Portal markers
for (gx, gy, label, color) in PORTALS:
    px, py = iso_screen(gx, gy)
    r = 10
    gd.ellipse([px-r, py-r, px+r, py+r],
               fill=(*color, 220), outline=(255, 255, 255, 200))
    text_centered(gd, "> " + label, px, py + 20, FONT_SM, fill=color)

# Ghost clue markers
for (gx, gy, label) in GHOST_CLUES:
    px, py = iso_screen(gx, gy)
    r = 12
    gd.ellipse([px-r, py-r, px+r, py+r],
               fill=(180, 0, 255, 220), outline=(255, 100, 255, 255), width=2)
    text_centered(gd, label, px, py + 24, FONT_SM, fill=(220, 150, 255))

# NPC spawn markers
for (gx, gy, label, color) in NPC_SPAWNS:
    px, py = iso_screen(gx, gy)
    r = 8
    gd.ellipse([px-r, py-r, px+r, py+r],
               fill=(*color, 200), outline=(255, 255, 200, 200))
    text_centered(gd, "NPC: " + label, px, py + 18, FONT_SM, fill=color)

# Subtle grid dots
for gx in range(GRID_W + 1):
    for gy in range(GRID_H + 1):
        p = iso_screen(gx, gy)
        gd.ellipse([p[0]-1, p[1]-1, p[0]+1, p[1]+1],
                   fill=(255, 255, 255, 25))

# Legend
lx, ly = 20, 20
gd.rectangle([lx, ly, lx+270, ly+310], fill=(10, 10, 20, 200),
             outline=(100, 100, 150))
text_centered(gd, "NETTRACE -- CAMPUS MAP", lx+135, ly+18, FONT_LG,
              fill=(0, 220, 255))
legend = [
    ((26,  42, 74),  "IT Building (Day 1)"),
    ((30,  60, 42),  "BFPT Building (Day 2)"),
    ((74,  56, 26),  "BTLED Building (Day 3)"),
    ((74,  42, 74),  "Registrar Bldg (Day 4)"),
    ((26,  60, 42),  "Admin Building (Day 5)"),
    ((60,  26, 26),  "Instructor Bldg (Day 6)"),
    ((60,  58, 72),  "Central Plaza / Path"),
    ((28,  50, 28),  "Sports / Garden"),
    ((180,  0, 255), "GHOST Clue [purple dot]"),
]
for i, (col, lbl) in enumerate(legend):
    y = ly + 42 + i * 28
    gd.rectangle([lx+10, y, lx+26, y+16], fill=(*col, 255))
    gd.text((lx + 34, y), lbl, font=FONT_SM, fill=(220, 220, 240))

ground.save(os.path.join(OUT_DIR, "ground.png"))
print("  [OK] ground.png")

# ===========================================================================
# 2. BACKGROUND.PNG
# ===========================================================================
print("Generating background.png ...")
bg  = Image.new("RGBA", (IMG_W, IMG_H), (0, 0, 0, 255))
bgd = ImageDraw.Draw(bg)

for y in range(IMG_H):
    t = y / IMG_H
    r = int(10 + t * 5)
    g = int(8  + t * 10)
    b = int(25 + t * 20)
    bgd.line([(0, y), (IMG_W, y)], fill=(r, g, b, 255))

rng = random.Random(42)
for _ in range(80):
    cx = rng.randint(0, IMG_W)
    cy = rng.randint(0, IMG_H // 2)
    cw = rng.randint(80, 400)
    ch = rng.randint(10, 30)
    bgd.ellipse([cx, cy, cx+cw, cy+ch], fill=(40, 50, 70, rng.randint(10, 40)))

for _ in range(200):
    sx = rng.randint(0, IMG_W)
    sy = rng.randint(0, IMG_H // 3)
    bgd.ellipse([sx, sy, sx+1, sy+1],
                fill=(200, 210, 255, rng.randint(60, 180)))

bg.save(os.path.join(OUT_DIR, "background.png"))
print("  [OK] background.png")

# ===========================================================================
# 3. LIGHTS.PNG
# ===========================================================================
print("Generating lights.png ...")
lights = Image.new("RGBA", (IMG_W, IMG_H), (0, 0, 0, 0))
ld = ImageDraw.Draw(lights)

lamp_grid = [
    (24,7),(28,7),(32,7),(36,7),
    (22,12),(38,12),(22,20),(38,20),(22,22),(38,22),
    (18,28),(25,28),(35,28),(42,28),
]
for (gx, gy) in lamp_grid:
    px, py = iso_screen(gx, gy)
    draw_glow(ld, px, py, 60, (255, 220, 100), intensity=80)

# Building accent glows
building_glows = [
    (2,  2,  16, 14, (0,   255, 136), 50),   # IT  -- NOC green
    (42, 2,  56, 14, (0,   170, 255), 40),   # BFPT -- freezer blue
    (2,  32, 16, 44, (255, 180,  50), 40),   # BTLED -- warm classroom
    (20, 44, 40, 50, (255, 215,   0), 60),   # Instructor -- gold
]
for (gx1, gy1, gx2, gy2, col, intensity) in building_glows:
    cx, cy = zone_center(gx1, gy1, gx2, gy2)
    draw_glow(ld, cx, cy, 120, col, intensity=intensity)

for (gx, gy, _) in GHOST_CLUES:
    px, py = iso_screen(gx, gy)
    draw_glow(ld, px, py, 30, (180, 0, 255), intensity=100)

lights.save(os.path.join(OUT_DIR, "lights.png"))
print("  [OK] lights.png")

# ===========================================================================
# 4. VIGNETTE.PNG
# ===========================================================================
print("Generating vignette.png ...")
vignette = Image.new("RGBA", (IMG_W, IMG_H), (0, 0, 0, 0))
vd = ImageDraw.Draw(vignette)

ocx, ocy = IMG_W // 2, IMG_H // 2
max_r = math.sqrt(ocx**2 + ocy**2)
for y in range(0, IMG_H, 4):
    for x in range(0, IMG_W, 4):
        d = math.sqrt((x - ocx)**2 + (y - ocy)**2)
        alpha = int(((min(d / max_r, 1.0)) ** 2.2) * 200)
        vd.rectangle([x, y, x+4, y+4], fill=(0, 0, 0, alpha))

vignette.save(os.path.join(OUT_DIR, "vignette.png"))
print("  [OK] vignette.png")

# ===========================================================================
# 5. OBJECTS.PNG
# ===========================================================================
print("Generating objects.png ...")
objects = Image.new("RGBA", (IMG_W, IMG_H), (0, 0, 0, 0))
od = ImageDraw.Draw(objects)

obj_labels = [
    (2,  2,  16, 14, "IT BUILDING",          (0,   255, 136)),
    (42, 2,  56, 14, "BFPT BUILDING",         (0,   200, 255)),
    (2,  32, 16, 44, "BTLED BUILDING",         (255, 184,   0)),
    (24, 36, 38, 48, "REGISTRAR",              (255, 102,   0)),
    (42, 32, 56, 44, "ADMIN BUILDING",         (200, 255, 200)),
    (20, 44, 40, 50, "INSTRUCTOR BUILDING",    (255, 215,   0)),
    (26, 0,  34, 4,  "MAIN GATE",              (200, 180, 100)),
    (20, 10, 40, 24, "CENTRAL PLAZA",          (160, 220, 160)),
    (16, 26, 44, 32, "GARDEN PATH",            (120, 200, 120)),
    (0,  20, 10, 40, "SPORTS AREA",            (100, 200, 100)),
    (44, 20, 60, 30, "PARKING LOT",            (160, 160, 180)),
]

for (gx1, gy1, gx2, gy2, label, color) in obj_labels:
    cx, cy = zone_center(gx1, gy1, gx2, gy2)
    bw, bh = 220, 34
    try:
        od.rounded_rectangle(
            [cx - bw//2, cy - bh//2, cx + bw//2, cy + bh//2],
            radius=8,
            fill=(10, 10, 20, 170),
            outline=(*color, 200),
            width=2
        )
    except AttributeError:
        od.rectangle(
            [cx - bw//2, cy - bh//2, cx + bw//2, cy + bh//2],
            fill=(10, 10, 20, 170),
            outline=(*color, 200)
        )
    text_centered(od, label, cx, cy, FONT_MED, fill=color)

objects.save(os.path.join(OUT_DIR, "objects.png"))
print("  [OK] objects.png")

# ===========================================================================
# Summary
# ===========================================================================
print()
print("=" * 55)
print("All 5 placeholder PNGs generated successfully!")
print("Output:", OUT_DIR)
print()
print("{:<20} {:>10}".format("File", "Size (KB)"))
print("-" * 32)
for f in ["background.png", "ground.png", "objects.png",
          "lights.png", "vignette.png"]:
    path = os.path.join(OUT_DIR, f)
    kb = os.path.getsize(path) / 1024 if os.path.exists(path) else 0
    print("{:<20} {:>10.1f}".format(f, kb))

print()
print("Next steps:")
print("  1. Run the game -- the open_world_campus map should load")
print("  2. Walk around to verify zone boundaries and door triggers")
print("  3. Replace each PNG with final Aseprite pixel art when ready")
print("=" * 55)
