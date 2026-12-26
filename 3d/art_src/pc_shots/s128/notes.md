# s128 PC capture notes (4923ecbb)

- **Sync:** only john56.glb differs from 32747790. The atlas and faces did not change in this diff.
  - The md5 matched after writing. Backup is in `_backup_s128`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, turn, close-ups, party sheet x10, party line-up, battle).

## Files
- **`turn_john.mp4`:** DIST=1.8, 72 stills 5° apart, 6 s.
- **`back_john.jpg`:** DIST=0.9, angles 0, 45, 90, 135, 180 and 225 in one row. The individual shots are `close/john_yaw<angle>.jpg`.
- **`party_sheet.jpg`:** same layout as s126.
- **`victory.jpg`** (1920x1080): all five standing in a row, full body.
  - The victory line-up in battle has only the four who fight (Nine is not in battle). So I used model_preview's `--view=party` instead, which lines up all five.
- **`victory_battle_4.jpg`** (1920x1080): the battle victory line-up, `--wave=0` at 19 s (victory at 16.8 s), with four people.

## What I noticed (John)
- **The shadows are now golden-brown.** The underlayer from behind (135–225) no longer reads as the old dark brown scraps; it blends with the orange.
- **The tips are tidier.** From the side and back the silhouette is less busy than s126. At 180 and 225 there are still some fine tips jutting out at the sides.
- **One spot to check:** at 180, some reddish-brown flat pieces still show in the gaps near the nape.
- **Front and 45°:** no change, no breakage.
