// トゥーン陰影（2段＋影色の色味＋リムライト）
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.56, 0.78, 1.0);
uniform float rim = 0.28;
uniform float glow = 0.0;
uniform float flash = 0.0;          // 被弾フラッシュ
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// 手描きテクスチャを世界座標で3方向から貼る（岩・石材用。コンセプトアートの筆致）
uniform sampler2D paint_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float paint = 0.0;
uniform float paint_scale = 0.3;
// UVで貼る絵（塔の内壁など、メッシュに沿って描いた絵）
uniform sampler2D uv_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_uv = 0.0;
uniform vec2 uv_scale = vec2(1.0);
uniform float uv_contrast = 1.0;   // 遠くの壁が霞で平たく見えないよう、絵の明暗を強める
varying vec3 tp_pos;
varying vec3 tp_nrm;

void vertex() {
	tp_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tp_nrm = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

void fragment() {
	ALBEDO = albedo.rgb;
	if (paint > 0.0) {
		vec3 w = pow(tp_nrm, vec3(4.0)); w /= (w.x + w.y + w.z);
		vec3 t = texture(paint_tex, tp_pos.zy * paint_scale).rgb * w.x + texture(paint_tex, tp_pos.xz * paint_scale).rgb * w.y + texture(paint_tex, tp_pos.xy * paint_scale).rgb * w.z;
		ALBEDO = mix(albedo.rgb, albedo.rgb * t * 1.25, paint);
	}
	if (use_uv > 0.0) {
		vec3 ut = pow(texture(uv_tex, UV * uv_scale).rgb, vec3(uv_contrast));
		ALBEDO = mix(ALBEDO, albedo.rgb * ut, use_uv);
	}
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
