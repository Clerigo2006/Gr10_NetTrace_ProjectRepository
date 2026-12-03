"""Build and optimize all 8 NetTrace cutscene PNGs at 960x540."""

import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
BRAIN_DIR = Path(
    r"C:\Users\CLERIGO\.gemini\antigravity\brain\c021106c-8c14-41c4-a1b2-694633292c0d"
)
OUT_DIR = ROOT / "assets" / "images" / "cutscenes"
CAMPUS_DIR = ROOT / "assets" / "images" / "campus"
ROOMS_DIR = ROOT / "assets" / "images" / "rooms"

OPENING_SOURCES = {
    "storm_bay": BRAIN_DIR / "storm_bay_1796204912089.jpg",
    "dark_racks": BRAIN_DIR / "dark_racks_1796204917652.jpg",
    "morning_shuttle": BRAIN_DIR / "morning_shuttle_1796204915616.jpg",
}


def load_building(filename: str, w: int, h: int, target_h: int) -> Image.Image:
    im = Image.open(CAMPUS_DIR / filename).convert("RGBA").crop((0, 0, w, h))
    target_w = max(1, int(round(w * (target_h / h))))
    return im.resize((target_w, target_h), Image.Resampling.NEAREST)


def load_prop(atlas: dict, scale: float = 0.5) -> Image.Image:
    props = Image.open(CAMPUS_DIR / "props.png").convert("RGBA")
    crop = props.crop(
        (
            atlas["x"],
            atlas["y"],
            atlas["x"] + atlas["w"],
            atlas["y"] + atlas["h"],
        )
    )
    nw = max(1, int(round(atlas["w"] * scale)))
    nh = max(1, int(round(atlas["h"] * scale)))
    return crop.resize((nw, nh), Image.Resampling.NEAREST)


def composite_room(room_name: str) -> Image.Image:
    rdir = ROOMS_DIR / room_name
    meta = json.loads((rdir / "map.json").read_text(encoding="utf-8"))
    rw, rh = meta["size"]
    canvas = Image.new("RGBA", (rw, rh), (0, 0, 0, 0))
    for layer_name in ("floor.png", "walls.png"):
        lp = rdir / layer_name
        if lp.exists():
            layer = Image.open(lp).convert("RGBA")
            canvas.alpha_composite(layer)

    objs_sheet = rdir / "objects.png"
    sheet = Image.open(objs_sheet).convert("RGBA") if objs_sheet.exists() else None
    objs = sorted(meta.get("objects", []), key=lambda o: o.get("priority", 0))
    for o in objs:
        if sheet is None:
            continue
        at = o["atlas"]
        spr = sheet.crop((at["x"], at["y"], at["x"] + at["w"], at["y"] + at["h"]))
        canvas.alpha_composite(spr, (int(o["x"]), int(o["y"])))
    return canvas


def draw_pixel_gradient(img: Image.Image, top_rgb, bot_rgb, y0: int, y1: int):
    draw = ImageDraw.Draw(img)
    span = max(1, y1 - y0)
    for y in range(y0, y1):
        t = (y - y0) / span
        r = int(top_rgb[0] + (bot_rgb[0] - top_rgb[0]) * t)
        g = int(top_rgb[1] + (bot_rgb[1] - top_rgb[1]) * t)
        b = int(top_rgb[2] + (bot_rgb[2] - top_rgb[2]) * t)
        draw.line([(0, y), (img.width, y)], fill=(r, g, b, 255))


def draw_pixel_cloud(draw: ImageDraw.ImageDraw, cx: int, cy: int, w: int, color):
    draw.rectangle([cx - w // 2, cy, cx + w // 2, cy + 10], fill=color)
    draw.rectangle([cx - w // 3, cy - 7, cx + w // 4, cy + 2], fill=color)
    draw.rectangle([cx - w // 6, cy - 12, cx + w // 8, cy - 3], fill=color)


def build_white_room_boot() -> Image.Image:
    w, h = 480, 270
    scene = Image.new("RGBA", (w, h), (244, 248, 252, 255))
    d = ImageDraw.Draw(scene)

    # Subtle cyan holographic grid lines behind the White Room chamber
    for x in range(0, w, 24):
        d.line([(x, 0), (x, h)], fill=(212, 234, 247, 190), width=1)
    for y in range(0, h, 24):
        d.line([(0, y), (w, y)], fill=(212, 234, 247, 190), width=1)

    room = composite_room("tutorial_white_room")
    crop_box = (110, 90, 825, 515)
    cropped = room.crop(crop_box)
    scaled = cropped.resize((440, 262), Image.Resampling.NEAREST)
    scene.alpha_composite(scaled, (20, 4))
    return scene.resize((960, 540), Image.Resampling.NEAREST)


def build_bfpt_alarm() -> Image.Image:
    w, h = 480, 270
    scene = Image.new("RGBA", (w, h), (9, 17, 32, 255))
    draw_pixel_gradient(scene, (8, 16, 34), (14, 34, 62), 0, h)

    room = composite_room("bfpt_cold_entrance")
    crop_box = (290, 110, 1185, 640)
    cropped = room.crop(crop_box)
    scaled = cropped.resize((460, 272), Image.Resampling.NEAREST)
    scene.alpha_composite(scaled, (10, -4))

    # Cool blue chill tint + red alarm beacon glow over the rack right side
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for step in range(4):
        rad = 78 - step * 16
        alpha = 24 + step * 16
        od.ellipse([416 - rad, 188 - rad, 416 + rad, 188 + rad], fill=(239, 68, 68, alpha))
    od.rectangle([414, 184, 422, 191], fill=(254, 202, 202, 255))
    # Cold vapor drift along bottom floor tiles
    for i in range(6):
        vx = 25 + i * 74
        vy = 224 + (i % 2) * 10
        od.rectangle([vx, vy, vx + 62, vy + 18], fill=(186, 230, 253, 46))
        od.rectangle([vx + 10, vy + 8, vx + 48, vy + 22], fill=(224, 242, 254, 38))
    # Wet floor water reflections below rack conduit
    od.ellipse([365, 212, 438, 232], fill=(56, 232, 255, 70))
    scene.alpha_composite(overlay)
    return scene.resize((960, 540), Image.Resampling.NEAREST)


def build_gate_crowd() -> Image.Image:
    w, h = 480, 270
    scene = Image.new("RGBA", (w, h), (28, 72, 128, 255))
    draw_pixel_gradient(scene, (42, 108, 178), (186, 230, 253), 0, 152)
    draw_pixel_gradient(scene, (30, 96, 148), (22, 78, 118), 148, 168)

    d = ImageDraw.Draw(scene)
    # Bright coastal sun & pixel clouds
    d.ellipse([390, 26, 428, 64], fill=(253, 224, 71, 255))
    draw_pixel_cloud(d, 90, 42, 66, (240, 249, 255, 220))
    draw_pixel_cloud(d, 238, 30, 82, (248, 250, 252, 210))
    draw_pixel_cloud(d, 352, 54, 54, (224, 242, 254, 200))

    # Crisp isometric lawn + campus plaza stones
    d.rectangle([0, 168, w, h], fill=(54, 122, 76, 255))
    d.polygon([(0, 222), (480, 186), (480, 270), (0, 270)], fill=(148, 163, 184, 255))
    d.polygon([(40, 230), (440, 200), (480, 270), (0, 270)], fill=(203, 213, 225, 255))

    # Buildings along campus courtyard
    bsit = load_building("bld_bsit.png", 965, 679, 126)
    reg = load_building("bld_registrar.png", 773, 583, 144)
    guard = load_building("bld_guard.png", 181, 199, 68)
    scene.alpha_composite(bsit, (-12, 82))
    scene.alpha_composite(reg, (180, 74))
    scene.alpha_composite(guard, (400, 156))

    tree_a = load_prop({"x": 1192, "y": 0, "w": 82, "h": 188}, 0.56)
    tree_b = load_prop({"x": 1341, "y": 0, "w": 80, "h": 184}, 0.54)
    scene.alpha_composite(tree_a, (148, 118))
    scene.alpha_composite(tree_b, (356, 120))

    # Green & amber entrance beacon LEDs above Registrar & BSIT doors
    d = ImageDraw.Draw(scene)
    d.rectangle([258, 162, 265, 167], fill=(74, 222, 128, 255))
    d.rectangle([274, 162, 281, 167], fill=(245, 158, 11, 255))
    d.rectangle([94, 156, 100, 161], fill=(74, 222, 128, 255))

    return scene.resize((960, 540), Image.Resampling.NEAREST)


def build_corkboard_threads() -> Image.Image:
    w, h = 480, 270
    bg_room = composite_room("instr_security_ops").crop((240, 100, 1080, 572))
    bg_room = bg_room.resize((w, h), Image.Resampling.NEAREST)
    bg_room = ImageEnhance.Brightness(bg_room).enhance(0.45)

    scene = Image.new("RGBA", (w, h), (10, 16, 30, 255))
    scene.alpha_composite(bg_room, (0, 0))
    d = ImageDraw.Draw(scene)

    # Framed detective corkboard in center-left
    d.rectangle([24, 20, 344, 248], fill=(102, 68, 39, 255))
    d.rectangle([30, 26, 338, 242], fill=(168, 120, 74, 255))
    d.rectangle([32, 28, 336, 240], outline=(124, 83, 45, 255), width=2)

    # 5 pinned polaroid building evidence cards
    cards = [
        (50, 44, "bld_bsit.png", (965, 679)),
        (158, 38, "bld_bfpt.png", (869, 631)),
        (252, 46, "bld_btled.png", (901, 647)),
        (78, 146, "bld_registrar.png", (773, 583)),
        (206, 150, "bld_admin.png", (1093, 743)),
    ]
    pin_pts = []
    for cx, cy, fname, (bw, bh) in cards:
        d.rectangle([cx + 2, cy + 2, cx + 64, cy + 56], fill=(45, 29, 16, 160))
        d.rectangle([cx, cy, cx + 62, cy + 54], fill=(241, 245, 249, 255))
        d.rectangle([cx + 4, cy + 4, cx + 58, cy + 40], fill=(17, 29, 52, 255))
        thumb = load_building(fname, bw, bh, 32)
        tx = cx + 31 - thumb.width // 2
        ty = cy + 6
        clipped = thumb.crop((max(0, -tx + cx + 4), 0, min(thumb.width, 52), 32))
        scene.alpha_composite(clipped, (cx + 31 - clipped.width // 2, ty))
        d = ImageDraw.Draw(scene)
        # Simulated packet log strip (pixel bars, zero letters)
        d.rectangle([cx + 6, cy + 44, cx + 36, cy + 47], fill=(15, 23, 42, 255))
        d.rectangle([cx + 40, cy + 44, cx + 54, cy + 47], fill=(239, 68, 68, 255))
        pin_pts.append((cx + 31, cy + 3))

    # Right forensic highlight monitor frame showing the Rogue Rig sprite
    d.rectangle([360, 48, 458, 206], fill=(13, 21, 38, 255), outline=(56, 232, 255, 255), width=2)
    d.rectangle([366, 54, 452, 160], fill=(7, 13, 24, 255))
    sec_sheet = Image.open(ROOMS_DIR / "instr_security_ops" / "objects.png").convert("RGBA")
    rogue = sec_sheet.crop((616, 0, 659, 55)).resize((86, 110), Image.Resampling.NEAREST)
    scene.alpha_composite(rogue, (366, 52))
    d = ImageDraw.Draw(scene)
    d.rectangle([372, 172, 446, 180], fill=(239, 68, 68, 255))
    d.rectangle([372, 186, 426, 192], fill=(56, 232, 255, 255))
    target_pt = (368, 108)

    # Taut crimson yarn threads linking all 5 clues to the Rogue Rig monitor
    for p in pin_pts:
        d.line([p, target_pt], fill=(220, 38, 38, 235), width=2)
        d.ellipse([p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4], fill=(245, 158, 11, 255))
    d.ellipse([target_pt[0] - 5, target_pt[1] - 5, target_pt[0] + 5, target_pt[1] + 5], fill=(56, 232, 255, 255))
    return scene.resize((960, 540), Image.Resampling.NEAREST)


def build_campus_online() -> Image.Image:
    w, h = 480, 270
    scene = Image.new("RGBA", (w, h), (30, 64, 118, 255))
    # Sunrise gradient sky + bright sparkling Iligan Bay water horizon
    draw_pixel_gradient(scene, (29, 78, 137), (253, 186, 116), 0, 96)
    draw_pixel_gradient(scene, (14, 116, 144), (34, 150, 180), 96, 134)

    d = ImageDraw.Draw(scene)
    # Rising sun glow
    d.ellipse([212, 48, 268, 104], fill=(254, 240, 138, 255))
    for rx in range(28, 460, 44):
        d.rectangle([rx, 106 + (rx % 3) * 6, rx + 16, 108 + (rx % 3) * 6], fill=(186, 230, 253, 190))

    # Crisp campus lawn tiers
    draw_pixel_gradient(scene, (42, 112, 74), (30, 88, 56), 132, h)
    d.polygon([(0, 212), (480, 190), (480, 224), (0, 242)], fill=(148, 163, 184, 255))

    placements = [
        ("bld_bsit.png", 965, 679, 98, 6, 114),
        ("bld_bfpt.png", 869, 631, 92, 92, 132),
        ("bld_registrar.png", 773, 583, 88, 186, 112),
        ("bld_btled.png", 901, 647, 94, 276, 134),
        ("bld_admin.png", 1093, 743, 102, 344, 106),
        ("bld_faculty.png", 869, 631, 92, 174, 172),
    ]
    anchors = []
    for fname, bw, bh, th, px, py in placements:
        spr = load_building(fname, bw, bh, th)
        scene.alpha_composite(spr, (px, py))
        anchors.append((px + spr.width // 2, py + 24))

    tree = load_prop({"x": 1192, "y": 0, "w": 82, "h": 188}, 0.45)
    for tx, ty in ((4, 190), (144, 186), (262, 192), (434, 184)):
        scene.alpha_composite(tree, (tx, ty))

    # Parabolic emerald & cyan fiber-optic light arcs joining all 6 buildings
    d = ImageDraw.Draw(scene)
    for i in range(len(anchors) - 1):
        ax, ay = anchors[i]
        bx, by = anchors[i + 1]
        pts = []
        for s in range(17):
            t = s / 16
            x = ax + (bx - ax) * t
            y = ay + (by - ay) * t - math.sin(math.pi * t) * 26
            pts.append((x, y))
        d.line(pts, fill=(56, 232, 255, 220), width=2)
    for ax, ay in anchors:
        d.ellipse([ax - 4, ay - 4, ax + 4, ay + 4], fill=(74, 222, 128, 255))
        d.ellipse([ax - 6, ay - 6, ax + 6, ay + 6], outline=(56, 232, 255, 220))

    return scene.resize((960, 540), Image.Resampling.NEAREST)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    for key, src in OPENING_SOURCES.items():
        if not src.exists():
            raise FileNotFoundError(f"Missing generated cutscene source: {src}")
        im = Image.open(src).convert("RGB")
        resized = im.resize((960, 540), Image.Resampling.LANCZOS)
        out_path = OUT_DIR / f"{key}.png"
        resized.save(out_path, format="PNG", optimize=True)
        print(f"wrote {out_path.name}: {out_path.stat().st_size // 1024} KB")

    compositors = {
        "white_room_boot": build_white_room_boot,
        "bfpt_alarm": build_bfpt_alarm,
        "gate_crowd": build_gate_crowd,
        "corkboard_threads": build_corkboard_threads,
        "campus_online": build_campus_online,
    }
    for key, fn in compositors.items():
        out_path = OUT_DIR / f"{key}.png"
        im = fn().convert("RGB")
        im.save(out_path, format="PNG", optimize=True)
        print(f"wrote {out_path.name}: {out_path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
