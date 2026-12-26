// 塔にかかる雲：空のパノラマから切り抜いた雲の板。下側を紫がかった影にして、ゆっくり横へ流す
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 0.5);   // 絵の中の位置と大きさ
uniform vec3 lit : source_color = vec3(1.0, 0.89, 0.71);
uniform vec3 shade : source_color = vec3(0.66, 0.60, 0.68);
uniform float gain = 1.0;
uniform float drift = 6.0;
uniform float phase = 0.0;

void vertex() {
	VERTEX.x += sin(TIME * 0.025 + phase) * drift;
}

void fragment() {
	vec2 uv = cell.xy + UV * cell.zw;
	float a = texture(tex, uv).a;
	if (a < 0.5) discard;
	// 上から差す光：少し上にも雲があれば影、なければ明るい縁
	float up = texture(tex, uv - vec2(-0.012, 0.055)).a;
	ALBEDO = mix(lit, shade, step(0.5, up) * step(0.42, UV.y)) * gain;
}
