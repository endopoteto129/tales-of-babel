// レンや人型の敵の体。上半身=main、脚=sub、頭と手=肌。影は紺寄りの2段（画風C）
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;
uniform vec4 main : source_color = vec4(0.14, 0.19, 0.37, 1.0);
uniform vec4 sub : source_color = vec4(0.30, 0.22, 0.17, 1.0);
uniform vec4 skin : source_color = vec4(0.96, 0.84, 0.72, 1.0);
uniform vec4 hair : source_color = vec4(0.32, 0.20, 0.13, 1.0);
uniform float ghost = 0.0;
uniform float flash = 0.0;
uniform float hair_line = 1.62;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = main.rgb;
	if (lp.y < 0.92) c = sub.rgb;
	if (lp.y > 1.50) c = skin.rgb;
	if (lp.y > hair_line || (lp.y > 1.52 && lp.z < -0.02)) c = hair.rgb;
	if (lp.y > 0.70 && lp.y < 1.05 && abs(lp.x) > 0.55) c = skin.rgb;   // 手
	ALBEDO = mix(c, vec3(1.0), flash);
	if (ghost > 0.5) {
		float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		ALBEDO = main.rgb;
		EMISSION = main.rgb * (0.3 + 1.6 * fr);
		ALPHA = 0.06 + 0.5 * fr * fr;
	}
}
void light() {
	if (ghost > 0.5) { DIFFUSE_LIGHT = vec3(0.0); }
	else {
		float n = dot(NORMAL, LIGHT);
		float lit = smoothstep(0.0, 0.06, n) * ATTENUATION;
		vec3 shade = vec3(0.50, 0.50, 0.80);
		DIFFUSE_LIGHT += mix(shade * 0.55, vec3(1.0), lit) * LIGHT_COLOR / PI;
	}
}
