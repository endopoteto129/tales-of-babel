// 仲間の霊：本人の絵を力の色に染めた、光る姿。奥の線が透けて重ならないよう手前の面だけを半透明で描き、足もとは光の粒になって消える
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_prepass_alpha;
uniform vec4 col : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_tex = false;
uniform bool cut = false;       // 顔の線や瞳：絵のαで抜く
uniform float fade = 1.0;       // 1=はっきり、0=消える
varying float h;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	vec4 t = has_tex ? texture(tex, UV) : vec4(0.7, 0.7, 0.7, 1.0);
	if (cut && t.a < 0.45) discard;
	float lo = mix(0.75, 0.10, fade);   // 控えている間は、腰から下を粒にして軽く見せる
	float k = smoothstep(lo, lo + 0.65, h) * smoothstep(0.0, 0.25, fade);
	vec2 cell = floor(FRAGCOORD.xy / 2.0);
	if (h21(cell + floor(TIME * 8.0)) > k * 1.15) discard;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float lum = dot(t.rgb, vec3(0.3, 0.6, 0.1));
	vec3 c = mix(t.rgb, col.rgb * (0.25 + 1.5 * sqrt(lum)), 0.62);
	c *= mix(0.55, 1.05, smoothstep(-0.05, 0.10, dot(n, normalize(vec3(-0.4, 0.7, 0.5)))));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c += mix(col.rgb, vec3(1.0, 0.95, 0.9), 0.45) * smoothstep(0.30, 0.55, rim) * 0.75;
	c += col.rgb * 0.10 * (0.5 + 0.5 * sin(h * 26.0 - TIME * 6.0));
	ALBEDO = c * mix(0.78, 1.0, fade);
	ALPHA = 0.80;   // 後ろの景色がうっすら透ける
}
