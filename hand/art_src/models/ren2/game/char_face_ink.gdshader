// 顔の輪郭線。口もと、鼻、目頭、耳たぶの線は奥へ下げ、頬の手前に出さない（art_src/models/ren2/face.py の back と同じ式）
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform mat4 to_head;
uniform float width = 0.0026;
uniform vec4 color : source_color = vec4(0.16, 0.075, 0.07, 1.0);
varying float lip;   // 口の中から見える線は描かない
void vertex() {
	vec3 q = (to_head * vec4(VERTEX, 1.0)).xyz;
	float a = abs(q.x), k = length(to_head[0].xyz);
	float b = 14.0 * smoothstep(1.5, 0.9, length(vec2((q.y - 6.0) / 10.0, (q.z - 55.0) / 9.0))) * step(50.0, a);
	b = max(b, 60.0 * smoothstep(52.0, 40.0, a) * smoothstep(8.0, 20.0, q.z) * smoothstep(66.0, 58.0, q.z) * step(50.0, q.y));
	b = max(b, 110.0 * smoothstep(48.0, 38.0, a) * smoothstep(48.0, 56.0, q.z) * smoothstep(136.0, 126.0, q.z) * max(smoothstep(4.0, 10.0, a), smoothstep(100.0, 88.0, q.z)) * step(50.0, q.y));
	lip = step(4.0, a) * step(a, 32.0) * step(24.0, q.z) * step(q.z, 52.0) * step(50.0, q.y);
	vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += NORMAL * width * clamp(d / 3.0, 0.6, 2.6);
	VERTEX += normalize(VERTEX - cam) * (b / k + 0.001);
}
void fragment() { if (lip > 0.01) discard; ALBEDO = color.rgb; }
