"""Composes a generated map.json (tiles, layers, objects) into one preview PNG."""
import json
import os
import sys

from PIL import Image, ImageDraw


def render(folder, out, scale=1.0, show_collision=False):
    data = json.load(open(os.path.join(folder, 'map.json'), encoding='utf-8'))
    W, H = data['size']
    ox, oy = data['origin']
    img = Image.new('RGBA', (W, H), (7, 13, 24, 255))
    tm = data.get('tilemap')
    if tm:
        ts = Image.open(os.path.join(folder, tm['image'])).convert('RGBA')
        cols = tm['cols']
        tiles = [ts.crop(((i % cols) * 64, (i // cols) * 32, (i % cols) * 64 + 64,
                          (i // cols) * 32 + 32)) for i in range(cols * (ts.height // 32))]
        for gy in range(tm['h']):
            for gx in range(tm['w']):
                k = tm['data'][gy * tm['w'] + gx]
                X = int(ox + (gx - gy) * 32 - 32)
                Y = int(oy + (gx + gy) * 16)
                img.alpha_composite(tiles[k], dest=(X, Y))
    entries = []
    for l in data.get('layers', []):
        entries.append((l['priority'], 'layer', l))
    for o in data['objects']:
        entries.append((o['priority'], 'obj', o))
    cache = {}
    for _, kind, e in sorted(entries, key=lambda t: t[0]):
        if kind == 'layer':
            li = Image.open(os.path.join(folder, e['image'])).convert('RGBA')
            img.alpha_composite(li, dest=(int(e.get('x', 0)), int(e.get('y', 0))))
            continue
        fn = e.get('image', 'objects.png')
        if fn not in cache:
            cache[fn] = Image.open(os.path.join(folder, fn)).convert('RGBA')
        a = e['atlas']
        spr = cache[fn].crop((a['x'], a['y'], a['x'] + a['w'], a['y'] + a['h']))
        X, Y = int(e['x']), int(e['y'])
        if X < 0 or Y < 0:
            continue
        img.alpha_composite(spr, dest=(X, Y))
    d = ImageDraw.Draw(img)

    def s(gx, gy):
        return (ox + (gx - gy) * 32, oy + (gx + gy) * 16)

    for door in data['doors']:
        x, y, w, h = door['rect']
        d.polygon([s(x, y), s(x + w, y), s(x + w, y + h), s(x, y + h)], outline=(255, 200, 0, 255))
    for sp in data.get('spawn_points', []):
        X, Y = s(sp['gx'], sp['gy'])
        col = (0, 255, 255, 255) if sp['id'].startswith(('player', 'from_')) else (255, 60, 200, 255)
        d.ellipse([X - 4, Y - 2, X + 4, Y + 2], fill=col)
    if show_collision:
        for c in data['collision']:
            x0, y0, x1, y1 = c
            d.polygon([s(x0, y0), s(x1, y0), s(x1, y1), s(x0, y1)], outline=(255, 0, 0, 255))
    if scale != 1.0:
        img = img.resize((int(W * scale), int(H * scale)),
                         Image.NEAREST if scale > 1 else Image.LANCZOS)
    img.convert('RGB').save(out)
    return out


if __name__ == '__main__':
    folder = sys.argv[1]
    out = sys.argv[2]
    scale = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
    coll = len(sys.argv) > 4 and sys.argv[4] == 'c'
    print(render(folder, out, scale, coll))
