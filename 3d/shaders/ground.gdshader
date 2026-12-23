// 地面：ワールド座標のノイズで草の色むら、道は別色。トゥーン陰影
shader_type spatial;

uniform vec4 grass_a : source_color = vec4(0.27, 0.5, 0.22, 1.0);
uniform vec4 grass_b : source_color = vec4(0.4, 0.6, 0.26, 1.0);
uniform vec4 path_col : source_color = vec4(0.62, 0.55, 0.4, 1.0);
uniform vec4 shade : source_color = vec4(0.55, 0.6, 0.78, 1.0);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(wpos.xz * 0.18) * 0.65 + noise(wpos.xz * 0.9) * 0.35;
	vec3 g = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.3, 0.75, n));
	float pn = noise(wpos.xz * 1.7);
	float pathv = 1.0 - smoothstep(4.5, 7.0, length(wpos.xz));
	float p = smoothstep(0.45, 0.62, pathv + (pn - 0.5) * 0.18);
	ALBEDO = mix(g, path_col.rgb * (0.92 + pn * 0.12), p);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(0.05, 0.2, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shade.rgb, vec3(1.0), lit) * LIGHT_COLOR / PI;
}
