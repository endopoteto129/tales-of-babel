// 草の葉（MultiMesh）。根元は地面の色に溶け、先端は日の当たる黄緑。株ごとに色むら。影を受け、逆光で透ける
shader_type spatial;
render_mode cull_disabled;

uniform vec4 root_col : source_color = vec4(0.28, 0.4, 0.14, 1.0);
uniform vec4 tip_col : source_color = vec4(0.46, 0.6, 0.2, 1.0);
uniform vec4 tip_col2 : source_color = vec4(0.64, 0.7, 0.27, 1.0);
uniform vec4 shade : source_color = vec4(0.46, 0.48, 0.74, 1.0);
uniform float wind = 0.16;
varying float h;
varying vec3 var_col;
varying float cs;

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


float cloud_shadow(vec2 xz, float t) {
	vec2 p = xz * 0.025 + vec2(t * 0.012, t * 0.006);
	float n = noise(p) * 0.65 + noise(p * 2.3) * 0.35;
	return mix(0.72, 1.0, smoothstep(0.38, 0.62, n));
}

void vertex() {
	h = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	cs = cloud_shadow(w.xz, TIME);
	// カメラのすぐ前の草は縮めて視界をふさがない
	float cd = length(CAMERA_POSITION_WORLD.xz - w.xz);
	VERTEX *= mix(0.25, 1.0, smoothstep(1.5, 5.0, cd));
	// 風：大きな波が草原を渡る＋小刻みな揺れ
	float gust = noise(w.xz * 0.06 + vec2(TIME * 0.35, TIME * 0.12));
	float s = (gust * 1.6 - 0.4) + 0.35 * sin(TIME * 3.1 + w.x * 1.3 + w.z * 0.7);
	VERTEX.x += s * wind * h * h;
	VERTEX.z += s * wind * 0.6 * h * h;
	float patch = noise(w.xz * 0.11);
	var_col = mix(tip_col.rgb, tip_col2.rgb, smoothstep(0.5, 0.57, patch)) * (0.94 + 0.1 * COLOR.r);
	NORMAL = mix(vec3(0.0, 1.0, 0.0), NORMAL, 0.35);
}

void fragment() {
	vec3 c = mix(root_col.rgb, var_col, smoothstep(0.0, 0.9, h));
	ALBEDO = c * cs;
	ROUGHNESS = 0.97;
	SPECULAR = 0.0;
	AO = mix(0.72, 1.0, h);
	AO_LIGHT_AFFECT = 0.6;
}

void light() {
	float lit = ATTENUATION;
	vec3 band = mix(shade.rgb, vec3(1.0), lit);
	// 逆光での透け
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * h * lit;
	DIFFUSE_LIGHT += (band * 0.9 + back * vec3(0.9, 1.0, 0.5) * 0.8) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);   // 点光源は影色の底上げも距離で消す（範囲の端で四角く切れないように）
}
