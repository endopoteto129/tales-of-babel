// 戦闘エフェクト（画風C）：ぼかした光ではなく、縁・色・芯の3段に割った平らな形を描く。
// 消える時は薄くならず、外側から削れて細くなる（alpha が下がるほど形が減る）
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float alpha = 1.0;
uniform int shape = 1;    // 1=煙の玉 2=輪 3=噴き上がる帯 4=斬撃の三日月 5=稲妻 7=地をはう衝撃波 8=当たりの星形 9=両端のとがった筋 10=魔法陣 11=着地点を示す矢印の柱
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform float thick = 1.0;   // 輪の太さ（大きな輪ほど細くする）
const vec3 INK = vec3(0.045, 0.04, 0.13);
const vec3 CREAM = vec3(1.0, 0.95, 0.80);

float hash(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }
float cut(float v) { float w = fwidth(v) + 1e-4; return clamp(v / w + 0.5, 0.0, 1.0); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float e = 1.0 - alpha;   // 削れ具合
	float v = 0.0;           // 形の内側で正、縁で0
	float core_at = 0.45;    // ここより内側は生成り色
	float ink_w = 0.07;
	if (shape == 1) {
		// 土煙：大きさの違う丸を4つ重ねた、こんもりした雲。小さくなる時も丸どうしは離さない（泡に見せない）
		v = -9.0;
		for (int i = 0; i < 4; i++) {
			float h = hash(float(i) + floor(seed * 60.0));
			float q = 1.5708 * (float(i) + h * 0.7) + seed * 6.0;
			vec2 o = vec2(cos(q), sin(q) * 0.75) * (0.34 + 0.12 * h) * (0.25 + 0.75 * alpha);
			v = max(v, (0.40 + 0.16 * h) * alpha - length(p - o));
		}
	} else if (shape == 2) {
		float wd = 0.14 * alpha * thick;
		v = (wd - abs(r - 0.99 + 0.13 * thick)) * 4.0 / thick;
		v -= step(1.02 - e * 0.6, n1(ang * 5.0 + seed * 9.0)) * 9.0;   // 弧ごとに切れて消える
		core_at = 0.22 * alpha; ink_w = 0.06 * alpha;
	} else if (shape == 3) {
		// 噴き上がる帯：上端がとがった数本の刃
		float k = UV.x * 5.0;
		float id = floor(k);
		float x = abs(fract(k) - 0.5) * 2.0;
		float h = 1.0 - UV.y;
		float top = 0.55 + 0.45 * hash(id + floor(seed * 50.0));
		v = (1.0 - h / top) * 1.1 - x * 0.55 - e * 1.1;
		core_at = 0.42; ink_w = 0.07 * alpha * step(0.25, alpha);
	} else if (shape == 4) {
		// 三日月：振り終わりが太く、しっぽへ向かって細くなり、筋に割れる
		float t = clamp((UV.x - progress + 1.0), 0.0, 1.0);
		float th = pow(t, 0.7) * (1.0 - smoothstep(0.86, 1.0, t) * 0.95);
		float tip = min(smoothstep(0.0, 0.12, UV.x), smoothstep(1.0, 0.94, UV.x) * 0.999 + 0.001);
		float q = abs(UV.y - 0.55) * 1.9;
		v = th * tip - q - (1.0 - t) * 0.30 * n1(UV.y * 16.0 + seed * 20.0);
		if (UV.x > progress) { discard; }   // 刃がまだ通っていない所
		core_at = 0.40; ink_w = min(0.09, th * tip * 0.22);
	} else if (shape == 5) {
		v = 1.0 - abs(p.x) - e;
		core_at = 0.45; ink_w = 0.14;
	} else if (shape == 7) {
		float x = p.x;
		float h = 1.0 - UV.y;
		// 前へ倒れた刃が並ぶ波（なだらかな山に見せない）
		float k = x * 3.0 + h * 0.9 + 20.0 - TIME * 5.0;
		float teeth = 0.38 + 0.62 * (1.0 - fract(k)) * (0.7 + 0.3 * hash(floor(k)));
		v = (1.0 - x * x) * teeth - h * 0.9 - e;
		core_at = 0.45; ink_w = 0.08;
	} else if (shape == 8) {
		// 星形：長短のとげ
		float k = (ang / 6.28318 + 0.5) * 9.0 + seed * 9.0;
		float id = mod(floor(k), 9.0);
		float s = abs(fract(k) - 0.5) * 2.0;
		float len = 0.55 + 0.45 * hash(id + floor(seed * 40.0));
		float edge = mix(len, 0.24, pow(s, 0.55));
		v = (edge - r) * 1.6 - e * 0.55;
		// 中心から抜ける
		v = min(v, (r - (e - 0.35) * 1.3) * 3.0);
		core_at = 0.22; ink_w = 0.07;
	} else if (shape == 9) {
		v = 1.0 - abs(p.y) - abs(p.x) - e * 0.8;
		core_at = 0.35; ink_w = 0.10;
	} else if (shape == 10) {
		// 魔法陣：二重の輪、塔の階のような目盛り、回る星
		float a1 = 0.040 - abs(r - 0.95);
		float a2 = 0.022 - abs(r - 0.78);
		float tick = (abs(r - 0.865) < 0.055) ? (0.10 - abs(fract(ang / 6.28318 * 28.0) - 0.5)) * 0.2 : -1.0;
		float tri = -1.0;
		for (int i = 0; i < 2; i++) {
			float ro = float(i) * 3.14159;
			float d = -9.0;
			for (int j = 0; j < 3; j++) { float q = ro + float(j) * 2.0944; d = max(d, dot(p, vec2(cos(q), sin(q)))); }
			tri = max(tri, 0.020 - abs(d - 0.375));
		}
		float a4 = 0.022 - abs(r - 0.30);
		v = (max(max(a1, a2), max(max(tick, tri), a4)) - e * 0.03) * 22.0;
		core_at = 0.38; ink_w = 0.0;
	}
	if (shape == 11) {
		// 跳びかかりの着地点：落ちてくる矢印の柱
		float f = abs(dot(NORMAL, VIEW));
		float k = fract(UV.y * 9.0 - TIME * 3.0 + (1.0 - f) * 0.9);
		v = min(f - 0.35, min(k - 0.12, 0.72 - k)) * 1.2;
		core_at = 9.0; ink_w = 0.0;
	}
	float mask = cut(v);
	if (mask < 0.01) { discard; }
	// 与えられた色を、画風の濃い平塗りへ寄せる
	float mx = max(max(color.r, color.g), max(color.b, 0.001));
	vec3 base = color.rgb / mx;
	float lum = dot(base, vec3(0.3, 0.59, 0.11));
	base = clamp(mix(vec3(lum), base, 1.35), 0.0, 1.0);
	vec3 c = mix(INK, base, cut(v - ink_w));
	c = mix(c, CREAM * 1.12, cut(v - core_at));
	if (shape == 1) {
		// 上から光が当たる2段の明暗。もとの色のまま塗る（鮮やかにすると黄色い玉に見える）
		vec3 d = color.rgb / mx;
		float lit = -9.0;
		for (int i = 0; i < 4; i++) {
			float h = hash(float(i) + floor(seed * 60.0));
			float q = 1.5708 * (float(i) + h * 0.7) + seed * 6.0;
			vec2 o = vec2(cos(q), sin(q) * 0.75) * (0.34 + 0.12 * h) * (0.25 + 0.75 * alpha) + vec2(-0.08, -0.15);
			lit = max(lit, (0.36 + 0.14 * h) * alpha - length(p - o));
		}
		c = mix(d * vec3(0.74, 0.66, 0.68), mix(d, CREAM, 0.35), cut(lit));
	}
	ALBEDO = c;
	// カメラ直前のエフェクトは画面をふさぐので消す
	ALPHA = mask * smoothstep(1.2, 3.0, -VERTEX.z);
}
