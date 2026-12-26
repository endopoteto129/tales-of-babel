// 手描きの葉の塊（コンセプトアートの筆致）を、樹冠に貼る板。常にカメラを向き、樹冠の中心から外向きの法線で陰影をつける
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.42, 0.55, 0.72, 1.0);
uniform float wind = 0.05;
varying vec3 wn;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	float sw = sin(TIME * 1.3 + center.x * 0.4 + center.z * 0.3) * wind * (1.0 + UV.y);
	vec3 wp = center + (right * (VERTEX.x + sw) + up * VERTEX.y) * s;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	// 樹冠の中心からの向き（INSTANCE_CUSTOM.yzw）を法線に。板の平らさを感じさせない
	vec3 d = INSTANCE_CUSTOM.yzw * 2.0 - 1.0;
	wn = normalize(mat3(MODEL_MATRIX) * d / s);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	int cell = int(clamp(INSTANCE_CUSTOM.x, 0.0, 0.999) * 16.0);
	UV = (vec2(float(cell % 4), float(cell / 4)) + UV) / 4.0;
}

void fragment() {
	// カメラのすぐ前に来た葉は、網目状に抜いて画面をふさがないようにする
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float near_a = smoothstep(2.3, 3.4, distance(wp, CAMERA_POSITION_WORLD));
	if (near_a < 1.0 && near_a < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) + 0.001) discard;
	vec4 c = texture(atlas, UV);
	if (c.a < 0.45) discard;
	ALBEDO = c.rgb * tint.rgb;
	ROUGHNESS = 0.97;   // 画面仕上げの輪郭線を植物には引かない目印
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.2, 0.3, ndl) * ATTENUATION;
	vec3 band = mix(shade.rgb, vec3(1.0), lit);
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 4.0) * ATTENUATION * 0.4;
	DIFFUSE_LIGHT += (band + back * vec3(1.0, 0.95, 0.6)) * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
