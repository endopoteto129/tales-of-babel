// 顔に重ねる赤面、涙、汗。絵の R=赤みの下地 G=斜線 B=涙の白 A=涙の縁（art_src/models/ren2/mouth.py の fx と fx_show と同じ重ね方）
shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float gain = 0.69;
uniform float blush = 0.0;
uniform float tear = 0.0;
void vertex() {
	VERTEX += normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX) * 0.0012;
}
vec4 over(vec4 b, vec3 c, float a) {
	float o = a + b.a * (1.0 - a);
	return vec4((c * a + b.rgb * b.a * (1.0 - a)) / max(o, 0.0001), o);
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec4 c = vec4(0.871, 0.156, 0.089, blush * t.r * 0.30);
	c = over(c, vec3(0.730, 0.107, 0.069), blush * t.g * 0.44);
	c = over(c, vec3(0.188, 0.117, 0.156), max(t.a - 0.01, 0.0) * tear * 0.55);
	c = over(c, vec3(1.0), t.b * tear);
	ALBEDO = c.rgb * gain;
	ALPHA = c.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	DIFFUSE_LIGHT += vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
