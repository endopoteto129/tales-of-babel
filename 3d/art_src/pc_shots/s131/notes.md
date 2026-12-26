# s131 PC capture notes (3ba96657)

- **Sync:** 3 files from 2858fa23 to 3ba96657: hud.gd, show_cam.gd, ground.gdshader.
  - The md5 of all 3 matched after writing. Backup is in `_backup_s131`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, battle x2, fps).
- **Battle fps** (`--print-fps`, first second dropped): average 55.8, minimum 30. The minimum is only at the instant a wave changes.

## Files
- **`battle.mp4`:** 29 s, 17.9 MB. Same arguments as s130.
- **`victory_battle_4.jpg`:** `--wave=0`, 2.3 s after victory at 17.6 s.
- **`victory_battle_4_boss.jpg`:** `--wave=2` (boss), 2.3 s after victory.
- **`sheets/battle_tl.jpg`:** one frame every 2 s of wave 0.

## The victory screen
- **All four fit in frame**, in both shots, with their feet in. Sona, Ren, Angie and John stand on the left two-thirds of the screen, full body.
- **The text on the right is readable.** A dark gradient sits behind it, so the VICTORY title, the time, the max hit count and "× / ○ / Enter : つづける" all read clearly. It does not overlap John.
- **Small points:**
  - The tip of Ren's sword reaches near the bottom left of Sona's feet, but it does not go past the edge of the frame.
  - Sona's speech line at the top left overlaps the background, but not the characters.
