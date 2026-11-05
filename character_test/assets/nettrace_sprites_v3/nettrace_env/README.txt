NetTrace: Campus Reboot - environment pack v2 (no characters baked in)

campus/                    1700x1100  background, ground, objects atlas, lights (additive), vignette, map.json, campus.tmj
rooms/<id>/                1088x660   background, floor, walls, objects atlas, lights, vignette, map.json, <id>.tmj,
                                      preview.png + preview_3x.png (flat, for reference only)
  rooms: it_help_desk, it_computer_lab1, it_server_room, it_model_room, it_console_room, it_noc_office  (16x13 tiles)
campus_preview.png, rooms_preview.png   flat references (no characters)
tileset_ground.png/.tsj    16 ground tiles 64x32;  props_atlas.png/.json  every prop on its own
flutter/                   iso_map.dart, main.dart, pubspec_assets.yaml (not compiled - no Flutter SDK here)
gen_env.py, envlib.py      regenerate everything:  python3 -I gen_env.py <outdir>

map.json
  layers   draw in priority order (background -100, ground/floor 0, walls 1, lights 100000 BlendMode.plus, vignette 100001)
  objects  every prop/building as a sprite in objects.png: x,y (pixel top-left in map space), atlas rect, footprint
           in tiles, priority (static draw order), solid
  collision  solid rectangles in tile units [x0,y0,x1,y1];  bounds = walkable area
  doors    rect [x,y,w,h] + "to" (map folder) + "spawn_there" [gx,gy];  to=null means that room isn't built yet
  spawn_points  suggested tiles for player/NPCs (nothing is drawn for them)
Screen position of tile (gx,gy):  x = origin_x + (gx-gy)*32,  y = origin_y + (gx+gy)*16   (feet anchor)
Characters: add them yourself and set  priority = IsoMap.priorityFor(gx, gy)  every frame.
