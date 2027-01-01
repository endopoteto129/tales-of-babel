# tag times args
cd /tmp/g2; rm -f /tmp/hv/sn_$1_*; e=$(python3 -c "print(max(map(float,'$2'.split(',')))+.3)"); TAG=$1 SNAP=$2 REC=0,$e timeout 170 xvfb-run -a -s "-screen 0 1280x720x24" /tmp/Godot_v4.5.1-stable_linux.x86_64 --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 30 -- $3 --autoplay 2>&1 | grep -A3 "SCRIPT\|MESH" | head -${N:-10}
