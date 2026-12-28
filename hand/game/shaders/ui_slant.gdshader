shader_type canvas_item;
// 顔札：平行四辺形に切り抜き、キャラ色の地に顔を大きく置く。下辺に細い縁
uniform float aspect = 1.8;    // 横 / 縦
uniform float skew = 0.22;     // 上辺を右へずらす量（高さに対する比）
uniform vec4 base : source_color = vec4(0.8, 0.2, 0.2, 1.0);
uniform float zoom = 1.25;     // 顔の絵の横幅いっぱいに対する拡大
uniform float face_y = 0.40;   // 札の中心に来る、絵の高さ
uniform float gray = 0.0;      // 1で戦闘不能
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float x = UV.x * aspect;
	float s = skew * (1.0 - UV.y);
	float w = aspect - skew;
	float u = (x - s) / w;                 // 0..1 平行四辺形の中の横位置
	float px = fwidth(u);
	float a = smoothstep(0.0, px * 1.5, u) * (1.0 - smoothstep(1.0 - px * 1.5, 1.0, u));
	vec2 q = vec2((x - aspect * 0.5) / (aspect * zoom) + 0.5, face_y + (UV.y - 0.5) / (aspect * zoom));
	vec4 c = texture(TEXTURE, q);
	if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) { c = vec4(0.0); }
	vec3 bg = mix(base.rgb * 0.30 + vec3(0.02, 0.02, 0.07), base.rgb * 0.75, step(0.62, u + UV.y * 0.35));   // 斜めの2色の地
	vec3 col = mix(bg, c.rgb, c.a);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))) * 0.6, gray);
	COLOR = vec4(col, a * tint.a);
}
