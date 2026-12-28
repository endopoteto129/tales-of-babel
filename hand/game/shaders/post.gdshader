// 画面全体の仕上げ（PC版のみ）：シルエットの輪郭線、周辺減光、周辺の色収差、ごく弱いフィルムグレイン
// カメラ前の全画面板に貼る。加算エフェクトより先に描くので、エフェクトは輪郭線の上に乗る
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform float outline = 0.8;
uniform float outline_dark = 0.38;
uniform vec3 outline_tint : source_color = vec3(0.55, 0.42, 0.5);
uniform float outline_far = 28.0;
uniform float vignette = 0.2;
uniform float aberration = 0.0018;
uniform float grain = 0.012;
uniform float pulse = 0.0;      // ヒット時の一瞬の強調（0〜1）

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE * max(1.0, VIEWPORT_SIZE.y / 1080.0);
	vec2 cen = uv - 0.5;
	float r2 = dot(cen, cen);
	// 色収差（画面端ほど強い。ヒットの瞬間に少し増える）
	float ab = aberration * (1.0 + pulse * 3.0) * r2 * 4.0;
	vec3 col;
	col.r = textureLod(screen_tex, uv + cen * ab, 0.0).r;
	col.g = textureLod(screen_tex, uv, 0.0).g;
	col.b = textureLod(screen_tex, uv - cen * ab, 0.0).b;
	// 輪郭線：深度の段差（シルエット）と法線の折れ
	float dc = lin_depth(uv, INV_PROJECTION_MATRIX);
	vec4 nrc = texture(normal_tex, uv);
	vec3 nc = nrc.xyz * 2.0 - 1.0;
	float plant = step(abs(nrc.w - 0.97), 0.008);
	float edge = 0.0;
	vec2 offs[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	for (int i = 0; i < 4; i++) {
		float dn = lin_depth(uv + offs[i], INV_PROJECTION_MATRIX);
		float rel = (dn - dc) / max(dc, 0.1);
		edge = max(edge, smoothstep(0.06, 0.16, rel));
		vec4 nrn = texture(normal_tex, uv + offs[i]);
		plant = max(plant, step(abs(nrn.w - 0.97), 0.008) * step(dn, dc));
		vec3 nn = nrn.xyz * 2.0 - 1.0;
		edge = max(edge, smoothstep(0.55, 0.25, dot(nc, nn)) * 0.6 * step(dc, 12.0));
	}
	edge *= outline * (1.0 - smoothstep(outline_far * 0.5, outline_far, dc)) * (1.0 - plant * 0.85);
	vec3 line_col = col * outline_dark * outline_tint * 2.0;
	col = mix(col, line_col, clamp(edge, 0.0, 1.0));
	// 周辺減光
	col *= 1.0 - vignette * smoothstep(0.08, 0.5, r2);
	// フィルムグレイン
	float g = fract(sin(dot(uv * VIEWPORT_SIZE + TIME * 61.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += g * grain;
	ALBEDO = col;
}
