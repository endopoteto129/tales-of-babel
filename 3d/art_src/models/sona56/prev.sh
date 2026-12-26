#!/bin/bash
# 頭と全身を同時に描く。引数は test_body.py と同じ（y角:中心z:高さ,…）
cd "$(dirname "$0")"; export PYTHONPATH=../ren56
(timeout 110 python3 test_head.py 2>&1 | grep -A9 Traceback)& (timeout 110 python3 test_body.py $1 2>&1 | grep -A12 "Traceback\|tris")& wait
