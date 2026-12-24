// 草の葉（MultiMesh）。根元が暗く先が明るい。風で揺れる
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform vec4 root_col : source_color = vec4(0.18, 0.36, 0.16, 1.0);
uniform vec4 tip_col : source_color = vec4(0.5, 0.7, 0.3, 1.0);
uniform float wind = 0.18;
varying float h;

void vertex() {
	h = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.6 + w.x * 0.35 + w.z * 0.22) + 0.4 * sin(TIME * 3.1 + w.x * 1.3);
	VERTEX.x += s * wind * h * h;
	VERTEX.z += s * wind * 0.5 * h * h;
}

void fragment() {
	vec3 c = mix(root_col.rgb, tip_col.rgb, h) * (0.9 + 0.2 * COLOR.r);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += (0.7 + 0.3 * ATTENUATION) * LIGHT_COLOR / PI;
}
