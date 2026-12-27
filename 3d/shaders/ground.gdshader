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
uniform vec4 spot_a = vec4(0.0);   // 踏み荒らした土の広場：x, z, 半径, 敷石の残る割合（半径0なら無し）
uniform vec4 spot_b = vec4(0.0);
uniform vec3 stone_gain = vec3(1.0); // ブラウザ版は露出が違うので、石の色だけ明るくして合わせる
uniform float flags = 1.0;      // 道に残る敷石の多さ（0で土だけ）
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


// 不ぞろいな敷石：いちばん近い石の番号と、石の縁までの距離を返す
vec4 flag_cell(vec2 q) {
	vec2 ip = floor(q), fp = fract(q);
	vec2 mg = vec2(0.0), mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + 0.5 + 0.36 * (vec2(hash(ip + g), hash(ip + g + 57.0)) * 2.0 - 1.0) - fp;
		float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = mg + vec2(float(i), float(j));
		vec2 r = g + 0.5 + 0.36 * (vec2(hash(ip + g), hash(ip + g + 57.0)) * 2.0 - 1.0) - fp;
		if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return vec4(ip + mg, md, mr.x + mr.y * 1.7);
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
	float ra = (1.0 - smoothstep(spot_a.z * 0.75, spot_a.z * 1.25, distance(wpos.xz, spot_a.xy) + en * 2.5)) * step(0.01, spot_a.z);
	float rb = (1.0 - smoothstep(spot_b.z * 0.75, spot_b.z * 1.25, distance(wpos.xz, spot_b.xy) + en * 2.5)) * step(0.01, spot_b.z);
	pathv = max(pathv, max(ra, rb));
	float spot_keep = min(mix(1.0, spot_a.w, step(0.3, ra)), mix(1.0, spot_b.w, step(0.3, rb)));
	float p = smoothstep(0.35, 0.7, pathv + (pn - 0.5) * 0.35);
	float mott = noise(wpos.xz * 0.6) * 0.6 + noise(wpos.xz * 3.1) * 0.4;
	vec3 dirt = path_col.rgb * (0.82 + mott * 0.3);
	dirt = mix(dirt, g * 0.9, smoothstep(0.55, 0.85, noise(wpos.xz * 2.3)) * (1.0 - pathv) * 0.8);
	if (use_paint > 0.5) {
		// 2つの縮尺は、にじませずに場所で切り替える（重ねると絵がぼやける）
		float sw = step(0.5, noise(wpos.xz * 0.16) + (pn - 0.5) * 0.25);
		vec3 gt = mix(texture(grass_tex, wpos.xz / 3.3).rgb, texture(grass_tex, wpos.zx / 4.2 + 0.37).rgb, sw);
		// 草地の大きな色の面：日なたの黄緑と、沈んだ緑の2段
		float gp = smoothstep(0.49, 0.52, noise(wpos.xz * 0.11 + 4.0) + (noise(wpos.xz * 1.1) - 0.5) * 0.22);
		g = gt * mix(vec3(0.84, 0.90, 0.92), vec3(1.02, 1.00, 0.88), gp);
		vec3 dt = mix(texture(path_tex, wpos.xz / 4.0).rgb, texture(path_tex, wpos.zx / 5.2 + 0.61).rgb, sw);
		// 絵の土は濃淡3色の斑で、広い所では迷彩柄に見える。斑だけ差を縮め、小石と草の株はそのまま残す
		vec3 soil = OUTPUT_IS_SRGB ? vec3(0.735, 0.49, 0.25) : vec3(0.50, 0.205, 0.052);   // ブラウザ版は色の値がsRGBのまま届く
		dt = mix(mix(soil, dt, 0.34), dt, smoothstep(0.26, 0.36, distance(dt, soil)));
		// 風と足に掃かれた細い筋
		float sweep = noise(vec2(wpos.x * 0.45 + wpos.z * 0.12, wpos.z * 3.4 - wpos.x * 0.9) + (pn - 0.5) * 0.5);
		dt *= mix(1.0, 0.93, step(0.70, sweep) * step(0.45, noise(wpos.xz * 0.33 + 21.0)));
		dt = mix(dt, dot(dt, vec3(0.3, 0.59, 0.11)) * vec3(1.32, 1.12, 0.86), 0.55);   // 赤土の鮮やかさを抑え、画風Cのクリーム色の道へ
		dirt = dt * mix(0.90, 1.04, gp);
		if (OUTPUT_IS_SRGB) { dirt *= vec3(0.93, 1.02, 1.24); }   // ブラウザ版は土の橙が強く出て敷石と見分けにくいので、PC版の色へ寄せる
		// 古い敷石：道の芯ほど多く残り、縁では草に埋もれる
		vec2 fq = wpos.xz * vec2(0.98, 1.22) + (vec2(noise(wpos.xz * 1.6), noise(wpos.zx * 1.6 + 5.0)) - 0.5) * 0.20;
		vec4 fc = flag_cell(fq);
		float fe = fc.z + (noise(wpos.xz * 6.0) - 0.5) * 0.035;
		float keep = hash(fc.xy + 23.0) + (noise((fc.xy) * 0.31 + 2.0) - 0.5) * 0.9;
		float stone = step(1.0 - 0.72 * flags * spot_keep * smoothstep(0.45, 0.95, pathv), keep) * (1.0 - pave);
		float px = fwidth(fc.z) + 0.004;
		float top = smoothstep(0.045, 0.045 + px, fe);
		float gap2 = smoothstep(0.012, 0.012 + px, fe);
		vec3 sc = mix(vec3(0.46, 0.355, 0.235), vec3(0.63, 0.47, 0.28), hash(fc.xy + 5.0));
		sc *= mix(0.88, 1.0, step(0.42, noise(wpos.xz * vec2(1.3, 2.6) + fc.xy * 3.0)));   // 石の上の平らな影の面
		float ck2 = abs(fc.w * 0.6 + (noise(wpos.xz * 2.4) - 0.5) * 0.34);
		sc *= 1.0 - 0.34 * step(hash(fc.xy + 71.0), 0.38) * (1.0 - smoothstep(0.008, 0.008 + px * 2.0, ck2));
		vec3 side = vec3(0.27, 0.19, 0.15);
		// 目地：ところどころ草が生え、残りは土
		vec3 joint = mix(vec3(0.17, 0.12, 0.11), g * 0.6, step(0.52, noise(wpos.xz * 0.9 + 13.0)));
		vec3 st = mix(mix(joint, side, gap2), sc, top) * stone_gain;
		dirt = mix(dirt, st, stone);
		// 巨獣の爪あと：3本ひと組の、先細りの深い溝（寝床だけ）
		vec2 cq = wpos.xz / 3.4;
		vec2 ci = floor(cq);
		float ca = 0.6 + (hash(ci + 3.0) - 0.5) * 2.2;
		vec2 cp = (fract(cq) - 0.5) * 3.4;
		cp = vec2(cp.x * cos(ca) + cp.y * sin(ca), cp.y * cos(ca) - cp.x * sin(ca));
		cp.y += cp.x * cp.x * 0.16;
		float cl = abs(cp.y) < 0.66 ? abs(fract(cp.y / 0.44 + 0.5) - 0.5) * 0.44 : 1.0;
		float cw = 0.085 * (1.0 - smoothstep(0.3, 1.25, abs(cp.x + 0.2)));
		float claw = step(cl, cw) * step(0.35, hash(ci + 9.0)) * step(0.5, rb) * (1.0 - stone);   // 敷石の上には付けない
		dirt = mix(dirt, vec3(0.15, 0.10, 0.085), claw);
		// 縁の草：土の上に草の面がくっきり食い込む
		float over = pathv + (noise(wpos.xz * 1.1) - 0.5) * 0.35 + (noise(wpos.xz * 5.0) - 0.5) * 0.18;
		// 広場の中にも、踏み残された草の島を少し
		over -= 0.9 * step(0.76, noise(wpos.xz * 0.42 + 7.0) + (noise(wpos.xz * 4.0) - 0.5) * 0.16) * max(max(ra, rb), 1.0 - use_trail) * (1.0 - pave);
		p = smoothstep(0.50, 0.54, over);
		g *= mix(1.0, 0.80, smoothstep(0.34, 0.50, over) * (1.0 - p));   // 境目の草の影
	}
	if (pave > 0.5) {
		// 古い石畳：段ごとに半分ずらした敷石。ところどころ欠けて土がのぞく
		vec2 q = wpos.xz / vec2(1.5, 1.0);
		q.x += 0.5 * mod(floor(q.y), 2.0) + (hash(vec2(floor(q.y), 7.0)) - 0.5) * 0.3;
		vec2 id = floor(q), f = (fract(q) - 0.5) * vec2(1.5, 1.0);
		vec2 e = vec2(0.75, 0.5) - abs(f) + (noise(wpos.xz * 4.0) - 0.5) * 0.08;
		float gap = min(e.x, e.y);
		float have = step(0.14, hash(id + 31.0)) * smoothstep(0.02, 0.05, gap);
		vec3 slab = mix(vec3(0.40, 0.31, 0.22), vec3(0.56, 0.43, 0.27), hash(id)) * stone_gain;
		slab *= mix(0.86, 1.0, step(0.42, noise(wpos.xz * vec2(1.3, 2.6) + id * 3.0)));   // 平らな影の面
		// ひび：石ごとに向きの違う細い線
		float ck = abs(dot(f, vec2(cos(hash(id + 3.0) * 6.28), sin(hash(id + 3.0) * 6.28))) + (noise(wpos.xz * 3.0) - 0.5) * 0.5);
		slab *= 1.0 - 0.35 * step(hash(id + 17.0), 0.4) * (1.0 - smoothstep(0.012, 0.03, ck));
		slab = mix(slab, slab * vec3(0.72, 0.84, 0.6), step(0.66, noise(wpos.xz * 0.5 + 9.0) + (noise(wpos.xz * 3.0) - 0.5) * 0.25) * 0.7);   // 苔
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
		vec3 rx = texture(rock_tex, vec2(wpos.z, wpos.y) / 7.5).rgb;
		vec3 rz = texture(rock_tex, vec2(wpos.x, wpos.y) / 7.5).rgb;
		float bx = smoothstep(0.3, 0.7, abs(normalize(cross(dFdx(wpos), dFdy(wpos))).x));
		rock = mix(rz, rx, step(0.5, bx));
		rock = mix(vec3(0.15, 0.11, 0.13), mix(vec3(0.36, 0.26, 0.17), vec3(0.54, 0.395, 0.225), smoothstep(0.62, 0.70, rock.g)), smoothstep(0.28, 0.40, rock.r)) * stone_gain;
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
	if (use_paint > 0.5) {
		// 草は岩の上へくっきり垂れ、境目の下に影を落とす
		float mid = (rock_hi + rock_lo) * 0.5 + 0.10;
		float lip = smoothstep(mid + 0.012, mid - 0.012, wn);
		col = mix(col, rock * mix(0.62, 1.0, smoothstep(mid - 0.02, mid - 0.07, wn)), lip);
	} else {
		col = mix(col, rock, smoothstep(rock_hi + 0.1, rock_lo - 0.06, wn));
	}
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
