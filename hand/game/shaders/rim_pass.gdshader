// 敵モデルに重ねる2値リム（PC版）。太陽側の輪郭だけを細く光らせ、背景から浮かせる
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 rim_color : source_color = vec4(1.0, 0.86, 0.66, 1.0);
uniform vec3 sun_dir = vec3(-0.46, 0.62, 0.64); // 太陽へ向かう向き（ワールド）
uniform float strength = 0.55;
uniform float width = 0.6;

void fragment() {
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 l = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float side = max(smoothstep(0.0, 0.35, dot(NORMAL, l)), smoothstep(0.2, 0.6, dot(NORMAL, up)) * 0.6);
	float r = smoothstep(width, width + 0.05, fres) * side;
	ALBEDO = rim_color.rgb * r * strength;
}
