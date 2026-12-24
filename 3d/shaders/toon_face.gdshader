// 顔デカール（目・眉・口のテクスチャ）。トゥーン陰影は本体と同じ
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 shade : source_color = vec4(0.62, 0.56, 0.78, 1.0);
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c.rgb * 0.15 + flash_color.rgb * flash;
}

void light() {
	float lit = smoothstep(0.02, 0.09, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shade.rgb, vec3(1.0), max(lit, 0.55)) * LIGHT_COLOR / PI;
}
