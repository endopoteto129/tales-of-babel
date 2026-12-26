// 炎：カメラを向く板に、上へ流れるノイズで揺らめく雫形を、深紅・金・生成りの3段の平塗りで描く（画風C）
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float seed = 0.0;
uniform float strength = 1.0;
uniform vec3 outer : source_color = vec3(0.86, 0.16, 0.12);
uniform vec3 mid : source_color = vec3(1.0, 0.62, 0.16);
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.75);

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
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * 2.6 + seed * 7.0;
	// 上へ流れるゆらぎで横にうねらせる（上ほど大きく）
	float n1 = noise(vec2(UV.x * 3.0 + seed, y * 2.5 - t));
	float n2 = noise(vec2(UV.x * 7.0 - seed, y * 5.0 - t * 1.7));
	x += (n1 - 0.5) * 1.15 * y + (n2 - 0.5) * 0.42 * y;
	// 雫形：根元は丸く、先へ細る。先端はノイズでちぎれる
	float w = 0.82 * pow(max(1.0 - y, 0.0), 0.75) * min(1.0, y * 3.5 + 0.35);
	// smoothstep は端の順序を逆にすると未定義なので 1-smoothstep で書く
	float body = 1.0 - smoothstep(w * 0.35, w + 0.001, abs(x));
	body *= (1.0 - smoothstep(0.38 + n2 * 0.5, 0.98, y)) * smoothstep(0.0, 0.06, y);
	float heat = body * (1.0 - y * 0.7) - max(0.0, noise(vec2(UV.x * 5.0 + seed * 3.0, y * 3.4 - t * 1.25)) - 0.52) * smoothstep(0.15, 0.7, y) * 1.3;   // 炎の舌の切れ込み
	float w1 = fwidth(heat) + 1e-4;
	vec3 c = mix(outer, mid, clamp((heat - 0.30) / w1 + 0.5, 0.0, 1.0));
	c = mix(c, core, clamp((heat - 0.62) / w1 + 0.5, 0.0, 1.0));
	ALBEDO = c * (0.9 + 0.3 * strength);
	ALPHA = clamp((heat - 0.07) / w1 + 0.5, 0.0, 1.0);
}
