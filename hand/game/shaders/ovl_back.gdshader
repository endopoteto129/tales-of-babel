// OVLの背景：紺の闇に、画面の中心から金と紅の筋が放たれる(キービジュアルと同じ構図)。みんなを包む球の内側に描く
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform float k = 0.0;      // 筋の強さ
uniform float spd = 1.0;
uniform vec2 mid = vec2(0.5, 0.48);
float h(float x) { return fract(sin(x * 91.7) * 43758.5453); }
void fragment() {
	vec2 u = SCREEN_UV - mid; u.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float r = length(u); float a = atan(u.y, u.x) / 6.2831853 + 0.5;
	vec3 c = mix(vec3(0.075, 0.040, 0.150), vec3(0.016, 0.014, 0.060), smoothstep(0.0, 0.85, r));
	float tk = floor(TIME * 12.0 * spd);
	for (int i = 0; i < 3; i++) {   // とがった筋。外ほど太く、少しずつ伸び縮みする
		float cells = i == 0 ? 34.0 : (i == 1 ? 21.0 : 55.0);
		float id = floor(a * cells); float f = abs(fract(a * cells) - 0.5) * 2.0;
		float s = h(id + float(i) * 37.0);
		if (s < 0.60) continue;
		float r0 = 0.26 + 0.30 * h(id * 3.1 + float(i)) + 0.05 * h(id + tk);
		float w = clamp((r - r0) * (1.1 + s), 0.0, 0.85);
		float on = (1.0 - smoothstep(w - 0.06, w + 0.02, f)) * step(r0, r);
		vec3 q = s > 0.88 ? vec3(0.52, 0.025, 0.07) : (s > 0.72 ? vec3(1.0, 0.60, 0.13) : vec3(0.95, 0.47, 0.08));
		c = mix(c, q, on * clamp(k, 0.0, 1.0));
	}
	c += vec3(1.0, 0.60, 0.18) * 0.55 * k * exp(-r * 5.0);
	ALBEDO = c;
}
