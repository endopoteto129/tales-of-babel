// カットインの斜めの帯。帯の色・斜線・顔の絵・金の縁
shader_type canvas_item;
uniform sampler2D face : filter_linear_mipmap;
uniform vec4 band : source_color = vec4(0.85, 0.22, 0.29, 1.0);
uniform float skew = 0.16;
uniform float panel_aspect = 2.2;
uniform float face_aspect = 1.3;
uniform float face_h = 1.12;
uniform float face_x = 0.36;
uniform float t = 0.0;
void fragment() {
	vec2 uv = UV;
	float x0 = skew * (1.0 - uv.y);
	float x1 = 1.0 - skew * uv.y;
	if (uv.x < x0 || uv.x > x1) discard;
	vec3 c = band.rgb;
	float st = fract((uv.x * panel_aspect - uv.y * 0.6 + t * 0.4) * 9.0);
	c = mix(c, vec3(1.0), step(0.82, st) * 0.18);
	float fw = face_h * face_aspect / panel_aspect;
	vec2 fu = vec2((uv.x - face_x - t * 0.02) / fw + 0.5, (uv.y - (1.0 - face_h)) / face_h);
	if (fu.x > 0.0 && fu.x < 1.0 && fu.y > 0.0 && fu.y < 1.0) {
		vec4 f = texture(face, fu);
		c = mix(c, f.rgb, f.a);
	}
	float e = min(min(uv.x - x0, x1 - uv.x) * panel_aspect, min(uv.y, 1.0 - uv.y));
	c = mix(vec3(0.94, 0.78, 0.37), c, step(0.018, e));
	COLOR = vec4(c, COLOR.a);
}
