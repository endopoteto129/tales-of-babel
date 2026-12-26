# アニメ調3Dの顔・髪：調べたやり方と、うちのゲームへの当てはめ（PC側メモ）

## 1. 顔の影
- **SDFの顔影マップ**（原神などで使われる方式）：顔のUVに「光がこの角度より横から来たら影」という距離画像を焼き、光の左右の角度で閾値を切る。鼻やあごの形に関係なく、決まった形のきれいな影（半月の影）が出る。顔の前方向は頭の骨の向きを使う。弱点：光が真上・真下から来ると影がぱたぱた切り替わる → 境界をぼかす。
  - 参考：Anime Shading Plus の作り方 https://erichu33.github.io/ASPDocs/en/articles/face-shadow-map-creation-and-baking-workflow.html 、lilToon でのSDF顔影 https://scrapbox.io/onigiri-tiken/%E3%80%90Unity%E3%80%91%E3%82%B7%E3%82%A7%E3%83%BC%E3%83%80%E3%83%BC%EF%BC%9AlilToon%E3%81%A7SDF%E3%82%92%E4%BD%BF%E3%81%A3%E3%81%9F%E9%A1%94%E5%BD%B1
- **法線を球から写す**（Guilty Gear Xrd 以来の定番）：顔の頂点の法線を、頭の中心に置いた球の法線に寄せる。影がなめらかな1枚のグラデーションになり、小さな凹凸の汚い影が消える。式は normalize(頂点位置 − 球の中心)、元の法線と混ぜる。
  - 参考：BNPR https://bnpr.gitbook.io/bnpr/shaders/toon-shading-nbpr-abnormal-normal-sphering 、GGXrd GDC 2015 https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf
- **うちでの試作**（research/proto_face_shade/、ゲームには入れていない）：char_face.gdshader に (a) 前髪の落ち影＝眉の上端から上の額を、赤みのある影色で上ほど濃く (b) 球の法線を0.4混ぜる (c) 影の境目を -0.55..0.30 → -0.25..0.25 に狭める、を足した。上段＝今、下段＝試作。ジョンの額の「明るい帯」が少し落ち着く。ただし preview の光が正面寄りなので差は小さい。**効果が大きいのは、手で描いた影の形（SDF か、肌テクスチャへの描き込み）**。

## 2. 髪
- **天使の輪（髪の光の輪）**：髪のUVの縦位置か、視線と法線から作った帯に明るい色を足す。頭の丸みに沿った1本の輪にする。
- **根元から毛先へのグラデーション**と、**内側の層を暗く**：設定画どおり、外側の房は明るく、内側・下の層は濃い茶色にする（うちは今、下の層が平らな板に見えるので、房の形を付けた上で暗くする）。
- **量**：設定画の頭の幅に合わせて、外側の房を外へ張り出させる（レン・ジョンは1.2〜1.4倍）。
- 参考：Godot のトゥーン髪シェーダー https://godotshaders.com/shader/simpletoonhair

## 3. 輪郭線
- **裏返した殻（inverted hull）**：法線方向に少し膨らませて裏面だけ描く。Guilty Gear 以来の方式。線の太さを頂点カラーで場所ごとに変える（あご下・髪の先は太く、頬・鼻は細く・消す）。色は黒でなく濃い茶色。
  - 参考：Arc System Works のトゥーンライン講座 https://docswell.com/s/ASW_Academy/5LVY67-GG-Toonline-Eng

## 4. すぐ効く順（PC側の提案）
1. 髪の量と房の張り出しを設定画に合わせる（いちばん見た目が変わる）
2. 顔の影：あご下〜首の影、前髪の落ち影、鼻の横の影を、肌テクスチャか SDF で「描く」
3. 天使の輪と、内側の髪を暗くする
4. 輪郭線の太さの強弱
