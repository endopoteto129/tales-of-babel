// 敵のバリア: ふちの濃い光の殻と、六角の継ぎ目。カメラが中に入った時や近い面は描かない(画面を色で埋めない)
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float fill = 0.12;
varying vec3 n0;
void vertex() { n0 = NORMAL; }
float hexd(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - nv;
	vec2 uv = vec2(atan(n0.z, n0.x) * 3.2, n0.y * 4.6);
	vec2 s = vec2(1.0, 1.7320508); vec2 a = mod(uv, s) - s * 0.5; vec2 b = mod(uv - s * 0.5, s) - s * 0.5;
	float hd = hexd(dot(a, a) < dot(b, b) ? a : b);
	float line = smoothstep(0.455, 0.475, hd) * (1.0 - smoothstep(0.80, 0.95, abs(n0.y)));
	float wave = smoothstep(0.80, 1.0, sin(n0.y * 5.0 - TIME * 2.6));   // 下から上へ走る光
	float a0 = fill + 0.20 * step(0.62, rim) + 0.45 * step(0.80, rim);
	a0 += line * (0.10 + 0.40 * wave);
	ALBEDO = mix(col.rgb, vec3(1.0, 0.95, 0.90), step(0.90, rim) * 0.8 + line * wave * 0.5);
	ALPHA = clamp(a0, 0.0, 0.9) * smoothstep(1.2, 3.2, -VERTEX.z);
}
