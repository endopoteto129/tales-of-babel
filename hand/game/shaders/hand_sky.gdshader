// テイルズオブハンドの空: 紺の夜空から夕焼けの地平へ。色を絞ったセル調の雲と、空の赤いひび
shader_type sky;

uniform vec3 top_col : source_color = vec3(0.07, 0.08, 0.22);
uniform vec3 mid_col : source_color = vec3(0.22, 0.17, 0.36);
uniform vec3 hor_col : source_color = vec3(0.95, 0.62, 0.36);
uniform vec3 cloud_lit : source_color = vec3(0.98, 0.88, 0.70);
uniform vec3 cloud_dark : source_color = vec3(0.30, 0.22, 0.42);
uniform vec3 cloud_red : source_color = vec3(0.62, 0.12, 0.20);
uniform vec3 sun_dir = vec3(-0.55, 0.12, -0.83);
uniform float crack_k = 1.0;   // 空のひびの強さ(村の朝は0)
uniform float red_k = 1.0;     // 雲の赤み
uniform float below_k = 0.55;  // 地平線の下の明るさ(霧の町は1)

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0; float a = 0.5;
	for (int i = 0; i < 3; i++) { s += a * vn(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return s;
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 col = mix(hor_col, mid_col, smoothstep(0.0, 0.22, y));
	col = mix(col, top_col, smoothstep(0.18, 0.7, y));
	if (y < 0.0) col = mix(hor_col * below_k, vec3(0.10, 0.09, 0.2), smoothstep(0.0, -0.25, y) * (below_k > 0.9 ? 0.0 : 1.0));
	// 太陽
	float sd = dot(d, normalize(sun_dir));
	col += vec3(1.0, 0.75, 0.45) * smoothstep(0.9975, 0.9985, sd) * 0.8;
	col += hor_col * pow(max(sd, 0.0), 24.0) * 0.3;
	// 雲: 天球を平面に投影してノイズを段で切る
	if (y > 0.02) {
		vec2 uv = d.xz / (y + 0.12) * 1.3 + vec2(TIME * 0.004, 0.0);
		float n = fbm(uv * 1.4);
		float band = smoothstep(0.02, 0.35, y) * (1.0 - smoothstep(0.55, 0.95, y) * 0.6);
		float aa = fwidth(n) * 1.5 + 0.004;
		float c = smoothstep(0.56 - aa, 0.56 + aa, n) * band;
		float n2 = fbm(uv * 1.4 + vec2(0.06, -0.08));
		float lit = smoothstep(0.63 - aa, 0.63 + aa, n2);
		vec3 cc = mix(cloud_dark, cloud_lit, lit * (0.4 + 0.6 * max(sd, 0.0) + 0.3));
		cc = mix(cc, cloud_red, smoothstep(0.55, 0.65, vn(uv * 0.5 + 3.0)) * (1.0 - lit) * 0.7 * red_k);
		col = mix(col, cc, c);
		// 星
		float st = step(0.997, h21(floor(d.xz / (y + 0.3) * 160.0))) * smoothstep(0.35, 0.7, y) * (1.0 - c);
		col += vec3(st) * 0.8 * (1.0 - smoothstep(0.12, 0.4, top_col.b));   // 昼の空には出さない
	}
	// 空のひび(ノクス王の門)
	if (y > 0.25 && crack_k > 0.001) {
		vec2 q = d.xz / (y + 0.05);
		q += vec2(0.0, 0.9);
		float w = abs(q.y + 0.35 * sin(q.x * 3.1) + 0.12 * sin(q.x * 11.0) + 0.05 * sin(q.x * 27.0));
		float crack = (1.0 - smoothstep(0.0, 0.025, w)) * smoothstep(1.8, 0.3, abs(q.x));
		col = mix(col, vec3(0.9, 0.12, 0.22), crack * crack_k);
		col += vec3(0.5, 0.03, 0.1) * (1.0 - smoothstep(0.0, 0.18, w)) * smoothstep(1.8, 0.3, abs(q.x)) * 0.5 * crack_k;
	}
	COLOR = col;
}
