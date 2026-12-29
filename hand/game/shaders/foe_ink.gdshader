// 敵の輪郭線。頂点色のαで太さを変える
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
void vertex() {
	float ph = dot(VERTEX.xz, vec2(5.0, 3.0));
	VERTEX += vec3(sin(TIME * 2.1 + ph), 0.0, cos(TIME * 1.7 + ph)) * UV.y;
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * 0.0042 * COLOR.a * clamp(dist / 4.0, 0.7, 2.2);
}
void fragment() { ALBEDO = vec3(0.012, 0.007, 0.022); }
