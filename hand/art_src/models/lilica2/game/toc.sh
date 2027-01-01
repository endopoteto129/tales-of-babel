set -e
cd /tmp/hlil; M=/tmp/g2/assets/models; rm -f $M/lilica56_*
cp lilica_book_shut.glb lilica_book_flat.glb lilica_book.glb lilica_book.png lilica56.glb lilica56_atlas.png lilica56_f*.png $M/; rm -f $M/lilica56_faces.png $M/lilica56_feyeL.png $M/lilica56_feyeR.png
python3 /home/user/tales-of-babel/hand/art_src/models/pack_faces.py lilica56_face.glb $M/lilica56_face.bin
cd /tmp/g2; timeout 110 /tmp/Godot_v4.5.1-stable_linux.x86_64 --headless --path . --import 2>&1 | grep -iE "error" | head
