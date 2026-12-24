// 床の予兆。縁がはっきり、中が半透明、fill が溜まっていく
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.2, 0.15, 1.0);
uniform float fill = 0.0;
uniform int shape = 0;   // 0=円 1=帯
uniform float alpha = 1.0;

void fragment() {
	vec2 uv = UV;
	float a = 0.0;
	if (shape == 0) {
		float d = length(uv - 0.5) * 2.0;
		if (d > 1.0) discard;
		float edge = smoothstep(0.9, 0.96, d);
		float inner = step(d, fill) * 0.35;
		// 溜まっていく先端の線：ここが縁に届いた瞬間に当たる
		float front = smoothstep(0.035, 0.0, abs(d - fill)) * 0.7;
		a = max(max(edge, 0.16 + inner), front);
	} else {
		float e = max(smoothstep(0.92, 0.98, abs(uv.x - 0.5) * 2.0), smoothstep(0.96, 0.995, uv.y) + smoothstep(0.04, 0.005, uv.y));
		float inner = step(uv.y, fill) * 0.35;
		float front = smoothstep(0.02, 0.0, abs(uv.y - fill)) * 0.7;
		a = max(max(e, 0.16 + inner), front);
	}
	// 当たる直前は縁が白く点滅する
	float blink = step(0.78, fill) * (0.5 + 0.5 * sin(TIME * 40.0));
	ALBEDO = mix(color.rgb, vec3(1.0), blink * 0.6 * step(0.5, a));
	ALPHA = a * alpha;
}
