// 森の小川: 平らな色の段と、流れる白い筋。岸は石と泡で縁取る
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float half_w = 1.35;
varying vec3 wp;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float v = (UV.y - 0.5) * 3.6;
	float d = half_w - abs(v) + (vn(vec2(wp.x * 1.3, v)) - 0.5) * 0.5;   // 岸までの距離
	if (d < -0.16) discard;
	vec2 p = vec2(wp.x * 0.55 - TIME * 0.85, v * 1.9);
	float n = vn(p) * 0.6 + vn(p * 2.1 + vec2(-TIME * 0.5, 3.0)) * 0.4;
	vec3 c = mix(vec3(0.035, 0.085, 0.13), vec3(0.09, 0.19, 0.24), step(0.46, n));
	c = mix(c, vec3(0.42, 0.40, 0.30), step(0.66, n) * 0.55);              // 夕方の空の照り返し
	c = mix(c, vec3(0.80, 0.84, 0.80), smoothstep(0.018, 0.0, abs(n - 0.60)) * 0.6);
	c = mix(c, vec3(0.74, 0.80, 0.78), step(d, 0.13 + 0.07 * sin(TIME * 1.4 + wp.x * 2.0)) * 0.6);
	c = mix(c, vec3(0.055, 0.045, 0.04), step(d, 0.0));                    // 濡れた土
	ALBEDO = c;
}
