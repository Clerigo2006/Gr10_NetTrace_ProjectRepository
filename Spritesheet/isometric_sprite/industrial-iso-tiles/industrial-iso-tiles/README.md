# Industrial isometric tiles (from Kenney City Kit: Industrial 2.0)

37 pre-rendered 2D isometric sprites + 4 ground tiles for Tiled / Flutter (Flame).
Source models: Kenney (CC0). Rendered with a true 2:1 isometric camera (30° elevation, 45° rotation, view from the model's front/left).

- Grid: **128 x 64** isometric (1 model unit = 1 tile cell)
- `tiles/*.png`   all 276 px wide, transparent. The ground "front corner" of each object is the bottom-centre of its PNG.
- `industrial.tsx`  Tiled image-collection tileset (has a tile offset, so tiles line up in normal **tile layers**).
- `ground.tsx`      128x64 diamond ground tiles (placeholders: 2 concrete, asphalt, grass).
- `sample_map.tmx`  open in Tiled to see every tile placed. `preview.png` is the same map rendered.
- `atlas.png` + `atlas.json`  trimmed sprite sheet; each frame has anchorX/anchorY (the front ground corner inside the frame) and its footprint in tiles.

## Tiled
1. New map -> Orientation **Isometric**, tile size **128 x 64**.
2. Map > Add External Tileset -> `ground.tsx` and `industrial.tsx`.
3. Paint ground on one layer, buildings on another. A building sits on the cell where its front corner (bottom) lands; bigger buildings extend up/back over neighbouring cells.
4. Collision/footprints: use `footprintTiles` in `atlas.json` as a guide.

## Flutter (Flame)
`flame_tiled`: `await TiledComponent.load('sample_map.tmx', Vector2(128, 64));` — put all files under `assets/tiles/` and list them in pubspec.yaml (image-collection tilesets are supported).
Or use `atlas.png/json` with `SpriteComponent`s and set `anchor` to anchorX/frameW, anchorY/frameH.
