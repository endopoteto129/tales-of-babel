# 秘奥義の舞い（ドット絵）

`assets/pixel/mystic/<id>.png` … 1536×96。横1列16コマ（96×96）、右向き、透明背景、足元はコマ下端中央。
0〜12＝舞い（構え→踏み込み→連続攻撃→跳躍→空中→落下→着地）、13〜15＝決めポーズ。`scripts/battle/mystic_stage.gd` が使う。
立ちポーズの高さは64px（舞台で300pxのコマに拡大すると約200px。戦闘のスプライトと同じ大きさ）。シート全体で同じ倍率なので、跳躍やしゃがみの大きさの差はそのまま。

作り方
1. `python mk.py <id>` … Codex への依頼文 `p_<id>.txt` を作る（参照：戦闘シートをマゼンタ背景で4倍にした `ref_<id>.png`）
2. Codex：`codex exec --skip-git-repo-check -s workspace-write -i art_src/mystic/ref_<id>.png - < art_src/mystic/p_<id>.txt` → `raw_<id>.png`（4×4に16ポーズ、マゼンタ背景）
3. `python conv.py raw_<id>.png <id>.png` … 切り出し・背景抜き・縮小・足元合わせ・縁取り・64色。`_preview.png`（3倍）と `_anim.gif` も出る

`ingame_*.png` は Windows の Godot で `--mysticshot` を回したときの画面。
