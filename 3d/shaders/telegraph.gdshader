// 床の予兆。縁がはっきり、中が半透明、fill が溜まっていく
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#else
// PC版は加算：草を暗く濁らせず、光として乗せる
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#endif

uniform vec4 color : source_color = vec4(1.0, 0.2, 0.15, 1.0);
uniform float fill = 0.0;
uniform int shape = 0;   // 0=円 1=帯
uniform float alpha = 1.0;
uniform vec2 band_size = vec2(4.0, 10.0); // 帯の幅と長さ(m)。角丸と線の太さをメートルで揃える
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
		float inner = step(d, fill) * 0.05;
		// 溜まっていく先端の線：ここが縁に届いた瞬間に当たる
		float front = smoothstep(0.035, 0.0, abs(d - fill)) * 0.7;
		float scan = 0.0; // 同心円が多すぎると読みにくいので、円は縁と前縁だけ
		a = max(max(edge, 0.07 + inner + scan), front);
		glow_e = max(edge, front);
	} else {
		// 帯：角丸の矩形。芯の細い線＋外側の柔らかいハロー、中身はごく薄く、走る前縁で溜まりを見せる
		vec2 hs = band_size * 0.5;
		float r = min(0.7, hs.x * 0.45);
		vec2 p = (uv - 0.5) * band_size;
		vec2 q = abs(p) - (hs - r);
		float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
		float core = smoothstep(0.09, 0.03, abs(sd + 0.07));
		float halo = exp(-max(sd + 0.07, 0.0) * 9.0) * 0.3 * step(-0.07, sd);
		float ins = step(sd, 0.0);
		float inner = step(uv.y, fill) * 0.06 * ins;
		float front = smoothstep(0.1, 0.0, abs((uv.y - fill) * band_size.y)) * 0.8 * ins;
		float scan_l = smoothstep(0.9, 1.0, fract(uv.y * band_size.y * 0.5 - TIME * 1.5)) * 0.06 * step(uv.y, fill) * ins;
		// 中は薄く塗り、進む向きへ流れる山形の矢印で「ここを突っ込んでくる」と分かるように
		float v = uv.y * band_size.y * 0.55 - abs(p.x) * 0.55 - TIME * 2.2;
		float chev = smoothstep(0.62, 0.72, fract(v)) * (1.0 - smoothstep(0.86, 0.96, fract(v))) * 0.22 * ins * step(abs(p.x), hs.x - 0.25);
		a = max(max(core, halo + 0.09 * ins + inner * 2.0 + scan_l + chev), front);
		glow_e = max(core, front);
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
	float near_fade = mix(0.12, 1.0, smoothstep(1.5, 7.0, my_z));
	float k = a * alpha * (1.0 - occl * 0.85) * near_fade;
	ALBEDO *= k * 0.9;
	ALPHA = 1.0;
#endif
}
