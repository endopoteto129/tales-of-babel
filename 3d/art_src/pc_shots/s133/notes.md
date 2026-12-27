# s133 (PC, Forward+ 1920x1080, real speed / game build 4123cae3)

Sync: 8 files, backed up to `_backup_s133`. Before the sync, all of them matched the previous commit (435106aa). After import: 0 SCRIPT/SHADER errors. No errors during recording.

## Recording `--autoplay --storycall --wave=2` (storycall.mp4, 40 s)
- Log:
  - 6.4 s: `CALL pots -> beast stomp`
  - 27.8 s: `CALL pots -> beast stomp`
  - 28.0 s: `BREAK beast`
- **(a) a_signal.jpg (6.35 s):** the signal (a red target mark) shows above the beast's head. At the bottom: 「合図だ！ L1でポッツを呼ぼう」.
- **(b) b_pots_ring.jpg (6.75 s):** Pots blocks the attack with a ring of light. 「止めた！ あと1回でダウン」.
- **(c) c_break_28.3/28.8/29.5.jpg:** at the second block, 「総攻撃！」 appears. c1_tl.jpg and c2_tl.jpg are the timelines around each call (4 frames per second).
- **compare_field_battle.jpg:** the first ordinary battle on level 1 (`--field --autoplay`, 9 s in), for comparison.

## Problems I noticed
1. **Pots faces the camera, not the enemy.** In both blocks, Pots appears in front of the beast's face with its own face toward the camera. Its back is to the beast, so it reads as "jumped in front of the camera" rather than "blocked the attack."
   - Proposal: turn Pots toward the enemy (we see its back and side) and place it slightly toward Ren, between the beast and Ren.
2. **Ren is hidden.** At the signal (a) and after the second block (c), Ren is completely behind the beast. In c_29.5 only his feet show.
   - Proposal: during the signal and the call, put the camera at Ren's side, or bring it in at an angle from behind Ren.
3. **The down is hard to read.** After BREAK, the beast keeps standing at the same height (c_28.8 and c_29.5), so "it went down" is not visible.
   - Proposal: a knock-down and kneel animation, 「DOWN」 shown over its head, and a brief time-stop when it falls.
4. **Text overlaps.**
   - At the signal, the 「秋沙雨」 skill name and the damage numbers 50/53/51/52 overlap the signal mark above the beast's head (a_signal).
   - In (b), 「止めた！ あと1回でダウン」 overlaps the damage number 「59!!」 and Pots' speech box at the top left (that line).
   - In (c), 「総攻撃！」 shows twice: in the centre and as 「[総攻撃！]」 next to the boss name.
   - Proposal: during a call, hide the damage numbers and the skill name, or move them aside.
5. **The prompt is weak.** 「合図だ！ L1でポッツを呼ぼう」 at the bottom is small and thin white text, easy to miss on the sand. Proposal: a framed button icon, larger.
6. **Compared with level 1 (compare_field_battle):** in the ordinary battle the guide frame and the controls list carry the explanation, while the storycall battle has no guide frame. Showing the call in the same guide frame on its first appearance would keep things consistent.
