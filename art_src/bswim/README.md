# Swimsuit battle sheets

assets/pixel/battle/<id>_swim.png for ren angie sona jin john nine. Same size, grid, rows and frame
counts as assets/pixel/battle/<id>.png (heroes 384x576 = 8x12 cells of 48; Nine 256x64 = 8x2 cells of 32),
right-facing. Every frame's feet (bbox bottom, x centre) are aligned to the matching frame of the normal
sheet, so swapping the texture needs no offset changes. Not wired in. Pots has no swimsuit battle sheet.

raw_<id>.png: Codex redraw of the normal sheet (ref: the sheet at 4x/6x on magenta + the swimsuit portrait),
prompt pb_<id>.txt (made by mk.py).
- heroes: conv.py raw orig out  (resize raw to the sheet size, key magenta per cell, despill rim, align, 48 colours)
- nine:   conv_fit.py raw orig out  (raw grid didn't match; each figure is scaled to the original frame's height)
