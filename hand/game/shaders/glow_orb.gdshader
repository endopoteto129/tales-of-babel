// 光の玉の輝き：常にカメラを向く板に、中心が明るい丸い光。ゆらぎ付き
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform float alpha = 1.0;
uniform float seed = 0.0;

void vertex() {
	// ビルボード（大きさはノードの拡大を使う）
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc.x, INV_VIEW_MATRIX[1] * sc.y, INV_VIEW_MATRIX[2] * sc.z, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float flick = 0.85 + 0.15 * sin(TIME * 9.0 + seed * 7.0) * sin(TIME * 5.3 + seed * 3.0);
	float core = exp(-r * r * 18.0);
	float halo = exp(-r * r * 3.2) * 0.55;
	// 外側にうっすら揺れる筋
	float ang = atan(p.y, p.x);
	float rays = pow(max(0.0, sin(ang * 5.0 + TIME * 1.7 + seed)), 6.0) * exp(-r * 2.6) * 0.35;
	float a = (core * 1.6 + halo + rays) * flick * alpha * smoothstep(1.0, 0.7, r);
	ALBEDO = mix(color.rgb, vec3(1.0), core * 0.8) * a;
}
