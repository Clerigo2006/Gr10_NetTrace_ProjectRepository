"""Oroquieta City campus: 120 x 100 tiles, roads in a grid, doors facing roads.

Layout (gx right-down, gy left-down on screen):
  north block   : soccer field, basketball court, bleachers, canteen
  east block    : BSIT and BTLED buildings, entrances face the main avenue
  west block    : BFPT and Faculty buildings, entrances face the centre road, garden
  south block   : Admin (portico, plaza, flag) and Registrar, parking, main gate
"""
import json
import os
import random

import buildings as B
import tiles as T
from scene import Scene

GW, GH = 120, 100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
META = json.load(open(os.path.join(os.path.dirname(__file__), 'rooms_meta.json'), encoding='utf-8'))

H_ROADS = [(5, 10), (44, 49), (89, 94)]   # gy ranges
V_ROADS = [(5, 10), (57, 62), (108, 113)]  # gx ranges
ROAD_X = (5, 113)
ROAD_Y = (5, 94)

# Building footprints (x0, y0, fw, fh), door side and offset along that face.
# Set back from roads so 2-story roofs (<= 6.8 tiles NW) never overhang asphalt.
BUILDINGS = {
    'bsit':      dict(style='bsit', rect=(69, 25, 17, 13), floors=2, side='sw', at=8.5,
                      sign='BSIT', hall='it_hall_1f', label='BSIT BUILDING'),
    'btled':     dict(style='btled', rect=(90, 25, 15, 13), floors=2, side='sw', at=7.5,
                      sign='BTLED', hall='btled_hall_1f', label='BTLED BUILDING'),
    'bfpt':      dict(style='bfpt', rect=(36, 56, 15, 12), floors=2, side='se', at=6.0,
                      sign='BFPT', hall='bfpt_hall_1f', label='BFPT BUILDING'),
    'faculty':   dict(style='faculty', rect=(36, 74, 15, 12), floors=2, side='se', at=6.0,
                      sign='FACULTY', hall='instr_hall_1f', label='FACULTY OFFICE'),
    'admin':     dict(style='admin', rect=(69, 57, 20, 14), floors=2, side='sw', at=10.0,
                      sign='ADMIN', hall='admin_hall_1f', label='ADMIN BUILDING'),
    'registrar': dict(style='registrar', rect=(93, 57, 11, 13), floors=2, side='se', at=6.5,
                      sign='REGISTRAR', hall='reg_hall_1f', label='REGISTRAR'),
}


def entrance(bid):
    """Returns (door_rect, outside_spawn) in campus grid coordinates."""
    b = BUILDINGS[bid]
    x0, y0, fw, fh = b['rect']
    if b['side'] == 'sw':
        dx = x0 + b['at']
        depth = 2.4 if b['style'] == 'admin' else 0.0
        rect = [dx - 1.0, y0 + fh + depth, 2.0, 1.0]
        spawn = [dx, y0 + fh + depth + 2.0]
    else:
        dy = y0 + b['at']
        rect = [x0 + fw, dy - 1.0, 1.0, 2.0]
        spawn = [x0 + fw + 2.0, dy]
    return rect, spawn


def room_dims(rid):
    """Room size in tiles. Halls get at least 9 rows so stairs and doors fit."""
    gw, gh = META[rid]['grid']
    if '_hall_' in rid:
        return max(int(gw), 24), max(int(gh), 9)
    return max(int(gw), 10), max(int(gh), 8)


def hall_exit(hall_id):
    """Spawn point just inside the hall's campus exit (matches rooms.py)."""
    gw, gh = room_dims(hall_id)
    return [round(gw / 2, 2), round(gh - 1.4, 2)]


class Ground:
    def __init__(self):
        rng = random.Random(11)
        self.cells = [[rng.choice([T.IDX['grass_a'], T.IDX['grass_a'], T.IDX['grass_b'],
                                   T.IDX['grass_c']]) for _ in range(GW)] for _ in range(GH)]
        # Sprinkle natural wildflower tufts across grass areas
        for _ in range(280):
            x = rng.randint(11, 107)
            y = rng.randint(11, 88)
            self.cells[y][x] = T.IDX['grass_flowers']

    def fill(self, x0, y0, x1, y1, kind):
        k = T.IDX[kind] if isinstance(kind, str) else kind
        for y in range(max(0, int(y0)), min(GH, int(y1))):
            for x in range(max(0, int(x0)), min(GW, int(x1))):
                self.cells[y][x] = k

    def set(self, x, y, kind):
        if 0 <= x < GW and 0 <= y < GH:
            self.cells[y][x] = T.IDX[kind]

    def get(self, x, y):
        return T.KINDS[self.cells[y][x]]

    def flat(self):
        return [v for row in self.cells for v in row]


def _check_roof_overlaps(spawns):
    """Verifies no 2-story roof projection (<= 6.8 tiles NW) covers roads or spawns."""
    issues = []
    roof_reach = 6.8
    for bid, b in BUILDINGS.items():
        x0, y0, fw, fh = b['rect']
        rx0, ry0, rx1, ry1 = x0 - roof_reach, y0 - roof_reach, x0 + fw, y0 + fh
        for (hy0, hy1) in H_ROADS:
            if rx1 > ROAD_X[0] and rx0 < ROAD_X[1] and ry1 > hy0 and ry0 < hy1:
                issues.append(f'roof_over_hroad:{bid}')
        for (vx0, vx1) in V_ROADS:
            if rx1 > vx0 and rx0 < vx1 and ry1 > ROAD_Y[0] and ry0 < ROAD_Y[1]:
                issues.append(f'roof_over_vroad:{bid}')
        for sp in spawns:
            sx, sy = sp['gx'], sp['gy']
            # Exclude building's own front face; check NW shadow area
            if rx0 < sx < x0 + fw and ry0 < sy < y0 + fh:
                issues.append(f'roof_over_spawn:{bid}:{sp["id"]}')
    return issues


def build(out_dir):
    sc = Scene(GW, GH, top_margin=240, side_margin=96, bottom_margin=120)
    sc.bounds = [1.0, 1.0, 119.0, 99.6]
    g = Ground()
    reserved = []       # places trees stay out of
    lamp_keepout = []   # entrance sightlines & spawns kept clear of lamp posts

    def reserve(x0, y0, x1, y1, pad=1.0):
        reserved.append((x0 - pad, y0 - pad, x1 + pad, y1 + pad))

    def reserve_sightline(x0, y0, x1, y1):
        reserved.append((x0, y0, x1, y1))
        lamp_keepout.append((x0, y0, x1, y1))

    def free(x, y, r=0.8):
        for a in reserved:
            if a[0] - r < x < a[2] + r and a[1] - r < y < a[3] + r:
                return False
        return True

    def lamp_free(x, y):
        for a in lamp_keepout:
            if a[0] < x < a[2] and a[1] < y < a[3]:
                return False
        return free(x, y, 0.25)

    # ---------------- border ground ----------------
    g.fill(0, 0, GW, 4, 'grass_dark')
    g.fill(0, 0, 4, GH, 'grass_dark')

    # ---------------- sidewalks and roads ----------------
    for (y0, y1) in H_ROADS:
        g.fill(ROAD_X[0] - 1, y0 - 1, ROAD_X[1] + 1, y1 + 1, 'sidewalk')
    for (x0, x1) in V_ROADS:
        g.fill(x0 - 1, ROAD_Y[0] - 1, x1 + 1, ROAD_Y[1] + 1, 'sidewalk')
    g.fill(V_ROADS[1][0] - 1, 94, V_ROADS[1][1] + 1, GH, 'sidewalk')

    for (y0, y1) in H_ROADS:
        g.fill(ROAD_X[0], y0, ROAD_X[1], y1, 'asphalt')
        for x in range(ROAD_X[0], ROAD_X[1]):
            g.set(x, y0 + 2, 'asphalt_line_x')
        reserve(ROAD_X[0] - 1, y0 - 1, ROAD_X[1] + 1, y1 + 1, 0)
    for (x0, x1) in V_ROADS:
        y_end = GH if x0 == V_ROADS[1][0] else ROAD_Y[1]
        g.fill(x0, ROAD_Y[0], x1, y_end, 'asphalt')
        for y in range(ROAD_Y[0], y_end):
            if g.get(x0 + 2, y) == 'asphalt':
                g.set(x0 + 2, y, 'asphalt_line_y')
        reserve(x0 - 1, ROAD_Y[0] - 1, x1 + 1, y_end + 1, 0)

    # Intersections, crosswalks, and utility manholes
    for (y0, y1) in H_ROADS:
        for (x0, x1) in V_ROADS:
            g.fill(x0, y0, x1, y1, 'asphalt')
            for x in (x0 - 2, x1 + 1):
                for y in range(y0, y1):
                    if ROAD_X[0] <= x < ROAD_X[1]:
                        g.set(x, y, 'crosswalk_y')
            for y in (y0 - 2, y1 + 1):
                for x in range(x0, x1):
                    if ROAD_Y[0] <= y < ROAD_Y[1]:
                        g.set(x, y, 'crosswalk_x')
    for (mx, my) in ((32, 47), (76, 45), (58, 66), (92, 92)):
        g.set(mx, my, 'asphalt_manhole')

    # ---------------- north block: sports ----------------
    fx0, fy0, fx1, fy1 = 14, 14, 44, 34
    for y in range(fy0, fy1):
        for x in range(fx0, fx1):
            g.set(x, y, 'field_a' if (x // 2) % 2 == 0 else 'field_b')
    for x in range(fx0, fx1):
        g.set(x, fy0, 'field_line_x')
        g.set(x, fy1 - 1, 'field_line_x')
    for y in range(fy0, fy1):
        for x in (fx0, fx1 - 1, (fx0 + fx1) // 2):
            g.set(x, y, 'field_line_xy' if g.get(x, y) == 'field_line_x' else 'field_line_y')
    for y in range(20, 28):
        g.set(fx0 + 4, y, 'field_line_y')
        g.set(fx1 - 5, y, 'field_line_y')
    for x in list(range(fx0, fx0 + 5)) + list(range(fx1 - 5, fx1)):
        g.set(x, 20, 'field_line_x')
        g.set(x, 27, 'field_line_x')
    reserve(fx0 - 1.0, fy0, fx1 + 1.0, fy1)
    sc.place(B.soccer_goal('west'), fx0 - 1.1, 21.5, cache_key='goal_west', outline=False)
    sc.place(B.soccer_goal('east'), fx1 - 0.5, 21.5, cache_key='goal_east', outline=False)
    sc.place(B.bleachers(22), 18, 11.2, cache_key='bleach')
    reserve(18, 11, 40, 13.6)

    cx0, cy0, cx1, cy1 = 47, 15, 55, 32
    g.fill(cx0, cy0, cx1, cy1, 'court')
    g.fill(cx0 + 1, cy0 + 1, cx1 - 1, cy1 - 1, 'court_in')
    for x in range(cx0, cx1):
        g.set(x, cy0, 'court_line_x')
        g.set(x, cy1 - 1, 'court_line_x')
        g.set(x, (cy0 + cy1) // 2, 'court_line_x')
    for y in range(cy0, cy1):
        g.set(cx0, y, 'court_line_y')
        g.set(cx1 - 1, y, 'court_line_y')
    reserve(cx0, cy0 - 1.0, cx1, cy1 + 1.0)
    sc.place(B.hoop('south'), 50.1, cy0 - 0.7, cache_key='hoop_south', outline=False)
    sc.place(B.hoop('north'), 50.1, cy1 - 0.6, cache_key='hoop_north', outline=False)

    canteen = B.building('canteen', 14, 5, 1, door_side=None, name='canteen')
    sc.place(canteen, 16, 37, group='bld_canteen')
    reserve(16, 37, 30, 43.2, 0.5)
    g.fill(16, 42, 30, 43, 'pavers')
    for i in range(3):
        sc.place(B.picnic_table(), 33 + i * 3.4, 38.2, cache_key='picnic')
    reserve(32, 37.5, 44, 41.5, 0.3)

    # ---------------- pre-reserve player, NPCs & door sightlines ----------------
    _, bsit_spawn = entrance('bsit')
    start = [59.5, 94.8]
    # Parked morning shuttle beside Main Gate curb (drop-off story prop)
    sc.place(B.jeepney('se'), 52.0, 95.0, name='shuttle')
    reserve(51.4, 94.4, 56.2, 97.2, 0.4)
    npcs = [
        ('kuya_guard', 'gil', 62.4, 94.6, 'SW'),
        ('engr_marco', 'marco', bsit_spawn[0] + 2.3, bsit_spawn[1] + 0.4, 'SW'),
        ('ping_cat', 'ping', bsit_spawn[0] - 2.0, bsit_spawn[1] + 0.8, 'SE'),
        ('kuya_dodong', 'dodong', bsit_spawn[0] - 4.3, bsit_spawn[1] + 1.4, 'SE'),
        ('sir_benjie', 'benjie', entrance('btled')[1][0] + 2.0, entrance('btled')[1][1] + 0.6, 'SW'),
        ('mang_tonyo', 'tonyo', entrance('bfpt')[1][0] + 0.6, entrance('bfpt')[1][1] + 2.2, 'NW'),
        ('prof_elena', 'elena', entrance('faculty')[1][0] + 0.6, entrance('faculty')[1][1] + 2.2,
         'NW'),
        ('dr_reyes', 'alfonso', entrance('admin')[1][0] - 2.4, entrance('admin')[1][1] + 1.0, 'SW'),
        ('ate_cora', 'cora', entrance('registrar')[1][0] + 0.8, entrance('registrar')[1][1] + 2.2,
         'NW'),
        ('ate_bea', 'bea', 82.0, 79.0, 'SW'),
    ]
    reserve_sightline(start[0] - 2.8, start[1] - 2.8, start[0] + 2.8, start[1] + 2.8)
    for _, _, nx, ny, _ in npcs:
        reserve_sightline(nx - 2.8, ny - 2.8, nx + 2.8, ny + 2.8)

    # ---------------- buildings ----------------
    for bid, b in BUILDINGS.items():
        x0, y0, fw, fh = b['rect']
        prop = B.building(b['style'], fw, fh, b['floors'], b['side'], b['at'], b['sign'],
                          name='building_' + bid)
        sc.place(prop, x0, y0, group='bld_' + bid,
                 collide=[x0 + 0.05, y0 + 0.05, x0 + fw - 0.05, y0 + fh - 0.05])
        reserve(x0, y0, x0 + fw, y0 + fh, 1.6)
        rect, spawn = entrance(bid)
        if b['side'] == 'sw':
            dx = x0 + b['at']
            road_y = min(r[0] for r in H_ROADS if r[0] > y0 + fh) - 1
            g.fill(dx - 2, y0 + fh, dx + 2, road_y, 'pavers')
            reserve_sightline(dx - 2.6, y0 + fh - 0.2, dx + 2.6, road_y + 1.0)
            if b['style'] != 'admin':
                # Flanking entrance wall lamps & floral planters clear of doorway sightline
                sc.place(B.lamp_post(), dx - 3.6, y0 + fh + 0.5, cache_key='lamp')
                sc.place(B.lamp_post(), dx + 3.4, y0 + fh + 0.5, cache_key='lamp')
                sc.place(B.planter(), dx - 2.9, y0 + fh + 0.2, cache_key='planter_r')
                sc.place(B.planter((238, 198, 62)), dx + 2.0, y0 + fh + 0.2, cache_key='planter_y')
        else:
            dy = y0 + b['at']
            road_x = min(r[0] for r in V_ROADS if r[0] > x0 + fw) - 1
            g.fill(x0 + fw, dy - 2, road_x, dy + 2, 'pavers')
            reserve_sightline(x0 + fw - 0.2, dy - 2.6, road_x + 1.0, dy + 2.6)
            sc.place(B.lamp_post(), x0 + fw + 0.5, dy - 3.6, cache_key='lamp')
            sc.place(B.lamp_post(), x0 + fw + 0.5, dy + 3.4, cache_key='lamp')
            sc.place(B.planter(), x0 + fw + 0.2, dy - 2.9, cache_key='planter_r')
            sc.place(B.planter((238, 198, 62)), x0 + fw + 0.2, dy + 2.0, cache_key='planter_y')

        sc.doors.append({
            'rect': rect,
            'building': bid.upper(),
            'label': b['label'],
            'to': 'rooms/' + b['hall'],
            'spawn_there': hall_exit(b['hall']),
            'arrive_at': 'from_campus',
        })
        sc.spawns.append({'id': 'from_' + b['hall'], 'gx': spawn[0], 'gy': spawn[1],
                          'dir': 'SE' if b['side'] == 'se' else 'SW'})

    # Admin plaza and flag (aligned neatly between portico and south road)
    g.fill(70, 71, 88, 88, 'pavers_b')
    reserve(69.5, 71, 89.8, 88, 1.0)
    sc.place(B.flagpole(), 78.75, 81.5)
    for (bx, by) in ((71.5, 76.5), (84.5, 76.5), (71.5, 84.0), (84.5, 84.0)):
        sc.place(B.bench(), bx, by, cache_key='bench')
    for (hx, hy) in ((70.2, 79.0), (70.2, 85.5)):
        sc.place(B.hedge(4.0, 0.8, 'se'), hx, hy - 2, cache_key='hedge_se4')
    for (lx, ly) in ((73.5, 74.2), (84.0, 74.2)):
        sc.place(B.lamp_post(), lx, ly, cache_key='lamp')

    # Parking lot by the registrar
    g.fill(93, 73, 107, 87, 'parking')
    for x in range(94, 107, 3):
        for y in list(range(74, 79)) + list(range(82, 87)):
            g.set(x, y, 'parking_stall_y')
    reserve(93, 73, 107, 87, 0.3)
    colors = [(200, 50, 50), (230, 230, 236), (40, 60, 120), (60, 64, 70), (200, 170, 60)]
    rng = random.Random(5)
    for i, x in enumerate(range(94, 106, 3)):
        if rng.random() < 0.8:
            sc.place(B.car(colors[i % 5]), x + 0.6, 74.0, cache_key=f'car{i % 5}')
        if rng.random() < 0.7:
            sc.place(B.car(colors[(i + 2) % 5]), x + 0.6, 82.3, cache_key=f'car{(i + 2) % 5}')
    sc.place(B.jeepney('se'), 99.0, 79.2)

    # ---------------- west block: garden ----------------
    g.fill(11, 69, 36, 72, 'pavers')
    g.fill(21, 51, 24, 88, 'pavers')
    reserve(11, 69, 36, 72, 0.3)
    reserve(21, 51, 24, 88, 0.3)
    sc.place(B.fountain(), 20.5, 68.5)
    reserve(20.5, 68.5, 24.5, 72.5, 0.6)
    for (x0, y0, x1, y1, k) in ((13, 56, 19, 66, 'soil_red'), (26, 56, 33, 66, 'soil_yellow'),
                                (13, 74, 19, 85, 'soil_yellow'), (26, 74, 33, 85, 'soil_red')):
        g.fill(x0, y0, x1, y1, k)
        reserve(x0, y0, x1, y1, 0.4)
        sc.block(x0, y0, x1, y1)
    for (bx, by, f) in ((14.0, 67.4, 'sw'), (27.0, 67.4, 'sw'), (14.0, 72.4, 'sw'),
                        (27.0, 72.4, 'sw')):
        sc.place(B.bench(f), bx, by, cache_key='bench')

    # ---------------- north-east grove behind BSIT / BTLED ----------------
    for (x0, y0) in ((69, 14), (79, 14), (91, 14), (99, 14)):
        sc.place(B.hedge(4.0, 0.8), x0, y0, cache_key='hedge4')
        reserve(x0, y0, x0 + 4, y0 + 0.8, 0.5)

    # ---------------- gate and perimeter ----------------
    gx0, gx1 = V_ROADS[1]
    for x in range(1, gx0 - 2, 4):
        sc.place(B.fence(4.0), x, 97.5, cache_key='fence_sw')
    for x in range(gx1 + 2, 117, 4):
        sc.place(B.fence(4.0), x, 97.5, cache_key='fence_sw')
    for y in range(1, 97, 4):
        sc.place(B.fence(4.0, 'se'), 117.0, y, cache_key='fence_se')
    sc.place(B.gate_pillar(), gx0 - 2, 97.1, cache_key='pillar')
    sc.place(B.gate_pillar(), gx1 + 1, 97.1, cache_key='pillar')
    guard = B.building('guard', 3, 2.5, 1, None, None, None, name='guardhouse')
    sc.place(guard, 66.0, 94.6, group='bld_guard')
    reserve(66.0, 94.6, 69.0, 97.1, 0.3)
    sc.place(B.campus_sign('OROQUIETA CITY CAMPUS'), 69.8, 95.0)
    reserve(69.8, 95.0, 78.5, 95.5, 0.4)
    for x in range(1, 118):
        reserve(x, 97.2, x + 1, 97.8, 0.2)
    reserve(116.8, 1, 117.4, 97, 0.2)

    # ---------------- trees ----------------
    trng = random.Random(21)

    def put_tree(x, y, kind=None, key_mod=6):
        if not free(x, y, 0.9):
            return False
        kind = kind or trng.choice(['round', 'round', 'round', 'pine', 'palm'])
        seed = trng.randint(0, key_mod - 1)
        sc.place(B.tree(kind, seed), x - 0.25, y - 0.25, cache_key=f'tree_{kind}_{seed}',
                 outline=False)
        reserve(x - 0.5, y - 0.5, x + 0.5, y + 0.5, 0.9)
        return True

    for y in range(1, 4):
        for x in range(1, GW - 1, 3):
            put_tree(x + trng.uniform(0, 1.5), y + trng.uniform(0, 0.6))
    for x in range(1, 4):
        for y in range(5, GH - 4, 3):
            put_tree(x + trng.uniform(0, 0.6), y + trng.uniform(0, 1.5))
    for (y0, y1) in H_ROADS:
        for x in range(ROAD_X[0] + 3, ROAD_X[1] - 2, 6):
            put_tree(x + 0.5, y0 - 2.2)
            put_tree(x + 3.5, y1 + 1.8)
    for (x0, x1) in V_ROADS:
        for y in range(ROAD_Y[0] + 3, ROAD_Y[1] - 2, 6):
            put_tree(x0 - 2.2, y + 0.5)
            put_tree(x1 + 1.8, y + 3.5)
    for _ in range(1200):
        x = trng.uniform(11, 107)
        y = trng.uniform(11, 87)
        put_tree(x, y)
    for _ in range(36):
        put_tree(trng.uniform(113.5, 116.5), trng.uniform(2, 95), 'palm')
    for _ in range(28):
        put_tree(trng.uniform(2, 116), trng.uniform(98.2, 99.4), 'round')

    # Street lamps on avenue sidewalks (skipped near entrance sightlines or NPCs)
    for x in range(14, 108, 12):
        if lamp_free(x, H_ROADS[1][0] - 0.8):
            sc.place(B.lamp_post(), x, H_ROADS[1][0] - 0.8, cache_key='lamp')
    for y in range(14, 88, 12):
        if lamp_free(V_ROADS[1][1] + 0.5, y):
            sc.place(B.lamp_post(), V_ROADS[1][1] + 0.5, y, cache_key='lamp')

    # ---------------- NPCs and player start ----------------
    sc.spawns[:0] = [
        {'id': 'player', 'gx': start[0], 'gy': start[1], 'dir': 'NW', 'sprite_id': 'player'},
        {'id': 'player_start', 'gx': start[0], 'gy': start[1], 'dir': 'NW'},
    ]
    for rid, sid, x, y, d in npcs:
        sc.spawns.append({'id': rid, 'gx': round(x, 2), 'gy': round(y, 2), 'dir': d,
                          'sprite_id': sid})

    # ---------------- verify ----------------
    targets = [(d['label'], d['rect'][0] + d['rect'][2] / 2, d['rect'][1] + d['rect'][3] / 2)
               for d in sc.doors]
    targets += [(s['id'], s['gx'], s['gy']) for s in sc.spawns]
    bad = sc.reach_check(start, targets, step=0.5)
    for s in sc.spawns:
        if sc.blocked(s['gx'], s['gy']):
            bad.append('spawn blocked: ' + s['id'])
    bad.extend(_check_roof_overlaps(sc.spawns))

    # ---------------- write ----------------
    tileset, cols = T.build_tileset()
    os.makedirs(out_dir, exist_ok=True)
    tileset.save(os.path.join(out_dir, 'tiles.png'))
    data = sc.finalize(out_dir, extra={
        'id': 'campus',
        'kind': 'campus',
        'name': 'OROQUIETA CITY CAMPUS',
        'tilemap': {'image': 'tiles.png', 'cols': cols, 'tile_w': 64, 'tile_h': 32,
                    'w': GW, 'h': GH, 'base': [94, 152, 70], 'data': g.flat()},
        'player_start': start,
    }, max_w=2048)
    return data, bad, start


if __name__ == '__main__':
    out = os.path.join(ROOT, 'assets', 'images', 'campus')
    data, bad, start = build(out)
    print('objects', len(data['objects']), 'collision', len(data['collision']))
    print('start', start)
    print('unreachable', bad)
