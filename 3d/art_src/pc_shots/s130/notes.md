# s130 PC capture notes (2858fa23)

- **Sync:** only shaders/ground.gdshader differs from 1a7dc317.
  - The md5 matched after writing. Backup is in `_backup_s130`. No .vrm was touched. The import had 0 errors.
- **Setup:** 1920x1080, Forward+, RTX 4060.
- **Errors:** SCRIPT/SHADER ERROR was 0 in every run (import, battle x2, party line-up, camp, rescue, fps).
  - Godot still segfaults when it exits after the rescue run, as before; the recording itself is fine.
- **Battle fps** (`--print-fps`, first second dropped): average 55.8, minimum 22. The minimum is only at the instant a wave changes. s129 had a minimum of 38, so the dip comes and goes between runs.

## Files (each video under 20 MB)
- **`battle.mp4`:** 29 s, 18.1 MB. Same arguments as s129.
- **`campscene.mp4`:** 31 s. **`rescue.mp4`:** 41 s. Same arguments as s125.
- **`victory.jpg`:** the five-person line-up (model_preview `--view=party`).
- **`victory_battle_4.jpg`:** the battle victory line-up, 2.3 s after victory at 18.3 s.
- **`ground_wave1.jpg`, `ground_boss.jpg`:** stills of the ground, 1 s into wave 1 and the boss wave.

## The dirt square
- **The camouflage-like blotches are gone.** The dirt is now an even ochre, with faint swept streaks, scattered pebbles and islands of grass. That is easy to read.
- **The grass islands** (left and right in the boss wave, and in front of Ren in the victory shot) are flat green patches with a slightly hard edge. They read as painted on, which suits the style, but they are bright, so the eye goes to them.
- **The camp and rescue scenes** look the same as before. I saw no breakage.
