// 被弾フラッシュ用の重ね描き（VRMモデル用）
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;   // 霧のある場面で、霧の色が二重に足されて顔が白く浮かないように
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
#include "res://shaders/see_through.gdshaderinc"
void fragment() {
	if (near_cut > 0.0 || hole_on > 0.01) {
		if (see_cut(see_density(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX), FRAGCOORD.xy)) discard;
	}
	ALBEDO = flash_color.rgb * flash;
	ALPHA = 1.0;
}
