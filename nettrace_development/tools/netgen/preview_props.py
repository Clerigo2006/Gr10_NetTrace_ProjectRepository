"""Renders every prop on a floor grid next to a character for a scale check."""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import props as P  # noqa: E402
from iso import Iso, outline_alpha  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), 'preview_props.png')

items = [
    P.rack(), P.rack(units=P.RACK_IDF), P.wall_rack(), P.router_stand(), P.router_stand(burnt=True),
    P.server_tower(), P.ups_unit(), P.pc_desk(), P.lab_bench(), P.workbench(), P.helpdesk_counter(),
    P.printer(), P.noc_wall(), P.chair(), P.armchair(), P.stool(), P.cabinet(), P.locker(),
    P.bookshelf(), P.shelf_metal(), P.crate(), P.boxstack(), P.cart(), P.sofa(), P.table(),
    P.steel_table(), P.counter(), P.podium(), P.plant(), P.water_dispenser(), P.freezer(),
    P.machine(), P.conveyor(), P.cctv_desk(), P.projector_screen(),
    P.elevator('sw', '2F'), P.elevator('sw', '1F'),
    P.trash_bin(), P.pc_desk('se'), P.rack('se'),
]

cols = 8
cell = 5
rows = (len(items) + cols - 1) // cols
gw, gh = cols * cell, rows * cell
W = (gw + gh) * 32 + 64
H = (gw + gh) * 16 + 200
img = Image.new('RGBA', (W, H), (30, 34, 40, 255))
ox, oy = gh * 32 + 32, 150
iso = Iso(img, ox, oy)
for gx in range(gw):
    for gy in range(gh):
        c = (196, 196, 188) if (gx + gy) % 2 else (186, 186, 178)
        iso.diamond(gx, gy, gx + 1, gy + 1, 0, c)

player = Image.open(os.path.join(ROOT, 'assets', 'images', 'characters', 'player.png')).crop((0, 0, 48, 72))
for i, p in enumerate(items):
    gx = (i % cols) * cell + 1
    gy = (i // cols) * cell + 1
    spr, (lx, ly) = p.render()
    spr = outline_alpha(spr)
    X, Y = iso.s(gx, gy)
    img.alpha_composite(spr, dest=(int(X - lx), int(Y - ly)))
    if i % cols == 0:
        px, py = iso.s(gx + 3.2, gy + 3.2)
        img.alpha_composite(player, dest=(int(px - 24), int(py - 66)))

img = img.resize((img.width * 2, img.height * 2), Image.NEAREST)
img.save(OUT)
print(OUT, img.size)
