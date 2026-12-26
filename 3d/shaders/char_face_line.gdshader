// まつげ・目の線・眉・瞳の光（透ける絵）
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform int part = 4;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float glow = 0.0;
uniform float lift = 0.0;   // カメラへ寄せる量(m)。前髪ごしに眉をうっすら見せる
uniform float alpha = 1.0;
instance uniform vec2 gaze : instance_index(0) = vec2(0.0);
void vertex() {
	if (part == 5) VERTEX.xy += gaze * 0.8;
	if (lift != 0.0) VERTEX += normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX) * lift;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint;
	EMISSION = c.rgb * glow;
	ALPHA = c.a * alpha;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	DIFFUSE_LIGHT += vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
