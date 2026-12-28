shader_type canvas_item;
// 顔アイコンを丸枠の中だけに切り抜く（縁は1px分なめらかに）
uniform float radius = 0.5;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = length(UV - vec2(0.5));
	float a = 1.0 - smoothstep(radius - 0.02, radius, d);
	COLOR = vec4(c.rgb, c.a * a);
}
