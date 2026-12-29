// 敵の鎧と布。頂点色=地の色、UV.x=種類(0布 1金属 2光る 3毛 4塗りつぶし)、UV.y=風で揺れる幅(m)
shader_type spatial;
render_mode cull_disabled;
instance uniform float flash : instance_index(0) = 0.0;
instance uniform float power : instance_index(1) = 1.0;   // ひびの光の強さ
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
varying float kind;
varying vec3 base;
void vertex() {
	kind = UV.x;
	base = COLOR.rgb;
	float ph = dot(VERTEX.xz, vec2(5.0, 3.0));
	VERTEX += vec3(sin(TIME * 2.1 + ph), 0.0, cos(TIME * 1.7 + ph)) * UV.y;
}
void fragment() {
	if (see_cut(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy, see)) discard;
	float gl = 1.0;
	if (gone > 0.0) { gl = gone_left((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); if (gl < 0.0) discard; }
	vec3 b = pow(base, vec3(1.75)) * 1.12;
	float up = 0.5 + 0.5 * normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (!FRONT_FACING) b *= vec3(0.42, 0.36, 0.52);
	if (kind > 1.5 && kind < 2.5) {
		float p = 0.85 + 0.15 * sin(TIME * 3.0);
		ALBEDO = vec3(0.0); EMISSION = mix(b, vec3(1.0), 0.12) * 1.6 * p * power;
	} else if (kind > 3.5) {
		ALBEDO = vec3(0.0); EMISSION = b;
	} else {
		ALBEDO = b * mix(vec3(0.80, 0.78, 0.92), vec3(1.05), up);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = b * 0.10 + vec3(0.30, 0.24, 0.46) * smoothstep(0.35, 0.55, rim) * 0.35 * up;
		if (kind > 0.5 && kind < 1.5) {   // 金属：空と地面の映り込みを、はっきりした帯で
			vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
			EMISSION += b * (smoothstep(0.42, 0.50, r.y) * (1.0 - smoothstep(0.72, 0.80, r.y))) * 0.42;
			ALBEDO *= 1.0 - 0.25 * (1.0 - smoothstep(-0.25, -0.15, r.y));
		}
	}
	EMISSION += (b * 0.8 + vec3(0.30, 0.20, 0.26)) * smoothstep(0.35, 1.0, flash);
	{
		float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		EMISSION += vec3(0.42, 0.34, 0.62) * smoothstep(0.30, 0.42, e) * 0.30;   // 暗い背景でも形が分かる縁の光
	}
	if (gl < 0.10) { ALBEDO = vec3(0.0); EMISSION = gl < 0.05 ? vec3(0.95, 0.78, 1.0) : vec3(0.50, 0.22, 0.85); }   // 消えぎわの光
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.10, d) * (LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.65, ATTENUATION) : ATTENUATION);
	DIFFUSE_LIGHT += mix(LIGHT_IS_DIRECTIONAL ? vec3(0.34, 0.27, 0.42) : vec3(0.0), vec3(1.0), lit) * LIGHT_COLOR / PI;
	if (kind > 0.5 && kind < 1.5) {
		vec3 h = normalize(LIGHT + VIEW);
		DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(0.955, 0.970, dot(NORMAL, h)) * lit * 0.55 / PI;
	}
}
