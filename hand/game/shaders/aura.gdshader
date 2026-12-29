// つながっている仲間の気配：レンの体のまわりに、その仲間の色がうっすら立ちのぼる。二人なら二色が混ざる
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never, blend_mix;
uniform vec4 col_a : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform vec4 col_b : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform float power = 0.0;
varying vec3 w;
float h31(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float ns(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = ns(vec3(p.x * 7.0, p.y * 4.0 - TIME * 2.2, p.z * 7.0));
	VERTEX += NORMAL * (0.035 + 0.13 * n * n) * step(0.01, power);
	VERTEX += normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 0.10 * n * n * step(0.01, power);   // 上へ立ちのぼる
	w = p;
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;   // 体より奥へ下げ、髪や服の上に色がかぶらないようにする
	VERTEX += normalize(VERTEX - cam) * 0.30;
	if (power < 0.01) VERTEX = vec3(0.0, 0.5, 0.0);
}
void fragment() {
	float n = ns(vec3(w.x * 5.0, w.y * 3.4 - TIME * 1.9, w.z * 5.0));
	float m = smoothstep(0.35, 0.65, ns(vec3(w.x * 2.2 + 7.0, w.y * 1.6 - TIME * 0.7, w.z * 2.2)));
	ALBEDO = mix(mix(col_a.rgb, col_b.rgb, m), vec3(1.0), 0.18);
	ALPHA = power * (0.22 + 0.70 * smoothstep(0.25, 0.8, n)) * smoothstep(-0.05, 0.35, w.y);
}
