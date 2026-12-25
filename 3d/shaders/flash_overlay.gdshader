// 被弾フラッシュ用の重ね描き（VRMモデル用）
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float near_min = 0.0;   // 透かしても残す濃さ（敵の予備動作が読めるように）
uniform float near_cut = 0.0;   // 本体を透かしている間は、白光りも同じ網目で抜く（抜かないと乳白色の霧になる）
void fragment() {
	if (near_cut > 0.0) {
		float nd = max(smoothstep(near_cut * 0.5, near_cut, -VERTEX.z), near_min * smoothstep(1.2, 2.4, -VERTEX.z));
		vec2 bp = mod(floor(FRAGCOORD.xy), 2.0);   // 2x2の規則的な網目：半分透かすとき市松になり、ざらつかない
		if (nd < (bp.x == bp.y ? 0.125 : 0.625) + bp.y * 0.25) discard;
	}
	ALBEDO = flash_color.rgb * flash;
	ALPHA = 1.0;
}
