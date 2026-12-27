# PC quality check (2026-12-27 morning, game build 3ba96657)

All of this was tried in a sandbox copy (`scratchpad/sb2`). The game project was not changed.

## 1. Pale screen at the wave change, and the fps dip
- **Cause:** `battle.gd` `_next_wave()`. When the next wave is in a different place, a cream `ColorRect` covers the screen (0.3 s in, 0.5 s out), and `Arena.build()` rebuilds the scenery underneath it.
- **The fps dip** is the frame where the scenery is rebuilt. The cover hides it, so the player does not see a stutter.
- **So the pale screen is intended.** Suggestion: if it reads too much like a plain cream wash, change it to a stylised scene change such as a brush stroke or an iris close. That is a direction decision for ユキ.

## 2. All-angle face close-ups for the five (faces/sheet_<id>.jpg)
- Columns: yaw 0, 30, 60, 90, 135, 180, -135, -90, -60, -30.
- Rows: 25° above, level, 25° below. DIST 0.62.
- **Nine:** the face holds up from every direction. From behind (180 and ±135) the lower half of the back of the head is a dark orange band, and its bottom edge is straight.
- **Ren:** the face is good. From 25° below at -60 and -90, a line shows where the jaw meets the neck.
- **John:** at 90 to 135 and -90 to -135, thin dark brown strips stick out under the orange hair near the ear, like separate pieces of paper. From 25° below and behind, the tips stand out as spiky.
- **Angie:** the front and 45° are good. From 25° above the brim hides the whole face, which is expected. From behind the hair is red tubes, and the colour leans pink.
- **Sona:** the face is good. From behind and 25° below, a pale skin-coloured square shows in the gap under the hair. From behind the hair is one flat grey colour.

## 3. Nine's dark nape: is it the texture? (nine_nape_cmp.jpg, nine_deep.jpg)
- **Rows tested:**
  - Top row: the current build.
  - Middle row: the brown trapezoid in the back-of-head texture (atlas 1040–2080 × 620–1140) changed to the hair colour.
  - Bottom row: the middle row plus the dark strip textures lightened 45%.
  - Also: the shader's `hair_deep` changed between 1.5, 0.7 and 0.3.
- **Result: almost no change.** The dark band is the **cel shadow on the underside of the back of the head**. Because the hair ends in a **straight hem with no tufts below it**, the shadow reads as a flat plate.
- **Fix:** this needs a model change: hang a few rounded tufts from the hem in nhead.py so the silhouette breaks up. Changing the texture does not fix it.

## 4. Angie's hair colour (angie_hue_cmp.jpg)
- **Rows:**
  - Top: the current build.
  - Middle **A**: multiply the hair region of the atlas by RGB (0.93, 0.72, 0.74).
  - Bottom **B**: multiply by (0.82, 0.56, 0.60).
- **Hair region of the atlas:** (0,400)–(1040,940) and (1040,720)–(2080,1240), at 4096 px.
- **A** loses the pink and reads close to crimson. **B** is deeper and a little heavy. **A is my recommendation.** On the model side, the same change could be made by lowering green and blue in the hair base colour in ahair.py.

## 5. The brown pieces by John's ear (john_side_cmp.jpg)
- **Rows:** the top row is the current build. The bottom row recolours four dark brown swatches in the colour-swatch block of the atlas (x700–830, y1600–1840, 4096 px) towards gold-brown:
  - (143,78,65) → (206,132,60)
  - (122,68,52) → (170,98,44)
  - (102,57,47) → (150,84,40)
  - (71,40,38) → (118,64,34)
- **Result:** the strips under the hair blend into the orange and no longer read as separate brown paper. The vest and belt use their own textures, so their colour does not change; full-body front and back confirmed.
- **Model-side fix:** set the `hairsh`/`hairdark` base and shade colours in john56 to the values above.

## 6. Sona's nape (sona_z.jpg, from directly behind and ±30°, at 25° and 40° below)
- **What shows:** in the gap under the hair, the neck is horizontal bands of two colours, cream and salmon, with straight edges, so it reads as a square block. The cream is the back-of-head skin; the salmon is `neckd`.
- **Fix, model side:**
  - Make the back-of-head skin and `neckd` the same colour.
  - Drop 2–3 tufts from the bottom edge of the nape to break up the straight edge.

## 7. Cut changes for the camp scene (camp_cuts_cmp.jpg: top = current, bottom = prototype)
Changed only in the sandbox (`camp_v2_scenes1.gd.txt`). Every change runs only when the environment variable `CAMP_V2` is set.
- **Sky cut:** the speaker, Pots, is put in the foreground of the shot looking up, so the viewer can tell who is talking. Nine and the tower fit in the same frame.
- **Ren's first close-up:** Ren is moved to the right third, leaving room on the fire side so it is clear he is staring into the fire. Before, he was centred.
- **"……そうか":** a slightly tighter close-up than the previous one, with Ren placed off centre. Before, it was nearly the same framing twice in a row.
- **"片付けるまでだ":** shot from slightly below, with Ren on the left and space on the north side he is looking towards.
- **Fire light:** a flickering warm light from the campfire, kept weak. It is faint in daytime, so it may need to be stronger.
- To adopt this, copy the `CAMP_V2` branches into the game's scenes1.gd as the default.

## 8. Nine rescue scene (rescue_cmp.jpg: top = current, bottom = prototype)
These changes also run only when the environment variable `RESCUE_V2` is set. The scenes1.gd above already includes them.
- **The big strike:** `Fx.flash_in(0.5, red)` fires during the 0.2× slow motion, so it lasts about 2.5 s in real time. The screen stays filled with red, and the key moment, the slash, cannot be seen.
  - Prototype: `flash_in(0.09, Color(1.0, 0.93, 0.86))`, a white flash of about 0.45 s in real time.
  - Result: Ren, the slash trail and the beast all show.
  - In the long run, `flash_in` should use a tween that ignores time_scale.
- **Head pat:** the current cut (`on(nine, -62, …)`) is shot through bushes from behind Ren, so his face cannot be seen.
  - Prototype: `on(nine, 100, 2.0, 0.08, 36, -0.1, …)` shoots both of them side-on.
  - Result: Ren's hand, Nine's smile and Ren's profile fit in one frame, with the tower behind.

## 9. The light-pillar cut in the hilltop scene (view_pillar_cmp.jpg: left = current, right = prototype)
- **Current:** Nine says "光の柱……", but the next cut stops at the middle of the tower. The pillar, which starts about 240 m up, is out of frame.
- **Prototype (`VIEW_V2`):** the camera looks up from low down (look y = 215, fov 66), so the tower top and the pillar rising from it fit in one frame.
  - I also tried a tilt that panned the camera upward. It looked worse: the focus dropped out at the end of the tilt and the tower turned into a blurry close-up, so I went with a fixed cut.
- **Arena change (sandbox only, `arena.gd`):** I made the pillar thicker (radius 7 → 13) and added a faint halo around it.
  - The thickness only helped a little. The halo could not be seen.
- **The bigger problem:** the large cloud in the sky hides the top of the pillar.
  - Fix: in this scene, move the big cloud away from the pillar's direction.
  - Or: give the pillar a material that draws over the cloud (sky-side render priority).
- **Investigation, continued:** the pillar is not actually hidden by the cloud.
  - The cloud is the panorama drawn by `sky.gdshader`, behind everything else.
  - The pillar is `additive.gdshader` shape 6, which uses `blend_add`. Added on top of the near-white cloud, it saturates and the beam vanishes.
  - Moving the cloud cards and raising the camera far from 600 to 1400 changed nothing.
- **Fix proposal:**
  - Draw the pillar's core with `blend_mix` and opaque white-blue, and keep only the outer halo additive.
  - Or, in the scenes that show the pillar, turn the sky's `pano_turn` so the big cloud moves out from behind the pillar.
- **Result (view_pillar_cmp.jpg, right):** I switched the pillar core to a normally blended (`blend_mix`) unshaded material, light blue at alpha 0.82, radius 9 m, and extended it 1000 m into the sky.
  - The beam now reads as one line rising from the tower top, through the cloud, to the top of the frame.
  - Changes (all `VIEW_V2` branches): `view_v2_arena.gd.txt` (the pillar) and `view_v2_field.gd.txt` (`cam.far` 600 → 1400; needed now that the pillar is longer).
  - If adopted, the pillar in the same place in battle and in the field should be switched as well.

## 10. Riding the light elevator (end of the rescue scene; lift_rise_v2.jpg, timeline from the prototype)
- **Current:** the narration says "エレベーターが光の中を昇っていく", but the three only walk into the light. Nobody rises, and the scene goes straight to the cream wash.
- **Prototype (`RESCUE_V2`):** once all three are inside the light:
  - A ring of light and a sound play.
  - All three rise 9 m over 3.4 s.
  - The camera tilts up to follow them, ending on the tower and the pillar.
  - Then the cream wash fades in, then the clear card.
- **Result:** the move up to the next level now reads as a rise.

## 11. Fix proposals from s132/s133 (details in pc_shots/s132/notes.md and s133/notes.md)
- **Rescue:** show the title banner after the pat, or at the top of the screen. It currently covers Nine's face.
- **First field battle:** make sure the wolves are in frame for ENCOUNTER. Also get the stone pillar of the arch on the path out of the field camera's way just before battle.
- **WAVE title:** move it up, out of the way of Ren's head.
- **Storycall:**
  - Turn Pots toward the enemy, standing between the enemy and Ren.
  - Put the camera beside Ren for the signal and the call.
  - Give BREAK a knock-down animation plus DOWN.
  - Hide or move aside the damage numbers and skill names while a call is on.
  - Make the call prompt bigger.
