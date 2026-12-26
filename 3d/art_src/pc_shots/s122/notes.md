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

## Part 2: commit 67ee4a2 (retakes)
- **Sync:** 9 files from c041ec90 to 67ee4a2 (enemy .glb and atlas files, arena.gd, creature.gd, scenes1.gd).
  - The md5 of every file matched before and after writing.
  - Backup is in `_backup_s122b`. The import had 0 errors.
- **`battle.mp4`, 29 s:**
  - 0–20 s: `--autoplay --weak --wave=0`, wolves, then wave 2, then the boss. Victory at 18.6 s.
  - 20–29 s: `--wave=2`, the boss alone. Victory at 8.5 s.
- **`rescue.mp4`, 41 s:** ends on the "floor clear" card.
  - The run segfaults when Godot exits (as in s121); the recording itself is fine.
- **`cutshots/rescue_00,03-15.jpg`:** cuts 01 and 02 are too short to reach the 0.7 s capture point, so they have no still.
- **`fur/<wolf|beast>_0-3.jpg`:** angles 25°, 90°, 180° and -50°, cropped from a 6400x1600 beastorbit render. `*_all4.jpg` shows all four side by side.
  - In the boss crops the long body overlaps the next copy.
- **SCRIPT/SHADER ERROR:** 0 in every run (import, battle x2, rescue cutshots, rescue video, beastorbit x2).

### What I noticed on 67ee4a2
- **Fur:** the roots are darker now, so the clumps read better than in c041. The wolf's tail and the boss's back still look like stiff flat plates.
- **Rescue:**
  - Cut 04 (Nine held, 「きゃああっ」): the fur right behind her is only slightly blurred.
  - The last cut (the elevator) now looks from the left; Ren and Nine are framed together with the beam of light. No breakage.
  - The 「称号」 banner overlaps the characters, and its text is semi-transparent and hard to read (rescue_14).
