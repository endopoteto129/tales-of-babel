// 仲間の霊：輪郭だけが光る半透明。重なっても白く飛ばないよう、中は薄く
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform float fade = 1.0;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float a = (0.03 + 0.55 * pow(rim, 3.0)) * fade;
	ALBEDO = col.rgb * a;
	ALPHA = 1.0;
}
