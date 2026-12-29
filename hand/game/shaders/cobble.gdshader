// 港町の石畳: ずらして並べた丸石。霧で濡れて、ところどころ空の色を返す
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform vec3 a : source_color = vec3(0.33, 0.35, 0.44);
uniform vec3 b : source_color = vec3(0.46, 0.46, 0.52);
uniform vec3 joint : source_color = vec3(0.19, 0.20, 0.29);
uniform vec3 wet : source_color = vec3(0.60, 0.68, 0.80);
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz + (vec2(vn(wp.xz * 1.1), vn(wp.zx * 1.1)) - 0.5) * 0.22;
	vec2 s = vec2(0.62, 0.46); float row = floor(p.y / s.y);
	vec2 q = vec2(p.x / s.x + 0.5 * mod(row, 2.0) + h21(vec2(row, 1.0)) * 0.2, p.y / s.y);
	vec2 id = floor(q); vec2 f = fract(q) - 0.5;
	float d = length(max(abs(f) * s * 2.0 - s + 0.16, 0.0)) - 0.13;   // 角の丸い石
	vec3 c = mix(a, b, floor(h21(id) * 4.0) / 3.0) * (0.92 + 0.14 * vn(p * 3.0));
	c = mix(c, joint, smoothstep(-0.02, 0.02, d));
	float pud = smoothstep(0.60, 0.64, vn(wp.xz * 0.45) * 0.75 + vn(wp.xz * 1.7) * 0.25);   // 水たまり
	c = mix(c, mix(c, wet, 0.42), pud);
	float moss = step(0.70, vn(wp.xz * 0.7 + 9.0)) * smoothstep(-0.05, 0.02, d);
	c = mix(c, vec3(0.13, 0.20, 0.13), moss * 0.7);
	ALBEDO = c; ROUGHNESS = 1.0;
}
