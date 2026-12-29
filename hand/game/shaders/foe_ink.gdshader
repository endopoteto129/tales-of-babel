// 敵の輪郭線。頂点色のαで太さを変える
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
instance uniform float see : instance_index(2) = 0.0;
global uniform vec3 hero_pos;   // 操作キャラの胸
// レンを隠すとき、レンの周りだけ丸く網目に抜く(体全体は透かさない)
bool see_cut(vec3 v, mat4 view, mat4 proj, vec2 frag, float on) {
	if (on < 0.01 || proj[3][3] > 0.5) return false;   // 影の描画では抜かない
	vec3 p = (view * vec4(hero_pos, 1.0)).xyz;
	float d = length(cross(normalize(v), p));
	float nd = 1.0 - 0.85 * on * smoothstep(0.1, 0.5, v.z - p.z) * (1.0 - smoothstep(0.75, 1.15, d));
	vec2 bp = mod(floor(frag), 2.0);
	return nd < (bp.x == bp.y ? 0.125 : 0.625) + bp.y * 0.25;
}
#include "res://shaders/gone.gdshaderinc"
void vertex() {
	float ph = dot(VERTEX.xz, vec2(5.0, 3.0));
	VERTEX += vec3(sin(TIME * 2.1 + ph), 0.0, cos(TIME * 1.7 + ph)) * UV.y;
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * 0.0042 * COLOR.a * clamp(dist / 4.0, 0.7, 2.2);
}
void fragment() {
	if (see_cut(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, see)) discard;
	if (gone > 0.0 && gone_left((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) < 0.03) discard;
	ALBEDO = vec3(0.012, 0.007, 0.022);
}
