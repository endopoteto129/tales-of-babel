# Open-gate patches (F2-F6)

assets/field_paint/f<n>_gate_open.png: drop-in patch for assets/field_paint/f<n>.png, drawn at the
top-left corner (x0, y0) of the range below. Size = exactly the range (x1-x0, y1-y0). RGBA, alpha copied
from the map (fully opaque here).

| floor | range in f<n>.png (x0,y0 - x1,y1) | patch size |
|---|---|---|
| F2 | 672,352 - 832,544 | 160x192 |
| F3 | 704,416 - 896,576 | 192x160 |
| F4 | 800,448 - 1056,640 | 256x192 |
| F5 | 864,224 - 1088,480 | 224x256 |
| F6 | 256,224 - 608,448 | 352x224 |

- The outer 8 px on every side are the original pixels unchanged, so the patch has no visible seam.
  The redraw fades in over the next few pixels.
- Only the gate (both leaves swung open) and the view through it changed: F2 a paved road into the
  green beyond, F3 a dirt path into the bamboo, F4 a sand passage to the bright arena floor, F5 a
  starlit corridor between bookshelves, F6 a workshop tunnel with pipes and gears.
  F3's two lanterns on the left edge of the gate are redrawn in about the same spot.
- Colours are snapped to the map's own 128-colour palette.
- The walk mask/collision is not touched; the open gateway is drawn where the closed doors were.

prev_<n>.png: closed (left) vs open (right) with context. raw_<n>.png: Codex redraw of the area around
the gate (prompt p_<n>.txt, mk.py). comp.py: aligns the redraw to the map (scale/shift search on the area
outside the range), takes the new pixels in the door area and wherever the redraw differs, keeps 8 px.
