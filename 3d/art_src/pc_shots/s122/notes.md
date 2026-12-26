# s122 PC capture notes

## Part 1: commit c041ec90
- **Sync:** 36 files from 49fc3d8 to c041ec90 (2 added, 34 changed).
  - The md5 of every file matched the old commit before writing and the new commit after writing.
  - Backup is in `_backup_s122`. No .vrm was touched. The import had 0 errors.
- **Resolution:** 1920x1080, Forward+, RTX 4060.

### Files
- `campscene.mp4`: camp conversation, 31 s.
- `viewscene.mp4`: hilltop view, 18.5 s.
- `cutshots/campscene_00-09.jpg` and `cutshots/viewscene_00-04.jpg`: one still per cut.
- `field_walk.mp4`: 12.5 s walk from the start point along the stone path, over the bridge, toward the boss.
  - Command: `--field --autoplay --gaitdemo --fieldgo=g_boss`. `--gaitdemo` turns encounters off.
  - At about 12 s Ren reaches the boss, so I stopped there. A 20 s walk is not possible on this route.
- `party_sheet.jpg`: one row per character (Ren, Nine, John, Angie, Sona). Columns are face front, face at 45 degrees, then full body front, side and back.
  - The face shots are also in `faces/`, along with the original lineup image of each character.

### fps (`--print-fps`, first second dropped)
| Run | Avg | Min | SCRIPT/SHADER ERROR |
|---|---|---|---|
| Battle, wolves to boss (`--wave=0 --weak`) | 55.3 | 20 (one dip at a wave change) | 0 |
| Field walk | 58.3 | 52 | 0 |
| Camp | 56.4 | 52 | 0 |
| Hilltop | 59.2 | 55 | 0 |
| Rescue | 60.0 | 60 | 0 (segfault at exit, as in s121) |

### Breakage I noticed
- **`--viewscene` with `--autoplay` loses its cut stills.** Autoplay keeps going after the scene and later plays the camp scene, which writes stills under the same names. The view stills got overwritten.
  - Fix used: I added `--quit=17` so the run ends right after the hilltop scene.
- **Field walk (`--gaitdemo`):**
  - Around 1.5 s the camera goes into an archway pillar (a brown plane fills the right side of the frame). At 11.5 s it goes into a bush.
  - At 12 s it ends up inside the boss's fur. This only happens because encounters are off in this test.
  - Wolves pass through the party, also because encounters are off.
  - Around 8–10 s Ren cuts across the grass at a bend in the road.
- **The hill route (`--fieldgo=hill`) from the start point gets stuck on a stone wall.**
- **Camp cut 02 (the sky):** the red cloud band looks like a flat red smear.
