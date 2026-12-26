// 木の葉・草花用：元のテクスチャ＋切り抜き（縁はMSAAでなめらか）、風で揺らす（高い所ほど大きく）
// 木の葉は法線を樹冠の球に寄せ、絵画的なひとかたまりの陰影にする。影色は青紫、逆光で透ける
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float cutoff = 0.2;
uniform float wind = 0.06;       // 揺れ幅（モデル高さ1mあたり）
uniform float speed = 1.3;
uniform float sphere = 0.0;      // 樹冠の球状法線の強さ（木だけ）
uniform float canopy_y = 3.0;    // 樹冠の中心の高さ（モデル座標）
global uniform vec3 hero_pos;    // 操作キャラの胸
uniform vec4 shade : source_color = vec4(0.48, 0.52, 0.72, 1.0);

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float hgt = max(VERTEX.y, 0.0);
	float ph = w.x * 0.21 + w.z * 0.17;
	float s = sin(TIME * speed + ph) + 0.35 * sin(TIME * speed * 2.7 + ph * 3.0 + VERTEX.x * 2.0);
	float flutter = 0.25 * sin(TIME * 6.0 + VERTEX.x * 7.0 + VERTEX.z * 5.0);
	if (sphere > 0.0) {
		vec3 sn = normalize(VERTEX - vec3(0.0, canopy_y, 0.0));
		NORMAL = normalize(mix(NORMAL, sn, sphere));
	}
	VERTEX.x += (s * wind + flutter * wind * 0.3) * hgt;
	VERTEX.z += (s * wind * 0.5) * hgt;
}

void fragment() {
	// カメラのすぐ前に来た葉は、網目状に抜いて画面をふさがないようにする
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float near_a = smoothstep(2.3, 3.4, distance(wp, CAMERA_POSITION_WORLD));
	// 操作キャラを隠している葉も、キャラの周りだけ丸く抜く（影の描画=平行投影では抜かない）
	if (PROJECTION_MATRIX[3][3] < 0.5 && hero_pos.y > -900.0) {
		vec3 hp = (VIEW_MATRIX * vec4(hero_pos, 1.0)).xyz;
		float hd = length(cross(normalize(VERTEX), hp));
		near_a = min(near_a, 1.0 - 0.94 * smoothstep(0.2, 0.9, VERTEX.z - hp.z) * (1.0 - smoothstep(1.0, 1.9, hd)));
	}
	if (near_a < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) + 0.001) discard;
	vec4 c = texture(albedo_tex, UV) * tint;
	// 葉の塊に手描きの筆致（黄緑の明部と青緑の影のむら）を乗せる
	c.rgb *= mix(vec3(0.86, 0.94, 0.8), vec3(1.12, 1.08, 0.86), smoothstep(0.35, 0.75, fract(sin(dot(floor(UV * 9.0), vec2(12.9, 78.2))) * 43758.5)));
	ALBEDO = c.rgb;
	if (c.a < cutoff) discard;
	ROUGHNESS = 0.97;   // 画面仕上げの輪郭線を植物には引かない目印
	SPECULAR = 0.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.1, 0.35, ndl) * ATTENUATION;
	vec3 band = mix(shade.rgb, vec3(1.0), lit);
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * ATTENUATION * 0.5;
	DIFFUSE_LIGHT += (band + back * vec3(1.0, 0.95, 0.6)) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);   // 点光源は影色の底上げも距離で消す（範囲の端で四角く切れないように）
}
