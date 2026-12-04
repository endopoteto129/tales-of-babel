# Gift props (12)

assets/pixel/props/gift_<id>.png: 48x48 transparent, field-sprite style and scale (chara_*.png is 32x48),
3/4 top-down view, resting on the ground. Each item is centred horizontally with its bottom at y=46,
so they line up when placed at a character's feet (1 px dark outline may reach y=47).
All share one scale (largest item = 32 px before the outline).

sheet.png: all 12 at 4x on a green ground, in id order (rows of 4):
g_nine_bird, g_jin_pipe, g_angie_bookmark, g_john_wrap /
g_sona_cloth, g_ren_lion, g_angie_starmap, g_pots_cloth /
g_nine_book, g_sona_driver, g_john_warmer, g_nine_musicbox

raw_sheet.png is the Codex painting (4x3 on magenta, prompt p_sheet.txt, ref = chara_ren at 4x).
Rebuild: python cut.py raw_sheet.png <outdir> sheet.png 32

## Floor 2 additions (sheet2.png)
g_nine_hairpin (star hairpin), g_angie_quill (blue quill in an ink pot), g_sona_compass (open brass compass).
Same format; raw_sheet2.png (prompt p_sheet2.txt, refs: chara_ren at 4x + sheet.png).
Rebuild: IDS="g_nine_hairpin g_angie_quill g_sona_compass" GRID="3 1" PPD=15 python cut.py raw_sheet2.png <outdir> sheet2.png
(PPD = source pixels per dot; 15 keeps them at the same size as the first 12.)
