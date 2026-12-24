// 地面：ワールド座標のノイズで草の色むら、道は別色。トゥーン陰影
shader_type spatial;

uniform vec4 grass_a : source_color = vec4(0.24, 0.36, 0.16, 1.0);
uniform vec4 grass_b : source_color = vec4(0.42, 0.52, 0.22, 1.0);
uniform vec4 path_col : source_color = vec4(0.5, 0.43, 0.32, 1.0);
uniform vec4 shade : source_color = vec4(0.55, 0.6, 0.78, 1.0);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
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
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(wpos.xz * 0.18) * 0.65 + noise(wpos.xz * 0.9) * 0.35;
	vec3 g = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.3, 0.75, n));
	// 草の株のすき間が「草の根元」に見えるよう、細かい筋と黄緑の点を混ぜる
	float fine = noise(wpos.xz * vec2(9.0, 3.0)) * 0.5 + noise(wpos.xz * vec2(3.0, 11.0)) * 0.5;
	g *= 0.85 + fine * 0.3;
	float pn = noise(wpos.xz * 1.7);
	float en = noise(wpos.xz * 0.35) - 0.5;
	float pathv = 1.0 - smoothstep(4.0, 8.0, length(wpos.xz) + en * 3.0);
	float p = smoothstep(0.35, 0.7, pathv + (pn - 0.5) * 0.35);
	float mott = noise(wpos.xz * 0.6) * 0.6 + noise(wpos.xz * 3.1) * 0.4;
	vec3 dirt = path_col.rgb * (0.82 + mott * 0.3);
	dirt = mix(dirt, g * 0.9, smoothstep(0.55, 0.85, noise(wpos.xz * 2.3)) * (1.0 - pathv) * 0.8);
	ALBEDO = mix(g, dirt, p) * cloud_shadow(wpos.xz, TIME);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(0.05, 0.2, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shade.rgb, vec3(1.0), lit) * LIGHT_COLOR / PI;
}
