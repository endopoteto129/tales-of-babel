# s126 PC capture notes (8c42e4fc)

- **Sync:** 6 files from 2a5b36d7 to 8c42e4fc: john56 and ren56 glb, atlas and faces.
  - The md5 of every file matched after writing. Backup is in `_backup_s126`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, turns x2, close-ups x2, party sheet x10, battle x2, fps).

## Files
- **`turn_john.mp4`, `turn_ren.mp4`:** same as s125. DIST=1.8, 72 stills 5° apart, 6 s.
- **`back_john.jpg`, `back_ren.jpg`:** DIST=0.9, angles 0, 45, 90, 135, 180 and 225 in one row. The individual shots are `close/<id>_yaw<angle>.jpg`.
- **`party_sheet.jpg`:** same layout as s125.
- **`battle.mp4`:** 29 s, 17.9 MB. Same arguments as s125.

## Battle fps (`--print-fps`, first second dropped)
- Average 56.1, minimum 23. The minimum happens only at the instant a wave changes, the same as s125.

## What I noticed
- **Ren from behind:**
  - At 135, 180 and 225, the back hair is downward tufts and no longer looks like a solid block. It is better than s125.
  - At 225 there is still some skin colour beside the hair, by the ear and neck, but the hard-edged strip from s125 is less obvious.
- **John from behind:**
  - The dark brown nape tufts are now lined up neatly under the orange hair.
  - At 135, 180 and 225, the orange tufts are many small pieces that jut out in all directions, so the silhouette looks busy.
  - At 180, the edges of the dark brown underlayer show through gaps in the orange as broken scraps.
- **Front and 45° of both:** no change from s125, no breakage.
