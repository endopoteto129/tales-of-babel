// 自作キャラ用の輪郭線。太さは頂点色A
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 color : source_color = vec4(0.055, 0.04, 0.075, 1.0);
uniform float edge = 0.0;   // 大きな暗い敵の前で、体のまわりを明るい線で縁どる強さ
uniform float width = 0.0042;   // A=1（元の太さ2倍ぶん）のときの押し出し(m)

uniform vec4 skin_line : source_color = vec4(0.36, 0.13, 0.10, 1.0);   // 肌の輪郭は黒でなく焦げ茶にして、顔をやわらかく見せる
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float hair_tint = 0.0;   // 0より大きいと、髪の線を黒でなく髪色を濃くした色で引く（値=髪色に掛ける明るさ）
varying flat float skin;
varying flat float hair;
#include "res://shaders/see_through.gdshaderinc"
#include "res://shaders/gone.gdshaderinc"
instance uniform vec3 head_up : instance_index(1) = vec3(0.0, 1.0, 0.0);
instance uniform vec3 head_fwd : instance_index(2) = vec3(0.0, 0.0, 1.0);
uniform float face_level = 0.8;   // 上や下から見たとき、顔の丸みで目がつり上がる（たれる）ぶんを戻す割合
// 顔の頂点を頭の上下へずらす量。rec=その高さの顔の正面からどれだけ奥へ引っ込んでいるか(m)
uniform float face_turn = 0.0;   // 斜めから見たとき、奥の目が細くつぶれるぶんを横へ戻す割合
vec3 level_face(vec3 v, float rec, vec3 cam) {
	vec3 d = normalize(cam - v);
	float up = clamp(dot(d, head_up), -0.62, 0.62);
	vec3 rt = cross(head_up, head_fwd);
	float tn = dot(d, rt), fw = max(dot(d, head_fwd), 0.0);
	v -= rt * (face_turn * rec * tn * smoothstep(0.1, 0.5, fw) / max(fw, 0.6));
	return v - head_up * (face_level * rec * up * max(dot(d, head_fwd), 0.0) / (1.0 - up * up));
}
void vertex() {
	if (UV2.y > 1.5 && UV2.y < 2.5) VERTEX = level_face(VERTEX, (face_turn > 0.0 ? UV2.x * (1.0 - smoothstep(0.57, 0.70, UV.y)) : UV2.x), (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	skin = step(0.7, UV2.y) * step(UV2.y, 2.5);
	hair = step(0.3, UV2.y) * step(UV2.y, 0.7) * step(0.001, hair_tint);
	float d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += NORMAL * width * (1.0 + edge * 1.3) * COLOR.a * clamp(d / 3.0, 0.6, 2.6);
	if (UV2.y > 0.05 && UV2.y < 0.3) {   // 揺れる薄い布：線を1.5cm奥へ下げ、折り重なったひだの中に黒い面が出ないようにする
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX += normalize(VERTEX - cam) * 0.015;
	}
	if (hair > 0.5) {   // 髪は線を6mm奥へ下げ、房どうしがめり込む所に黒い切れ端が出ないようにする。外側の輪郭は残る
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX += normalize(VERTEX - cam) * 0.006;
	}
	if (UV2.y > 1.5 && UV2.y < 2.5) {   // 顔も8mm奥へ下げ、あごや頬の面に線の点々が透けて出ないようにする
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		VERTEX += normalize(VERTEX - cam) * 0.008;
	}
	if (COLOR.a < 0.02 || UV2.y > 2.6 && UV2.y < 2.8) VERTEX = vec3(0.0, 0.5, 0.0);   // 線の要らない部品は1点につぶす
}

void fragment() {
	if (gone > 0.0 && gone_left((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) < 0.03) discard;
	// カメラが大きな敵の中へ入ったとき、すぐ前の面を網目状に抜いて視界を残す（near_cut=0 で無効）
	if (near_cut > 0.0 || hole_on > 0.01) {
		if (see_density(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX) < 0.75) discard;   // 抜いた所は線も消す（体の裏側の線が網目から黒く見えるため）
	}
	vec3 c = mix(color.rgb, skin_line.rgb, skin);
	if (hair > 0.5) { vec3 h = texture(atlas, UV).rgb; c = mix(vec3(dot(h, vec3(0.33))), h, 1.35) * hair_tint + color.rgb * 0.5; }
	ALBEDO = max(c, vec3(0.0));
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.86, 0.62), edge);
}
