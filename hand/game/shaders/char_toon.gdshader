// 自作キャラ用トゥーン（色を絞った平塗り・2段影）。頂点色RGB=影色の掛け率、A=輪郭線の太さ、UV2.x=影の境目、UV2.y=1:肌 2:顔 3:光る所 0.5:髪 0:服
shader_type spatial;
render_mode cull_back;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D faces : source_color, filter_linear_mipmap_anisotropic;   // 表情4x2
uniform bool layered = false;   // 顔を層に分けて描く（瞳は白目の奥、まつげと眉は手前）
uniform sampler2D iris_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lash_tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool eyekit = false;      // 目を別の細かい絵から描く（白目・まつげ・瞳）。範囲は x −80..80、z 60..130
uniform sampler2D eyew : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D eyel : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D eyei : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float eye_top = 130.0;   // 目の絵の上端の高さ。目が高い所にある人物（ジョン）だけ変える
uniform vec4 iris_at = vec4(42.5, 87.5, 12.5, 16.0);   // 瞳の中心と半径（絵の単位）
uniform sampler2D fshade : filter_linear, repeat_disable;   // 光が正面から横へ何度回ると影になるか（0〜1で0〜180度）
uniform float iris_depth = 4.0;   // 瞳の奥行き（絵の単位。顔の幅がおよそ160）
uniform float lash_lift = 2.2;    // まつげの浮き
varying float edge_k;   // 縁の光を入れてよい度合い。つばのような広い平らな面では0にして、面全体が白く光るのを防ぐ
varying flat vec3 wup;
varying flat vec3 wfwd;
varying vec3 vh;                  // 頭から見たカメラの向き（右・上・前）
instance uniform int face_id : instance_index(0) = 0;
uniform float rim = 0.10;
uniform float unit = 0.000867;   // 顔の絵の1単位の長さ(m)
uniform float eye_v = 0.52;   // 顔の絵の中の、目の高さ（0=上端）
uniform float skin_gain = 0.70;
uniform vec3 skin_tint = vec3(1.0, 0.94, 0.88);   // 日なたの肌が白く飛ばないよう、わずかに赤みへ寄せる
uniform float hair_gain = 0.5;
uniform vec3 hair_rim = vec3(1.0, 0.62, 0.2);   // 髪の縁の光の色（キャラごと）
uniform float cloth_gain = 0.8;
uniform float edge_light = 0.0;   // 人物だけに使う。 太陽の側の縁に入る、はっきりした光の帯の強さ（紺の服を草から切り離す）
uniform float hair_edge = 0.42;
uniform float glow = 1.1;
varying float th;
varying flat float kind;
varying vec3 sh;

#include "res://shaders/see_through.gdshaderinc"
#include "res://shaders/gone.gdshaderinc"
instance uniform vec3 head_up : instance_index(1) = vec3(0.0, 1.0, 0.0);
instance uniform vec3 head_fwd : instance_index(2) = vec3(0.0, 0.0, 1.0);
instance uniform vec3 act : instance_index(3) = vec3(0.0, 0.0, -1.0);   // 視線のずれ（絵の単位）と、口の絵の番号（-1なら表情と同じ）
uniform float face_level = 0.8;   // 上や下から見たとき、顔の丸みで目がつり上がる（たれる）ぶんを戻す割合
// 顔の頂点を頭の上下へずらす量。rec=その高さの顔の正面からどれだけ奥へ引っ込んでいるか(m)
uniform float face_turn = 0.0;   // 斜めから見たとき、奥の目が細くつぶれるぶんを横へ戻す割合
vec3 level_face(vec3 v, float rec, vec3 cam) {
	vec3 d = normalize(cam - v);
	float up = clamp(dot(d, head_up), -0.62, 0.62);
	vec3 rt = cross(head_up, head_fwd);
	float tn = dot(d, rt), fw = max(dot(d, head_fwd), 0.0);
	v -= rt * (face_turn * rec * tn * smoothstep(0.1, 0.5, fw) / max(fw, 0.6));
	return v - head_up * (face_level * rec * up * max(dot(d, head_fwd), 0.0) / (1.0 - up * up));
}
uniform vec2 nose_z = vec2(0.0);   // 絵に描いた鼻筋の線の範囲（絵の縦の割合）。0なら無し
varying float under;       // あごの下の面で1
varying float nose_hide;   // 線のある側（本人の右）から見るほど1。横から見ると線が帯に伸びるため消す
vec4 eye_tex(sampler2D t, vec2 q, vec2 cell, vec2 dx, vec2 dy) {   // q=絵の単位の位置
	vec2 e = vec2((q.x + 80.0) / 160.0, (eye_top - q.y) / 70.0);
	if (e.x <= 0.004 || e.x >= 0.996 || e.y <= 0.004 || e.y >= 0.996) return vec4(0.0);
	return textureGrad(t, (e + cell) / vec2(4.0, 2.0), dx, dy);
}
varying float hair_ao;
uniform float hair_deep = 1.5;
uniform float hair_gloss = 0.35;   // 頭をぐるりと巡る照りの帯の強さ（影の側でも消えない）
void vertex() {
	nose_hide = 0.0;
	under = 0.0;
	th = UV2.x;
	kind = UV2.y;
	hair_ao = 0.0;
	if (kind > 0.3 && kind < 0.7 && UV2.x > 1.5) { hair_ao = UV2.x - 2.0; th = 0.1; }   // 髪：房の重なりの暗がり
	if (kind > 1.5 && kind < 2.5) {   // 顔：UV2.x には影の境目でなく奥行きの差が入っている
		th = -0.35;
		if (eyekit) under = clamp((UV2.y - 2.0) / 0.4, 0.0, 1.0);
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 dv = normalize(cam - VERTEX);
		vh = vec3(dot(dv, cross(head_up, head_fwd)), dot(dv, head_up), dot(dv, head_fwd));
		VERTEX = level_face(VERTEX, (face_turn > 0.0 ? UV2.x * (1.0 - smoothstep(0.57, 0.70, UV.y)) : UV2.x), cam);   // あごの裏は動かさない
		nose_hide = smoothstep(0.42, 0.68, -dot(normalize(cam - VERTEX), cross(head_up, head_fwd)));
	}
	if (kind > 2.6 && kind < 2.8) {   // 立体のまつげ：今の表情の組だけを出し、目の絵と同じだけ動かす
		int want = face_id == 5 || face_id == 7 ? 0 : face_id;
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz, dv = normalize(cam - VERTEX);
		float u = dot(dv, head_up), k = min(u * u * 1.6, 0.34), z = UV.x;
		float k2 = k * exp(-pow(z / 24.0, 2.0));
		VERTEX = level_face(VERTEX, UV2.x, cam) + head_up * unit * z * (1.0 / (1.0 - k2) - 1.0);
		if (int(round(COLOR.r * 10.0)) != want) VERTEX = vec3(0.0, 0.5, 0.0);
		th = -0.35;
	}
	sh = COLOR.rgb;
	if (kind > 2.6 && kind < 2.8) sh = vec3(1.0);
	if (kind > 0.7 && kind < 2.5) sh = mix(sh, vec3(0.97, 0.84, 0.86), 0.5);   // 肌の影は薄く桃色寄りに。濃い橙だと日焼けして見える
	wup = normalize((MODEL_MATRIX * vec4(head_up, 0.0)).xyz);
	wfwd = normalize((MODEL_MATRIX * vec4(head_fwd, 0.0)).xyz);
}

void fragment() {
	float gl = 1.0;
	if (gone > 0.0) { gl = gone_left((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); if (gl < 0.0) discard; }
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
		if (layered || eyekit) fu.y -= (fu.y - eye_v) * exp(-pow((fu.y - eye_v) / 0.075, 2.0)) * min(vh.y * vh.y * 1.6, 0.34);   // 上や下から見ると目が縦につぶれるので、その分だけ伸ばす
		// 目が別の絵なら、口だけを表情と別の絵にできる（話している口）
		int mo = eyekit && act.z > -0.5 ? int(round(act.z)) : face_id;
		vec2 mcell = vec2(float(mo % 4), float(mo / 4));
		vec4 fc = texture(faces, (fu + mcell) / vec2(4.0, 2.0));
		c = fc.rgb;
		float m = nose_hide * smoothstep(0.44, 0.45, fu.x) * smoothstep(0.545, 0.535, fu.x) * step(nose_z.x, fu.y) * step(fu.y, nose_z.y);
		if (m > 0.0) c = mix(c, texture(faces, (vec2(0.572, fu.y) + mcell) / vec2(4.0, 2.0)).rgb, m);
		if (eyekit) {
			vec2 q = vec2(fu.x * 200.0 - 100.0, 260.0 - fu.y * 320.0), qx = dFdx(q), qy = dFdy(q);
			vec2 gx = vec2(qx.x / 640.0, -qx.y / 140.0), gy = vec2(qy.x / 640.0, -qy.y / 140.0);
			vec2 par = vec2(vh.x, vh.y * 0.35) / max(vh.z, 0.45);
			vec4 wt = eye_tex(eyew, q, cell, gx, gy);
			vec4 ln = eye_tex(eyel, q, cell, gx, gy);
			float sd = q.x > 0.0 ? 1.0 : -1.0;
			vec2 ic = vec2(sd * iris_at.x, iris_at.y) + act.xy + par * vec2(mix(-0.7, 1.0, smoothstep(0.2, 0.65, vh.z)), 1.0) * iris_depth;
			vec2 rr = iris_at.zw * (face_id == 6 ? 0.86 : 1.0), iu = vec2(q.x - ic.x, ic.y - q.y) / rr * 0.5 + 0.5;
			vec4 ir = textureGrad(eyei, clamp(iu, vec2(0.0), vec2(1.0)), vec2(qx.x, -qx.y) / rr * 0.5, vec2(qy.x, -qy.y) / rr * 0.5);
			vec3 e = mix(wt.rgb, ir.rgb, ir.a);
			float ls = eye_tex(eyel, q + vec2(0.0, 3.2), cell, gx, gy).a * step(q.y, iris_at.y + 16.5);
			e *= mix(vec3(1.0), vec3(0.66, 0.58, 0.74), ls * 0.8);
			float gz = smoothstep(0.02, 0.10, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)));   // 横から見て輪郭の縁に細く残る、奥の目の切れ端を消す
			c = mix(c, e, wt.a * gz);
			c = mix(c, ln.rgb, ln.a * gz);
		} else if (layered) {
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
	} else if (kind > 2.6 && kind < 2.8) c = mix(vec3(0.024, 0.006, 0.009), vec3(0.26, 0.032, 0.04), UV.y);
	else c = texture(atlas, UV).rgb;
	ALBEDO = kind > 0.7 ? pow(c, vec3(1.35)) * skin_tint * skin_gain : c * (kind > 0.3 ? hair_gain * kind * 2.0 : cloth_gain);
	if (kind > 0.7 && kind < 2.5) ALBEDO *= mix(vec3(1.0), vec3(0.98, 0.84, 0.82), pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8) * 0.8);   // 肌は輪郭へ向かって、やわらかく赤みを増す
	if (kind > 1.5 && kind < 2.5) ALBEDO *= mix(vec3(1.0), vec3(0.90, 0.66, 0.60), under);   // あごの裏は一段濃い肌色
	ROUGHNESS = nd < 0.99 ? 0.97 : 1.0;   // 透かしている間は仕上げの輪郭線を引かない（網目の縁が全部黒くなるため）
	SPECULAR = 0.0;
	// 髪：丸みの縁へ向かう面を一段濃くして、房のかたまりが平らに見えないようにする
	if (kind > 0.3 && kind < 0.7) ALBEDO *= mix(vec3(1.0), mix(sh, vec3(1.0), 0.35), smoothstep(hair_edge + 0.05, hair_edge - 0.05, dot(NORMAL, VIEW)));
	if (hair_ao > 0.0) ALBEDO *= mix(vec3(1.0), sh * vec3(0.72, 0.66, 0.70), clamp((hair_ao - 0.12) * hair_deep, 0.0, 0.85));   // 奥まった所は影色へ
	if (hair_ao > 0.0 || (kind > 0.3 && kind < 0.7 && UV2.x > 1.5)) {   // 照りの帯：横方向の丸みを無視して、上下の傾きだけで決める。毛筋ごとに長さを変える
		vec3 up = normalize((VIEW_MATRIX * vec4(wup, 0.0)).xyz), sd = normalize(cross(up, VIEW));
		vec3 n2 = normalize(NORMAL - sd * dot(NORMAL, sd) * 0.9);
		float x = UV.x * 420.0, k0 = floor(x), f = smoothstep(0.0, 1.0, x - k0);
		float st = mix(fract(sin(k0 * 12.9898) * 43758.5453), fract(sin((k0 + 1.0) * 12.9898) * 43758.5453), f);
		st = mix(st, 0.5, smoothstep(0.25, 0.9, fwidth(x)));
		float b = smoothstep(0.006 + 0.045 * st * st, 0.002 + 0.030 * st * st, 1.0 - dot(n2, normalize(up * 0.75 + VIEW)));
		b *= smoothstep(0.25, 0.6, dot(NORMAL, VIEW)) * (1.0 - smoothstep(0.35, 0.75, hair_ao));
		ALBEDO = mix(ALBEDO, c * hair_gain * kind * 2.0 * 1.9 + 0.035, b * hair_gloss);
	}
	if (kind > 0.22 && kind < 0.28) {   // 金属：空と地面が映り込む向きで、暗い帯と明るい筋を入れる
		vec3 rf = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float g = rf.y + rf.x * 0.25;
		ALBEDO *= mix(vec3(0.60, 0.44, 0.42), vec3(1.0), smoothstep(-0.42, -0.22, g));
		ALBEDO = mix(ALBEDO, c * cloth_gain * 1.35 + 0.05, smoothstep(0.38, 0.50, g) * smoothstep(0.86, 0.74, g));
	}
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float nv = dot(NORMAL, VIEW);
	edge_k = kind > 0.3 ? 1.0 : smoothstep(2.5, 7.0, length(vec2(dFdx(nv), dFdy(nv))) / max(length(vec2(length(dFdx(VERTEX)), length(dFdy(VERTEX)))), 1e-6));
	r *= edge_k;
	EMISSION = (kind > 0.3 && kind < 0.7 ? hair_rim : vec3(1.0, 0.85, 0.62)) * r * rim * (kind > 0.7 ? 0.4 : 1.0);   // 髪の縁は設定画どおり金色に光らせる
	if (kind > 2.6 && kind < 2.8) { ALBEDO = c * 0.7; EMISSION = vec3(0.0); }
	else if (kind > 2.5) { ALBEDO = c * 0.25; EMISSION = c * glow; }
	if (gl < 0.10) { ALBEDO = vec3(0.0); EMISSION = gl < 0.05 ? vec3(0.95, 0.78, 1.0) : vec3(0.50, 0.22, 0.85); }
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// 肌と髪は落ち影を弱め、面が自分に落とす細かい影の点々（影の計算誤差）を切り捨てる
	float at = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		at = smoothstep(0.05, 0.6, ATTENUATION);
		if (kind > 0.3) at = mix(1.0, at, 0.35);
		else if (kind > 0.1 && kind < 0.22) at = 1.0;   // 薄い膜（コウモリの翼）：自分の影が縞になるので、落ち影を受けない
	}
	// 夕方の金色の光で肌が黄ばまないよう、肌だけは光の色味を薄める
	vec3 lc = kind > 0.7 ? mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))), 0.72) : LIGHT_COLOR;
	float soft = kind > 0.7 && kind < 2.5 ? 0.07 : 0.035;   // 肌の影の境目は少しぼかす
	float lit = smoothstep(th - soft, th + soft, ndl) * at;
	if ((layered || eyekit) && kind > 1.5 && kind < 2.5) {   // 顔の影は面の向きでなく影の地図で決める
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
		SPECULAR_LIGHT += (kind > 0.3 && kind < 0.7 ? hair_rim : vec3(1.0, 0.84, 0.6)) * e * edge_light * edge_k * (kind > 0.3 ? 0.45 : 1.0) / PI * LIGHT_COLOR;
	}
	DIFFUSE_LIGHT += mix(sh, vec3(1.0), lit) * lc / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
