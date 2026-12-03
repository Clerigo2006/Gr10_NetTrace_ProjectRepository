"""Campus building and outdoor decor sprites (real scale, 1 tile = 1 m)."""
import math
import random

from PIL import Image, ImageDraw

from iso import draw_text, m, rgba, shade, tex, tex_brick, tex_noise, text_width
from props import Prop

FLOOR_H = 88
PARAPET = 20
GLASS_TOP = (92, 152, 198)
GLASS_BOT = (64, 114, 158)
GLASS_HI = (182, 224, 246)
FRAME = (236, 236, 230)
DOOR_GLASS = (54, 96, 134)

STYLES = {
    'bsit': dict(kind='brick', wall=(152, 64, 54), mortar=(118, 48, 42), trim=(236, 230, 220),
                 roof=(116, 120, 128), accent=(40, 90, 170), solar=True),
    'btled': dict(kind='plain', wall=(232, 230, 222), trim=(60, 150, 160), roof=(124, 128, 134),
                  accent=(52, 142, 152), curtain=True, solar=True),
    'bfpt': dict(kind='plain', wall=(198, 202, 196), trim=(70, 140, 80), roof=(108, 114, 120),
                 accent=(64, 132, 74), industrial=True),
    'faculty': dict(kind='brick', wall=(190, 148, 102), mortar=(154, 118, 82), trim=(240, 236, 226),
                    roof=(116, 118, 124), accent=(152, 62, 52)),
    'admin': dict(kind='stone', wall=(224, 208, 176), trim=(246, 240, 226), roof=(132, 72, 58),
                  accent=(190, 148, 52), portico=True),
    'registrar': dict(kind='plain', wall=(240, 232, 206), trim=(50, 90, 160), roof=(122, 126, 132),
                      accent=(50, 90, 160)),
    'canteen': dict(kind='plain', wall=(244, 236, 210), trim=(200, 70, 60), roof=(168, 78, 58),
                    accent=(200, 70, 60), awning=True),
    'guard': dict(kind='plain', wall=(236, 236, 230), trim=(40, 80, 150), roof=(60, 84, 136),
                  accent=(40, 80, 150), compact=True),
}


def _wall_texture(style, w, h, seed):
    k = style['kind']
    if k == 'brick':
        t = tex_brick(w, h, style['wall'], style['mortar'], seed=seed)
    elif k == 'stone':
        t = tex_noise(w, h, style['wall'], 0.035, seed)
        d = ImageDraw.Draw(t)
        for y in range(PARAPET, h - 6, 12):
            d.line([(0, y), (w, y)], fill=rgba(shade(style['wall'], 0.88)))
    else:
        t = tex_noise(w, h, style['wall'], 0.03, seed)
        d = ImageDraw.Draw(t)
        for y in range(PARAPET + 16, h - 8, 22):
            d.line([(0, y), (w, y)], fill=rgba(shade(style['wall'], 0.94)))

    # Subtle ambient occlusion near ground plinth and under parapet
    d = ImageDraw.Draw(t)
    for dy in range(4):
        f = 0.82 + dy * 0.04
        d.line([(0, PARAPET + dy), (w, PARAPET + dy)], fill=rgba(shade(style['wall'], f)))
    for dy in range(1, 5):
        f = 0.78 + dy * 0.04
        d.line([(0, h - 6 - dy), (w, h - 6 - dy)], fill=rgba(shade(style['wall'], f)))

    # Corner stone/trim pilasters
    if k in ('brick', 'stone') and w >= 96:
        pil = shade(style['trim'], 0.90)
        pil_edge = shade(style['trim'], 0.72)
        d.rectangle([0, PARAPET, 7, h - 7], fill=rgba(pil))
        d.line([(7, PARAPET), (7, h - 7)], fill=rgba(pil_edge))
        d.rectangle([w - 8, PARAPET, w - 1, h - 7], fill=rgba(pil))
        d.line([(w - 8, PARAPET), (w - 8, h - 7)], fill=rgba(pil_edge))
    return t


def _window(d, x, y, w, h, frame=FRAME):
    d.rectangle([x - 1, y - 1, x + w, y + h], fill=rgba(frame))
    # Dark inner recessed shadow along top and left edges
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=rgba(GLASS_BOT))
    d.rectangle([x, y, x + w - 1, y + h // 2], fill=rgba(GLASS_TOP))
    d.line([(x, y), (x + w - 1, y)], fill=rgba((48, 76, 102)))
    d.line([(x, y), (x, y + h - 1)], fill=rgba((48, 76, 102)))
    # Venetian blind slats in upper third
    for sy in (y + 3, y + 6, y + 9):
        if sy < y + h - 4:
            d.line([(x + 2, sy), (x + w - 3, sy)], fill=rgba((140, 186, 214)))
    # Diagonal specular reflection
    d.line([(x + 3, y + 3), (x + w // 3, y + 3)], fill=rgba(GLASS_HI))
    d.line([(x + 4, y + 4), (x + w // 4, y + h - 4)], fill=rgba((136, 188, 224)))
    # Mullions
    d.line([(x + w // 2, y), (x + w // 2, y + h - 1)], fill=rgba(frame))
    d.line([(x, y + h // 2), (x + w - 1, y + h // 2)], fill=rgba(frame))
    # Protruding sill and cast shadow
    d.rectangle([x - 2, y + h, x + w + 1, y + h + 2], fill=rgba(shade(frame, 0.88)))
    d.line([(x - 1, y + h + 3), (x + w, y + h + 3)], fill=rgba((60, 62, 68, 120)))


def facade(style, length_m, floors, door_at=None, seed=1, solid_wall=False):
    """Flat facade texture. door_at = metres from the left end of this face."""
    w = int(round(length_m * 32))
    h = floors * FLOOR_H + PARAPET
    t = _wall_texture(style, w, h, seed)
    d = ImageDraw.Draw(t)
    trim = style['trim']

    # Parapet coping, shadow drip line, and floor slab belt courses
    d.rectangle([0, 0, w, PARAPET - 1], fill=rgba(shade(trim, 0.96)))
    d.line([(0, 0), (w, 0)], fill=rgba(shade(trim, 1.06)))
    d.rectangle([0, PARAPET - 4, w, PARAPET - 2], fill=rgba(style['accent']))
    d.line([(0, PARAPET - 1), (w, PARAPET - 1)], fill=rgba(shade(trim, 0.68)))
    for f in range(1, floors):
        y = PARAPET + f * FLOOR_H
        d.rectangle([0, y - 4, w, y], fill=rgba(trim))
        d.line([(0, y), (w, y)], fill=rgba(shade(trim, 0.72)))
    # Granite plinth base
    d.rectangle([0, h - 6, w, h - 1], fill=rgba(shade(style['wall'], 0.56)))
    d.line([(0, h - 6), (w, h - 6)], fill=rgba(shade(style['wall'], 0.44)))

    door_px = int(door_at * 32) if door_at is not None else None
    door_w = int(2.4 * 32)

    if style.get('curtain'):
        cx0, cx1 = w // 3, 2 * w // 3
        d.rectangle([cx0, PARAPET + 4, cx1, h - 7], fill=rgba(GLASS_BOT))
        d.rectangle([cx0, PARAPET + 4, cx1, PARAPET + FLOOR_H - 6], fill=rgba(GLASS_TOP))
        for x in range(cx0, cx1, 14):
            d.line([(x, PARAPET + 4), (x, h - 7)], fill=rgba((206, 230, 236)))
        for f in range(floors):
            y = PARAPET + f * FLOOR_H + 4
            d.rectangle([cx0, y - 2, cx1, y + 1], fill=rgba((206, 230, 236)))
        d.line([(cx0 + 4, PARAPET + 10), (cx0 + 28, PARAPET + 26)], fill=rgba(GLASS_HI))

    if not solid_wall:
        bay = 96 if not style.get('industrial') else 124
        ww = 42 if not style.get('industrial') else 66
        wh = 36
        for f in range(floors):
            top = PARAPET + f * FLOOR_H + 22
            x = (bay - ww) // 2 + ((w % bay) // 2)
            while x + ww < w - 10:
                if style.get('curtain') and w // 3 - ww < x < 2 * w // 3:
                    x += bay
                    continue
                if door_px is not None and f == floors - 1 and \
                        x + ww > door_px - door_w // 2 - 14 and x < door_px + door_w // 2 + 14:
                    x += bay
                    continue
                if style['kind'] == 'stone':
                    d.rectangle([x - 10, PARAPET + f * FLOOR_H + 2, x - 5,
                                 PARAPET + (f + 1) * FLOOR_H - 4],
                                fill=rgba(shade(style['wall'], 1.07)))
                _window(d, x, top, ww, wh, trim if style['kind'] != 'brick' else FRAME)
                if style.get('industrial') and f == 0:
                    d.rectangle([x, top + wh + 6, x + ww, top + wh + 9], fill=rgba(style['accent']))
                x += bay

    if door_px is not None:
        door_h = 58
        x0 = door_px - door_w // 2
        y0 = h - door_h
        # Outer portal frame & shadow reveal
        d.rectangle([x0 - 5, y0 - 4, x0 + door_w + 4, h - 1], fill=rgba(trim))
        d.rectangle([x0 - 2, y0 - 2, x0 + door_w + 1, h - 1], fill=rgba((40, 44, 52)))
        # Glass doors + transom window
        d.rectangle([x0, y0, x0 + door_w - 1, h - 1], fill=rgba(DOOR_GLASS))
        d.rectangle([x0, y0, x0 + door_w - 1, y0 + 10], fill=rgba(GLASS_TOP))
        d.rectangle([x0, y0 + 10, x0 + door_w - 1, y0 + 12], fill=rgba(trim))
        # Center mullion + diagonal highlights
        d.rectangle([x0 + door_w // 2 - 1, y0, x0 + door_w // 2 + 1, h - 1], fill=rgba(trim))
        for pane_x in (x0 + 5, x0 + door_w // 2 + 6):
            d.line([(pane_x, y0 + 16), (pane_x + 12, y0 + 28)], fill=rgba(GLASS_HI))
            d.line([(pane_x + 2, y0 + 22), (pane_x + 10, y0 + 30)], fill=rgba((140, 196, 232)))
        # Brushed steel pull handles & metal kickplates
        for xx in (x0 + door_w // 2 - 6, x0 + door_w // 2 + 5):
            d.rectangle([xx, y0 + 28, xx + 1, y0 + 42], fill=rgba((224, 228, 232)))
        d.rectangle([x0, h - 6, x0 + door_w - 1, h - 1], fill=rgba((168, 174, 182)))
    return t


def _canopy_fascia(width_px, height_px, accent, trim, label):
    """Creates a framed canopy front fascia bearing an unclipped building name sign."""
    t = tex(width_px, height_px, shade(accent, 0.96))
    d = ImageDraw.Draw(t)
    d.rectangle([0, 0, width_px - 1, 2], fill=rgba(trim))
    d.rectangle([0, height_px - 2, width_px - 1, height_px - 1], fill=rgba(shade(accent, 0.65)))
    if label:
        sw = text_width(label, 2)
        sx = (width_px - sw) // 2
        sy = (height_px - 10) // 2
        d.rectangle([sx - 6, sy - 2, sx + sw + 5, sy + 11], fill=rgba((22, 30, 48)))
        d.rectangle([sx - 6, sy - 2, sx + sw + 5, sy + 11], outline=rgba(trim))
        draw_text(t, sx, sy, label, (255, 255, 255), 2)
    return t


def _canopy_side(width_px, height_px, accent, trim):
    t = tex(width_px, height_px, shade(accent, 0.82))
    d = ImageDraw.Draw(t)
    d.rectangle([0, 0, width_px - 1, 2], fill=rgba(shade(trim, 0.85)))
    d.rectangle([0, height_px - 2, width_px - 1, height_px - 1], fill=rgba(shade(accent, 0.55)))
    return t


def _draw_rooftop_units(iso, st, fw, fh, H):
    """Draws low-profile louvered HVAC boxes, solar arrays, and roof gravel texture."""
    # Add light pebble gravel detail to the roof surface
    rng = random.Random(fw * 13 + fh * 7)
    roof_c = st['roof']
    for _ in range(int(fw * fh * 0.55)):
        rx = rng.uniform(0.6, fw - 0.6)
        ry = rng.uniform(0.6, fh - 0.6)
        sx, sy = iso.s(rx, ry, H)
        col = shade(roof_c, rng.choice([0.88, 1.12]))
        iso.draw.point((int(sx), int(sy)), fill=rgba(col))
    # Inner parapet drop shadow along north/west roof margins
    iso.poly([(0.35, 0.35, H), (fw - 0.35, 0.35, H), (fw - 0.35, 0.65, H), (0.65, 0.65, H)],
             shade(roof_c, 0.78))
    iso.poly([(0.35, 0.35, H), (0.65, 0.35, H), (0.65, fh - 0.35, H), (0.35, fh - 0.35, H)],
             shade(roof_c, 0.78))

    if st.get('compact'):
        iso.box(0.5, 0.5, 1.2, 1.1, H, H + 10, (194, 198, 204), (166, 170, 178), (140, 144, 152))
        return

    if fw >= 8:
        # Low-profile HVAC condenser unit 1
        ux0, uy0, ux1, uy1, uh = 2.0, 2.0, 4.2, 3.4, H + 18
        iso.shadow(ux0, uy0, ux1 + 0.3, uy1 + 0.3, alpha=45)
        louver = tex(int((ux1 - ux0) * 32), 18, (170, 176, 184))
        ld = ImageDraw.Draw(louver)
        for lx in range(6, louver.width - 8, 8):
            ld.rectangle([lx, 4, lx + 5, 13], fill=rgba((86, 92, 102)))
        iso.box(ux0, uy0, ux1, uy1, H, uh, (198, 202, 208), louver, (148, 154, 162))
        # Top exhaust fan grille
        fx, fy = iso.s((ux0 + ux1) / 2, (uy0 + uy1) / 2, uh)
        iso.draw.ellipse([fx - 9, fy - 4, fx + 9, fy + 4], fill=(60, 64, 72, 255),
                         outline=(130, 134, 142, 255))

        # Second compact rooftop air handler
        hx0, hy0, hx1, hy1, hh = fw - 4.8, 2.2, fw - 2.6, 3.6, H + 15
        iso.box(hx0, hy0, hx1, hy1, H, hh, (186, 192, 200), (160, 166, 174), (136, 142, 150))
        iso.line([(ux1, 2.7, H + 2), (hx0, 2.7, H + 2)], (140, 146, 154), width=2)

    if st.get('solar') and fw >= 14:
        # Clean tilted solar panel array in two rows
        for sy in (5.2, 7.2):
            for sx in (2.5, 5.2, 7.9):
                if sx + 2.2 < fw - 1.2 and sy + 1.4 < fh - 1.2:
                    iso.box(sx, sy, sx + 2.2, sy + 1.3, H + 2, H + 7, (38, 66, 118),
                            (44, 50, 62), (34, 38, 48), edge=(186, 206, 228))
                    # Cell grid line across panel
                    iso.line([(sx + 1.1, sy, H + 7), (sx + 1.1, sy + 1.3, H + 7)],
                             (120, 152, 194))


def building(style_name, fw, fh, floors, door_side=None, door_at=None, sign=None, name=None):
    """door_side 'sw' places the entrance on the gy = fh face at gx = door_at.
    door_side 'se' places it on the gx = fw face at gy = door_at."""
    st = STYLES[style_name]
    H = floors * FLOOR_H + PARAPET

    def draw(c):
        iso = c.iso
        left = facade(st, fw, floors, door_at if door_side == 'sw' else None, seed=fw)
        right = facade(st, fh, floors, (fh - door_at) if door_side == 'se' else None, seed=fh)
        iso.face_x(0, fw, fh, 0, H, left)
        iso.face_y(0, fh, fw, 0, H, _dim(right, 0.82))

        # Roof with parapet coping
        iso.diamond(0, 0, fw, fh, H, shade(st['trim'], 1.0))
        iso.diamond(0.35, 0.35, fw - 0.35, fh - 0.35, H, st['roof'])
        iso.line([(0.35, fh - 0.35, H), (0.35, 0.35, H), (fw - 0.35, 0.35, H)],
                 shade(st['roof'], 0.70))
        _draw_rooftop_units(iso, st, fw, fh, H)

        # Portico for the Admin building (with clean pediment sign)
        if st.get('portico') and door_side == 'sw':
            px0, px1 = door_at - 4.0, door_at + 4.0
            ph = FLOOR_H * floors - 6
            for i in range(5):
                cx = px0 + 0.3 + i * 1.85
                iso.box(cx, fh + 1.6, cx + 0.5, fh + 2.1, 10, ph, (250, 248, 240),
                        (240, 236, 226), (210, 206, 196))
            iso.box(px0, fh, px1, fh + 2.4, ph, ph + 12, shade(st['trim'], 1.0),
                    st['trim'], shade(st['trim'], 0.8))
            top = ph + 12
            iso.poly([(px0, fh, top), (px1, fh, top), (px1, fh + 2.4, top),
                      (px0, fh + 2.4, top)], st['roof'])
            pts = [iso.s(px0, fh + 2.4, top), iso.s(px1, fh + 2.4, top),
                   iso.s((px0 + px1) / 2, fh + 2.4, top + 30)]
            iso.draw.polygon(pts, fill=rgba(st['trim']), outline=rgba(shade(st['trim'], 0.7)))
            lbl = sign or 'ADMIN'
            sw = text_width(lbl, 2)
            sx, sy = iso.s((px0 + px1) / 2, fh + 2.4, top + 12)
            bx, by = int(sx - sw / 2) - 5, int(sy - 4)
            iso.draw.rectangle([bx, by, bx + sw + 9, by + 13],
                               fill=rgba((28, 42, 72)), outline=rgba(st['accent']))
            draw_text(iso.img, bx + 5, by + 2, lbl, (255, 255, 255), 2)

        if st.get('awning'):
            aw = Image.new('RGBA', (int(fw * 32), 14), (0, 0, 0, 0))
            ad = ImageDraw.Draw(aw)
            for x in range(0, aw.width, 16):
                ad.rectangle([x, 0, x + 7, 13], fill=rgba(st['accent']))
                ad.rectangle([x + 8, 0, x + 15, 13], fill=rgba((250, 250, 244)))
            iso.box(0, fh, fw, fh + 1.1, 66, 72, (240, 240, 236), aw, st['accent'])

        # Supported entrance canopies with integrated architectural signs & concrete steps
        if door_side == 'sw' and not st.get('portico'):
            cx0, cx1 = door_at - 1.9, door_at + 1.9
            cy0, cy1 = fh, fh + 0.95
            # Concrete step
            iso.box(cx0, cy0, cx1, fh + 0.85, 0, 5, (206, 204, 198),
                    (172, 170, 164), (146, 144, 138))
            # Support steel posts from step to canopy underside
            for px in (cx0 + 0.1, cx1 - 0.22):
                iso.box(px, cy1 - 0.2, px + 0.12, cy1 - 0.08, 5, 62,
                        (74, 80, 90), (62, 68, 78), (48, 54, 62))
            # Canopy fascia with crisp front signboard
            f_tex = _canopy_fascia(int((cx1 - cx0) * 32), 18, st['accent'], st['trim'], sign)
            s_tex = _canopy_side(int((cy1 - cy0) * 32), 18, st['accent'], st['trim'])
            iso.box(cx0, cy0, cx1, cy1, 58, 76, shade(st['accent'], 1.12), f_tex, s_tex)

        elif door_side == 'se':
            cy0, cy1 = door_at - 1.9, door_at + 1.9
            cx0, cx1 = fw, fw + 0.95
            iso.box(cx0, cy0, fw + 0.85, cy1, 0, 5, (206, 204, 198),
                    (172, 170, 164), (146, 144, 138))
            for py in (cy0 + 0.1, cy1 - 0.22):
                iso.box(cx1 - 0.2, py, cx1 - 0.08, py + 0.12, 5, 62,
                        (74, 80, 90), (62, 68, 78), (48, 54, 62))
            f_tex = _canopy_fascia(int((cy1 - cy0) * 32), 18, st['accent'], st['trim'], sign)
            s_tex = _canopy_side(int((cx1 - cx0) * 32), 18, st['accent'], st['trim'])
            iso.box(cx0, cy0, cx1, cy1, 58, 76, shade(st['accent'], 1.12), s_tex, _dim(f_tex, 0.92))

        elif door_side == 'sw' and st.get('portico'):
            for k in range(3):
                iso.box(door_at - 4.4, fh + 2.4 + k * 0.4, door_at + 4.4, fh + 2.8 + k * 0.4,
                        0, 10 - k * 3, (220, 216, 206), (196, 192, 182), (168, 164, 154))
            iso.box(door_at - 4.1, fh, door_at + 4.1, fh + 2.4, 0, 10, (226, 222, 212),
                    (202, 198, 188), (172, 168, 158))

    extra = 3.6 if st.get('portico') else (1.2 if st.get('awning') else 1.0)
    W = fw + (1.0 if door_side == 'se' else 0)
    D = fh + (extra if door_side == 'sw' or st.get('awning') else 0)
    p = Prop(name or style_name, W, D, H + 48, draw, 'sw', solid=True, occluder=True)
    p.body = (fw, fh)
    return p


def _dim(img, f):
    r, g, b, a = img.split()
    r = r.point(lambda v: int(v * f))
    g = g.point(lambda v: int(v * f))
    b = b.point(lambda v: int(v * f))
    return Image.merge('RGBA', (r, g, b, a))


# ---------------------------------------------------------------------------
# Outdoor decor
# ---------------------------------------------------------------------------

def _leaf_sprig(d, cx, cy, col, rng):
    """Stamps an irregular botanical pixel leaf cluster instead of a smooth oval."""
    ix, iy = int(round(cx)), int(round(cy))
    c = rgba(col)
    shape = rng.randint(0, 3)
    if shape == 0:
        d.rectangle([ix - 2, iy - 1, ix + 1, iy + 1], fill=c)
        d.rectangle([ix - 1, iy - 2, ix + 2, iy], fill=c)
    elif shape == 1:
        d.rectangle([ix - 1, iy - 2, ix + 1, iy + 2], fill=c)
        d.rectangle([ix - 2, iy - 1, ix + 2, iy], fill=c)
    elif shape == 2:
        d.polygon([(ix - 3, iy), (ix, iy - 2), (ix + 3, iy), (ix, iy + 2)], fill=c)
    else:
        d.rectangle([ix - 2, iy - 1, ix + 2, iy + 1], fill=c)
        d.point((ix - 2, iy - 2), fill=c)
        d.point((ix + 2, iy + 2), fill=c)


def tree(kind='round', seed=0):
    rng = random.Random(seed + 17)
    W = D = 0.5
    if kind == 'palm':
        H = rng.randint(172, 212)
    elif kind == 'pine':
        H = rng.randint(142, 178)
    else:
        H = rng.randint(128, 162)

    def draw(c):
        iso = c.iso
        bx, by = iso.s(0.25, 0.25)
        d = iso.draw

        # Feathered multi-ring ground shadow (zero harsh outline)
        d.ellipse([bx - 30, by - 8, bx + 30, by + 10], fill=(18, 42, 20, 26))
        d.ellipse([bx - 21, by - 5, bx + 21, by + 7], fill=(18, 42, 20, 36))
        d.ellipse([bx - 12, by - 3, bx + 12, by + 4], fill=(16, 36, 18, 46))

        if kind == 'palm':
            lean = rng.choice([-1, 1]) * rng.randint(8, 16)
            trunk_h = H - 14
            for i in range(trunk_h):
                t = i / max(1, trunk_h)
                cx = bx + lean * (t ** 1.65)
                cy = by - i
                # Tapered root-flared coconut trunk
                flare = 2.0 * max(0.0, 1.0 - t * 6.0)
                hw = 3.2 - t * 1.45 + flare
                ring = ((i % 4) == 0)
                x0, x1 = int(round(cx - hw)), int(round(cx + hw))
                for px in range(x0, x1 + 1):
                    frac = (px - x0) / max(1, x1 - x0)
                    if ring:
                        col = (74, 52, 34) if frac > 0.4 else (106, 78, 52)
                    elif frac < 0.32:
                        col = (146, 114, 84)
                    elif frac < 0.72:
                        col = (112, 82, 56)
                    else:
                        col = (72, 50, 34)
                    d.point((px, int(cy)), fill=col + (255,))
            tx, ty = bx + lean, by - trunk_h
            # Crownshaft & cluster of coconuts
            d.ellipse([tx - 4, ty - 4, tx + 4, ty + 3], fill=(54, 96, 44, 255))
            for dx, dy in ((-4, 1), (4, 1), (-1, 3), (2, 3), (-3, -1), (3, -1)):
                d.ellipse([tx + dx - 3, ty + dy - 3, tx + dx + 3, ty + dy + 3],
                          fill=(84, 60, 32, 255))
                d.point((tx + dx - 1, ty + dy - 1), fill=(118, 88, 50, 255))

            # 11 arching feathered fronds sorted back-to-front by screen direction
            fronds = []
            for idx in range(11):
                ang = (idx / 11.0) * math.tau + rng.uniform(-0.18, 0.18)
                length = rng.randint(28, 38)
                arch_h = rng.uniform(5.0, 13.0)
                droop = rng.uniform(0.030, 0.048)
                fronds.append((math.sin(ang), ang, length, arch_h, droop))
            fronds.sort(key=lambda item: item[0])

            for depth, ang, length, arch_h, droop in fronds:
                is_front = depth > 0.0
                spine_col = (120, 160, 74) if is_front else (62, 104, 50)
                leaf_dark = (46, 102, 42) if not is_front else (58, 124, 48)
                leaf_mid = (72, 144, 56) if not is_front else (94, 168, 66)
                leaf_hi = (108, 178, 74) if not is_front else (136, 198, 88)
                ca, sa = math.cos(ang), math.sin(ang)
                for k in range(2, length):
                    t = k / length
                    fx = tx + ca * k
                    fy = ty - math.sin(t * math.pi * 0.72) * arch_h + sa * k * 0.40 + droop * k * k * 0.52
                    d.point((int(round(fx)), int(round(fy))), fill=spine_col + (255,))
                    if k % 2 == 0 and k >= 5:
                        pinna_len = int(4 + math.sin(t * math.pi) * 8)
                        for p in range(1, pinna_len):
                            lx = fx + ca * (p * 0.25) - sa * (p * 0.18)
                            ly = fy + p * 0.92
                            col = leaf_hi if (p <= 2 and is_front) else (
                                leaf_mid if p < pinna_len * 0.65 else leaf_dark)
                            d.point((int(round(lx)), int(round(ly))), fill=col + (255,))
                            # Second offset leaflet feather
                            if k > 8 and p < pinna_len - 1:
                                d.point((int(round(lx + 1)), int(round(ly))), fill=leaf_mid + (255,))
            return

        if kind == 'pine':
            th = int(H * 0.22)
            # Textured reddish-brown conifer trunk visible at base & between upper tiers
            for i in range(int(H * 0.78)):
                t = i / max(1, H * 0.78)
                hw = 3.8 * (1.0 - t * 0.65) + (1.4 if i < 6 else 0.0)
                x0, x1 = int(round(bx - hw)), int(round(bx + hw))
                for px in range(x0, x1 + 1):
                    col = (118, 78, 54) if px < bx else (72, 46, 32)
                    d.point((px, by - i), fill=col + (255,))

            # 9 asymmetric jagged evergreen needle tiers
            tiers = 9
            top_y = by - H + 6
            bot_y = by - th + 6
            for i in range(tiers):
                frac = i / max(1, tiers - 1)  # 0 at bottom, 1 at spire
                cy = bot_y - frac * (bot_y - top_y)
                span = 30.0 * (1.0 - frac * 0.84) + rng.uniform(-2.0, 2.0)
                drop = int(10 + (1.0 - frac) * 7)
                # Sprigs across back shadow -> mid -> sunlit upper needle sprays
                for step_col, count, y_bias, spread_mul in (
                    ((22, 50, 38), int(span * 1.4), 4, 1.0),
                    ((36, 76, 52), int(span * 1.5), 1, 0.95),
                    ((52, 108, 66), int(span * 1.2), -2, 0.85),
                    ((78, 140, 82), int(span * 0.8), -4, 0.65),
                    ((106, 168, 98), max(3, int(span * 0.35)), -5, 0.45),
                ):
                    for _ in range(max(2, count)):
                        u = rng.uniform(-1.0, 1.0)
                        sx = bx + u * span * spread_mul
                        arch = abs(u) * drop * 0.65
                        sy = cy + arch + y_bias + rng.uniform(-3.0, 3.0)
                        # Jagged downward needle spray
                        for nk in range(rng.randint(3, 6)):
                            nx = sx + (1 if u >= 0 else -1) * (nk * 0.45)
                            ny = sy + nk
                            d.point((int(round(nx)), int(round(ny))), fill=step_col + (255,))
                            d.point((int(round(nx + 1)), int(round(ny))), fill=step_col + (255,))
            return

        # Broadleaf / Tropical Acacia: gnarled Y-branched trunk + multi-lobed sprig crown
        th = int(H * 0.34)
        for i in range(th):
            t = i / max(1, th)
            flare = 3.2 * max(0.0, 1.0 - t * 4.5)
            hw = 3.8 - t * 1.1 + flare
            lean_x = math.sin(t * 2.2) * 2.0
            x0, x1 = int(round(bx + lean_x - hw)), int(round(bx + lean_x + hw))
            for px in range(x0, x1 + 1):
                frac = (px - x0) / max(1, x1 - x0)
                if rng.random() < 0.14:
                    col = (64, 44, 28)
                elif frac < 0.28:
                    col = (142, 106, 72)
                elif frac < 0.68:
                    col = (106, 76, 48)
                else:
                    col = (70, 48, 30)
                d.point((px, by - i), fill=col + (255,))

        # Visible Y-forked limbs reaching up into the foliage
        fork_y = by - th + 4
        limbs = [(-16, -24), (-4, -30), (14, -22)]
        for lx, ly in limbs:
            steps = 22
            for s in range(steps):
                t = s / steps
                px = bx + lx * t
                py = fork_y + ly * t
                w_b = 2.4 * (1.0 - t * 0.55)
                d.ellipse([px - w_b, py - w_b * 0.6, px + w_b, py + w_b * 0.6],
                          fill=(88, 62, 38, 255))

        # 7 organic sub-crown lobes populated with botanical leaf-sprig stamps
        crown_cy = by - th - (H - th) * 0.44
        lobes = [
            (-18, 6, 17, 13), (18, 8, 16, 12), (-20, -10, 16, 13),
            (15, -11, 16, 12), (0, -22, 19, 14), (-6, 10, 18, 12), (2, -4, 20, 15),
        ]
        palette = [
            (24, 56, 28),    # 0 deep cavity shadow
            (38, 82, 38),    # 1 shaded underside
            (56, 114, 48),   # 2 cool midtone
            (80, 146, 58),   # 3 lush leaf green
            (114, 178, 72),  # 4 sunlit upper-left cluster
            (152, 206, 94),  # 5 crown-tip sunlight highlight
        ]

        sprigs = []
        for ox_l, oy_l, rx_l, ry_l in lobes:
            lcx = bx + ox_l + rng.uniform(-2, 2)
            lcy = crown_cy + oy_l + rng.uniform(-2, 2)
            # Dark shadow base inside lobe underside
            for _ in range(18):
                a = rng.uniform(0, math.tau)
                r = math.sqrt(rng.random())
                sx = lcx + math.cos(a) * rx_l * 0.85 * r
                sy = lcy + 3 + math.sin(a) * ry_l * 0.78 * r
                sprigs.append((sy, 0 if rng.random() < 0.5 else 1, sx, sy))
            # Mid & lit clusters biased toward upper-left sunlight
            for _ in range(34):
                a = rng.uniform(0, math.tau)
                r = math.sqrt(rng.random())
                sx = lcx + math.cos(a) * rx_l * 0.96 * r
                sy = lcy + math.sin(a) * ry_l * 0.92 * r
                nx = (sx - bx) / 36.0
                ny = (sy - crown_cy) / 32.0
                score = 0.58 - 0.34 * ny - 0.24 * nx + rng.uniform(-0.16, 0.16)
                idx = max(1, min(5, int(score * 5.2)))
                sprigs.append((sy, idx, sx, sy))

        # Depth-sort by y so lower-front leaves overlap upper-back layers
        sprigs.sort(key=lambda item: (item[1] == 0, item[0], item[1]))
        for _, idx, sx, sy in sprigs:
            _leaf_sprig(d, sx, sy, palette[idx], rng)

        # Tiny sunny sparkle leaves across top-left outer crown edge
        for _ in range(18):
            a = rng.uniform(math.pi * 0.8, math.pi * 1.65)
            r = rng.uniform(0.55, 0.92)
            sx = bx + math.cos(a) * 28 * r
            sy = crown_cy - 6 + math.sin(a) * 24 * r
            _leaf_sprig(d, sx, sy, palette[5], rng)

    p = Prop('tree', W, D, H + 20, draw, 'sw', solid=True, occluder=True)
    p.pad = 54
    return p


def lamp_post():
    H = 92

    def draw(c):
        iso = c.iso
        # Concrete plinth & tapered iron shaft
        iso.box(0.03, 0.03, 0.22, 0.22, 0, 8, (150, 150, 154), (130, 130, 136), (110, 110, 116))
        iso.box(0.08, 0.08, 0.16, 0.16, 8, H, (56, 60, 68), (56, 60, 68), (40, 44, 52))
        x, y = iso.s(0.12, 0.12, H)
        iso.draw.rectangle([x - 6, y - 5, x + 6, y], fill=(48, 52, 60, 255))
        iso.draw.rectangle([x - 4, y - 1, x + 4, y + 3], fill=(255, 240, 174, 255))

    p = Prop('lamp', 0.25, 0.25, H + 8, draw, 'sw', solid=True)
    p.pad = 12
    return p


def planter(blossom=(224, 72, 76)):
    """0.9 x 0.9 m concrete entrance planter box with trimmed shrubs."""
    W = D = 0.9

    def draw(c):
        iso = c.iso
        stone = (196, 192, 184)
        iso.box(0, 0, W, D, 0, 20, (110, 80, 56), stone, shade(stone, 0.82))
        iso.box(0.08, 0.08, W - 0.08, D - 0.08, 20, 32, (82, 154, 68), (62, 128, 54),
                (52, 112, 46))
        rng = random.Random(blossom[0])
        for _ in range(10):
            px, py = iso.s(rng.uniform(0.2, 0.7), rng.uniform(0.2, 0.7), 33)
            iso.draw.ellipse([px - 2, py - 2, px + 2, py + 2], fill=rgba(blossom))

    return Prop('planter', W, D, 38, draw, 'sw', solid=True)


def bench(facing='sw'):
    W, D = 1.6, 0.5
    seat = 20

    def draw(c):
        wood = (170, 120, 70)
        steel = (56, 60, 68)
        for a in (0.1, W - 0.16):
            c.box(a, 0.05, a + 0.06, D - 0.05, 0, seat, top=steel, front=steel)
        c.box(0, 0, W, D, seat, seat + 3, top=wood, front=shade(wood, 0.8))
        c.box(0, 0, W, 0.08, seat + 3, seat + 16, top=wood, front=wood)

    return Prop('bench', W, D, seat + 16, draw, facing, solid=True)


def bleachers(W=16):
    D = 2.4
    rows = 4

    def draw(c):
        conc = (170, 170, 166)
        seat = (54, 102, 164)
        for i in range(rows):
            d0 = D - (i + 1) * D / rows
            h = (i + 1) * 11
            c.box(0, d0, W, d0 + D / rows, 0, h, top=conc, front=shade(conc, 0.85),
                  side=shade(conc, 0.75))
            c.box(0, d0 + 0.05, W, d0 + 0.3, h, h + 2, top=seat, front=seat)
        c.box(0, 0, 0.1, 0.1, 0, 64, top=(200, 200, 200), front=(200, 200, 200))
        c.box(W - 0.1, 0, W, 0.1, 0, 64, top=(200, 200, 200), front=(200, 200, 200))
        c.box(0, 0, W, D, 64, 67, top=(196, 62, 54), front=(170, 50, 42))

    return Prop('bleachers', W, D, 69, draw, 'sw', solid=True, occluder=True)


def _draw_net_mesh(iso, p00, p10, p11, p01, cols=10, rows=7,
                   tint=(238, 242, 246, 52), mesh_col=(244, 248, 252, 175)):
    """Draws a crisp semi-transparent diamond-mesh net over a 3D quad."""
    s00, s10, s11, s01 = iso.s(*p00), iso.s(*p10), iso.s(*p11), iso.s(*p01)
    # Subtle translucent mesh backing so net reads clearly over dark grass/asphalt
    iso.draw.polygon([s00, s10, s11, s01], fill=tint)

    def bilerp(u, v):
        x0 = s00[0] + (s10[0] - s00[0]) * u
        y0 = s00[1] + (s10[1] - s00[1]) * u
        x1 = s01[0] + (s11[0] - s01[0]) * u
        y1 = s01[1] + (s11[1] - s01[1]) * u
        return (int(round(x0 + (x1 - x0) * v)), int(round(y0 + (y1 - y0) * v)))

    # Woven horizontal & vertical twine cords forming isometric diamond mesh
    for r in range(rows + 1):
        v = r / rows
        iso.draw.line([bilerp(0.0, v), bilerp(1.0, v)], fill=mesh_col, width=1)
    for c_idx in range(cols + 1):
        u = c_idx / cols
        iso.draw.line([bilerp(u, 0.0), bilerp(u, 1.0)], fill=mesh_col, width=1)


def soccer_goal(side='west'):
    """3D soccer goal with tubular posts, back supports, and diamond-mesh net.
    side='west' sits at [fx0-1.6, 21.5] opening +gx (East) onto the pitch line gx=1.6.
    side='east' sits at [fx1, 21.5] opening -gx (West) onto the pitch line gx=0.0.
    """
    D, W, H = 1.6, 5.0, 66
    front_x = D if side == 'west' else 0.0
    back_bot_x = 0.0 if side == 'west' else D
    back_top_x = 0.7 if side == 'west' else D - 0.7
    white = (246, 248, 250)
    post_sh = (204, 210, 218)
    support_col = (196, 202, 212)

    def draw(c):
        iso = c.iso
        # Soft grass shadow behind goal frame
        sh_pts = [iso.s(0.0, 0.0, 0), iso.s(D, 0.0, 0), iso.s(D, W, 0), iso.s(0.0, W, 0)]
        iso.draw.polygon(sh_pts, fill=(18, 42, 22, 42))

        def draw_front_frame():
            iso.line([(front_x, 0, 0), (front_x, 0, H)], white, width=3)
            iso.line([(front_x, W, 0), (front_x, W, H)], white, width=3)
            iso.line([(front_x, 0, H), (front_x, W, H)], white, width=3)
            iso.line([(front_x, 0, H + 1), (front_x, W, H + 1)], post_sh, width=1)

        def draw_ground_bars():
            iso.line([(back_bot_x, 0, 0), (back_bot_x, W, 0)], support_col, width=2)
            iso.line([(front_x, 0, 0), (back_bot_x, 0, 0)], support_col, width=2)
            iso.line([(front_x, W, 0), (back_bot_x, W, 0)], support_col, width=2)

        def draw_back_stanchions():
            iso.line([(front_x, 0, H), (back_top_x, 0, H)], support_col, width=2)
            iso.line([(front_x, W, H), (back_top_x, W, H)], support_col, width=2)
            iso.line([(back_top_x, 0, H), (back_top_x, W, H)], support_col, width=2)
            iso.line([(back_top_x, 0, H), (back_bot_x, 0, 0)], support_col, width=2)
            iso.line([(back_top_x, W, H), (back_bot_x, W, 0)], support_col, width=2)

        if side == 'west':
            # Back-to-front order: back mesh & far side -> ground/roof -> near side -> front frame
            draw_ground_bars()
            _draw_net_mesh(iso, (front_x, 0, 0), (back_bot_x, 0, 0),
                           (back_top_x, 0, H), (front_x, 0, H), cols=4, rows=6)
            _draw_net_mesh(iso, (back_bot_x, 0, 0), (back_bot_x, W, 0),
                           (back_top_x, W, H), (back_top_x, 0, H), cols=14, rows=6)
            _draw_net_mesh(iso, (back_top_x, 0, H), (back_top_x, W, H),
                           (front_x, W, H), (front_x, 0, H), cols=14, rows=3)
            _draw_net_mesh(iso, (front_x, W, 0), (back_bot_x, W, 0),
                           (back_top_x, W, H), (front_x, W, H), cols=4, rows=6)
            draw_back_stanchions()
            draw_front_frame()
        else:
            # East goal opens West (-gx), so front pitch line gx=0 is farthest back from camera!
            draw_ground_bars()
            _draw_net_mesh(iso, (front_x, 0, 0), (back_bot_x, 0, 0),
                           (back_top_x, 0, H), (front_x, 0, H), cols=4, rows=6)
            draw_front_frame()
            _draw_net_mesh(iso, (front_x, 0, H), (front_x, W, H),
                           (back_top_x, W, H), (back_top_x, 0, H), cols=14, rows=3)
            _draw_net_mesh(iso, (back_bot_x, 0, 0), (back_bot_x, W, 0),
                           (back_top_x, W, H), (back_top_x, 0, H), cols=14, rows=6)
            _draw_net_mesh(iso, (front_x, W, 0), (back_bot_x, W, 0),
                           (back_top_x, W, H), (front_x, W, H), cols=4, rows=6)
            draw_back_stanchions()

    p = Prop('goal', D, W, H + 4, draw, 'sw', solid=False)
    p.pad = 16
    return p


def hoop(facing_court='south'):
    """Outdoor basketball stanchion, gooseneck arm, framed backboard, 3D rim, and net.
    facing_court='south': pole north (gy=0.15), board & rim project south (+gy) onto court.
    facing_court='north': pole south (gy=1.15), board & rim project north (-gy) onto court.
    """
    W, D, H = 1.8, 1.3, 106
    pole_col = (52, 58, 68)
    pole_hi = (88, 96, 110)

    def draw(c):
        iso = c.iso
        pole_x = W / 2
        if facing_court == 'south':
            pole_y, board_y, rim_y = 0.15, 0.92, 1.24
        else:
            pole_y, board_y, rim_y = D - 0.15, 0.38, 0.06

        # Ground shadow
        sx, sy = iso.s(pole_x, pole_y, 0)
        iso.draw.ellipse([sx - 16, sy - 5, sx + 16, sy + 6], fill=(20, 26, 36, 65))

        def draw_stanchion():
            # Concrete anchor pad + vertical steel pole
            iso.box(pole_x - 0.18, pole_y - 0.15, pole_x + 0.18, pole_y + 0.15, 0, 5,
                    (190, 190, 186), (160, 160, 156), (138, 138, 134))
            iso.box(pole_x - 0.07, pole_y - 0.07, pole_x + 0.07, pole_y + 0.07, 5, 92,
                    pole_hi, pole_col, shade(pole_col, 0.78))
            # Top horizontal gooseneck boom & angled diagonal gusset into backboard spine
            iso.line([(pole_x, pole_y, 90), (pole_x, board_y, 86)], pole_col, width=4)
            iso.line([(pole_x, pole_y, 91), (pole_x, board_y, 87)], pole_hi, width=1)
            iso.line([(pole_x, pole_y, 68), (pole_x, board_y, 82)], pole_col, width=2)

        def draw_rim_and_net():
            # Red steel mounting bracket + 3D orange tubular rim + tapered nylon net
            rx_c, ry_c = iso.s(pole_x, rim_y, 74)
            bx_c, by_c = iso.s(pole_x, board_y, 74)
            iso.draw.line([(bx_c, by_c), (rx_c, ry_c)], fill=(206, 56, 36, 255), width=3)

            rw, rh = 9.5, 4.6
            # Draw white hanging net cords beneath the rim
            top_pts = []
            bot_pts = []
            for k in range(8):
                ang = (k / 8.0) * math.tau
                top_pts.append((rx_c + math.cos(ang) * (rw - 1), ry_c + math.sin(ang) * (rh - 0.6)))
                ang2 = ((k + 0.5) / 8.0) * math.tau
                bot_pts.append((rx_c + math.cos(ang2) * 4.2, ry_c + math.sin(ang2) * 2.1 + 11))
            for k in range(8):
                p_t = (int(round(top_pts[k][0])), int(round(top_pts[k][1])))
                p_b1 = (int(round(bot_pts[k][0])), int(round(bot_pts[k][1])))
                p_b2 = (int(round(bot_pts[(k - 1) % 8][0])), int(round(bot_pts[(k - 1) % 8][1])))
                iso.draw.line([p_t, p_b1], fill=(244, 246, 250, 220), width=1)
                iso.draw.line([p_t, p_b2], fill=(216, 224, 234, 210), width=1)
            for k in range(8):
                p1 = (int(round(bot_pts[k][0])), int(round(bot_pts[k][1])))
                p2 = (int(round(bot_pts[(k + 1) % 8][0])), int(round(bot_pts[(k + 1) % 8][1])))
                iso.draw.line([p1, p2], fill=(230, 236, 244, 220), width=1)

            # 3D orange hoop ring
            iso.draw.ellipse([rx_c - rw, ry_c - rh, rx_c + rw, ry_c + rh],
                             outline=(226, 86, 30, 255), width=2)
            iso.draw.arc([rx_c - rw, ry_c - rh, rx_c + rw, ry_c + rh], 190, 350,
                         fill=(248, 134, 62, 255), width=1)

        def draw_backboard(translucent=False):
            bb_w = iso.s(pole_x + 0.85, board_y, 70)
            bb_a = iso.s(pole_x - 0.85, board_y, 70)
            bt_a = iso.s(pole_x - 0.85, board_y, 98)
            bt_w = iso.s(pole_x + 0.85, board_y, 98)
            fill_c = (240, 244, 248, 175) if translucent else (246, 248, 250, 255)
            iso.draw.polygon([bt_a, bt_w, bb_w, bb_a], fill=fill_c)
            # Outer steel rim + red court-facing perimeter
            iso.draw.line([bt_a, bt_w, bb_w, bb_a, bt_a], fill=(56, 60, 70, 255), width=2)
            # Red shooter's square
            s0 = iso.s(pole_x - 0.28, board_y, 74)
            s1 = iso.s(pole_x + 0.28, board_y, 74)
            s2 = iso.s(pole_x + 0.28, board_y, 85)
            s3 = iso.s(pole_x - 0.28, board_y, 85)
            sq_col = (206, 52, 42, 215 if translucent else 255)
            iso.draw.line([s0, s1, s2, s3, s0], fill=sq_col, width=2)

        if facing_court == 'south':
            # North hoop: pole behind board, board in middle, rim + net in front facing camera
            draw_stanchion()
            draw_backboard(translucent=False)
            draw_rim_and_net()
        else:
            # South hoop: rim + net on court (-gy) behind board, tempered glass board, pole in front
            draw_rim_and_net()
            draw_backboard(translucent=True)
            draw_stanchion()

    p = Prop('hoop', W, D, H, draw, 'sw', solid=False)
    p.pad = 16
    return p


def flagpole():
    H = 210

    def draw(c):
        iso = c.iso
        iso.box(-0.4, -0.4, 0.9, 0.9, 0, 10, (206, 202, 192), (182, 178, 168), (154, 150, 140))
        iso.box(0.2, 0.2, 0.3, 0.3, 10, H, (226, 226, 230), (226, 226, 230), (186, 186, 190))
        x, y = iso.s(0.25, 0.25, H - 4)
        x, y = int(x) + 1, int(y)
        d = iso.draw
        d.rectangle([x, y, x + 30, y + 7], fill=(0, 56, 168, 255))
        d.rectangle([x, y + 8, x + 30, y + 15], fill=(206, 17, 38, 255))
        d.polygon([(x, y), (x + 13, y + 7.5), (x, y + 15)], fill=(255, 255, 255, 255))
        d.point((x + 4, y + 7), fill=(252, 209, 22, 255))
        d.point((x + 5, y + 7), fill=(252, 209, 22, 255))

    p = Prop('flagpole', 0.5, 0.5, H + 4, draw, 'sw', solid=True)
    p.pad = 44
    return p


def fountain():
    W = D = 4.0

    def draw(c):
        iso = c.iso
        stone = (202, 198, 188)
        iso.box(0, 0, W, D, 0, 12, stone, (182, 178, 168), (154, 150, 140))
        iso.diamond(0.3, 0.3, W - 0.3, D - 0.3, 12, (64, 134, 196))
        iso.diamond(0.5, 0.5, W - 0.5, D - 0.5, 12, (88, 158, 218))
        iso.box(1.6, 1.6, 2.4, 2.4, 12, 38, stone, (192, 188, 178), (162, 158, 148))
        x, y = iso.s(2, 2, 38)
        d = iso.draw
        for k in range(10):
            d.point((x - 4 + k, y - 6 - (k % 3)), fill=(224, 242, 255, 255))
        d.ellipse([x - 5, y - 10, x + 5, y - 2], outline=(206, 234, 255, 255))

    return Prop('fountain', W, D, 48, draw, 'sw', solid=True)


def car(color=(200, 50, 50), facing='sw'):
    """Sedan 1.8 m wide and 4.4 m long, nose toward the front."""
    W, D = 1.8, 4.4

    def draw(c):
        body = color
        c.box(0.05, 0.1, W - 0.05, D - 0.1, 6, 28, top=shade(body, 1.05), front=shade(body, 0.95),
              side=body)
        glass = (60, 90, 120)
        c.box(0.2, 1.2, W - 0.2, 3.0, 28, 44, top=shade(body, 1.1), front=glass, side=glass)
        for a, d in ((0.05, 0.6), (W - 0.25, 0.6), (0.05, D - 1.0), (W - 0.25, D - 1.0)):
            c.box(a, d, a + 0.2, d + 0.6, 0, 12, top=(30, 30, 34), front=(30, 30, 34))
        c.box(0.2, D - 0.12, 0.5, D - 0.1, 17, 21, top=(255, 240, 180), front=(255, 240, 180))
        c.box(W - 0.5, D - 0.12, W - 0.2, D - 0.1, 17, 21, top=(255, 240, 180),
              front=(255, 240, 180))

    return Prop('car', W, D, 46, draw, facing, solid=True)


def jeepney(facing='sw'):
    W, D = 2.0, 5.5

    def draw(c):
        body = (226, 226, 230)
        stripe = tex(c.front_px(D), 44, body)
        sd = ImageDraw.Draw(stripe)
        sd.rectangle([0, 22, stripe.width, 26], fill=rgba((210, 40, 40)))
        sd.rectangle([0, 28, stripe.width, 30], fill=rgba((30, 80, 180)))
        for x in range(10, stripe.width - 20, 20):
            sd.rectangle([x, 6, x + 14, 17], fill=rgba((40, 50, 60)))
        c.box(0.05, 0.1, W - 0.05, D - 0.1, 8, 52, top=(200, 60, 50),
              front=(200, 200, 206), side=stripe)
        for a, d in ((0.05, 0.8), (W - 0.25, 0.8), (0.05, D - 1.2), (W - 0.25, D - 1.2)):
            c.box(a, d, a + 0.2, d + 0.7, 0, 14, top=(30, 30, 34), front=(30, 30, 34))
        c.box(0.6, 1.0, 1.4, 1.3, 52, 62, top=(240, 200, 60), front=(240, 200, 60))

    return Prop('jeepney', W, D, 64, draw, facing, solid=True)


def hedge(W=3.0, D=0.8, facing='sw'):
    H = 34

    def draw(c):
        g = tex_noise(c.front_px(W), H, (60, 124, 56), 0.14, int(W * 10))
        gd = ImageDraw.Draw(g)
        for lx in range(3, g.width - 3, 6):
            gd.point((lx, 4), fill=rgba((96, 168, 74)))
        c.box(0, 0, W, D, 0, H, top=(76, 146, 66), front=g,
              side=tex_noise(c.front_px(D), H, (56, 114, 52), 0.14, 3))

    return Prop('hedge', W, D, H, draw, facing, solid=True)


def fence(W=4.0, facing='sw'):
    D = 0.3
    H = 62

    def draw(c):
        f = Image.new('RGBA', (c.front_px(W), H), (0, 0, 0, 0))
        d = ImageDraw.Draw(f)
        d.rectangle([0, H - 14, f.width, H - 1], fill=rgba((206, 200, 190)))
        d.line([(0, 4), (f.width, 4)], fill=rgba((40, 44, 50)))
        d.line([(0, H - 16), (f.width, H - 16)], fill=rgba((40, 44, 50)))
        for x in range(0, f.width, 4):
            d.line([(x, 2), (x, H - 14)], fill=rgba((40, 44, 50)))
        c.box(0, 0.1, W, 0.2, 0, H, top=None, front=f, side=(40, 44, 50))
        c.box(0, 0, 0.3, 0.3, 0, H + 4, top=(220, 214, 204), front=(206, 200, 190))

    return Prop('fence', W, D, H + 4, draw, facing, solid=True)


def gate_pillar(sign=None):
    W = D = 1.0
    H = 104

    def draw(c):
        iso = c.iso
        iso.box(0, 0, W, D, 0, H, (230, 224, 210), (210, 204, 190), (180, 174, 160))
        iso.box(-0.1, -0.1, W + 0.1, D + 0.1, H, H + 8, (200, 70, 60), (180, 60, 50),
                (150, 50, 40))

    return Prop('pillar', W, D, H + 8, draw, 'sw', solid=True)


def campus_sign(text='OROQUIETA CITY CAMPUS', facing='sw'):
    W = text_width(text, 2) / 32 + 0.6
    D = 0.4
    H = 60

    def draw(c):
        f = tex(c.front_px(W), 26, (40, 70, 140))
        draw_text(f, 10, 7, text, (255, 255, 255), 2)
        ImageDraw.Draw(f).rectangle([0, 0, f.width - 1, 25], outline=rgba((230, 200, 80)))
        c.box(0.1, 0.1, 0.3, 0.3, 0, H - 26, top=(80, 80, 86), front=(80, 80, 86))
        c.box(W - 0.3, 0.1, W - 0.1, 0.3, 0, H - 26, top=(80, 80, 86), front=(80, 80, 86))
        c.box(0, 0.1, W, 0.3, H - 26, H, top=(40, 70, 140), front=f, side=(30, 50, 110))

    return Prop('sign', W, D, H, draw, facing, solid=True)


def picnic_table(facing='sw'):
    W, D = 1.8, 1.6

    def draw(c):
        wood = (176, 126, 76)
        c.box(0, 0, W, 0.3, 0, 18, top=wood, front=shade(wood, 0.8))
        c.box(0, D - 0.3, W, D, 0, 18, top=wood, front=shade(wood, 0.8))
        c.box(0.1, 0.4, W - 0.1, D - 0.4, 28, 30, top=wood, front=shade(wood, 0.8))
        c.box(0.85, 0.75, 0.95, 0.85, 18, 28, top=(80, 80, 86), front=(80, 80, 86))
        c.box(0.87, 0.77, 0.93, 0.83, 30, 80, top=(220, 220, 220), front=(220, 220, 220))
        iso = c.iso
        x, y = c.s(0.9, 0.8, 80)
        iso.draw.polygon([(x - 32, y + 10), (x, y - 8), (x + 32, y + 10), (x, y + 20)],
                         fill=(220, 70, 60, 255))
        iso.draw.polygon([(x - 32, y + 10), (x, y + 20), (x + 32, y + 10), (x, y + 14)],
                         fill=(180, 50, 40, 255))

    p = Prop('picnic', W, D, 92, draw, facing, solid=True)
    p.pad = 30
    return p
