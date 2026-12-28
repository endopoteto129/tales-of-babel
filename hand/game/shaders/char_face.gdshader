// 土台のある顔（VRoidの見本の形）用。part 0:肌 1:口の中 2:白目 3:瞳 4:まつげ・線 5:瞳の光 6:眉
shader_type spatial;
render_mode cull_disabled;
uniform int part = 0;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint = vec3(1.04, 0.955, 0.90);
uniform vec3 shade : source_color = vec3(0.93, 0.70, 0.66);   // 影の側の肌の色味
uniform float gain = 0.56;
instance uniform vec2 gaze : instance_index(0) = vec2(0.0);   // 瞳のずれ(m)
uniform vec4 flash_color : source_color = vec4(1.0);
instance uniform float flash : instance_index(1) = 0.0;   // 被弾の光

void vertex() {
	if (part == 3 || part == 5) VERTEX.xy += gaze;
	if (part == 6) VERTEX.z += 0.004;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = pow(c.rgb, vec3(1.12)) * (part == 3 ? vec3(1.0) : tint) * gain;
	if (part == 3 && c.a < 0.5) discard;
	if (part >= 2 && !FRONT_FACING) discard;   // 首の後ろの下から、目の裏側が見えないように
	EMISSION = flash_color.rgb * flash;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (part == 0) {
		float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		ALBEDO *= mix(vec3(1.0), vec3(1.0, 0.80, 0.77), pow(1.0 - nv, 2.2) * 0.75);   // 輪郭へ向かって血の気を差す
		if (!FRONT_FACING) {   // うなじの下からのぞく顔の裏側は、首の影と同じ一色にして、継ぎ目を見せない
			ALBEDO = pow(textureLod(tex, UV, 7.0).rgb, vec3(1.12)) * tint * gain * vec3(0.90, 0.86, 0.84);
			NORMAL = normalize((VIEW_MATRIX * vec4(0.0, -1.0, 0.0, 0.0)).xyz);
		}
	}
}
void light() {
	float at = LIGHT_IS_DIRECTIONAL ? mix(1.0, smoothstep(0.05, 0.6, ATTENUATION), 0.12) : ATTENUATION;
	vec3 lc = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))), 0.72);   // 夕方の光でも肌を黄ばませない
	float lit = 1.0;
	if (part == 0) lit = smoothstep(-0.30, 0.22, dot(NORMAL, LIGHT));   // 影の境目はやわらかく、ただし形は分かる幅で
	DIFFUSE_LIGHT += mix(shade, vec3(1.0), lit) * lc * at / PI;
}
