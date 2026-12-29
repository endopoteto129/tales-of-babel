// 霧の海: 平らな色の段と、ゆっくり動く白い筋
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 deep : source_color = vec3(0.13, 0.22, 0.36);
uniform vec3 mid : source_color = vec3(0.22, 0.35, 0.50);
uniform vec3 foam : source_color = vec3(0.70, 0.80, 0.88);
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * vec2(0.35, 0.9);
	float n = vn(p + vec2(TIME * 0.12, TIME * 0.05)) * 0.6 + vn(p * 2.3 - vec2(TIME * 0.10, 0.0)) * 0.4;
	vec3 c = mix(deep, mid, step(0.50, n) * 0.6 + step(0.64, n) * 0.4);
	c = mix(c, foam, smoothstep(0.012, 0.0, abs(n - 0.64)) * 0.55);
	float edge = -7.2 - wp.z + (vn(vec2(wp.x * 1.4, TIME * 0.5)) - 0.5) * 0.5;   // 岸壁に寄せる泡
	c = mix(c, foam, (1.0 - smoothstep(0.25, 0.32, edge)) * step(0.0, edge + 0.5));
	ALBEDO = c;
}
