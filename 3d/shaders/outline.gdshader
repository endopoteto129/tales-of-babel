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

void fragment() {
	ALBEDO = color.rgb;
}
