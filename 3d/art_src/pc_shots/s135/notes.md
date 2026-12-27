# s135 (PC, Forward+ 1920x1080, real speed / game build 8236983f)

**Sync:** 13 files (granbauros56.glb; ren/nine/john/angie/sona56.glb; ren56_atlas.png and sona56_atlas.png; enemy.gd, hud.gd, field.gd, fx.gd; char_face.gdshader).
- Backed up to `_backup_s135`. Before the sync, every file matched 936c5fc2.
- After `--import`: **0 SCRIPT/SHADER errors**. No errors during either recording.

## (a) storycall3.mp4 (`--autoplay --storycall --wave=2`, 35 s)
Log:
- CALL pots at 2.8 s
- CALL pots at 17.2 s, then BREAK beast at 17.4 s
- CALL pots at 33.7 s

I chose the clearest frames, the ones with the least text overlap.

| Moment | File | Notes |
|---|---|---|
| Signal | a_signal.jpg (2.5 s) | The target mark above the head and the L1 prompt are clear. Ren is right next to the beast's front legs. |
| Pots blocks | b_pots_ring.jpg (3.35 s) | The ring of light. 「止めた！ あと1回でダウン」 sits on the upper side and no longer overlaps the numbers. |
| 「ダウン！」 | c_down.jpg (17.7 s) | The ring and 「ダウン！」. Only a small 43 nearby. |
| Lying down | d_lying.jpg (20.8 s) / d_lying_alt.jpg (19.7 s) | Head down, horns forward, belly toward the ground. |
| Getting up | e_rise_label.jpg (21.3 s) | |

Timelines: sc_a.jpg (1.5–4.5 s, 4 frames per second) and sc_b.jpg (17–27 s, 2 frames per second).

## (b) encounter3.mp4 (`--field --autoplay`, 10 s)
- ENCOUNTER at 3.2 s.
- encounter_start.jpg (4.4 s) is the comparison frame for the current level-1 battle screen: the two wolves face Ren, Ren is in the centre, the guide frame is top right and the control list bottom left.

## Checks
1. **Tusks and feet in the ground (zoom_tusks.jpg, zoom_beast_down.jpg):**
   - The big straight tusk and the curved horn stay above the ground, unlike the sinking in s134.
   - The front paws and claws sit on the ground.
   - **OK.**
2. **Raised front leg:** while lying down, one front leg (with its band) stays high in the air, as if pawing (zoom_beast_down.jpg, both frames).
   - It does not read as "pinned down", so I'd suggest lowering this front leg to the ground while down.
3. **The 「ダウン中」 label:**
   - At 21.3 s the beast is already up but 「[ダウン中]」 is still showing; it is gone at 21.6 s.
   - The gap is about 0.3 s, a big improvement on s134's 2.5 s.
   - To make them match exactly, clear the label the moment it starts to get up.
4. **The gate pillar:**
   - The stone pillar is only on screen briefly at the start of the field (1.5 s in en_tl).
   - From 1.8 s up to the encounter, the view is clear, with Ren and the wolves in front.
   - **Fixed.**
5. **The background Nine:**
   - In the storycall battle too, a small Nine and Pots stand on the far side of the arena (top left of zoom_beast_down).
   - They are tiny, but the eye catches on them.
6. **Text during the down:**
   - 2–3 damage numbers and the skill name (魔神剣/秋沙雨) show above the head.
   - That is fewer than in s134, but at 21.3 s 「369!! 147!! 魔神剣」 sit on the HP bar.
