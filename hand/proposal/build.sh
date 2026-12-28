cd /home/user/hand_prop
{ cat head.html; echo '<script>'; cat body.js scenes.js; echo '</script>'; echo '</body></html>'; } > www/index.html
python3 -m fontTools.subset /home/user/tales-of-babel/3d/assets/fonts/ShipporiMinchoB1-Bold.ttf --text-file=www/index.html --flavor=woff2 --output-file=www/mincho.woff2 2>/dev/null
