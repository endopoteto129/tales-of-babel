// 前髪に隠れた眉とまつげを、髪ごしにうっすら見せる（セル画の描き方）。輪郭線の次のパスで、顔だけを描く
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, blend_mix;
uniform sampler2D lash_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float eye_top = 130.0;
uniform bool eyekit = false;   // まつげと眉の絵が、目のまわりだけの細かい絵（x −80..80、z 60..130）
uniform float eye_v = 0.52;
uniform float strength = 0.42;
uniform float reach = 0.075;   // 顔からこの距離(m)より手前にある物には隠れる（手や武器は透けない）
instance uniform int face_id : instance_index(0) = 0;
instance uniform vec3 head_up : instance_index(1) = vec3(0.0, 1.0, 0.0);
instance uniform vec3 head_fwd : instance_index(2) = vec3(0.0, 0.0, 1.0);
varying vec3 vh;
#include "res://shaders/see_through.gdshaderinc"
uniform float face_turn = 0.0;   // 斜めから見たとき、奥の目が細くつぶれるぶんを横へ戻す割合
vec3 level_face(vec3 v, float rec, vec3 cam) {
	vec3 d = normalize(cam - v);
	float up = clamp(dot(d, head_up), -0.62, 0.62);
	vec3 rt = cross(head_up, head_fwd);
	float tn = dot(d, rt), fw = max(dot(d, head_fwd), 0.0);
	v -= rt * (face_turn * rec * tn * smoothstep(0.1, 0.5, fw) / max(fw, 0.6));
	return v - head_up * (0.8 * rec * up * max(dot(d, head_fwd), 0.0) / (1.0 - up * up));
}
void vertex() {
	if (UV2.y > 1.5 && UV2.y < 2.5) {
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz, dv = normalize(cam - VERTEX);
		vh = vec3(dot(dv, cross(head_up, head_fwd)), dot(dv, head_up), dot(dv, head_fwd));
		VERTEX = level_face(VERTEX, (face_turn > 0.0 ? UV2.x * (1.0 - smoothstep(0.57, 0.70, UV.y)) : UV2.x), cam);
		VERTEX += normalize(cam - VERTEX) * reach;   // 視線に沿って手前へ出すので、画面上の位置は変わらない
	} else VERTEX = vec3(0.0, 0.5, 0.0);
}
void fragment() {
	vec2 fu = clamp(UV + vec2(vh.x / 200.0, -vh.y * 0.35 / 320.0) / max(vh.z, 0.45) * 2.2, vec2(0.01), vec2(0.99));
	if (eyekit) fu = clamp(UV, vec2(0.01), vec2(0.99));
	fu.y -= (fu.y - eye_v) * exp(-pow((fu.y - eye_v) / 0.075, 2.0)) * min(vh.y * vh.y * 1.6, 0.34);
	vec4 la;
	if (eyekit) {
		vec2 e = vec2((fu.x * 200.0 - 20.0) / 160.0, (fu.y * 320.0 - 260.0 + eye_top) / 70.0);
		la = texture(lash_tex, (clamp(e, vec2(0.004), vec2(0.996)) + vec2(float(face_id % 4), float(face_id / 4))) / vec2(4.0, 2.0));
		if (e.x < 0.004 || e.x > 0.996 || e.y < 0.004 || e.y > 0.996) la.a = 0.0;
	} else la = texture(lash_tex, (fu + vec2(float(face_id % 4), float(face_id / 4))) / vec2(4.0, 2.0));
	ALBEDO = la.rgb * 0.8;
	ALPHA = la.a * strength * smoothstep(0.15, 0.45, vh.z) * see_density(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX);
}
