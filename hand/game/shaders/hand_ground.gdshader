// 草の台地と、真ん中の古い石の円(金の線が入る)。トゥーン陰影
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec3 grass_a : source_color = vec3(0.20, 0.24, 0.13);
uniform vec3 grass_b : source_color = vec3(0.47, 0.45, 0.20);
uniform vec3 stone_a : source_color = vec3(0.46, 0.41, 0.39);
uniform vec3 stone_b : source_color = vec3(0.54, 0.48, 0.43);
uniform vec3 joint : source_color = vec3(0.30, 0.25, 0.27);
uniform vec3 gold : source_color = vec3(0.95, 0.72, 0.30);
uniform float plaza_r = 16.0;
uniform float gold_k = 1.0;
uniform float path_k = 0.0;    // 村を南北に抜ける土の道
uniform float path_amp = 0.6;    // 道の曲がり
uniform float path_freq = 0.35;
uniform float path_w = 1.35;
varying vec3 wp;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wp.xz;
	float r = length(p);
	// 草: 大きなむらを2段に切る + 細かい筆の跡
	float n = vn(p * 0.12) * 0.6 + vn(p * 0.5) * 0.3 + vn(p * vec2(3.0, 0.8)) * 0.1;
	vec3 g = mix(grass_a, grass_b, step(0.52, n) * 0.7 + step(0.68, n) * 0.3);
	// 石畳: 同心円の帯 × 角度で切った石
	float ring_w = 1.05;
	float ri = floor(r / ring_w);
	float ang = atan(p.y, p.x);
	float cnt = max(6.0, floor(ri * 9.0 + 6.0));
	float ai = floor((ang / 6.2832 + 0.5) * cnt + h21(vec2(ri, 3.0)) * 0.5);
	float fr = fract(r / ring_w);
	float fa = fract((ang / 6.2832 + 0.5) * cnt + h21(vec2(ri, 3.0)) * 0.5);
	float edge = min(min(fr, 1.0 - fr) * ring_w, min(fa, 1.0 - fa) * 6.2832 * max(r, 0.5) / cnt);
	float id = h21(vec2(ri, ai));
	vec3 s = mix(stone_a, stone_b, id);
	s *= 0.92 + 0.12 * vn(p * 2.0);
	s = mix(joint, s, smoothstep(0.015, 0.04, edge));
	// 欠けた石からは草がのぞく
	float worn = step(0.82, id) * step(0.5, vn(p * 0.9)) + smoothstep(plaza_r - 3.0, plaza_r + 1.0, r + vn(p * 0.4) * 4.0);
	if (path_k > 0.0) {
		float pd = abs(p.x - sin(p.y * path_freq) * path_amp) + (vn(p * 1.3) - 0.5) * 0.9;
		vec3 dirt = mix(vec3(0.44, 0.31, 0.19), vec3(0.53, 0.39, 0.24), step(0.5, vn(p * vec2(2.2, 0.7))));
		dirt = mix(dirt, vec3(0.62, 0.52, 0.40), step(0.8, vn(p * 6.0)));
		g = mix(g, dirt, (1.0 - smoothstep(path_w, path_w + 0.15, pd)) * path_k);
	}
	vec3 col = mix(s, g, clamp(worn, 0.0, 1.0));
	// 金の線: 中心の円と、外周の輪
	float gl = 1.0 - smoothstep(0.03, 0.08, abs(r - 4.0));
	gl = max(gl, 1.0 - smoothstep(0.04, 0.1, abs(r - (plaza_r - 3.2))));
	gl *= gold_k;
	col = mix(col, gold, gl * 0.85);
	ALBEDO = col;
	EMISSION = gold * gl * 0.35;
	ROUGHNESS = 1.0;
}
