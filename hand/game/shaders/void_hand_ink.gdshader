// 巨大な手の輪郭線
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 clip = vec4(0.0, 0.0, 0.0, 1.0);
uniform float width = 0.007;
varying vec3 wp;
void vertex() {
	VERTEX += NORMAL * width * step(0.5, COLOR.a);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (dot(clip.xyz, wp) + clip.w < 0.0) discard;
	ALBEDO = vec3(0.012, 0.006, 0.022);
}
