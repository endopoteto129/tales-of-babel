// 仲間の霊：輪郭だけが光る半透明。重なっても白く飛ばないよう、中は薄く。明るい森でも色が残るよう、足し算ではなく重ね塗り
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.4, 0.4, 1.0);
uniform float fade = 1.0;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float a = (0.05 + 0.68 * pow(rim, 2.5)) * fade;
	ALBEDO = mix(col.rgb, vec3(1.0, 0.95, 0.9), pow(rim, 5.0) * 0.6);
	ALPHA = a;
}
