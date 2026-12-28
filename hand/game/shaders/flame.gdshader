// 炎：カメラを向く板に、しなる炎の舌を5本と、ちぎれて昇る火を、深紅・金・生成りの3段の平塗りで描く（画風C）
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float seed = 0.0;
uniform vec3 outer : source_color = vec3(0.86, 0.16, 0.12);
uniform vec3 mid : source_color = vec3(1.0, 0.62, 0.16);
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.75);

const vec4 TONGUE[5] = {   // 横の位置、高さ、太さ、揺れのずれ
	vec4(0.02, 1.02, 0.25, 0.0), vec4(-0.27, 0.72, 0.17, 1.7), vec4(0.29, 0.80, 0.17, 3.1),
	vec4(-0.48, 0.42, 0.12, 4.4), vec4(0.50, 0.45, 0.12, 5.6)};

// 炎の舌1本。根元がふくらみ、先はしなって細る。k は内側の色ほど小さい。戻り値は縁までの距離（内側が正）
float tongue(vec2 p, vec4 g, float t, float k) {
	float h = g.y * k * (1.0 + 0.13 * sin(t * 5.1 + g.w * 2.3) + 0.07 * sin(t * 8.3 + g.w));
	float v = p.y / h;
	if (v <= 0.0 || v >= 1.0) { return -1.0; }
	float sway = (0.20 * sin(v * 3.2 - t * 6.0 + g.w) + 0.05 * sin(v * 8.0 - t * 9.5 + g.w * 2.0)) * v * h;
	float cx = g.x * (0.55 + 0.45 * k) * (0.55 + 0.75 * v * (1.0 - 0.45 * v));
	float w = g.z * (0.35 + 0.65 * k) * pow(1.0 - v, 1.15) * (0.35 + 2.6 * pow(v, 0.7) * exp(-v * 1.5));
	return w - abs(p.x - cx - sway);
}
float layer(vec2 p, float t, float k) {
	float d = -1.0;
	for (int i = 0; i < 5; i++) { d = max(d, tongue(p, TONGUE[i], t, k)); }
	return d;
}
// ちぎれて昇り、小さくなって消える火
float wisp(vec2 p, float s, float t) {
	float n = floor(t * 1.25 + s);
	float ph = fract(t * 1.25 + s);
	vec2 d = p - vec2(0.18 * sin(s * 17.0 + n * 2.3) + 0.04 * sin(t * 7.0 + s), 0.88 + ph * 0.34);
	d.y *= d.y > 0.0 ? 0.45 : 0.9;
	return 0.05 * (1.0 - ph) - length(d);
}

void vertex() {
	// 縦軸だけカメラへ向ける（炎は上へ立ったまま）
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	to_cam.y = 0.0;
	vec3 fwd = normalize(to_cam + vec3(0.0001));
	vec3 right = normalize(cross(up, fwd));
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 w = MODEL_MATRIX[3].xyz + right * VERTEX.x * sc.x + up * VERTEX.y * sc.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.4, (1.0 - UV.y) * 1.4 - 0.02);
	float t = TIME * 0.85 + seed;
	float px = max(fwidth(p.x), 1e-4);
	float o = max(layer(p, t, 1.0), max(wisp(p, 0.1, t), wisp(p, 0.6, t)));
	vec3 c = mix(outer, mid, clamp(layer(p - vec2(0.0, 0.02), t, 0.66) / px + 0.5, 0.0, 1.0));
	c = mix(c, core, clamp(layer(p - vec2(0.0, 0.03), t, 0.36) / px + 0.5, 0.0, 1.0));
	ALBEDO = c * 1.15;
	ALPHA = clamp(o / px + 0.5, 0.0, 1.0);
}
