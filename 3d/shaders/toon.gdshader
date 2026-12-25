// トゥーン陰影（2段＋影色の色味＋リムライト）
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.56, 0.78, 1.0);
uniform float rim = 0.28;
uniform float glow = 0.0;
uniform float flash = 0.0;          // 被弾フラッシュ
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = albedo.rgb * glow + vec3(1.0, 0.95, 0.85) * r * rim * 0.6 + flash_color.rgb * flash;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.09, ndl) * ATTENUATION;
	vec3 band = mix(shade.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);   // 点光源は影色の底上げも距離で消す（範囲の端で四角く切れないように）
}
