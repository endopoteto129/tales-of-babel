#!/bin/sh
# 人物を1人書き出してゲームへ入れる: build.sh 名前 (GODOT に Godot の場所を入れておく)
set -e
n=$1; here=$(cd "$(dirname "$0")" && pwd); g=$here/../../game; o=/tmp/h$n; mkdir -p "$o"
cd "$here/../../../3d/art_src/models/ren56"; python3 rig.py "$o/${n}56.glb" "../../../../hand/art_src/models/$n"
for f in "$o"/*; do case $f in *_faces.png|*_eyei.png|*_eyel.png|*_eyew.png|*_face.glb) ;; *) cp "$f" "$g/assets/models/";; esac; done
case $n in oldo|elder|mina) ;; *) cp "$o/${n}56_face.glb" "$here/face_glb/"; python3 "$here/pack_faces.py" "$o/${n}56_face.glb" "$g/assets/models/${n}56_face.bin";; esac
cd "$g"; "$GODOT" --headless --path . --import
