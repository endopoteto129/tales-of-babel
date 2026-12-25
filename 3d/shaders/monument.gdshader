// 遠景の巨大建築（外周の遺跡の壁・螺旋の塔）：手描きの石積みを2色の面で見せる
// 霧の茶色い霞で濁らないよう霧を切り、裾だけを金の霞に溶かす
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lit_tint = vec3(1.0, 0.95, 0.86);
uniform vec3 shade_tint : source_color = vec3(0.46, 0.47, 0.68);
uniform vec3 haze_col : source_color = vec3(0.97, 0.78, 0.47);
uniform float haze_top = 60.0;      // この高さまで裾が霞む
uniform float haze_amount = 0.75;
uniform float far_wash = 0.0;       // 全体を空の色へ寄せる量
uniform vec3 wash_col : source_color = vec3(0.45, 0.47, 0.62);
uniform vec3 sun_dir = vec3(-0.75, 0.3, 0.45);
uniform float ruin = 0.0;           // 上端の崩れ（UV2.y=上端までの割合）
varying vec3 wp;
varying vec3 wn;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (ruin > 0.0) {
		// 石積みの段に沿って、崩れた所だけ低くする
		float big = hash(floor(UV2.x * 0.5)) * 0.6 + hash(floor(UV2.x * 0.5) + floor(UV2.x * 2.0) * 7.0) * 0.4;
		float cut = 1.0 - ruin * smoothstep(0.35, 0.95, big) - 0.03 * hash(floor(UV2.x * 6.0));
		if (floor(UV2.y * 24.0) / 24.0 > cut) discard;
	}
	vec3 c = texture(tex, UV).rgb;
	float lit = smoothstep(0.0, 0.05, dot(wn, normalize(sun_dir)));
	c *= mix(shade_tint, lit_tint, lit * COLOR.r);
	c = mix(c, wash_col, far_wash);
	float h = 1.0 - smoothstep(0.0, haze_top, wp.y);
	ALBEDO = mix(c, haze_col, h * h * haze_amount);
}
