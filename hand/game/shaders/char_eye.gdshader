// 目（白目と瞳）。白目の絵の透明度=開いた目の形。瞳は頭の中の位置で貼るので、まぶたが閉じても視線が動いてもつぶれない
shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D iris : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat4 to_head;   // 骨の座標 -> 頭の単位（x=本人の左、y=前、z=上、あご先が0）
uniform vec4 iris_at = vec4(39.8, 93.9, 10.6, 15.0);
uniform float gain = 0.62;
uniform vec2 iris_k = vec2(1.0);   // 表情ごとの瞳の大きさ（驚きで小さくなる）
instance uniform vec2 gaze : instance_index(0) = vec2(0.0);
varying vec3 q;
void vertex() {
	q = (to_head * vec4(VERTEX, 1.0)).xyz;
	VERTEX += normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX) * 0.0008;
}
void fragment() {
	vec4 w = texture(tex, UV);
	float s = sign(q.x), k = length(to_head[0].xyz);
	vec2 p = vec2(q.x - s * iris_at.x, q.z - iris_at.y) - gaze * k;
	vec2 u = vec2(p.x / (iris_at.z * iris_k.x), -p.y / (iris_at.w * iris_k.y)) / 2.4 + 0.5;
	vec4 i = texture(iris, clamp(u, vec2(0.0), vec2(1.0)));
	ALBEDO = mix(w.rgb, i.rgb, i.a) * gain;
	ALPHA = w.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	DIFFUSE_LIGHT += vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
