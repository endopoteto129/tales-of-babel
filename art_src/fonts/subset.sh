#!/bin/sh
# 日本語フォントを「リポジトリ内の文字＋かな＋JIS第一水準漢字」に絞って assets/fonts へ書き出す（Web版の容量削減）。
# 元のフォントは art_src/fonts に置いてある。台本を大きく変えたら作り直す: sh art_src/fonts/subset.sh <文字一覧.txt>
for w in Regular Bold; do
  pyftsubset art_src/fonts/NotoSansJP-$w.ttf --text-file="$1" --output-file=assets/fonts/NotoSansJP-$w.ttf --layout-features='*' --no-hinting
done
