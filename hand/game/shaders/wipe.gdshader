shader_type canvas_item;
// 場所の切り替え：紺の幕が斜めに走り、縁に赤と金の帯。t 0→1 で覆い、1→2 で同じ向きへ抜ける
uniform float t = 0.0;
uniform vec3 body : source_color = vec3(0.075, 0.07, 0.19);
uniform vec3 red : source_color = vec3(0.80, 0.12, 0.17);
uniform vec3 gold : source_color = vec3(0.93, 0.70, 0.30);
void fragment() {
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	// 斜めの座標（0..1）。縁は刀の一振りのように少し弓なりにする
	float k = 0.62;
	float d = (UV.x * asp + (1.0 - UV.y) * k) / (asp + k);
	float b = UV.y * 2.0 - 1.0;
	float j = 0.05 * (1.0 - b * b);
	const float W = 0.16;
	float lead = t * (1.0 + W + 0.06) + j;            // 覆う側の先頭
	float tail = (t - 1.0) * (1.0 + W + 0.06) + j;    // 抜ける側の先頭
	float e = t <= 1.0 ? lead - d : d - tail;         // 縁からの深さ。負なら幕の外
	float aa = fwidth(d) * 1.2;
	vec3 c = mix(red, body, smoothstep(W * 0.62 - aa, W * 0.62 + aa, e));
	c = mix(c, gold, smoothstep(W * 0.62 - aa, W * 0.62 + aa, e) * (1.0 - smoothstep(W * 0.70 - aa, W * 0.70 + aa, e)));
	// 縁の先を走る、中央が太く端が消える細い筋
	float w2 = 0.007 * (1.0 - b * b);
	float s2 = 1.0 - smoothstep(w2 - aa, w2 + aa, abs(e + 0.035));
	COLOR = vec4(mix(red, c, step(0.0, e)), max(smoothstep(-aa, aa, e), s2 * step(0.0005, w2)));
}
