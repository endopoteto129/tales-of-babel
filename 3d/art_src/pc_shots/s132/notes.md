# s132 (PC, Forward+ 1920x1080, real speed / game build 435106aa)

Sync: 15 files into the 3D project, backed up to `_backup_s132`. Before the sync, all 13 existing files matched the previous commit (3ba96657). After import: **0 SCRIPT/SHADER errors**. No errors in any recording either.

## What works
- **Wave change (battle.mp4, wipe_tl.jpg, wipe_mid.jpg):** the navy cover with a red-and-gold edge sweeps across diagonally. It covers the screen for about 0.25 s and then wipes off.
  - The fps dips (24 and 23, once at each wave change) happen while the cover is up. In the recording no stutter is visible.
  - Every other sample is 58–60 fps.
- **Field to battle (encounter.mp4, enc_tl.jpg):** the same navy cover comes in, and on the battle side it wipes off to reveal ENCOUNTER.
- **Rescue (rescue.mp4):**
  - The strike is no longer a red screen. The slash, Ren and the beast are all visible (rescue_slash.jpg).
  - The head pat is shot side-on (rescue_pat.jpg).
  - In the elevator the three rise into the light.
- **Hilltop (view.mp4, view_pillar.jpg):** a low-angle cut where the light pillar rises from the tower top, through the cloud, to the top of the frame.
- **Head turns:**
  - **John:** the brown strips by the ear are gone.
  - **Nine:** the dark band at the nape is gone; tufts now hang there.
  - **Angie:** the hair is crimson, no longer pink.

## Problems I noticed
1. **Title covers the pat:** the 「称号『ナインのレッドマン』を手に入れた」 banner sits across Nine's face and chest in the pat cut (rescue_pat.jpg).
   - Proposal: show the banner after the pat, or move it to the top of the screen.
2. **No enemies at ENCOUNTER (field_battle.jpg, enc_tl.jpg):** in the first battle the wolves are not in frame at the moment ENCOUNTER shows. Only Ren is on screen, so it is unclear what is being fought.
3. **Pillar blocks the field camera:** just before the field encounter, the camera's stone pillar hides about a third of the right side of the screen. It is the arch on the path, in enc_tl.jpg.
4. **WAVE 2 text on Ren:** WAVE 2 overlaps Ren's head, and the red underline cuts through his body.
5. **Cream wash on the rescue strike:** in rescue_tl.jpg, the moment right after the strike becomes a cream wash for about one second (the veil fading to cream).
