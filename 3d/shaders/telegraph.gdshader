// 床の予兆。縁がはっきり、中が半透明、fill が溜まっていく
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#else
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#endif

uniform vec4 color : source_color = vec4(1.0, 0.2, 0.15, 1.0);
uniform float fill = 0.0;
uniform int shape = 0;   // 0=円 1=帯
uniform float alpha = 1.0;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
#endif

void fragment() {
	vec2 uv = UV;
	float a = 0.0;
	float glow_e = 0.0;
	if (shape == 0) {
		float d = length(uv - 0.5) * 2.0;
		if (d > 1.0) discard;
		float edge = smoothstep(0.93, 0.965, d) * (1.0 - smoothstep(0.985, 1.0, d));
		float inner = step(d, fill) * 0.12;
		// 溜まっていく先端の線：ここが縁に届いた瞬間に当たる
		float front = smoothstep(0.035, 0.0, abs(d - fill)) * 0.7;
		float scan = smoothstep(0.9, 1.0, fract(d * 5.0 - TIME * 1.5)) * 0.18 * step(d, 0.9);
		a = max(max(edge, 0.07 + inner + scan), front);
		glow_e = max(edge, front);
	} else {
		// 帯は長く画面を覆いやすいので、中身はごく薄く、縁の光る線と走る前縁で読ませる
		float sx = abs(uv.x - 0.5) * 2.0;
		float e = max(smoothstep(0.95, 0.975, sx) * (1.0 - smoothstep(0.99, 1.0, sx)), smoothstep(0.97, 0.995, uv.y) + smoothstep(0.03, 0.005, uv.y));
		float inner = step(uv.y, fill) * 0.07 * (0.6 + 0.4 * sx);
		float front = smoothstep(0.012, 0.0, abs(uv.y - fill)) * 0.8;
		float scan_l = smoothstep(0.9, 1.0, fract(uv.y * 8.0 - TIME * 1.5)) * 0.08 * step(uv.y, fill);
		a = max(max(e, 0.03 + inner + scan_l), front);
		glow_e = max(e, front);
	}
	// 当たる直前は縁が白く点滅する
	float blink = step(0.78, fill) * (0.5 + 0.5 * sin(TIME * 40.0));
	vec3 base = mix(color.rgb, vec3(dot(color.rgb, vec3(0.3, 0.59, 0.11))), 0.25);
	ALBEDO = mix(base, vec3(1.0), blink * 0.6 * step(0.5, a)) * (1.0 + glow_e * 1.8);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALPHA = a * alpha;
#else
	// 草（目印の粗さ0.97）の上には描くが、キャラや岩など手前の物には重ねない
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene_z = -v.z / v.w;
	float my_z = -VERTEX.z;
	float plant = step(abs(texture(nr_tex, SCREEN_UV).w - 0.97), 0.008);
	float occl = step(scene_z, my_z - 0.15) * (1.0 - plant);
	// カメラ直前は大きく映るので薄める（帯がレンを埋めないように）
	float near_fade = mix(0.35, 1.0, smoothstep(2.0, 9.0, my_z));
	ALPHA = a * alpha * (1.0 - occl * 0.85) * mix(near_fade, 1.0, glow_e * 0.5);
#endif
}
