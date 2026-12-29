// 空の裂け目: ぎざぎざの口、赤く焼けた縁、奥にうごめく闇
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float open : hint_range(0.0, 1.0) = 0.0;   // 口の開き
uniform float crack : hint_range(0.0, 1.0) = 0.0;  // まわりへ走るひび
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float zig(float x, float s) {   // 折れ線のゆらぎ(-1〜1)
	float i = floor(x); float f = fract(x);
	return mix(h21(vec2(i, s)), h21(vec2(i + 1.0, s)), f) * 2.0 - 1.0;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);   // 横 -1〜1、縦 -1〜1
	float mid = zig(p.x * 5.0, 1.0) * 0.10 + zig(p.x * 14.0, 2.0) * 0.035;
	float body = pow(max(0.0, 1.0 - pow(abs(p.x) / 0.72, 1.6)), 0.75);
	float up = (0.50 * body + zig(p.x * 9.0, 3.0) * 0.10 * body + zig(p.x * 23.0, 4.0) * 0.04 * body) * open;
	float dn = (0.42 * body + zig(p.x * 8.0, 5.0) * 0.10 * body + zig(p.x * 21.0, 6.0) * 0.04 * body) * open;
	float y = p.y - mid;
	float d = y > 0.0 ? y - up : -y - dn;    // 負なら口の中
	// ひび: 中心の線と、そこから枝分かれする線
	float reach = crack * 1.02;
	float ln = abs(y) - 0.008 * (1.0 - abs(p.x));
	float cr = (1.0 - smoothstep(0.0, 0.012, ln)) * step(abs(p.x), reach);
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float x0 = (fi - 3.0) * 0.21 + h21(vec2(fi, 9.0)) * 0.1;
		float sg = mod(fi, 2.0) < 0.5 ? 1.0 : -1.0;
		float yy = (p.y - mid) * sg;
		float bx = x0 + yy * (h21(vec2(fi, 4.0)) - 0.5) * 1.6 + zig(yy * 9.0, 20.0 + fi) * 0.045;
		float len = (0.45 + 0.5 * h21(vec2(fi, 7.0))) * clamp(crack * 1.6 - abs(x0) * 0.8, 0.0, 1.0);
		float w = 0.011 * (1.0 - yy / max(len, 0.001));
		cr = max(cr, (1.0 - smoothstep(w * 0.5, w + 0.004, abs(p.x - bx))) * step(0.0, yy) * step(yy, len));
	}
	// 口の奥
	vec2 q = p * vec2(3.0, 3.0);
	float a = TIME * 0.25;
	float n = vn(q * 1.3 + vec2(a, -a * 0.7)) * 0.6 + vn(q * 3.1 - vec2(a * 1.4, a)) * 0.4;
	vec3 deep = mix(vec3(0.004, 0.001, 0.012), vec3(0.055, 0.010, 0.10), step(0.52, n));
	deep = mix(deep, vec3(0.20, 0.03, 0.17), step(0.68, n));
	deep = mix(deep, vec3(0.42, 0.02, 0.09), smoothstep(-0.10, -0.015, d));    // 縁に近い内側は赤黒い
	float in_k = 1.0 - smoothstep(-0.004, 0.0, d); in_k *= step(0.01, open);
	cr *= 1.0 - in_k;
	float edge = (1.0 - smoothstep(0.0, 0.020, abs(d))) * step(0.01, open) * step(abs(p.x), 0.74);
	float halo = exp(-max(d, 0.0) * 9.0) * open * smoothstep(1.0, 0.6, abs(p.x)) * smoothstep(1.0, 0.7, abs(p.y));
	vec3 hot = vec3(1.0, 0.16, 0.20); vec3 core = vec3(1.0, 0.72, 0.62);
	vec3 col = mix(hot * 0.55, deep, in_k);
	float al = max(in_k, halo * 0.55);
	col = mix(col, hot, max(edge, cr)); al = max(al, max(edge, cr));
	col = mix(col, core, max(edge * (1.0 - smoothstep(0.0, 0.007, abs(d))), cr * cr * 0.6));
	ALBEDO = col; ALPHA = clamp(al, 0.0, 1.0);
}
