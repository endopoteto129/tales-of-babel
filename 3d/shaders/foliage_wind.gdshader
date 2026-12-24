// 木の葉・草花用：元のテクスチャ＋切り抜きのまま、風で揺らす（高い所ほど大きく）
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float cutoff = 0.2;
uniform float wind = 0.06;       // 揺れ幅（モデル高さ1mあたり）
uniform float speed = 1.3;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float hgt = max(VERTEX.y, 0.0);
	float ph = w.x * 0.21 + w.z * 0.17;
	float s = sin(TIME * speed + ph) + 0.35 * sin(TIME * speed * 2.7 + ph * 3.0 + VERTEX.x * 2.0);
	float flutter = 0.25 * sin(TIME * 6.0 + VERTEX.x * 7.0 + VERTEX.z * 5.0);
	VERTEX.x += (s * wind + flutter * wind * 0.3) * hgt;
	VERTEX.z += (s * wind * 0.5) * hgt;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * tint;
	if (c.a < cutoff) discard;
	ALBEDO = c.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
