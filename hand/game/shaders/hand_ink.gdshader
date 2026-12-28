// 輪郭線（裏返しの殻）
shader_type spatial;
render_mode cull_front, unshaded;
uniform vec4 ink : source_color = vec4(0.07, 0.07, 0.17, 1.0);
uniform float width = 0.012;
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = ink.rgb; }
