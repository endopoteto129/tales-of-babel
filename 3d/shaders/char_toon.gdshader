// 自作キャラ用トゥーン（色を絞った平塗り・2段影）。頂点色RGB=影色の掛け率、A=輪郭線の太さ、UV2.x=影の境目、UV2.y=1:肌 2:顔 3:光る所 0.5:髪 0:服
shader_type spatial;
render_mode cull_back;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D faces : source_color, filter_linear_mipmap_anisotropic;   // 表情4x2
uniform bool layered = false;   // 顔を層に分けて描く（瞳は白目の奥、まつげと眉は手前）
uniform sampler2D iris_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lash_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D fshade : filter_linear, repeat_disable;   // 光が正面から横へ何度回ると影になるか（0〜1で0〜180度）
uniform float iris_depth = 4.0;   // 瞳の奥行き（絵の単位。顔の幅がおよそ160）
uniform float lash_lift = 2.2;    // まつげの浮き
varying flat vec3 wup;
varying flat vec3 wfwd;
varying vec3 vh;                  // 頭から見たカメラの向き（右・上・前）
instance uniform int face_id : instance_index(0) = 0;
uniform float rim = 0.10;
uniform float eye_v = 0.52;   // 顔の絵の中の、目の高さ（0=上端）
uniform float skin_gain = 0.70;
uniform vec3 skin_tint = vec3(1.0, 0.94, 0.88);   // 日なたの肌が白く飛ばないよう、わずかに赤みへ寄せる
uniform float hair_gain = 0.5;
uniform vec3 hair_rim = vec3(1.0, 0.62, 0.2);   // 髪の縁の光の色（キャラごと）
uniform float cloth_gain = 0.8;
uniform float edge_light = 0.0;   // 人物だけに使う。 太陽の側の縁に入る、はっきりした光の帯の強さ（紺の服を草から切り離す）
uniform float hair_edge = 0.42;
uniform float glow = 1.1;
varying flat float th;
varying flat float kind;
varying vec3 sh;

#include "res://shaders/see_through.gdshaderinc"
instance uniform vec3 head_up : instance_index(1) = vec3(0.0, 1.0, 0.0);
instance uniform vec3 head_fwd : instance_index(2) = vec3(0.0, 0.0, 1.0);
uniform float face_level = 0.8;   // 上や下から見たとき、顔の丸みで目がつり上がる（たれる）ぶんを戻す割合
// 顔の頂点を頭の上下へずらす量。rec=その高さの顔の正面からどれだけ奥へ引っ込んでいるか(m)
vec3 level_face(vec3 v, float rec, vec3 cam) {
	vec3 d = normalize(cam - v);
	float up = clamp(dot(d, head_up), -0.62, 0.62);
	return v - head_up * (face_level * rec * up * max(dot(d, head_fwd), 0.0) / (1.0 - up * up));
}
uniform vec2 nose_z = vec2(0.0);   // 絵に描いた鼻筋の線の範囲（絵の縦の割合）。0なら無し
varying float nose_hide;   // 線のある側（本人の右）から見るほど1。横から見ると線が帯に伸びるため消す
void vertex() {
	nose_hide = 0.0;
	th = UV2.x;
	kind = UV2.y;
	if (kind > 1.5 && kind < 2.5) {   // 顔：UV2.x には影の境目でなく奥行きの差が入っている
		th = -0.35;
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 dv = normalize(cam - VERTEX);
		vh = vec3(dot(dv, cross(head_up, head_fwd)), dot(dv, head_up), dot(dv, head_fwd));
		VERTEX = level_face(VERTEX, UV2.x, cam);
		nose_hide = smoothstep(0.42, 0.68, -dot(normalize(cam - VERTEX), cross(head_up, head_fwd)));
	}
	sh = COLOR.rgb;
	if (kind > 0.7 && kind < 2.5) sh = mix(sh, vec3(0.97, 0.84, 0.86), 0.5);   // 肌の影は薄く桃色寄りに。濃い橙だと日焼けして見える
	wup = normalize((MODEL_MATRIX * vec4(head_up, 0.0)).xyz);
	wfwd = normalize((MODEL_MATRIX * vec4(head_fwd, 0.0)).xyz);
}

void fragment() {
	// カメラが大きな敵の中へ入ったとき、すぐ前の面を網目状に抜いて視界を残す（near_cut=0 で無効）
	float nd = 1.0;
	if (near_cut > 0.0 || hole_on > 0.01) {
		nd = see_density(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX);
		if (see_cut(nd, FRAGCOORD.xy)) discard;
	}
	// ゲームの光は設定画の「明るい面=元の色」より強いので、種類ごとに元の色を抑える
	vec3 c;
	if (kind > 1.5 && kind < 2.5) {
		vec2 cell = vec2(float(face_id % 4), float(face_id / 4)), fu = clamp(UV, vec2(0.01), vec2(0.99));
		if (layered) fu.y -= (fu.y - eye_v) * exp(-pow((fu.y - eye_v) / 0.075, 2.0)) * min(vh.y * vh.y * 1.6, 0.34);   // 上や下から見ると目が縦につぶれるので、その分だけ伸ばす
		vec4 fc = texture(faces, (fu + cell) / vec2(4.0, 2.0));
		c = fc.rgb;
		float m = nose_hide * smoothstep(0.44, 0.45, fu.x) * smoothstep(0.545, 0.535, fu.x) * step(nose_z.x, fu.y) * step(fu.y, nose_z.y);
		if (m > 0.0) c = mix(c, texture(faces, (vec2(0.572, fu.y) + cell) / vec2(4.0, 2.0)).rgb, m);
		if (layered) {
			vec2 par = vec2(vh.x / 200.0, -vh.y * 0.35 / 320.0) / max(vh.z, 0.45);   // 1単位の奥行きで絵がずれる量。上下は弱め、上から見ても瞳がまぶたに潜らないようにする
			// 真横に近づくほど瞳を鼻の側へ寄せる。奥行きどおりに奥へずらすと、横顔で白目ばかりになる
			vec4 ir = texture(iris_tex, (clamp(fu - par * vec2(mix(-0.7, 1.0, smoothstep(0.2, 0.65, vh.z)), 1.0) * iris_depth, vec2(0.01), vec2(0.99)) + cell) / vec2(4.0, 2.0));
			vec4 la = texture(lash_tex, (clamp(fu + par * lash_lift, vec2(0.01), vec2(0.99)) + cell) / vec2(4.0, 2.0));
			// まぶたの影：まつげの少し下へ、白目と瞳の両方に落ちる
			float ls = texture(lash_tex, (clamp(fu + par * lash_lift - vec2(0.0, 0.011), vec2(0.01), vec2(0.99)) + cell) / vec2(4.0, 2.0)).a;
			c = mix(c, ir.rgb, ir.a * fc.a);
			c *= mix(vec3(1.0), vec3(0.70, 0.62, 0.74), ls * fc.a);
			c = mix(c, la.rgb, la.a);
		}
	} else c = texture(atlas, UV).rgb;
	ALBEDO = kind > 0.7 ? pow(c, vec3(1.35)) * skin_tint * skin_gain : c * (kind > 0.3 ? hair_gain * kind * 2.0 : cloth_gain);
	if (kind > 0.7 && kind < 2.5) ALBEDO *= mix(vec3(1.0), vec3(0.98, 0.84, 0.82), pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8) * 0.8);   // 肌は輪郭へ向かって、やわらかく赤みを増す
	ROUGHNESS = nd < 0.99 ? 0.97 : 1.0;   // 透かしている間は仕上げの輪郭線を引かない（網目の縁が全部黒くなるため）
	SPECULAR = 0.0;
	// 髪：丸みの縁へ向かう面を一段濃くして、房のかたまりが平らに見えないようにする
	if (kind > 0.3 && kind < 0.7) ALBEDO *= mix(vec3(1.0), mix(sh, vec3(1.0), 0.35), smoothstep(hair_edge + 0.05, hair_edge - 0.05, dot(NORMAL, VIEW)));
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = (kind > 0.3 && kind < 0.7 ? hair_rim : vec3(1.0, 0.85, 0.62)) * r * rim * (kind > 0.7 ? 0.4 : 1.0);   // 髪の縁は設定画どおり金色に光らせる
	if (kind > 2.5) { ALBEDO = c * 0.25; EMISSION = c * glow; }
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// 肌と髪は落ち影を弱め、面が自分に落とす細かい影の点々（影の計算誤差）を切り捨てる
	float at = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		at = smoothstep(0.05, 0.6, ATTENUATION);
		if (kind > 0.3) at = mix(1.0, at, 0.35);
	}
	// 夕方の金色の光で肌が黄ばまないよう、肌だけは光の色味を薄める
	vec3 lc = kind > 0.7 ? mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))), 0.5) : LIGHT_COLOR;
	float soft = kind > 0.7 && kind < 2.5 ? 0.07 : 0.025;   // 肌の影の境目は少しぼかす
	float lit = smoothstep(th - soft, th + soft, ndl) * at;
	if (layered && kind > 1.5 && kind < 2.5) {   // 顔の影は面の向きでなく影の地図で決める
		vec3 l = (inverse(VIEW_MATRIX) * vec4(LIGHT, 0.0)).xyz;
		vec3 r = normalize(cross(wup, wfwd));
		float lx = dot(l, r), a = atan(abs(lx), dot(l, wfwd)) / PI;   // 0=正面 1=真後ろ
		vec2 su = vec2(lx > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
		float q = texture(fshade, su).r - a;
		// 境目のぼけ幅を、顔の上でいつも同じにする。地図の傾きがゆるい頬でも、まだらな薄影にならない
		vec2 gr = vec2(texture(fshade, su + vec2(0.02, 0.0)).r - texture(fshade, su - vec2(0.02, 0.0)).r, (texture(fshade, su + vec2(0.0, 0.0125)).r - texture(fshade, su - vec2(0.0, 0.0125)).r) * 1.0) / 0.04;
		float sw = clamp(length(gr) * 0.014, 0.002, 0.035);
		lit = smoothstep(-sw, sw, q) * at;
		// 影の境目に、血の色が透けた赤みの帯を細く入れる
		DIFFUSE_LIGHT += vec3(0.10, -0.02, -0.03) * exp(-pow(q / (sw * 1.3), 2.0)) * at * lc / PI;
	}
	if (LIGHT_IS_DIRECTIONAL && kind < 1.5) {
		float e = smoothstep(0.60, 0.68, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)) * smoothstep(0.05, 0.2, ndl) * at;
		SPECULAR_LIGHT += (kind > 0.3 && kind < 0.7 ? hair_rim : vec3(1.0, 0.84, 0.6)) * e * edge_light * (kind > 0.3 ? 0.45 : 1.0) / PI * LIGHT_COLOR;
	}
	DIFFUSE_LIGHT += mix(sh, vec3(1.0), lit) * lc / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
