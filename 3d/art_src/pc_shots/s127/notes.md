# s127 PC capture notes (32747790)

- **Sync:** 5 files from 8c42e4fc to 32747790: projectile.gd, fx.gd, fx_graphic.gdshader, fireball.gdshader and its .uid (both new).
  - The md5 of every file matched after writing. The 3 files that existed before are backed up in `_backup_s127`; the 2 new ones had nothing to back up. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, battle `--wave=0`/`--wave=2`, fps).
- **Battle fps** (`--print-fps`, first second dropped): average 55.6, minimum 22. The minimum happens only at the instant a wave changes, the same as before.

## Files
- **`battle.mp4`:** 29 s, 17.7 MB. Same arguments as s125.
- **Stills, all 1920x1080, cut from the original recording:**
  - `fire_1.jpg` (wave 0 at 1.6 s): one fireball close to the camera, a teardrop flame with a red rim, orange and a white core.
  - `fire_2.jpg` (3.4 s): two fireballs, near and far, and the trail of sparks between them.
  - `fire_3.jpg` (3.7 s): a fireball and its trail of small flames flying toward the bats.
  - `dust_explosion.jpg` (2.6 s): the round white dust clouds at Ren's feet, plus small flames hitting the bats on the right.
  - `fire_burst_on_boss.jpg` (boss wave at 3.5 s): flame bursts rising in vertical shapes over the boss.
- **`battle_wave0_every0.2s.jpg`:** one frame every 0.2 s of wave 0.

## What I noticed
- **The fireball** now reads clearly as a flame: a teardrop shape with a red rim, orange and a white core.
  - When it passes right in front of the camera (bottom left of fire_2, around 3.0 s) it is very large and covers part of the screen. That only lasts a moment.
- **The dust clouds** are rounded white cloud shapes, which is easy to read.
- **I could not identify a grenade explosion** in this recording. Sona's grenade could not be told apart from other effects. The flame bursts on the boss (fire_burst_on_boss.jpg) look like Angie's fire.
- **The white wash at the wave change** (about 1 s) is still there, the same as s125.
