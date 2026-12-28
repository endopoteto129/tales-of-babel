// ポッツ：設定画(v4_styleC/chara_pots.png)の球の体・耳・翼の塗り分けを、頂点の位置から計算して描く。part 0:体 1:耳 2:翼 3:金具
shader_type spatial;
render_mode cull_back;
uniform int part = 0;
uniform float r = 0.21;              // 体の半径
uniform int mood = 0;                // 0:ふつう 1:笑う 2:怒る
uniform float blink = 0.0;
uniform float talk = 0.0;            // 話しているとき、目の輪が脈打つ
uniform vec2 gaze = vec2(0.0);
const vec3 CREAM = vec3(0.96, 0.85, 0.69);
const vec3 TEAL = vec3(0.025, 0.19, 0.24);
const vec3 NAVY = vec3(0.012, 0.014, 0.045);
const vec3 GOLD = vec3(0.80, 0.42, 0.075);
const vec3 INK = vec3(0.008, 0.008, 0.02);
const vec3 CYAN = vec3(0.02, 0.55, 0.62);
varying vec3 p;
float cov(float d, float w) { return clamp(0.5 - d / max(w, 1e-5), 0.0, 1.0); }   // d<0 が中
void lay(inout vec3 c, vec3 col, float d, float line, float w) {   // 縁取りつきで重ねる
	c = mix(c, INK, cov(d - line, w));
	c = mix(c, col, cov(d, w));
}
float diamond(vec2 q, vec2 s) { return (abs(q.x) / s.x + abs(q.y) / s.y - 1.0) * min(s.x, s.y); }
void vertex() { p = VERTEX; }
void fragment() {
	vec3 c = CREAM, e = vec3(0.0);
	if (part == 0) {
		vec3 n = p / r;
		vec2 q = n.xy;
		float w = length(fwidth(n)) * 0.75;
		if (n.z < 0.0) {
			lay(c, TEAL, max(diamond(q - vec2(0.0, 0.96), vec2(0.24, 0.20)), abs(q.x) - 0.19), 0.02, w);
			lay(c, GOLD, diamond(q - vec2(0.0, 0.68), vec2(0.075, 0.055)), 0.018, w);
			lay(c, TEAL, length((q - vec2(0.0, -0.98)) / vec2(0.46, 0.18)) * 0.18 - 0.18, 0.02, w);
			lay(c, vec3(0.20, 0.17, 0.26), length(q - vec2(0.0, 0.02)) - 0.61, 0.02, w);
			lay(c, GOLD, max(abs(q.y - 0.0) - 0.15 + 0.05 * sin(clamp((abs(q.x) - 0.5) / 0.45, 0.0, 1.0) * PI), 0.5 - abs(q.x)), 0.02, w);
			lay(c, NAVY, length(q - vec2(0.0, -0.01)) - 0.55, 0.02, w);
			c = mix(c, NAVY * 3.2, cov(max(length(q - vec2(0.0, -0.01)) - 0.51, 0.50 - length(q - vec2(0.09, -0.10))), w * 2.0) * 0.8);   // ガラスの縁の映り込み
			vec2 g = q - vec2(0.0, -0.01) - gaze;
			float a = 0.0, b = 0.0;
			if (mood == 1) {
				vec2 h = vec2(abs(g.x) - 0.21, g.y + 0.03);
				a = cov(max(abs(length(h) - 0.11) - 0.028, -h.y), w); b = a;
			} else if (mood == 2) {
				vec2 h = vec2(abs(g.x) - 0.22, g.y);
				a = cov(max(length(h) - 0.14, h.y - h.x * 0.55 - 0.0), w); b = a;
			} else {
				g.y /= max(1.0 - blink, 0.06);
				float l = length(g), k = 0.30 + 0.025 * sin(TIME * 17.0) * talk;
				a = cov(l - k, w); b = cov(l - 0.155, w);
				a *= 1.0 - 0.45 * cov(abs(l - 0.245) - 0.012, w);
			}
			c = mix(c, vec3(0.0), a);
			e = mix(CYAN * 1.15, vec3(0.95, 1.05, 0.95), b) * a + CYAN * 0.16 * exp(-pow(max(length(g) - 0.28, 0.0) / 0.12, 2.0)) * cov(length(q) - 0.55, w) * (1.0 - a);
		} else {
			float t = max(abs(q.x) - (q.y - 0.32) * 0.78 + 0.0, 0.0);
			lay(c, TEAL, max(abs(q.x) * 0.82 - (q.y - 0.30) * 0.70, q.y - 0.93), 0.022, w);
			float ch = abs(abs(q.x) * 0.72 - (q.y - 0.36) * 0.70) - 0.028;
			ch = max(ch, abs(q.x) - 0.20);
			e = vec3(0.12, 0.85, 0.85) * cov(ch, w);
			c = mix(c, vec3(0.0), cov(ch, w));
			float sm = min(abs(q.y + 0.10 + 0.14 * sqrt(max(0.0, 1.0 - q.x * q.x))) - 0.009, max(abs(q.x) - 0.009, q.y + 0.24));
			c = mix(c, INK, cov(sm, w));
			lay(c, TEAL, max(abs(q.x) * 0.9 + (-0.42 - q.y) * -0.0 - (q.y + 0.46) * 0.95, q.y + 0.235), 0.018, w);
			lay(c, TEAL, length((q - vec2(0.0, -0.98)) / vec2(0.5, 0.2)) * 0.2 - 0.2, 0.02, w);
		}
	} else if (part == 1) {
		float w = length(fwidth(UV)) * 0.75;
		if (UV.y >= 0.0) lay(c, TEAL, max(abs(UV.x - 0.5) - 0.30 * (1.0 - UV.y * 0.75), max(0.10 - UV.y, UV.y - 0.84)), 0.04, w);
	} else if (part == 2) {
		vec2 q = p.xy;
		float w = length(fwidth(q)) * 0.75;
		lay(c, TEAL, (length((q - vec2(0.0, -0.012)) / vec2(0.050, 0.078)) - 1.0) * 0.05, 0.010, w);
	} else {
		c = GOLD;
		vec3 rf = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		c *= mix(vec3(0.42, 0.34, 0.5), vec3(1.0), smoothstep(-0.35, -0.2, rf.y));
		c = mix(c, vec3(1.0, 0.78, 0.36), smoothstep(0.42, 0.5, rf.y) * smoothstep(0.86, 0.78, rf.y));
	}
	ALBEDO = c * 0.72;
	EMISSION = e * 1.25;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float l = smoothstep(0.02, 0.07, dot(NORMAL, LIGHT)) * (LIGHT_IS_DIRECTIONAL ? mix(1.0, smoothstep(0.05, 0.6, ATTENUATION), 0.6) : 1.0);
	DIFFUSE_LIGHT += mix(vec3(0.34, 0.27, 0.46), vec3(1.0), l) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
