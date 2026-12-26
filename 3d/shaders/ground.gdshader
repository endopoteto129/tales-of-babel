// 地面：ワールド座標のノイズで草の色むら、道は別色。トゥーン陰影
shader_type spatial;

uniform vec4 grass_a : source_color = vec4(0.24, 0.36, 0.16, 1.0);
uniform vec4 grass_b : source_color = vec4(0.42, 0.52, 0.22, 1.0);
uniform vec4 path_col : source_color = vec4(0.5, 0.43, 0.32, 1.0);
uniform vec4 shade : source_color = vec4(0.55, 0.6, 0.78, 1.0);
uniform vec4 rock_col : source_color = vec4(0.46, 0.43, 0.4, 1.0);
uniform vec4 bed_col : source_color = vec4(0.36, 0.33, 0.27, 1.0);
uniform sampler2D trail_mask : hint_default_black, filter_linear, repeat_disable;
uniform float use_trail = 0.0;
uniform float dirt_in = 4.0;    // 戦闘場の土の広場の半径（内側〜外側）
uniform float dirt_out = 8.0;
uniform float pave = 0.0;       // 1=土の広場を古い石畳にする
// 手描きテクスチャ（コンセプトアートの筆致）。2つの縮尺で重ねて繰り返しを目立たせない
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float use_paint = 0.0;
uniform float trail_half = 56.0;
// 岩肌になる斜面の向き（上向き成分）。フィールドの谷は草の斜面にしたいので低めにする
uniform float rock_hi = 0.82;
uniform float rock_lo = 0.62;
varying vec3 wpos;
varying float wup;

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


float cloud_shadow(vec2 xz, float t) {
	vec2 p = xz * 0.025 + vec2(t * 0.012, t * 0.006);
	float n = noise(p) * 0.65 + noise(p * 2.3) * 0.35;
	return mix(0.72, 1.0, smoothstep(0.38, 0.62, n));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wup = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	float n = noise(wpos.xz * 0.18) * 0.65 + noise(wpos.xz * 0.9) * 0.35;
	vec3 g = mix(grass_a.rgb, grass_b.rgb, smoothstep(0.3, 0.75, n));
	// 草の株のすき間が「草の根元」に見えるよう、細かい筋と黄緑の点を混ぜる
	float fine = noise(wpos.xz * vec2(9.0, 3.0)) * 0.5 + noise(wpos.xz * vec2(3.0, 11.0)) * 0.5;
	g *= 0.85 + fine * 0.3;
	float pn = noise(wpos.xz * 1.7);
	float en = noise(wpos.xz * 0.35) - 0.5;
	float pathv = 1.0 - smoothstep(dirt_in, dirt_out, length(wpos.xz) + en * 3.0);
	// フィールド：踏み固められた道の筋（マスクの縁を雑音で崩す）
	float tm = texture(trail_mask, (wpos.xz + trail_half) / (2.0 * trail_half)).r;
	pathv = mix(pathv, tm + en * 0.25 * tm, use_trail);
	float p = smoothstep(0.35, 0.7, pathv + (pn - 0.5) * 0.35);
	float mott = noise(wpos.xz * 0.6) * 0.6 + noise(wpos.xz * 3.1) * 0.4;
	vec3 dirt = path_col.rgb * (0.82 + mott * 0.3);
	dirt = mix(dirt, g * 0.9, smoothstep(0.55, 0.85, noise(wpos.xz * 2.3)) * (1.0 - pathv) * 0.8);
	if (use_paint > 0.5) {
		float mix2 = noise(wpos.xz * 0.07);
		vec3 gt = mix(texture(grass_tex, wpos.xz / 5.0).rgb, texture(grass_tex, wpos.xz / 13.0 + 0.37).rgb, 0.35 + mix2 * 0.3);
		g = gt * (0.88 + n * 0.24);
		vec3 dt = mix(texture(path_tex, wpos.xz / 4.0).rgb, texture(path_tex, wpos.xz / 11.0 + 0.61).rgb, 0.3);
		dt = mix(dt, dot(dt, vec3(0.3, 0.59, 0.11)) * vec3(1.32, 1.12, 0.86), 0.55);   // 赤土の鮮やかさを抑え、画風Cのクリーム色の道へ
		dirt = mix(dt * (0.92 + mott * 0.16), g * 0.95, smoothstep(0.6, 0.9, noise(wpos.xz * 2.3)) * (1.0 - pathv) * 0.6);
	}
	if (pave > 0.5) {
		// 古い石畳：段ごとに半分ずらした敷石。ところどころ欠けて土がのぞく
		vec2 q = wpos.xz / vec2(1.5, 1.0);
		q.x += 0.5 * mod(floor(q.y), 2.0) + (hash(vec2(floor(q.y), 7.0)) - 0.5) * 0.3;
		vec2 id = floor(q), f = (fract(q) - 0.5) * vec2(1.5, 1.0);
		vec2 e = vec2(0.75, 0.5) - abs(f) + (noise(wpos.xz * 4.0) - 0.5) * 0.08;
		float gap = min(e.x, e.y);
		float have = step(0.14, hash(id + 31.0)) * smoothstep(0.02, 0.05, gap);
		vec3 slab = vec3(0.43, 0.35, 0.25) * (0.78 + 0.34 * hash(id)) * (0.86 + 0.28 * mott);
		// ひび：石ごとに向きの違う細い線
		float ck = abs(dot(f, vec2(cos(hash(id + 3.0) * 6.28), sin(hash(id + 3.0) * 6.28))) + (noise(wpos.xz * 3.0) - 0.5) * 0.5);
		slab *= 1.0 - 0.35 * step(hash(id + 17.0), 0.4) * (1.0 - smoothstep(0.012, 0.03, ck));
		slab = mix(slab, slab * vec3(0.72, 0.84, 0.6), smoothstep(0.6, 0.85, noise(wpos.xz * 0.5 + 9.0)) * 0.7);   // 苔
		slab *= mix(1.16, 1.0, smoothstep(0.05, 0.11, gap));    // 角の明るい縁
		dirt = mix(dirt * 0.62, slab, have);
	}
	vec3 col = mix(g, dirt, p);
	// 起伏のあるフィールド用：急な斜面は岩肌（横縞の地層）、水の下は川底の砂利
	float strata = noise(vec2(wpos.x * 0.4 + wpos.z * 0.4, wpos.y * 3.5)) * 0.5 + noise(wpos.xz * 1.3) * 0.5;
	vec3 rock = rock_col.rgb * (0.78 + strata * 0.4);
	// 岩肌の色むら：大きな斑と苔の緑をまぜる（一色の壁に見せない）
	rock *= mix(0.82, 1.12, noise(wpos.xz * 0.22 + vec2(wpos.y * 0.35)));
	rock = mix(rock, g * 0.75, smoothstep(0.62, 0.8, noise(wpos.xz * 0.7 + 11.0)) * 0.55);
	if (use_paint > 0.5) {
		// 斜面は横から貼る（x と z のどちらに向いているかで切り替え）
		vec3 rx = texture(rock_tex, vec2(wpos.z, wpos.y) / 4.0).rgb;
		vec3 rz = texture(rock_tex, vec2(wpos.x, wpos.y) / 4.0).rgb;
		float bx = smoothstep(0.3, 0.7, abs(normalize(cross(dFdx(wpos), dFdy(wpos))).x));
		rock = mix(rz, rx, bx) * (0.9 + strata * 0.2);
	}
	// 岩棚：高さ0.7mごとの段に、上面は明るく下端は暗い帯（地層の段差に見せる）
	float ly = wpos.y * 1.45 + noise(wpos.xz * 0.5) * 0.6;
	float lf = fract(ly);
	rock *= mix(0.93, 1.02, smoothstep(0.0, 0.5, lf));   // 段の帯はごく弱く（階段に見えないように）
	// 割れ目：縦の細い暗線
	float crack = smoothstep(0.93, 0.98, noise(vec2((wpos.x - wpos.z) * 2.2, wpos.y * 0.6)));
	rock *= 1.0 - crack * 0.35;
	// 岩肌と草の境目は頂点の法線で決まるため、三角形の並びに沿ってギザギザ（階段状）になる。雑音で崩して広くぼかす
	float wn = wup + (noise(wpos.xz * 0.9) - 0.5) * 0.2 + (noise(wpos.xz * 3.7) - 0.5) * 0.08;
	col = mix(col, rock, smoothstep(rock_hi + 0.1, rock_lo - 0.06, wn));
	// 水際の湿った土：水面(-0.55)のすぐ上を暗く沈ませ、白い線だけの岸にしない
	col *= mix(0.68, 1.0, smoothstep(-0.55, -0.05, wpos.y + (noise(wpos.xz * 1.9) - 0.5) * 0.12));
	vec3 bed = bed_col.rgb * (0.8 + mott * 0.35);
	col = mix(col, bed, smoothstep(-0.15, -0.45, wpos.y));
	ALBEDO = col * cloud_shadow(wpos.xz, TIME);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(0.05, 0.2, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shade.rgb, vec3(1.0), lit) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);   // 点光源は影色の底上げも距離で消す（範囲の端で四角く切れないように）
}
