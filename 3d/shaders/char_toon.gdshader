// 自作キャラ用トゥーン（色を絞った平塗り・2段影）。頂点色RGB=影色の掛け率、A=輪郭線の太さ、UV2.x=影の境目、UV2.y=1:肌 2:顔 3:光る所 0.5:髪 0:服
shader_type spatial;
render_mode cull_back;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D faces : source_color, filter_linear_mipmap_anisotropic;   // 表情4x2
instance uniform int face_id = 0;
uniform float rim = 0.10;
uniform float skin_gain = 0.72;
uniform float hair_gain = 0.5;
uniform float cloth_gain = 0.7;
uniform float hair_edge = 0.42;
uniform float glow = 1.1;
varying flat float th;
varying flat float kind;
varying vec3 sh;

uniform float near_min = 0.0;   // 透かしても残す濃さ（敵の予備動作が読めるように）
uniform float near_cut = 0.0;
void vertex() {
	th = UV2.x;
	kind = UV2.y;
	sh = COLOR.rgb;
}

void fragment() {
	// カメラが大きな敵の中へ入ったとき、すぐ前の面を網目状に抜いて視界を残す（near_cut=0 で無効）
	if (near_cut > 0.0) {
		float nd = max(smoothstep(near_cut * 0.5, near_cut, -VERTEX.z), near_min * smoothstep(1.2, 2.4, -VERTEX.z));
		vec2 bp = mod(floor(FRAGCOORD.xy), 2.0);   // 2x2の規則的な網目：半分透かすとき市松になり、ざらつかない
		if (nd < (bp.x == bp.y ? 0.125 : 0.625) + bp.y * 0.25) discard;
	}
	// ゲームの光は設定画の「明るい面=元の色」より強いので、種類ごとに元の色を抑える
	vec3 c = kind > 1.5 && kind < 2.5 ? texture(faces, (clamp(UV, vec2(0.01), vec2(0.99)) + vec2(float(face_id % 4), float(face_id / 4))) / vec2(4.0, 2.0)).rgb : texture(atlas, UV).rgb;
	ALBEDO = kind > 0.7 ? pow(c, vec3(1.2)) * skin_gain : c * (kind > 0.3 ? hair_gain * kind * 2.0 : cloth_gain);
	ROUGHNESS = near_cut > 3.0 ? 0.97 : 1.0;   // 透かしている間は仕上げの輪郭線を引かない（網目の縁が全部黒くなるため）
	SPECULAR = 0.0;
	// 髪：丸みの縁へ向かう面を一段濃くして、房のかたまりが平らに見えないようにする
	if (kind > 0.3 && kind < 0.7) ALBEDO *= mix(vec3(1.0), mix(sh, vec3(1.0), 0.35), smoothstep(hair_edge + 0.05, hair_edge - 0.05, dot(NORMAL, VIEW)));
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = vec3(1.0, 0.85, 0.62) * r * rim * (kind > 0.7 ? 0.4 : 1.0);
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
	float lit = smoothstep(th - 0.02, th + 0.03, ndl) * at;
	DIFFUSE_LIGHT += mix(sh, vec3(1.0), lit) * lc / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
