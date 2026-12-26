// 飛ぶ火の玉：進む向き(-Z)を頭にして、後ろへ炎の舌を引く雫形。縁・深紅・金・生成りの平塗り（画風C）
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float seed = 0.0;
uniform float fade = 0.0;   // 0=燃えている 1=燃え尽きた
uniform vec3 ink : source_color = vec3(0.36, 0.03, 0.10);
uniform vec3 outer : source_color = vec3(0.88, 0.15, 0.12);
uniform vec3 mid : source_color = vec3(1.0, 0.60, 0.14);
uniform vec3 core : source_color = vec3(1.0, 0.96, 0.78);

// flame.gdshader と同じ、整数で作る乱数（GPUによる差が出ない）
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// 板の縦を進む向きに合わせ、面はカメラへ向ける。手前や奥へ飛ぶ時は尾が縮み、頭の丸さは残る
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 view = normalize(CAMERA_POSITION_WORLD - pos);
	vec3 back = normalize(MODEL_MATRIX[2].xyz);
	vec3 flat_back = back - view * dot(back, view);
	float seen = length(flat_back);
	vec3 along = seen > 0.05 ? flat_back / seen : INV_VIEW_MATRIX[1].xyz;
	vec3 side = normalize(cross(along, view));
	float sc = length(MODEL_MATRIX[0].xyz);
	float y = VERTEX.y > 0.0 ? VERTEX.y * mix(0.45, 1.0, seen) : VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos + (side * VERTEX.x + along * y) * sc, 1.0);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = (1.0 - UV.y) * 3.0 - 1.0;   // -1=頭の先 0=頭の中心 2=尾の先
	float t = TIME * 5.0 + seed * 7.0;
	float tail = max(y, 0.0) * 0.5;
	x += (noise(vec2(x * 1.6 + seed * 5.0, y * 1.7 - t)) - 0.5) * 0.9 * tail;
	float tongue = noise(vec2(x * 4.2 + seed * 3.0, y * 1.5 - t * 1.4));
	float r = y < 0.0 ? length(vec2(x, y)) : abs(x) / max(1.0 - tail * 0.72, 0.01);
	float v = 0.86 - r - tail * (0.18 + 1.25 * tongue) - fade * 1.1;
	float w = fwidth(v) + 1e-4;
	vec3 c = mix(ink, outer, clamp((v - 0.05) / w + 0.5, 0.0, 1.0));
	c = mix(c, mid, clamp((v - 0.22 - tail * 0.10) / w + 0.5, 0.0, 1.0));
	c = mix(c, core, clamp((v - 0.48 - tail * 0.20) / w + 0.5, 0.0, 1.0));
	ALBEDO = c * 1.08;
	ALPHA = clamp(v / w + 0.5, 0.0, 1.0) * smoothstep(1.0, 2.4, -VERTEX.z);
}
