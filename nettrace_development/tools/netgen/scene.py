"""Scene assembly: places props, packs atlases, sorts depth, checks walkability."""
import json
import os
from collections import deque

from iso import crop_alpha, depth_sort, outline_alpha, pack


class Scene:
    def __init__(self, gw, gh, top_margin=200, side_margin=64, bottom_margin=80):
        self.gw = gw
        self.gh = gh
        self.ox = gh * 32 + side_margin
        self.oy = top_margin
        self.width = int((gw + gh) * 32 + 2 * side_margin)
        self.height = int((gw + gh) * 16 + top_margin + bottom_margin)
        self.objects = []
        self.collision = []
        self.doors = []
        self.spawns = []
        self._cache = {}

    def g2w(self, gx, gy):
        return (self.ox + (gx - gy) * 32.0, self.oy + (gx + gy) * 16.0)

    def place(self, prop, x0, y0, group='props', name=None, solid=None, collide=None,
              cache_key=None, outline=True):
        key = cache_key
        if key is not None and key in self._cache:
            img, lx, ly, cx, cy = self._cache[key]
        else:
            img, (lx, ly) = prop.render()
            if outline and not prop.flat:
                img = outline_alpha(img)
            img, (cx, cy) = crop_alpha(img)
            if key is not None:
                self._cache[key] = (img, lx, ly, cx, cy)
        X, Y = self.g2w(x0, y0)
        body = getattr(prop, 'body', (prop.fw, prop.fh))
        fp = [round(x0, 3), round(y0, 3), round(x0 + body[0], 3), round(y0 + body[1], 3)]
        is_solid = prop.solid if solid is None else solid
        obj = {
            'name': name or prop.name,
            'x': int(round(X - lx + cx)),
            'y': int(round(Y - ly + cy)),
            'w': img.width,
            'h': img.height,
            'footprint': fp,
            'solid': bool(is_solid),
            'occluder': bool(prop.occluder),
            'flat': bool(prop.flat),
            '_img': img,
            '_group': group,
            '_key': key,
        }
        self.objects.append(obj)
        if is_solid:
            c = collide if collide is not None else [fp[0] + 0.04, fp[1] + 0.04,
                                                     fp[2] - 0.04, fp[3] - 0.04]
            self.collision.append([round(v, 3) for v in c])
        return obj

    def block(self, x0, y0, x1, y1):
        self.collision.append([x0, y0, x1, y1])

    # ------------------------------------------------------------------
    def blocked(self, gx, gy, r=0.22, bounds=None):
        b = bounds or self.bounds
        if gx - r < b[0] or gy - r < b[1] or gx + r > b[2] or gy + r > b[3]:
            return True
        for s in self.collision:
            if gx + r > s[0] and gx - r < s[2] and gy + r > s[1] and gy - r < s[3]:
                return True
        return False

    def reach_check(self, start, targets, step=0.25):
        """BFS on a fine grid. targets: list of (label, gx, gy). Returns unreachable labels."""
        nx, ny = int(self.gw / step) + 1, int(self.gh / step) + 1
        # precompute blocked cells
        grid = bytearray(nx * ny)
        for s in self.collision:
            i0 = max(0, int((s[0] - 0.22) / step) - 1)
            i1 = min(nx - 1, int((s[2] + 0.22) / step) + 1)
            j0 = max(0, int((s[1] - 0.22) / step) - 1)
            j1 = min(ny - 1, int((s[3] + 0.22) / step) + 1)
            for i in range(i0, i1 + 1):
                for j in range(j0, j1 + 1):
                    if not grid[j * nx + i] and self.blocked(i * step, j * step):
                        grid[j * nx + i] = 1
        b = self.bounds
        for i in range(nx):
            for j in range(ny):
                gx, gy = i * step, j * step
                if gx - 0.22 < b[0] or gy - 0.22 < b[1] or gx + 0.22 > b[2] or gy + 0.22 > b[3]:
                    grid[j * nx + i] = 1
        si, sj = int(round(start[0] / step)), int(round(start[1] / step))
        seen = bytearray(nx * ny)
        if grid[sj * nx + si]:
            return ['START_BLOCKED'] + [t[0] for t in targets]
        q = deque([(si, sj)])
        seen[sj * nx + si] = 1
        while q:
            i, j = q.popleft()
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a, c = i + di, j + dj
                if 0 <= a < nx and 0 <= c < ny and not seen[c * nx + a] and not grid[c * nx + a]:
                    seen[c * nx + a] = 1
                    q.append((a, c))
        bad = []
        for label, gx, gy in targets:
            ok = False
            ci, cj = int(round(gx / step)), int(round(gy / step))
            for di in range(-3, 4):
                for dj in range(-3, 4):
                    a, c = ci + di, cj + dj
                    if 0 <= a < nx and 0 <= c < ny and seen[c * nx + a]:
                        ok = True
            if not ok:
                bad.append(label)
        return bad

    # ------------------------------------------------------------------
    def finalize(self, out_dir, extra=None, layers=None, group_files=None, max_w=2048):
        os.makedirs(out_dir, exist_ok=True)
        solid_objs = [o for o in self.objects if not o['flat']]
        flat_objs = [o for o in self.objects if o['flat']]
        depth_sort(solid_objs)
        for o in flat_objs:
            o['priority'] = 2
        groups = {}
        for o in self.objects:
            groups.setdefault(o['_group'], []).append(o)
        for g, objs in groups.items():
            fname = (group_files or {}).get(g, f'{g}.png')
            uniq = {}
            sprites = []
            for o in objs:
                k = o['_key'] if o['_key'] is not None else id(o)
                if k not in uniq:
                    uniq[k] = len(sprites)
                    sprites.append(o['_img'])
                o['_slot'] = uniq[k]
            atlas, pos = pack(sprites, max_w=max_w)
            atlas.save(os.path.join(out_dir, fname), optimize=True)
            for o in objs:
                px, py = pos[o['_slot']]
                o['image'] = fname
                o['atlas'] = {'x': px, 'y': py, 'w': o['w'], 'h': o['h']}
        out_objs = []
        for o in sorted(self.objects, key=lambda o: o['priority']):
            out_objs.append({k: v for k, v in o.items() if not k.startswith('_')})
        data = {
            'tile': [64, 32],
            'grid': [self.gw, self.gh],
            'origin': [self.ox, self.oy],
            'size': [self.width, self.height],
            'iso': {'formula': 'x = ox + (gx - gy) * 32, y = oy + (gx + gy) * 16'},
            'layers': layers or [],
            'objects': out_objs,
            'collision': self.collision,
            'bounds': self.bounds,
            'doors': self.doors,
            'spawn_points': self.spawns,
            'occluder_fade': {'alpha': 0.3, 'speed': 8.0},
        }
        if extra:
            data.update(extra)
        with open(os.path.join(out_dir, 'map.json'), 'w', encoding='utf-8') as f:
            json.dump(data, f, separators=(',', ':'))
        return data
