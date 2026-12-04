# Gift-receiving animation (camp / inn)

assets/pixel/field/chara_<id>_gift.png for ren nine angie sona jin john.
One row, 6 frames of 32x48 side by side (192x48), facing the camera (same as the walk sheet's front row),
same scale and outfit as chara_<id>.png. Feet sit on the same line as the walk sheet's front stand frame
(bottom row of pixels at the same y, centred), so the sheet can replace the walk sprite in place.

| frame | meaning | suggested hold |
|---|---|---|
| 0 | normal standing (same pose as the front stand frame) | until the gift is offered |
| 1 | small surprise, both hands raised a little at the chest | ~0.3 s |
| 2 | both hands held out to receive | ~0.3 s |
| 3 | holding a small wrapped present (red ribbon) at the chest | ~0.4 s |
| 4 | looking down at the present, happy smile | ~0.6 s |
| 5 | hugging the present, eyes closed, small hop (feet 4-5 px off the ground) | ~0.4 s, can alternate 4/5 |

The present in the hands is a generic wrapped box; the actual gift prop (assets/pixel/props/gift_*.png)
is meant to be shown next to the character. Pots has no field walk sheet, so no gift sheet.
preview.png: all six at 4x.

raw_<id>.png: Codex painting (ref: walk sheet at 4x on magenta + portrait), prompt p_<id>.txt (mk.py).
conv.py raw walk_sheet out: one scale from frame 0 to the walk stand height, shared ground line, 40 colours,
1px dark rim.
