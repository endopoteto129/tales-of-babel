# s123 PC capture notes (900a0ad)

- **Sync:** 8 files from 67ee4a2 to 900a0ad: nine56 and sona56 glb/atlas, sona faces and fskin, sky_f1.png, field.gd.
  - The md5 of every file matched before and after writing.
  - Backup is in `_backup_s123`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, cutshots x3, videos x6, model_preview x2, fps x5).

## Files
- **Videos (all under 20 MB):**
  - `campscene.mp4`: 31 s.
  - `viewscene.mp4`: 18.5 s, run with `--quit=17`.
  - `rescue.mp4`: 41 s, ends on the "floor clear" card. Godot segfaults when it exits, as before; the recording is fine.
  - `battle.mp4`: 29 s. Same arguments as s122: `--wave=0` (0–20 s, victory 18.6 s), then `--wave=2` (20–29 s).
  - `field_walk.mp4`: 12.5 s. Same arguments as s122: `--gaitdemo --fieldgo=g_boss`.
  - `field_walk_every0.5s.jpg`: one frame every 0.5 s of the walk.
- **Cut stills:**
  - `cutshots/campscene_00-09`
  - `cutshots/viewscene_00-04`
  - `cutshots/rescue_00,03-15`: cuts 01 and 02 end before the 0.7 s capture point, so they have no still.
- **Back views:**
  - `back/back_<nine|sona>.jpg` is a sheet. Columns are straight behind, behind-right at 135° and behind-left at -135°. The top row is level; the bottom row is 20° below.
  - The individual shots are `back/<id>_o_<row>_<col>.jpg`.

## fps (`--print-fps`, first second dropped)
| Run | Avg | Min |
|---|---|---|
| Battle (`--wave=0 --weak`) | 55.5 | 22 (only at the instant a wave changes) |
| Field walk | 58.6 | 53 |
| Camp | 56.6 | 52 |
| Hilltop | 59.1 | 54 |
| Rescue | 60.0 | 59 |

## Breakage I noticed
- **Walk: the camera still goes into the archway pillar.** At about 1.5 s, the 4th frame of `field_walk_every0.5s.jpg`, a brown plane fills the right side of the frame. So the field.gd change in this version did not fix it on this route.
  - The camera also goes into a bush at about 11 s and into the boss's fur at about 12 s. This only happens because encounters are off in the test.
- **Nine from behind:** from 20° below (bottom-left), the area under the back of her head is still a dark flat board with a straight edge.
  - The twin tails, seen from the rear diagonals, are a clean S-curve.
- **Sona from behind:**
  - From 20° below, the neck shows as a pale block with square corners in the gap under her hair (bottom row).
  - At behind-right (top middle), a pale glossy band crosses the hair diagonally, which looks like a reflected highlight.
- **Camp cut 02 (the sky):** the new sky image makes the red band a deeper red, but it is still a flat red smear.
