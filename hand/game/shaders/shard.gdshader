// 割れた結界の破片: 三角ごとに外へ飛び、回り、縮んで消える。NORMAL=三角の中心、COLOR=乱数、UV=三角の中の位置
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float t = 0.0;      // 経った秒
uniform float dur = 1.0;
uniform float spd = 5.0;
uniform float grav = 6.0;
varying vec3 b; varying float rnd;
void vertex() {
	vec3 c = NORMAL; vec3 q = VERTEX - c; vec4 r = COLOR; rnd = r.x;
	float go = max(0.0, t - r.y * 0.05); float k = go / dur;
	vec3 ax = normalize(r.xyz - 0.5 + vec3(0.001)); float a = go * (4.0 + 9.0 * r.z);
	q = q * cos(a) + cross(ax, q) * sin(a) + ax * dot(ax, q) * (1.0 - cos(a));
	q *= 0.92 * (1.0 - smoothstep(0.35, 1.0, k));
	vec3 out_d = normalize(c + vec3(0.0, 0.001, 0.0));
	c += out_d * spd * (0.5 + r.x) * (1.0 - exp(-go * 3.2)) / 3.2 * 1.6; c.y -= grav * go * go * 0.5 * (0.4 + r.z);
	float vd = -(MODELVIEW_MATRIX * vec4(c, 1.0)).z; q *= smoothstep(2.0, 6.5, vd);   // カメラの近くでは小さく。画面をふさがない
	VERTEX = c + q; b = vec3(UV, 1.0 - UV.x - UV.y);
}
void fragment() {
	float e = min(b.x, min(b.y, b.z));
	vec3 deep = col.rgb * 0.55; vec3 face = mix(deep, col.rgb, step(0.5, fract(rnd * 7.0 + b.x * 0.6)));
	ALBEDO = e < 0.05 ? vec3(1.0, 0.97, 0.92) : (e < 0.085 ? vec3(0.09, 0.07, 0.16) : face);
	ALPHA = e < 0.085 ? 1.0 : 0.82;
}
