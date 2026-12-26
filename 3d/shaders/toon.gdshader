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
uniform vec3 stone_gain = vec3(1.0);
uniform float facet = 0.0;         // 1=岩：面ごとに平らな色（上面は明るいクリーム、側面は砂色、下は暗い紫）と苔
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
	if (facet > 0.5) {
		vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		fn *= sign(dot(fn, VIEW));
		fn = normalize(mix(NORMAL, fn, 0.72));   // 面の折れ目を立てて、影の形をくっきりさせる
		NORMAL = fn;
		float up = (INV_VIEW_MATRIX * vec4(fn, 0.0)).y;
		vec3 w = pow(tp_nrm, vec3(4.0)); w /= (w.x + w.y + w.z);
		vec3 q = tp_pos * paint_scale;
		vec3 t = texture(paint_tex, q.zy).rgb * w.x + texture(paint_tex, q.xz).rgb * w.y + texture(paint_tex, q.xy).rgb * w.z;
		vec3 t2 = texture(paint_tex, q.yz * 0.37 + 0.3).rgb * w.x + texture(paint_tex, q.zx * 0.37 + 0.3).rgb * w.y + texture(paint_tex, q.yx * 0.37 + 0.3).rgb * w.z;
		vec3 c = mix(vec3(0.29, 0.215, 0.16), vec3(0.51, 0.38, 0.22), smoothstep(0.18, 0.24, up));
		c = mix(vec3(0.17, 0.13, 0.15), c, smoothstep(-0.32, -0.26, up));
		c *= mix(0.90, 1.0, step(0.62, t.g));    // 平らな色むら
		c = mix(vec3(0.13, 0.10, 0.13), c, smoothstep(0.30, 0.38, t2.r));   // 大きな割れ目だけ残す
		float moss = up + (t.g - 0.6) * 0.5 + (t2.g - 0.6) * 0.7;
		c = mix(c, vec3(0.26, 0.31, 0.09), smoothstep(0.64, 0.67, moss));
		ALBEDO = c * stone_gain;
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
