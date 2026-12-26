// 大きな敵が操作キャラを隠すとき、キャラの周りだけ丸く網目状に抜く（体全体は透かさない）。
// near_cut：カメラが体の中へ入ったとき、すぐ前の面も抜く（0で無効）
uniform float near_cut = 0.0;
uniform vec3 hole_pos;            // 操作キャラの胸（ワールド座標）
uniform float hole_on = 0.0;      // 0〜1

// 残す濃さ。v=カメラ空間の位置
float see_density(vec3 v, mat4 view, mat4 proj) {
	float nd = 1.0;
	if (near_cut > 0.0) nd = smoothstep(near_cut * 0.5, near_cut, -v.z);
	if (hole_on > 0.01 && proj[3][3] < 0.5) {   // 影の描画（平行投影）では抜かない
		vec3 p = (view * vec4(hole_pos, 1.0)).xyz;
		float d = length(cross(normalize(v), p));                 // 視線とキャラの距離
		float front = smoothstep(0.1, 0.6, v.z - p.z);            // キャラより手前の面だけ
		nd = min(nd, 1.0 - 0.8 * hole_on * front * (1.0 - smoothstep(0.95, 1.6, d)));
	}
	return nd;
}
bool see_cut(float nd, vec2 frag) {
	vec2 bp = mod(floor(frag), 2.0);   // 2x2の規則的な網目：半分透かすとき市松になり、ざらつかない
	return nd < (bp.x == bp.y ? 0.125 : 0.625) + bp.y * 0.25;
}
