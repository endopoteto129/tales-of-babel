// 加算エフェクト（斬撃・光・予兆など）。UVで形を作る
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float alpha = 1.0;
uniform int shape = 0;    // 0=全面 1=円(中心が明るい) 2=リング 3=帯(縦グラデ) 4=斬撃弧 5=横方向に中心が明るい帯 6=光の柱(視線に向く芯・上下フェード) 7=地をはう三日月の衝撃波
uniform float progress = 0.0;

void fragment() {
	vec2 uv = UV;
	float a = 1.0;
	float hot = 0.0; // 芯を白く飛ばす割合
	if (shape == 1) {
		float d = length(uv - 0.5) * 2.0;
		a = pow(clamp(1.0 - d, 0.0, 1.0), 1.6);
	} else if (shape == 2) {
		float d = length(uv - 0.5) * 2.0;
		a = smoothstep(0.7, 0.88, d) * (1.0 - smoothstep(0.92, 1.0, d));
	} else if (shape == 3) {
		a = (1.0 - uv.y) * smoothstep(0.0, 0.25, uv.x) * (1.0 - smoothstep(0.75, 1.0, uv.x));
	} else if (shape == 4) {
		a = smoothstep(0.0, 0.5, uv.y) * (1.0 - smoothstep(0.7, 1.0, uv.y)) * smoothstep(progress - 0.6, progress, uv.x) * (1.0 - step(progress, uv.x));
	} else if (shape == 6) {
		float core = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
		a = core * smoothstep(0.0, 0.25, uv.y) * (1.0 - smoothstep(0.75, 1.0, uv.y));
		hot = core * core;
	} else if (shape == 7) {
		// 地をはう衝撃波：中央が高い三日月の刃。根元が白く、上へ細い筋で消える（四角い板に見せない）
		float x = uv.x * 2.0 - 1.0;
		float h = 1.0 - uv.y;
		float top = (1.0 - x * x) * 0.95;
		float body = 1.0 - smoothstep(top * 0.55, top, h);
		float side = 1.0 - smoothstep(0.75, 1.0, abs(x));
		float streak = 0.65 + 0.35 * sin(x * 38.0 + TIME * 40.0) * sin(x * 13.0 - TIME * 17.0);
		a = body * side * mix(streak, 1.0, smoothstep(0.35, 0.0, h)) * smoothstep(0.0, 0.06, h);
		hot = smoothstep(0.3, 0.0, h) * side;
	} else if (shape == 5) {
		a = pow(clamp(1.0 - abs(uv.x - 0.5) * 2.0, 0.0, 1.0), 0.8);
	}
	// カメラ直前のエフェクトは画面を濁らせるので消す
	float near = smoothstep(1.2, 3.5, -VERTEX.z);
	ALBEDO = mix(color.rgb, vec3(1.0), hot * 0.7) * a * alpha * 1.3 * near;
}
