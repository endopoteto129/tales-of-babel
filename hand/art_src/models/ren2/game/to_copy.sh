# 試し用のゲームの写しへ入れる
set -e
cd /tmp/hren2; M=/tmp/g2/assets/models; rm -f $M/ren56_f*.png
cp /home/user/tales-of-babel/hand/game/scripts/{face3d,humanoid,warm,rift_scene,end_scene,link_scene}.gd /tmp/g2/scripts/; cp /home/user/tales-of-babel/hand/game/shaders/char_face_fx.gdshader /tmp/g2/shaders/
cp ren56.glb ren56_atlas.png ren56_f*.png $M/; rm -f $M/ren56_faces.png $M/ren56_feyeL.png $M/ren56_feyeR.png
python3 /home/user/tales-of-babel/hand/art_src/models/pack_faces.py ren56_face.glb $M/ren56_face.bin
cd /tmp/g2; timeout 110 /tmp/Godot_v4.5.1-stable_linux.x86_64 --headless --path . --import 2>&1 | grep -iE "error|warn" | head
