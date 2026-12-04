# F3-F6 town interiors (inn + armory per floor)

Source art, not wired in. Same format as the F2 rooms in art_src/pixel/paint/rooms/:
1536x1024, black outside the room, door at bottom centre (x ~660-870).

| file | room |
|---|---|
| f3_inn / f3_armory | bamboo, shoji, blue tile roofs (matches F3 town) |
| f4_inn / f4_armory | sandstone, laurel, red banners, arena window (F4 colosseum town) |
| f5_inn / f5_armory | violet stone, star maps, round star rug (F5 star town) |
| f6_inn / f6_armory | iron, brass pipes, gears (F6 machine town) |

Inns: 4 beds (2 on the left wall, 2 on the back wall), hearth, reception counter, a low tea table with
cushions on the big rug, 2 small tables at the front corners. The open floor is left free for party members.
Armories: forge + anvil, sales counter, weapon racks on the back wall, armour stands on the side walls,
display islands, 2 front-corner tables/crates.

`<room>_mask.png`: white = standable. Built from `r_<room>.txt` (rectangles over the furniture footprints,
coords in image pixels) with `fin.py`, which runs art_src/pixel/paint/rooms/mask2.py-style rules, removes
pockets narrower than ~24 px and keeps only the area connected to the doorway.
`p_<room>.txt` are the Codex prompts (refs: assets/field_paint/f2_inn.png + art_src/town/<floor>_town.png).
