# s129 PC capture notes (1a7dc317)

- **Sync:** only angie56.glb differs from 4923ecbb.
  - The md5 matched after writing. Backup is in `_backup_s129`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, turn, party sheet x10, party line-up, battle x2, fps).
- **Battle fps** (`--print-fps`, first second dropped): average 55.5, minimum 38.
  - This run had no drop into the low 20s at the wave change; the minimum was 38.

## Files
- **`turn_angie.mp4`:** DIST=1.8, 72 stills 5° apart, 6 s. `sheets/turn_angie_sheet.jpg` shows 12 angles.
- **`party_sheet.jpg`:** same layout as s128.
- **`victory.jpg`:** the same five-person line-up as s128 (model_preview `--view=party`), 1920x1080.
- **`victory_battle_4.jpg`:** the battle victory line-up, `--wave=0` at 22 s (victory at 19.7 s), 1920x1080.
- **`battle.mp4`:** 29 s, 18.1 MB. Same arguments as s127.
- **`sheets/`:** one frame every 0.5 s of the battle, Angie up close (`vic_angie.jpg`) and Angie's running frames (`a_sheet.jpg`).

## Angie's front hair in battle
- **At the victory pose** (`sheets/vic_angie.jpg`): the bundles of hair in front of her shoulders hang over the cape and the sleeves. I saw nothing going through the arm or the cape.
  - A few tips on her right (the side with the book) fan out past the outside of the sleeve, but they look like hair lying on top of it, not passing through.
- **Running and at the wave change** (`a_sheet.jpg`, 0.5 s, 5.5 s, 6.0 s): the long back hair sits over the cape. I saw nothing poking out through the arm or the cape.
- **Limits:** the battle camera is far away, so I could not check where the hair and arms cross during her attack poses. A close-up in model_preview's attack-pose view (`--view=vsatk`) would settle it.

## Other things I noticed
- **Turn video:** the front hair bundles hang in thin strands down to the chest. From the back, the long hair is smooth waves.
- **The white fade at the wave change** is still there, about 1 s around 5.5–6.0 s.
