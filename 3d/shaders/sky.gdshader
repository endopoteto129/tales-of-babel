// 空：天頂の青→地平の霞→地面側のくすみ。ゆっくり流れる雲と、太陽のまわりの光の暈
shader_type sky;

uniform vec3 top_col : source_color = vec3(0.11, 0.29, 0.72);
uniform vec3 mid_col : source_color = vec3(0.33, 0.56, 0.93);
uniform vec3 horizon_col : source_color = vec3(0.96, 0.86, 0.72);
uniform vec3 ground_col : source_color = vec3(0.42, 0.47, 0.5);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.9, 0.74);
uniform vec3 cloud_shade : source_color = vec3(0.6, 0.6, 0.8);
uniform float cloud_cover = 0.56;
// 手描きの空のパノラマ（コンセプトアートと同じ画風。塔の内壁・浮かぶ石柱・雲）
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform float use_pano = 0.0;
uniform float pano_gain = 1.0;   // トーンマップで沈む分の補正
uniform float pano_turn = 0.0;   // 継ぎ目を見せない向きへ回す（0〜1）

// 整数の計算で乱数を作る。sin を使う式はGPUによって隣のマスと値がずれ、地面に四角い境目が出る
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 c = mix(horizon_col, mid_col, smoothstep(0.0, 0.25, y));
	c = mix(c, top_col, smoothstep(0.2, 0.9, y));
	if (y < 0.0) {
		c = mix(horizon_col, ground_col, smoothstep(0.0, 0.25, -y));
	}
	vec3 sun = LIGHT0_DIRECTION;
	float sd = max(dot(d, sun), 0.0);
	// 雲（上空の平面に投影）
	if (y > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 uv = d.xz / (y + 0.12) * 0.9 + vec2(TIME * 0.004, TIME * 0.002);
		float n = fbm(uv * 1.3);
		float m = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.28, n);
		float thick = fbm(uv * 2.6 + 3.0);
		// 積雲らしく：上側が明るく、底が青灰に締まる。縁は太陽側で白く光る
		float lit = clamp(smoothstep(0.3, 0.75, thick) * 0.8 + (n - (1.0 - cloud_cover)) * 1.6 + pow(sd, 6.0) * 0.5, 0.0, 1.0);
		vec3 cc = mix(cloud_shade * 0.9, cloud_lit * 1.08, lit);
		c = mix(c, cc, m * smoothstep(0.0, 0.12, y) * 0.92);
	} else if (y > 0.0) {
		vec2 uv = d.xz / (y + 0.12) * 0.9;
		c = mix(c, cloud_lit * 0.9, smoothstep(0.5, 0.8, fbm(uv * 1.3)) * 0.5);
	}
	// 太陽の暈と本体
	c += LIGHT0_COLOR * (pow(sd, 8.0) * 0.25 + pow(sd, 64.0) * 0.6) * LIGHT0_ENERGY * 0.6;
	c += LIGHT0_COLOR * smoothstep(0.9993, 0.9997, sd) * 6.0;
	if (use_pano > 0.5) {
		float u = fract(atan(d.x, -d.z) / TAU + 0.5 + pano_turn);
		// 戦闘と探索の画面には地平から20度ほどしか空が入らない。紺の空と雲をそこまで引き下ろし、金色は地平の帯だけに残す
		float el = clamp(1.0 - acos(clamp(y, -1.0, 1.0)) / PI * 2.0, 0.0, 1.0);
		float v = y > 0.0 ? 0.55 - 0.55 * pow(el, 0.6) : min(acos(clamp(y, -1.0, 1.0)) / PI + 0.05, 1.0);
		vec3 pc = textureLod(pano, vec2(u, v), 0.0).rgb;
		pc += LIGHT0_COLOR * pow(sd, 32.0) * 0.15 * LIGHT0_ENERGY;
		float pl = dot(pc, vec3(0.2126, 0.7152, 0.0722));
		c = max(mix(vec3(pl), pc, 1.0 + (pano_gain - 1.0) * 0.7), vec3(0.0)) * pano_gain;
	}
	COLOR = c;
}
