// 裏面押し出しの輪郭線
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 color : source_color = vec4(0.13, 0.08, 0.12, 1.0);
uniform float width = 0.02;

void vertex() {
	// 画面上の太さをそろえる：カメラから遠いほど押し出しを大きく
	float d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += NORMAL * width * clamp(d / 7.0, 0.6, 2.0);
}

uniform float near_cut = 0.0;
void fragment() {
	if (near_cut > 0.0) {   // カメラのすぐ前に来た石の線を消し、柱の横を走り抜けても画面をふさがない
		// 線は石の面より先（2倍の距離）で消す。面だけ抜けると、石の裏側の線の色が大きな暗い板になって見える
		float na = smoothstep(near_cut * 1.7, near_cut * 2.2, length(VERTEX));
		if (na < 1.0 && na < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) + 0.001) discard;
	}
	ALBEDO = color.rgb;
}
