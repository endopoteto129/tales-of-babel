// 川の水面：トゥーンの水色に、流れる筋と岸ぎわの白い泡。UV.y は川の中心からの距離(符号つき, m)
shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_always;

uniform vec4 deep : source_color = vec4(0.09, 0.19, 0.33, 1.0);
uniform vec4 shallow : source_color = vec4(0.30, 0.47, 0.54, 1.0);
uniform vec4 foam : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform float shore = 3.8;   // 水際の距離(m)
uniform float flow = 0.7;

// 整数の計算で乱数を作る。sin を使う式はGPUによって隣のマスと値がずれ、地面に四角い境目が出る
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float d = abs(UV.y);
	float x = UV.x;
	vec3 c = mix(deep.rgb, shallow.rgb, smoothstep(1.0, shore, d));
	// 流れの筋（細長いノイズを流す）
	float s1 = noise(vec2(x * 0.35 - TIME * flow, UV.y * 1.6));
	float s2 = noise(vec2(x * 0.9 - TIME * flow * 1.6, UV.y * 4.0 + 3.0));
	float streak = smoothstep(0.68, 0.8, s1 * 0.6 + s2 * 0.4);
	c = mix(c, foam.rgb, streak * 0.35);
	// 岸ぎわの泡（揺れながら）
	float wob = noise(vec2(x * 1.2 + TIME * 0.3, 1.0)) * 0.35;
	float f = smoothstep(shore - 0.55 - wob, shore - 0.15 - wob, d);
	c = mix(c, foam.rgb, f * 0.85);
	ALBEDO = c;
	ROUGHNESS = 0.97;  // 輪郭線の対象外
	ALPHA = mix(0.82, 1.0, f);
}

void light() {
	float lit = smoothstep(0.05, 0.2, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(vec3(0.6, 0.66, 0.8), vec3(1.0), lit) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);   // 点光源は影色の底上げも距離で消す（範囲の端で四角く切れないように）
	// 太陽のきらめき（硬いハイライト）
	vec3 hlf = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += step(0.995, dot(NORMAL, hlf)) * LIGHT_COLOR * 0.6;
}
