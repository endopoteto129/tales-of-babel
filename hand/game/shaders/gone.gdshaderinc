// 倒れた敵が、かけらになって消える。gone 0=ある 1=ない
uniform float gone = 0.0;
float _gh(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float gone_left(vec3 w) {   // 残りの厚み。0より小さければ消えている
	vec3 a = w * 6.5; vec3 i = floor(a); vec3 f = fract(a); f = f * f * (3.0 - 2.0 * f);
	float n = mix(mix(mix(_gh(i), _gh(i + vec3(1,0,0)), f.x), mix(_gh(i + vec3(0,1,0)), _gh(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(_gh(i + vec3(0,0,1)), _gh(i + vec3(1,0,1)), f.x), mix(_gh(i + vec3(0,1,1)), _gh(i + vec3(1,1,1)), f.x), f.y), f.z);
	return 0.08 + 0.72 * n + 0.2 * _gh(floor(w * 15.0)) - gone * 1.02;
}
