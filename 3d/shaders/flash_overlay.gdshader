// 被弾フラッシュ用の重ね描き（VRMモデル用）
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
void fragment() {
	ALBEDO = flash_color.rgb * flash;
	ALPHA = 1.0;
}
