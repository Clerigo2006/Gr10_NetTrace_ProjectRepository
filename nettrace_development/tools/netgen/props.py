"""Real-scale props: network devices, furniture and campus decor.

Scale: 1 tile = 1 m on the floor, 42 px per metre of height.
A rack unit (1U = 44.45 mm) draws as 2 px, so a Cisco 2911 (2U) is 4 px tall
and a Catalyst 2960 (1U) is 2 px tall, matching the 48x72 px characters.
"""
import random

from PIL import Image, ImageDraw

from iso import Iso, draw_text, m, mix, rgba, shade, tex, tex_noise

LIGHT_LEFT = 0.95
LIGHT_RIGHT = 0.74
LIGHT_TOP = 1.08


def _shaded(t, f):
    if not isinstance(t, Image.Image):
        return shade(rgba(t), f)
    if abs(f - 1.0) < 1e-3:
        return t
    r, g, b, a = t.split()
    r = r.point(lambda v: min(255, int(v * f)))
    g = g.point(lambda v: min(255, int(v * f)))
    b = b.point(lambda v: min(255, int(v * f)))
    return Image.merge('RGBA', (r, g, b, a))


class Ctx:
    """Draws a prop in its own frame: `a` runs along the front, `d` runs back to
    front (front face at d = D). facing 'sw' puts the front on the left visible
    face, facing 'se' puts it on the right visible face."""

    def __init__(self, iso, facing, W, D):
        self.iso = iso
        self.facing = facing
        self.W = W
        self.D = D

    def g(self, a, d):
        if self.facing == 'sw':
            return (a, d)
        return (d, self.W - a)

    def s(self, a, d, h=0):
        gx, gy = self.g(a, d)
        return self.iso.s(gx, gy, h)

    def box(self, a0, d0, a1, d1, h0, h1, top=None, front=None, side=None):
        front = front if front is not None else top
        side = side if side is not None else front
        if self.facing == 'sw':
            self.iso.box(a0, d0, a1, d1, h0, h1,
                         shade(rgba(top), LIGHT_TOP) if top is not None else None,
                         _shaded(front, LIGHT_LEFT), _shaded(side, LIGHT_RIGHT))
        else:
            x0, x1 = d0, d1
            y0, y1 = self.W - a1, self.W - a0
            self.iso.box(x0, y0, x1, y1, h0, h1,
                         shade(rgba(top), LIGHT_TOP) if top is not None else None,
                         _shaded(side, LIGHT_LEFT), _shaded(front, LIGHT_RIGHT))

    def quad(self, a0, d0, a1, d1, h, fill):
        pts = [self.s(a0, d0, h), self.s(a1, d0, h), self.s(a1, d1, h), self.s(a0, d1, h)]
        self.iso.draw.polygon(pts, fill=rgba(fill))

    def line(self, pts, color):
        p = [tuple(int(round(v)) for v in self.s(*pt)) for pt in pts]
        self.iso.draw.line(p, fill=rgba(color))

    def front_px(self, length_m):
        return max(1, int(round(length_m * 32)))

    def shadow(self, a0=0, d0=0, a1=None, d1=None, alpha=52, grow=0.10):
        a1 = self.W if a1 is None else a1
        d1 = self.D if d1 is None else d1
        pts = [self.s(a0, d0, 0), self.s(a1 + grow, d0, 0),
               self.s(a1 + grow, d1 + grow, 0), self.s(a0, d1 + grow, 0)]
        self.iso.draw.polygon(pts, fill=(10, 16, 22, alpha))


class Prop:
    def __init__(self, name, W, D, H, draw, facing='sw', solid=True, occluder=False,
                 flat=False, collide=None):
        self.name = name
        self.W = W
        self.D = D
        self.H = H  # pixel height above floor
        self.draw = draw
        self.facing = facing
        self.solid = solid
        self.occluder = occluder
        self.flat = flat
        self.collide = collide  # optional inset footprint in metres

    @property
    def fw(self):
        return self.W if self.facing == 'sw' else self.D

    @property
    def fh(self):
        return self.D if self.facing == 'sw' else self.W

    def render(self):
        fw, fh = self.fw, self.fh
        pad = getattr(self, 'pad', 6)
        w = int((fw + fh) * 32) + pad * 2
        h = int((fw + fh) * 16) + self.H + 12 + 24
        img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        lox = fh * 32 + pad
        loy = self.H + 6
        iso = Iso(img, lox, loy)
        self.draw(Ctx(iso, self.facing, self.W, self.D))
        return img, (lox, loy)


# ---------------------------------------------------------------------------
# Network device faces (flat textures, 32 px per metre wide, 2 px per rack unit)
# ---------------------------------------------------------------------------
CHASSIS_2911 = (46, 50, 56)
SILVER = (168, 174, 182)
SW2960 = (190, 196, 204)
PORT = (28, 30, 34)
LED_G = (86, 232, 120)
LED_A = (246, 186, 60)
CONSOLE_BLUE = (70, 140, 230)


def face_2960(w):
    """Catalyst 2960-24TT 1U front: light grey, LEDs on the left, two rows of
    12 RJ45 ports, two uplinks on the right."""
    t = tex(w, 2, SW2960)
    px = t.load()
    if w >= 6:
        px[1, 0] = rgba(LED_G)
        px[1, 1] = rgba(LED_A)
        for x in range(3, w - 3):
            px[x, 0] = rgba(PORT) if x % 2 == 0 else rgba(shade(SW2960, 0.8))
            px[x, 1] = rgba(PORT) if x % 2 == 1 else rgba(shade(SW2960, 0.8))
        px[w - 2, 0] = rgba(PORT)
        px[w - 2, 1] = rgba(PORT)
    return t


def face_2911(w):
    """Cisco 2911 2U front: charcoal chassis, vent grille, EHWIC slot covers,
    three GE ports, a blue console port and a green SYS LED."""
    t = tex(w, 4, CHASSIS_2911)
    d = ImageDraw.Draw(t)
    if w >= 8:
        d.line([(1, 0), (1, 3)], fill=rgba(shade(CHASSIS_2911, 0.7)))
        d.rectangle([3, 1, w // 2, 2], fill=rgba(SILVER))
        for i in range(3):
            x = w // 2 + 2 + i
            if x < w - 2:
                d.point((x, 2), fill=rgba(PORT))
        d.point((w - 3, 1), fill=rgba(CONSOLE_BLUE))
        d.point((w - 2, 1), fill=rgba(LED_G))
    return t


def face_server(w):
    t = tex(w, 4, (36, 38, 44))
    d = ImageDraw.Draw(t)
    for x in range(1, w - 3, 3):
        d.rectangle([x, 1, x + 1, 2], fill=rgba((80, 84, 92)))
    d.point((w - 2, 1), fill=rgba(LED_G))
    return t


def face_patch(w):
    t = tex(w, 2, (58, 60, 66))
    px = t.load()
    for x in range(2, w - 2):
        px[x, 0] = rgba((210, 214, 220)) if x % 2 == 0 else rgba((58, 60, 66))
    return t


def face_ups(w):
    t = tex(w, 4, (30, 32, 36))
    d = ImageDraw.Draw(t)
    d.rectangle([2, 1, 5, 2], fill=rgba((120, 200, 240)))
    d.point((w - 3, 2), fill=rgba(LED_G))
    return t


def face_cablemgr(w):
    t = tex(w, 2, (22, 22, 26))
    px = t.load()
    for x in range(1, w - 1, 2):
        px[x, 0] = rgba((52, 52, 58))
    return t


def face_blank(w, u=1):
    return tex(w, 2 * u, (40, 42, 46))


UNIT_FACES = {
    'patch': (1, face_patch),
    'cablemgr': (1, face_cablemgr),
    'sw2960': (1, face_2960),
    'r2911': (2, face_2911),
    'server': (2, face_server),
    'ups': (2, face_ups),
    'blank': (1, face_blank),
}


def rack_front(w, h, units, glass=False):
    """Builds a rack front: steel frame, 2 px per U, units listed top to bottom."""
    t = tex(w, h, (24, 25, 30))
    d = ImageDraw.Draw(t)
    d.rectangle([0, 0, w - 1, h - 1], outline=rgba((60, 62, 70)))
    y = 3
    inner = w - 4
    for u in units:
        if u.startswith('gap'):
            y += 2 * int(u[3:] or 1)
            continue
        size, fn = UNIT_FACES[u]
        face = fn(inner)
        t.alpha_composite(face, dest=(2, y))
        y += 2 * size
        if y >= h - 4:
            break
    # vertical rails
    d.line([(1, 2), (1, h - 3)], fill=rgba((96, 98, 108)))
    d.line([(w - 2, 2), (w - 2, h - 3)], fill=rgba((96, 98, 108)))
    if glass:
        overlay = Image.new('RGBA', (w, h), (120, 160, 200, 34))
        t.alpha_composite(overlay)
    return t


# ---------------------------------------------------------------------------
# Network props
# ---------------------------------------------------------------------------
RACK_FULL = ['patch', 'cablemgr', 'sw2960', 'patch', 'cablemgr', 'sw2960', 'gap2', 'r2911',
             'gap1', 'r2911', 'gap4', 'server', 'server', 'gap6', 'ups', 'ups']
RACK_IDF = ['patch', 'cablemgr', 'sw2960', 'gap2', 'r2911', 'gap10', 'ups']


def rack(facing='sw', units=None, name='rack'):
    """42U floor rack: 0.6 m wide, 1.0 m deep, 2.0 m tall."""
    units = units or RACK_FULL
    W, D, H = 0.6, 1.0, m(2.0)

    def draw(c):
        c.shadow(alpha=58, grow=0.12)
        c.box(0, 0, W, D, 0, H, top=(40, 42, 48),
              front=rack_front(c.front_px(W), H, units, glass=False),
              side=tex_noise(c.front_px(D), H, (34, 36, 42), 0.03))
        # top cooling fans & cable pass-through vents
        c.line([(0.1, 0.25, H), (0.5, 0.25, H)], (20, 20, 24))
        c.line([(0.1, 0.50, H), (0.5, 0.50, H)], (20, 20, 24))
        c.line([(0.1, 0.75, H), (0.5, 0.75, H)], (20, 20, 24))

    return Prop(name, W, D, H, draw, facing, collide=None)


def wall_rack(facing='sw', name='rack'):
    """9U wall cabinet: 0.6 m wide, 0.45 m deep, mounted 1.2 m up."""
    W, D = 0.6, 0.45
    h0, h1 = m(1.2), m(1.2) + 22
    units = ['patch', 'cablemgr', 'sw2960', 'gap1', 'r2911', 'blank']

    def draw(c):
        c.box(0, 0, W, D, h0, h1, top=(52, 54, 60),
              front=rack_front(c.front_px(W), h1 - h0, units, glass=True),
              side=(46, 48, 54))
        # cable drop to floor
        c.line([(0.5, 0.05, h0), (0.5, 0.05, 0)], (40, 70, 160))

    return Prop(name, W, D, h1, draw, facing, solid=True)


def router_stand(facing='sw', burnt=False, name='router_stand'):
    """Cisco 2911 on a 0.75 m equipment stand (chassis 0.44 x 0.47 x 0.09 m)."""
    W, D = 0.6, 0.6
    th = m(0.75)
    body = (60, 50, 44) if burnt else CHASSIS_2911

    def draw(c):
        leg = (70, 74, 82)
        for a, d in ((0.05, 0.05), (0.5, 0.05), (0.05, 0.5), (0.5, 0.5)):
            c.box(a, d, a + 0.05, d + 0.05, 0, th - 2, top=leg, front=leg)
        c.box(0, 0, W, D, th - 2, th, top=(150, 156, 166), front=(120, 126, 136))
        f = face_2911(c.front_px(0.44))
        if burnt:
            f = _shaded(f, 0.6)
        c.box(0.08, 0.06, 0.52, 0.53, th, th + 4, top=shade(body, 1.1), front=f, side=body)
        c.line([(0.48, 0.53, th + 2), (0.55, 0.6, th - 6)], CONSOLE_BLUE)

    return Prop(name, W, D, th + 6, draw, facing)


def server_tower(facing='sw', name='server'):
    W, D, H = 0.22, 0.5, m(0.45)

    def draw(c):
        f = tex(c.front_px(W), H, (34, 36, 42))
        d = ImageDraw.Draw(f)
        d.rectangle([1, 2, f.width - 2, 6], fill=rgba((60, 64, 72)))
        d.point((f.width - 2, H - 4), fill=rgba(LED_G))
        c.box(0, 0, W, D, 0, H, top=(46, 48, 54), front=f, side=(40, 42, 48))

    return Prop(name, W, D, H, draw, facing)


def ups_unit(facing='sw'):
    W, D, H = 0.25, 0.45, m(0.35)

    def draw(c):
        f = tex(c.front_px(W), H, (30, 32, 36))
        ImageDraw.Draw(f).rectangle([1, 2, f.width - 2, 4], fill=rgba((120, 200, 240)))
        c.box(0, 0, W, D, 0, H, top=(40, 42, 46), front=f, side=(34, 36, 40))

    return Prop('ups', W, D, H, draw, facing)


def _monitor(c, a, d, base_h, w=0.5, scr=(40, 110, 170), on=True):
    hh = 14
    c.box(a + w / 2 - 0.04, d, a + w / 2 + 0.04, d + 0.08, base_h, base_h + 4,
          top=(40, 40, 46), front=(40, 40, 46))
    f = tex(c.front_px(w), hh, (24, 24, 28))
    ImageDraw.Draw(f).rectangle([1, 1, f.width - 2, hh - 3],
                                fill=rgba(scr if on else (20, 26, 34)))
    if on:
        ImageDraw.Draw(f).line([(2, 3), (f.width // 2, 3)], fill=rgba(shade(scr, 1.5)))
    c.box(a, d, a + w, d + 0.04, base_h + 4, base_h + 4 + hh, top=(30, 30, 34), front=f,
          side=(28, 28, 32))


def desk(facing='sw', W=1.2, D=0.6, color=(176, 132, 88), name='desk', pc=False, chair=False,
         screen=(40, 110, 170)):
    th = m(0.75)

    def draw(c):
        c.shadow(alpha=48, grow=0.08)
        leg = shade(color, 0.6)
        c.box(0.03, 0.05, 0.08, D - 0.05, 0, th - 2, top=leg, front=leg)
        c.box(W - 0.08, 0.05, W - 0.03, D - 0.05, 0, th - 2, top=leg, front=leg)
        c.box(0.08, 0.06, W - 0.08, 0.1, 6, th - 3, top=leg, front=shade(color, 0.8))
        c.box(0, 0, W, D, th - 2, th, top=color, front=shade(color, 0.85))
        # Fine wood grain lines across tabletop
        for gd in (0.16, 0.32, 0.48):
            if gd < D - 0.08:
                c.line([(0.06, gd, th), (W - 0.06, gd, th)], shade(color, 0.90))
        if pc:
            _monitor(c, W / 2 - 0.25, 0.08, th, scr=screen)
            c.box(W / 2 - 0.22, 0.38, W / 2 + 0.22, 0.52, th, th + 1, top=(50, 52, 58),
                  front=(40, 42, 46))
            # tower under desk
            tw = tex(c.front_px(0.2), m(0.42), (40, 42, 48))
            ImageDraw.Draw(tw).point((tw.width - 2, 3), fill=rgba(LED_G))
            c.box(W - 0.32, 0.1, W - 0.12, 0.55, 0, m(0.42), top=(50, 52, 58), front=tw,
                  side=(44, 46, 52))

    return Prop(name, W, D, th + (22 if pc else 2), draw, facing)


def pc_desk(facing='sw', **kw):
    return desk(facing, pc=True, name='pcdesk', **kw)


def lab_bench(facing='sw', seats=3, name='pcdesk'):
    """Computer lab bench, 0.8 m per seat, 0.7 m deep, PCs on top."""
    W, D = 0.8 * seats, 0.7
    th = m(0.75)
    top = (210, 214, 220)

    def draw(c):
        c.box(0, 0.05, W, 0.12, 0, th - 2, top=(120, 124, 132), front=(120, 124, 132))
        c.box(0, 0, 0.05, D, 0, th - 2, top=(120, 124, 132), front=(120, 124, 132))
        c.box(W - 0.05, 0, W, D, 0, th - 2, top=(120, 124, 132), front=(120, 124, 132))
        c.box(0, 0, W, D, th - 2, th, top=top, front=(170, 174, 182))
        for i in range(seats):
            a = i * 0.8 + 0.15
            _monitor(c, a, 0.06, th, w=0.48)
            c.box(a + 0.04, 0.42, a + 0.44, 0.55, th, th + 1, top=(50, 52, 58),
                  front=(40, 42, 46))

    return Prop(name, W, D, th + 22, draw, facing)


def workbench(facing='sw', with_router=True, with_switch=True, name='workbench'):
    """Repair bench 1.8 x 0.75 m, 0.9 m tall, with a 2911 and a 2960 on top."""
    W, D = 1.8, 0.75
    th = m(0.9)
    wood = (150, 112, 72)

    def draw(c):
        steel = (90, 96, 106)
        for a in (0.04, W - 0.1):
            c.box(a, 0.05, a + 0.06, D - 0.05, 0, th - 3, top=steel, front=steel)
        c.box(0.1, 0.1, W - 0.1, D - 0.1, 10, 13, top=(80, 86, 96), front=(70, 76, 86))
        c.box(0, 0, W, D, th - 3, th, top=wood, front=shade(wood, 0.8))
        # pegboard
        pb = tex(c.front_px(W), 30, (196, 170, 120))
        pd = ImageDraw.Draw(pb)
        for x in range(2, pb.width, 4):
            for y in range(2, 30, 4):
                pd.point((x, y), fill=rgba((120, 96, 60)))
        pd.line([(8, 6), (8, 20)], fill=rgba((60, 60, 70)))
        pd.line([(20, 8), (26, 18)], fill=rgba((200, 60, 50)))
        c.box(0, 0, W, 0.04, th, th + 30, top=(170, 140, 96), front=pb)
        if with_router:
            f = face_2911(c.front_px(0.44))
            c.box(0.2, 0.15, 0.64, 0.62, th, th + 4, top=shade(CHASSIS_2911, 1.15), front=f,
                  side=CHASSIS_2911)
            c.line([(0.6, 0.62, th + 2), (0.9, 0.7, th)], CONSOLE_BLUE)
        if with_switch:
            f = face_2960(c.front_px(0.445))
            c.box(1.0, 0.3, 1.445, 0.54, th, th + 2, top=shade(SW2960, 1.05), front=f,
                  side=shade(SW2960, 0.9))
        # laptop
        c.box(1.5, 0.35, 1.75, 0.55, th, th + 1, top=(60, 64, 72), front=(50, 54, 60))
        c.box(1.5, 0.33, 1.75, 0.35, th + 1, th + 8, top=(60, 64, 72),
              front=(50, 120, 180), side=(40, 44, 52))

    return Prop(name, W, D, th + 32, draw, facing)


def helpdesk_counter(facing='sw', name='triage_desk'):
    W, D = 2.4, 0.7
    th = m(1.05)
    body = (64, 108, 150)

    def draw(c):
        f = tex(c.front_px(W), th, body)
        d = ImageDraw.Draw(f)
        d.rectangle([0, 6, f.width, 9], fill=rgba((230, 200, 80)))
        c.box(0, 0, W, D, 0, th, top=(220, 222, 226), front=f, side=shade(body, 0.9))
        _monitor(c, 0.4, 0.1, th, w=0.45)
        _monitor(c, 1.5, 0.1, th, w=0.45)

    return Prop(name, W, D, th + 20, draw, facing)


def printer(facing='sw'):
    W, D, H = 0.5, 0.45, m(0.95)

    def draw(c):
        c.box(0, 0, W, D, 0, m(0.6), top=(70, 72, 78), front=(70, 72, 78))
        c.box(0, 0, W, D, m(0.6), H, top=(226, 228, 232), front=(206, 208, 214),
              side=(190, 192, 198))
        c.box(0.1, 0.25, 0.4, 0.45, H, H + 2, top=(250, 250, 250), front=(240, 240, 240))

    return Prop('printer', W, D, H + 2, draw, facing)


def noc_wall(facing='sw', screens=3):
    """Wall of 55-inch monitors on a low cabinet."""
    W, D = 1.25 * screens, 0.45
    cab = m(0.7)

    def draw(c):
        c.box(0, 0, W, D, 0, cab, top=(54, 58, 66), front=(44, 48, 56))
        for i in range(screens):
            a = i * 1.25 + 0.03
            f = tex(c.front_px(1.2), 30, (20, 22, 26))
            d = ImageDraw.Draw(f)
            d.rectangle([2, 2, f.width - 3, 27], fill=rgba((14, 40, 60)))
            for k in range(4):
                y = 6 + k * 5
                d.line([(4, y), (4 + random.Random(i * 9 + k).randint(8, f.width - 8), y)],
                       fill=rgba((80, 220, 160) if k % 2 == 0 else (240, 190, 70)))
            c.box(a, 0.02, a + 1.2, 0.06, cab + 6, cab + 36, top=(20, 22, 26), front=f,
                  side=(20, 22, 26))

    return Prop('noc_wall', W, D, cab + 38, draw, facing)


# ---------------------------------------------------------------------------
# Furniture
# ---------------------------------------------------------------------------

def chair(facing='sw', color=(48, 60, 84), name='chair'):
    W, D = 0.5, 0.5
    seat = m(0.45)

    def draw(c):
        c.box(0.22, 0.22, 0.28, 0.28, 2, seat - 2, top=(30, 30, 34), front=(30, 30, 34))
        c.box(0.08, 0.2, 0.42, 0.24, 0, 2, top=(30, 30, 34), front=(30, 30, 34))
        c.box(0.05, 0.05, 0.45, 0.45, seat - 2, seat + 2, top=color, front=shade(color, 0.8))
        # backrest sits at the front so the chair faces the desk behind it
        c.box(0.06, 0.4, 0.44, 0.47, seat + 2, seat + 22, top=color, front=shade(color, 0.9))

    return Prop(name, W, D, seat + 22, draw, facing, solid=False)


def armchair(facing='sw'):
    W, D = 0.55, 0.55
    seat = m(0.45)
    wood = (170, 120, 70)

    def draw(c):
        for a, d in ((0.06, 0.06), (0.44, 0.06), (0.06, 0.44), (0.44, 0.44)):
            c.box(a, d, a + 0.04, d + 0.04, 0, seat, top=(60, 60, 66), front=(60, 60, 66))
        c.box(0.04, 0.04, 0.5, 0.5, seat, seat + 2, top=wood, front=shade(wood, 0.8))
        c.box(0.04, 0.46, 0.5, 0.52, seat + 2, seat + 18, top=wood, front=shade(wood, 0.85))
        c.box(0.0, 0.04, 0.2, 0.36, seat + 8, seat + 10, top=wood, front=wood)

    return Prop('armchair', W, D, seat + 18, draw, facing, solid=False)


def stool(facing='sw'):
    W, D = 0.35, 0.35
    seat = m(0.6)

    def draw(c):
        c.box(0.15, 0.15, 0.2, 0.2, 0, seat, top=(90, 94, 100), front=(90, 94, 100))
        c.box(0.03, 0.03, 0.32, 0.32, seat, seat + 3, top=(40, 44, 52), front=(30, 34, 40))

    return Prop('stool', W, D, seat + 3, draw, facing, solid=False)


def cabinet(facing='sw', W=0.45, D=0.6, H=1.32, color=(150, 156, 166), name='cabinet',
            drawers=4):
    hp = m(H)

    def draw(c):
        c.shadow(alpha=52, grow=0.08)
        f = tex(c.front_px(W), hp, color)
        d = ImageDraw.Draw(f)
        step = hp // drawers
        for i in range(drawers):
            y = i * step
            d.rectangle([1, y + 1, f.width - 2, y + step - 2], outline=rgba(shade(color, 0.75)))
            d.line([(f.width // 2 - 2, y + 4), (f.width // 2 + 2, y + 4)],
                   fill=rgba((60, 60, 66)))
        c.box(0, 0, W, D, 0, hp, top=shade(color, 1.05), front=f, side=shade(color, 0.9))

    return Prop(name, W, D, hp, draw, facing)


def locker(facing='sw', doors=3, color=(82, 112, 148)):
    W, D, hp = 0.38 * doors, 0.45, m(1.8)

    def draw(c):
        c.shadow(alpha=54, grow=0.08)
        f = tex(c.front_px(W), hp, color)
        d = ImageDraw.Draw(f)
        dw = f.width / doors
        for i in range(doors):
            x0 = int(i * dw)
            d.rectangle([x0, 0, int(x0 + dw) - 1, hp - 1], outline=rgba(shade(color, 0.7)))
            for y in (6, 9, 12):
                d.line([(x0 + 3, y), (x0 + int(dw) - 4, y)], fill=rgba(shade(color, 0.75)))
            d.point((int(x0 + dw) - 3, hp // 2), fill=rgba((220, 220, 226)))
        c.box(0, 0, W, D, 0, hp, top=shade(color, 1.05), front=f, side=shade(color, 0.85))

    return Prop('locker', W, D, hp, draw, facing)


def bookshelf(facing='sw', W=0.9, color=(140, 98, 60), name='bookshelf', files=False):
    D, hp = 0.35, m(1.9)

    def draw(c):
        f = tex(c.front_px(W), hp, shade(color, 0.7))
        d = ImageDraw.Draw(f)
        rng = random.Random(int(W * 100) + hp)
        shelves = 5
        step = hp // shelves
        for i in range(shelves):
            y = i * step
            d.rectangle([0, y + step - 2, f.width, y + step - 1], fill=rgba(color))
            x = 2
            while x < f.width - 2:
                bw = rng.randint(1, 3) if not files else 3
                bh = rng.randint(step - 9, step - 4)
                col = ((200, 190, 160) if files else
                       rng.choice([(180, 60, 50), (60, 110, 170), (210, 180, 70), (70, 140, 90),
                                   (220, 220, 210)]))
                d.rectangle([x, y + step - 2 - bh, x + bw - 1, y + step - 3], fill=rgba(col))
                x += bw + (1 if rng.random() < 0.3 else 0)
        d.rectangle([0, 0, f.width - 1, hp - 1], outline=rgba(color))
        c.box(0, 0, W, D, 0, hp, top=color, front=f, side=shade(color, 0.85))

    return Prop(name, W, D, hp, draw, facing)


def shelf_metal(facing='sw', W=1.2, name='boxstack'):
    D, hp = 0.5, m(1.8)

    def draw(c):
        steel = (150, 156, 166)
        f = tex(c.front_px(W), hp, (0, 0, 0, 0))
        d = ImageDraw.Draw(f)
        rng = random.Random(7)
        for i in range(4):
            y = int(i * hp / 4) + hp // 4 - 2
            d.rectangle([0, y, f.width, y + 1], fill=rgba(steel))
            x = 2
            while x < f.width - 8:
                bw = rng.randint(6, 10)
                bh = rng.randint(8, 13)
                col = rng.choice([(196, 160, 110), (180, 146, 96), (90, 130, 180)])
                d.rectangle([x, y - bh, x + bw, y - 1], fill=rgba(col))
                d.line([(x, y - bh), (x + bw, y - bh)], fill=rgba(shade(col, 1.15)))
                x += bw + 2
        d.line([(0, 0), (0, hp)], fill=rgba(steel))
        d.line([(f.width - 1, 0), (f.width - 1, hp)], fill=rgba(steel))
        c.box(0, 0, W, D, 0, hp, top=None, front=f, side=(0, 0, 0, 0))
        c.box(W - 0.04, 0, W, D, 0, hp, top=steel, front=steel)

    return Prop(name, W, D, hp, draw, facing)


def crate(facing='sw', name='crate', W=0.6, D=0.4, H=0.35, color=(196, 160, 110)):
    hp = m(H)

    def draw(c):
        f = tex(c.front_px(W), hp, color)
        ImageDraw.Draw(f).line([(0, hp // 2), (f.width, hp // 2)], fill=rgba((230, 210, 160)))
        c.box(0, 0, W, D, 0, hp, top=shade(color, 1.1), front=f, side=shade(color, 0.85))

    return Prop(name, W, D, hp, draw, facing)


def boxstack(facing='sw'):
    W, D = 0.7, 0.6

    def draw(c):
        col = (196, 160, 110)
        c.box(0, 0, 0.6, 0.5, 0, 14, top=shade(col, 1.1), front=col)
        c.box(0.05, 0.05, 0.5, 0.45, 14, 26, top=shade(col, 1.15), front=shade(col, 0.95))
        c.box(0.1, 0.1, 0.4, 0.35, 26, 34, top=(220, 220, 214), front=(200, 200, 194))

    return Prop('boxstack', W, D, 34, draw, facing)


def cart(facing='sw', name='cart'):
    W, D = 0.9, 0.5
    th = m(0.85)

    def draw(c):
        steel = (150, 156, 166)
        for a in (0.03, W - 0.06):
            c.box(a, 0.03, a + 0.03, D - 0.03, 2, th, top=steel, front=steel)
        c.box(0, 0, W, D, 12, 14, top=steel, front=shade(steel, 0.85))
        c.box(0, 0, W, D, th - 2, th, top=steel, front=shade(steel, 0.85))
        c.box(0.1, 0.1, 0.4, 0.4, th, th + 8, top=(196, 160, 110), front=(180, 146, 96))
        c.box(0.5, 0.15, 0.8, 0.35, th, th + 3, top=(40, 90, 200), front=(30, 70, 170))

    return Prop(name, W, D, th + 8, draw, facing)


def sofa(facing='sw', W=1.8, color=(110, 70, 60)):
    D = 0.8
    seat = m(0.42)

    def draw(c):
        c.shadow(alpha=52, grow=0.10)
        c.box(0, 0, W, D, 0, seat, top=color, front=shade(color, 0.85))
        c.box(0, D - 0.2, W, D, seat, seat + 16, top=shade(color, 1.05), front=shade(color, 0.9))
        c.box(0, 0, 0.18, D, seat, seat + 8, top=color, front=color)
        c.box(W - 0.18, 0, W, D, seat, seat + 8, top=color, front=color)

    return Prop('sofa', W, D, seat + 16, draw, facing)


def table(facing='sw', W=2.4, D=1.1, color=(120, 84, 52), name='table', H=0.75, legs=(70, 60, 50)):
    th = m(H)

    def draw(c):
        c.shadow(alpha=48, grow=0.10)
        for a, d in ((0.06, 0.06), (W - 0.12, 0.06), (0.06, D - 0.12), (W - 0.12, D - 0.12)):
            c.box(a, d, a + 0.06, d + 0.06, 0, th - 3, top=legs, front=legs)
        c.box(0, 0, W, D, th - 3, th, top=color, front=shade(color, 0.8))
        for gd in (0.22, 0.48, 0.74):
            if gd < D - 0.10:
                c.line([(0.08, gd, th), (W - 0.08, gd, th)], shade(color, 0.90))

    return Prop(name, W, D, th, draw, facing)


def steel_table(facing='sw', W=2.0, D=0.8, name='steel_table'):
    return table(facing, W, D, color=(196, 202, 210), name=name, H=0.9, legs=(150, 156, 166))


def counter(facing='sw', W=3.0, name='counter', glass=True):
    D = 0.6
    th = m(1.05)
    body = (150, 104, 66)

    def draw(c):
        f = tex(c.front_px(W), th, body)
        d = ImageDraw.Draw(f)
        for x in range(0, f.width, 12):
            d.line([(x, 0), (x, th)], fill=rgba(shade(body, 0.85)))
        c.box(0, 0, W, D, 0, th, top=(210, 200, 180), front=f, side=shade(body, 0.9))
        if glass:
            g = Image.new('RGBA', (c.front_px(W), 26), (170, 210, 230, 90))
            gd = ImageDraw.Draw(g)
            gd.rectangle([0, 0, g.width - 1, 25], outline=(200, 220, 230, 200))
            for x in range(c.front_px(W) // 3, g.width, c.front_px(W) // 3):
                gd.line([(x, 0), (x, 25)], fill=(200, 220, 230, 200))
            gd.rectangle([g.width // 3 + 6, 20, g.width // 3 + 18, 25], fill=(0, 0, 0, 0))
            c.box(0, 0.25, W, 0.29, th, th + 26, top=(200, 220, 230, 160), front=g,
                  side=(170, 210, 230, 90))

    return Prop(name, W, D, th + 26, draw, facing)


def podium(facing='sw'):
    W, D, hp = 0.6, 0.5, m(1.1)

    def draw(c):
        col = (120, 80, 50)
        c.box(0, 0, W, D, 0, hp, top=shade(col, 1.15), front=col)

    return Prop('podium', W, D, hp, draw, facing)


def plant(facing='sw', name='plant'):
    W, D = 0.45, 0.45

    def draw(c):
        pot = (170, 100, 70)
        c.box(0.1, 0.1, 0.35, 0.35, 0, 14, top=(90, 60, 40), front=pot)
        x, y = c.s(0.225, 0.225, 14)
        dr = c.iso.draw
        rng = random.Random(3)
        for i in range(14):
            dx = rng.randint(-9, 9)
            dy = rng.randint(-24, -2)
            col = rng.choice([(60, 140, 70), (80, 170, 80), (40, 110, 60)])
            dr.ellipse([x + dx - 4, y + dy - 3, x + dx + 4, y + dy + 3], fill=col + (255,))

    return Prop(name, W, D, 44, draw, facing)


def water_dispenser(facing='sw'):
    W, D, hp = 0.32, 0.32, m(1.0)

    def draw(c):
        c.box(0, 0, W, D, 0, hp, top=(230, 232, 236), front=(220, 222, 228))
        c.box(0.05, 0.05, 0.27, 0.27, hp, hp + 14, top=(150, 200, 240), front=(120, 180, 230))

    return Prop('water', W, D, hp + 14, draw, facing)


def freezer(facing='sw', W=1.2, name='freezer'):
    D, hp = 0.7, m(1.9)

    def draw(c):
        f = tex(c.front_px(W), hp, (226, 232, 238))
        d = ImageDraw.Draw(f)
        d.line([(f.width // 2, 0), (f.width // 2, hp)], fill=rgba((170, 178, 188)))
        d.rectangle([4, 10, 6, 30], fill=rgba((120, 128, 140)))
        d.rectangle([f.width // 2 + 3, 10, f.width // 2 + 5, 30], fill=rgba((120, 128, 140)))
        d.rectangle([f.width - 12, 4, f.width - 4, 8], fill=rgba((40, 200, 230)))
        c.box(0, 0, W, D, 0, hp, top=(240, 242, 246), front=f, side=(200, 206, 214))

    return Prop(name, W, D, hp, draw, facing)


def machine(facing='sw', W=1.4, D=0.8, color=(90, 140, 170), name='machine'):
    hp = m(1.3)

    def draw(c):
        c.shadow(alpha=56, grow=0.10)
        f = tex(c.front_px(W), hp, color)
        d = ImageDraw.Draw(f)
        d.rectangle([4, 6, 18, 16], fill=rgba((30, 40, 50)))
        d.point((8, 10), fill=rgba(LED_G))
        # Horizontal ventilation louvers
        for vy in range(22, hp - 8, 5):
            d.line([(5, vy), (f.width - 6, vy)], fill=rgba(shade(color, 0.65)))
        d.rectangle([f.width - 16, 14, f.width - 4, 18], fill=rgba((220, 60, 50)))
        c.box(0, 0, W, D, 0, hp, top=shade(color, 1.1), front=f, side=shade(color, 0.85))
        c.box(0.2, 0.2, W - 0.2, D - 0.2, hp, hp + 6, top=(180, 186, 196), front=(150, 156, 166))

    return Prop(name, W, D, hp + 6, draw, facing)


def conveyor(facing='sw', W=3.0):
    D = 0.7
    th = m(0.85)

    def draw(c):
        steel = (150, 156, 166)
        for a in (0.1, W / 2, W - 0.15):
            c.box(a, 0.1, a + 0.05, D - 0.1, 0, th - 4, top=steel, front=steel)
        belt = tex(c.front_px(W), 4, (40, 42, 46))
        c.box(0, 0, W, D, th - 4, th, top=(50, 52, 56), front=belt, side=steel)
        for i in range(3):
            a = 0.4 + i * 0.9
            c.box(a, 0.2, a + 0.4, 0.5, th, th + 10, top=(220, 200, 150), front=(196, 160, 110))

    return Prop('conveyor', W, D, th + 10, draw, facing)


def cctv_desk(facing='sw'):
    W, D = 2.0, 0.7
    th = m(0.75)

    def draw(c):
        c.box(0, 0, W, D, 0, th, top=(70, 74, 82), front=(56, 60, 68))
        for i in range(4):
            a = 0.1 + i * 0.47
            f = tex(c.front_px(0.42), 12, (20, 22, 26))
            ImageDraw.Draw(f).rectangle([1, 1, f.width - 2, 10], fill=rgba((60, 90, 80)))
            c.box(a, 0.08, a + 0.42, 0.12, th + 2, th + 14, top=(20, 22, 26), front=f)

    return Prop('cctv_desk', W, D, th + 14, draw, facing)


def projector_screen(facing='sw', W=2.0):
    """Floor-standing projector screen used in classrooms and the defense room."""
    D = 0.3
    hp = m(2.2)

    def draw(c):
        c.box(W / 2 - 0.03, 0.1, W / 2 + 0.03, 0.16, 0, hp - 50, top=(60, 60, 66),
              front=(60, 60, 66))
        c.box(W / 2 - 0.4, 0.05, W / 2 + 0.4, 0.25, 0, 2, top=(60, 60, 66), front=(60, 60, 66))
        f = tex(c.front_px(W), 50, (240, 240, 236))
        ImageDraw.Draw(f).rectangle([0, 0, f.width - 1, 49], outline=rgba((60, 60, 66)))
        c.box(0, 0.12, W, 0.15, hp - 50, hp, top=(60, 60, 66), front=f, side=(60, 60, 66))

    return Prop('screen', W, D, hp, draw, facing)


def stairs_up(facing='sw', W=2.0, D=3.0, color=(170, 166, 158)):
    """Stair flight rising cleanly toward the back wall (d = 0) with solid stringer."""
    steps = 10
    hp = m(2.8)
    step_d = D / steps

    def draw(c):
        c.shadow(alpha=52, grow=0.06)
        # Draw risers & treads from back (highest) to front (lowest)
        for i in range(steps - 1, -1, -1):
            d1 = D - i * step_d
            d0 = d1 - step_d
            h = int((i + 1) * hp / steps)
            h_prev = int(i * hp / steps)
            c.box(0, d0, W, d1, h_prev, h,
                  top=shade(color, 1.0 + 0.008 * i),
                  front=shade(color, 0.86),
                  side=shade(color, 0.74))
            # Dark non-slip safety tread nosing along the front edge
            c.quad(0.02, d1 - 0.05, W - 0.02, d1, h, (54, 58, 66))

        # Solid concrete side stringer skirt eliminates diagonal step sawtooth artifacts
        stringer_pts = [
            c.s(W, D, 0),
            c.s(W, D, int(hp / steps)),
            c.s(W, 0, hp),
            c.s(W, 0, 0),
        ]
        c.iso.draw.polygon(stringer_pts, fill=rgba(shade(color, 0.72)))
        c.line([(W, D, int(hp / steps)), (W, 0, hp)], shade(color, 0.56))

        # Twin brushed-steel handrails & vertical stanchions
        rail = (74, 80, 90)
        for ax in (0.06, W - 0.06):
            c.line([(ax, D, 24), (ax, 0, hp + 24)], rail)
            c.line([(ax, D, 22), (ax, 0, hp + 22)], shade(rail, 0.8))
            for frac, h_off in ((1.0, 0), (0.5, hp * 0.5), (0.0, hp)):
                c.line([(ax, D * frac, h_off), (ax, D * frac, h_off + 24)], rail)

    return Prop('stairs', W, D, hp + 26, draw, facing, solid=True)


def stairs_down(facing='sw', W=2.0, D=3.0, color=(150, 146, 140)):
    """Stairwell opening in the floor with a guard rail."""

    def draw(c):
        c.quad(0, 0, W, D, 0, (40, 40, 44))
        steps = 8
        for i in range(steps):
            d0 = i * D / steps
            d1 = d0 + D / steps
            c.quad(0.05, d0, W - 0.05, d1, -i * 3, shade(color, 0.9 - i * 0.06))
        rail = (80, 84, 92)
        for a0, d0, a1, d1 in ((0, D, W, D), (W, 0, W, D)):
            c.line([(a0, d0, 22), (a1, d1, 22)], rail)
            c.line([(a1, d1, 0), (a1, d1, 22)], rail)

    return Prop('stairs', W, D, 24, draw, facing, solid=True)


def elevator(facing='sw', target_floor='2F', W=2.2, D=1.5, accent=(40, 90, 170)):
    """Brushed-steel hallway elevator with floor transom LED and call faceplate."""
    hp = m(2.9)

    def draw(c):
        c.shadow(alpha=48, grow=0.06)
        fw = c.front_px(W)
        sw = c.front_px(D)

        f = tex_noise(fw, hp, (136, 146, 160), 0.03, 19)
        df = ImageDraw.Draw(f)
        df.rectangle([0, 0, fw - 1, 5], fill=rgba(accent))
        df.line([(0, 6), (fw - 1, 6)], fill=rgba(shade(accent, 0.72)))

        # Digital LED floor transom above sliding doors
        df.rectangle([15, 11, fw - 19, 26], fill=rgba((17, 24, 39)),
                     outline=rgba((46, 59, 78)))
        floor_here = '1F' if target_floor == '2F' else '2F'
        draw_text(f, 19, 14, floor_here, (56, 232, 255), 2)
        ax = fw - 27
        if target_floor == '2F':
            df.polygon([(ax + 3, 14), (ax + 7, 22), (ax - 1, 22)],
                       fill=rgba((243, 168, 51)))
        else:
            df.polygon([(ax + 3, 22), (ax + 7, 14), (ax - 1, 14)],
                       fill=rgba((243, 168, 51)))

        # Recessed frame and twin stainless sliding doors
        df.rectangle([10, 31, fw - 18, hp - 1], fill=rgba((42, 48, 58)))
        mid = (12 + (fw - 20)) // 2
        for dx0, dx1 in ((12, mid - 1), (mid + 1, fw - 20)):
            df.rectangle([dx0, 33, dx1, hp - 2], fill=rgba((178, 188, 200)))
            df.rectangle([dx0 + 2, 35, dx0 + 5, hp - 16], fill=rgba((210, 220, 232)))
            df.line([(dx0, 33), (dx1, 33)], fill=rgba((220, 228, 238)))
            df.rectangle([dx0, hp - 15, dx1, hp - 2], fill=rgba((146, 156, 168)))
            df.line([(dx0, hp - 15), (dx1, hp - 15)], fill=rgba((116, 126, 138)))

        # Hall call-button faceplate on right jamb
        bx0, bx1 = fw - 14, fw - 5
        df.rectangle([bx0, 64, bx1, 84], fill=rgba((194, 202, 212)),
                     outline=rgba((52, 58, 70)))
        up_col = (243, 168, 51) if target_floor == '2F' else (90, 98, 110)
        dn_col = (56, 232, 255) if target_floor == '1F' else (90, 98, 110)
        df.rectangle([bx0 + 3, 68, bx0 + 6, 71], fill=rgba(up_col))
        df.rectangle([bx0 + 3, 76, bx0 + 6, 79], fill=rgba(dn_col))

        s = tex_noise(sw, hp, (124, 134, 148), 0.03, 23)
        ds = ImageDraw.Draw(s)
        ds.rectangle([0, 0, sw - 1, 5], fill=rgba(accent))
        ds.line([(0, 6), (sw - 1, 6)], fill=rgba(shade(accent, 0.72)))

        c.box(0, 0, W, D, 0, hp, top=(102, 110, 122), front=f, side=s)
        c.quad(0.28, D, W - 0.42, D + 0.22, 0, (112, 120, 132))

    return Prop('elevator', W, D, hp, draw, facing, solid=True)


def elevator_sill(facing='sw', W=1.9, D=0.45):
    """Flat brushed-steel floor threshold sill aligned beneath wall elevator doors."""
    def draw(c):
        c.quad(0, 0, W, D, 0, (112, 122, 136))
        c.quad(0.06, 0.06, W - 0.06, D - 0.06, 0, (154, 164, 178))
        c.line([(0.10, D * 0.48, 0), (W - 0.10, D * 0.48, 0)], (118, 128, 142))

    return Prop('elevator_sill', W, D, 2, draw, facing, solid=False, flat=True)


def trash_bin(facing='sw'):
    W, D, hp = 0.3, 0.3, m(0.6)

    def draw(c):
        c.box(0, 0, W, D, 0, hp, top=(40, 90, 60), front=(50, 120, 80))

    return Prop('trash', W, D, hp, draw, facing)


def doormat(facing='sw', W=1.6, D=0.8, color=(150, 40, 40)):
    def draw(c):
        c.quad(0, 0, W, D, 0, color)
        c.quad(0.1, 0.1, W - 0.1, D - 0.1, 0, shade(color, 1.2))

    return Prop('doormat', W, D, 2, draw, facing, solid=False, flat=True)
