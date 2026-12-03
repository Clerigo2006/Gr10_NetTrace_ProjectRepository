"""Snapshot room metadata (names, NPCs, door links) from the imported rooms_v2 maps.

Run once before regenerating art. The generator reads rooms_meta.json so the
story links stay intact after the old map files get replaced.
"""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
ROOMS = os.path.join(ROOT, 'assets', 'images', 'rooms')
OUT = os.path.join(os.path.dirname(__file__), 'rooms_meta.json')

meta = {}
for rid in sorted(os.listdir(ROOMS)):
    path = os.path.join(ROOMS, rid, 'map.json')
    if not os.path.exists(path):
        continue
    with open(path, encoding='utf-8') as f:
        d = json.load(f)
    doors = d['doors'] if isinstance(d['doors'], list) else [d['doors']]
    npcs = []
    for sp in d.get('spawn_points', []):
        sid = sp['id']
        if sid in ('player', 'player_start') or sid.startswith('from_'):
            continue
        npcs.append({'id': sid, 'sprite_id': sp.get('sprite_id', sid), 'dir': sp.get('dir', 'SE')})
    meta[rid] = {
        'name': d.get('name', rid.upper()),
        'building': d.get('building'),
        'floor_level': d.get('floor_level', '1F'),
        'owner': d.get('owner'),
        'lesson': d.get('lesson'),
        'grid': d['grid'],
        'doors': [
            {'to': x.get('to'), 'label': x.get('label', 'ENTER'), 'type': x.get('type', 'door')}
            for x in doors
        ],
        'npcs': npcs,
    }

with open(OUT, 'w', encoding='utf-8') as f:
    json.dump(meta, f, indent=1)
print('rooms:', len(meta))
