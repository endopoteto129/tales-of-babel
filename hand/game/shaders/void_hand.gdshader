// 黒い籠手の巨大な手。頂点色で塗り、2段の影。裂け目の面より奥は描かない
shader_type spatial;
render_mode specular_disabled;
uniform vec4 clip = vec4(0.0, 0.0, 0.0, 1.0);   // 面の向きと位置。dot(xyz, 世界座標) + w < 0 を消す
uniform vec3 rim : source_color = vec3(0.62, 0.20, 0.72);
uniform float glow = 1.0;                        // ひびの光の強さ
varying vec3 wp;
varying vec4 vc;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vc = COLOR;
}
void fragment() {
	if (dot(clip.xyz, wp) + clip.w < 0.0) discard;
	vec3 c = pow(vc.rgb, vec3(1.9));
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (vc.a < 0.5) {   // 光るひび
		ALBEDO = vec3(0.0);
		EMISSION = c * (1.4 + 0.5 * sin(TIME * 5.0 + wp.y * 1.7)) * glow;
	} else {
		ALBEDO = c;
		EMISSION = rim * smoothstep(0.32, 0.42, f) * 0.55 + c * 0.10;
	}
	ROUGHNESS = 1.0;
}
void light() {
	float d = dot(NORMAL, LIGHT) * ATTENUATION;
	DIFFUSE_LIGHT += (smoothstep(0.05, 0.10, d) * 0.65 + smoothstep(0.55, 0.60, d) * 0.45) * LIGHT_COLOR / PI;
}
