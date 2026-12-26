# 顔の土台
AvatarSample_G.vrm：VRoidプロジェクトの見本モデル（CC0、https://opengameart.org/content/vroid-studio-cc0-models ）。
顔の部品だけを basehead.py で取り出し、細かく分割して、人物ごとに位置と絵を合わせて使う。髪と体は使わない。
Base_Male.vrm：同じ配布元の男性の見本（CC0）。レンの顔の土台。
facekit.py：土台の顔を人物に合わせて書き出す共通の処理。寸法と色は各フォルダの nface.py の CFG。
AvatarSample_F.vrm：同じ配布元の見本（CC0）。アンジーの顔の土台。ジョンは Base_Male、ソナは AvatarSample_G。
