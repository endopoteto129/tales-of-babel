# s125 PC capture notes (2a5b36d7)

- **Sync:** 8 files from d9302a1d to 2a5b36d7: angie56 glb and atlas, ren56 glb, atlas, faces and fskin, battle.gd, creature.gd.
  - The md5 of every file matched after writing. Backup is in `_backup_s125`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, battle x2, the three scenes, model_preview x16, fps x4).
  - Godot still segfaults when it exits after the rescue run, as before; the recording itself is fine.

## Files (each video under 20 MB)
- **`battle.mp4`:** 29 s, 18.0 MB. Same arguments as s124. `--wave=0`, 0–20 s (finisher 16.1 s, victory 18.3 s), then `--wave=2`, 20–29 s.
- **`campscene.mp4`:** 31 s. **`viewscene.mp4`:** 18.5 s, run with `--quit=17`. **`rescue.mp4`:** 41 s. All three use the same arguments as s123.
- **`turn_<ren|nine|john|angie|sona>.mp4`:** 6 s each, 72 stills 5° apart at 12 fps.
  - DIST=1.8, which pulls back further than s124's 1.3 so Angie's hat and the chest are in frame.
  - `sheets/turns_sheet.jpg` shows 8 angles for each character.
- **`back_ren.jpg`:** columns are straight behind, behind-right at 135° and behind-left at -135°. The top row is level; the bottom row is 20° below. The individual shots are in `back/`.
- **`party_sheet.jpg`:** same layout as s124.
- **`sheets/*_tl.jpg`:** timelines of each video.

## fps (`--print-fps`, first second dropped)
| Run | Avg | Min |
|---|---|---|
| Battle | 55.6 | 23 (only at the instant a wave changes, twice) |
| Camp | 57.0 | 53 |
| Hilltop | 59.3 | 55 |
| Rescue | 60.0 | 60 |

- Preloading the next enemies (50f99ec) did not remove the dip at the wave change in this measurement: it was 21–22 before and 23 now.

## Breakage I noticed
- **Ren from behind:**
  - The back hair is now many separate tufts, which is clearly better than the old single mass.
  - It still ends above the collar, so it does not read as long tufts.
  - From the rear diagonals (top and bottom, middle and right columns), the neck shows as a hard-edged skin-coloured strip beside the hair.
  - A few flat dark triangles stick out of the hair silhouette.
- **Angie:**
  - In the turn video the waves look smoother than in s124, and the long hair from behind no longer reads as stepped plates.
  - The colour is still close to bright pink.
- **Battle:** at about 3.6–4.4 s the whole screen goes pale for about one second, the same timing as the wave change. It looks like a white fade. It also appears in `sheets/battle_tl.jpg`, 3rd frame.
- **Rescue:** the title banner is now a solid dark band, and it no longer overlaps the characters with see-through text.
- **Camp and hilltop:** no new breakage. The sky band is still a flat red.
