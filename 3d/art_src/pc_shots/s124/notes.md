# s124 PC capture notes (d9302a1d)

- **Sync:** 8 files from 900a0ad to d9302a1d.
  - angie56.glb and atlas, sona56.glb and atlas, arena.gd, leafcard, outline and toon shaders.
  - The md5 of every file matched after writing. Backup is in `_backup_s124`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, battle x2, walk, model_preview x14, fps x2).

## Files
- **`battle.mp4`:** 29 s, about 17.7 MB. Same arguments as s123. `--wave=0`, 0–20 s (finisher 15.2 s, victory 17.4 s), then `--wave=2`, 20–29 s. All four party members are on screen.
- **`field_walk.mp4`:** 12.5 s. Same arguments as s123.
  - `field_walk_every0.5s.jpg`: one frame every 0.5 s.
  - `sheets/walk_*_every_frame.jpg`: every frame around the two pillars.
- **`turn_angie.mp4`, `turn_sona.mp4`:** 6 s each, 72 stills 5° apart at 12 fps.
  - The camera is at DIST=1.3, which frames the head and the top of the shoulders, slightly tighter than chest-up.
- **Faces:** `face/<id>_front|45|side|back.jpg` at DIST=0.75, 1080x1080. `sheets/face_<id>.jpg` puts the four side by side.
- **`party_sheet.jpg`:** same layout as s122. One row per character (Ren, Nine, John, Angie, Sona): face front, face 45°, then full body front, side and back.

## fps (`--print-fps`, first second dropped)
| Run | Avg | Min |
|---|---|---|
| Battle | 55.4 | 21 (only at the instant a wave changes, same as before) |
| Field walk | 58.6 | 54 |

## The pillars in the walk
- **First pillar, 1.4–1.9 s:** the camera is no longer inside the pillar for long. The pillar sits in the right half of the frame for about 0.2 s. For **one frame** at about 1.63 s, a dark brown plane covers the right edge of the screen; that is the camera passing the pillar's edge. The next frame is clear. s123 had about 0.5 s of the brown plane filling the right half.
- **Arch pillar, 9.0–9.6 s:** the pillar on the right turns dark and see-through and fades out, so the transparency is working. It covers the right third of the frame for about 0.5 s, but Nine, Ren and the bridge stay visible the whole time.
- **Still there:** the camera goes into a bush at about 11 s and into the boss's fur at about 12 s. Encounters are off in this test, so this is a demo-only route.

## Breakage I noticed
- **Angie:**
  - From the front and at 45° she looks good: the braid, the gold lines on the hat and the flower all hold up.
  - From the side and back, the long hair under the brim is a stack of horizontal waves with stepped, jagged edges. Close up it reads more like layered plates than strands.
  - Her face disappears under the brim in the side shot.
  - The hair reads bright pink rather than "deep crimson".
- **Sona:**
  - From the front and at 45° she looks good. The brass and glass of the goggles are clear.
  - From the back, the short hair is one flat grey mass with little light and dark.
  - The black strap from the side looks plain.
- **Battle:** no breakage seen. The ice effect, the combo counter and the victory line-up of four are all clean.
