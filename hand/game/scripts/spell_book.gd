# リリカの魔導書。最初は白紙で、letters を 0→1 にすると、金色に光りながら文字が戻る
class_name SpellBook
extends Node3D

var letters := 0.0:
	set(v): letters = v; _m.set_shader_parameter("k", v)
var _m: ShaderMaterial
var hand: Node3D       # この手の上に載せる
var look := Vector3.ZERO   # 読む人の顔
var flip := 0.0        # めくっている紙(0〜1)
var _leaf: Node3D
const SH := """shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled;
uniform float k = 0.0; uniform float side = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 u = UV; vec3 paper = mix(vec3(0.97, 0.93, 0.82), vec3(0.78, 0.68, 0.56), smoothstep(0.30, 0.50, abs(u.x - 0.5)) * 0.5);
	float page = step(0.5, u.x); vec2 q = vec2(fract(u.x * 2.0), u.y);
	float ink = 0.0; float when = 2.0;
	vec2 c = (q - vec2(0.5, 0.30)) * vec2(1.0, 1.32); float r = length(c);
	if (page > 0.5 && r < 0.36) {   // 右の頁の上は魔法陣
		float a = atan(c.y, c.x); float t = -9.0;
		for (int i = 0; i < 2; i++) { float d = -9.0; for (int j = 0; j < 3; j++) { float w = float(i) * 3.14159 + float(j) * 2.0944 + 0.52; d = max(d, dot(c, vec2(cos(w), sin(w)))); } t = max(t, 0.011 - abs(d - 0.145)); }
		ink = step(0.0, max(max(0.014 - abs(r - 0.33), 0.009 - abs(r - 0.28)), t)); when = 0.35 + 0.4 * (a / 6.283 + 0.5);
	} else if (page < 0.5 || q.y > 0.60) {   // 行ごとの文字
		float rows = 13.0; float ry = q.y * rows; float id = floor(ry); vec2 g = vec2(q.x * 15.0, fract(ry)); float ci = floor(g.x);
		if (q.x > 0.12 && q.x < 0.88 && id > 0.0 && id < rows - 1.0 && h(vec2(ci, id + page * 31.0)) > 0.16) {
			vec2 s = floor(vec2(fract(g.x) * 4.0, g.y * 4.0));
			ink = step(0.42, h(s + vec2(ci * 7.0 + page * 91.0, id * 13.0))) * step(0.5, s.x + 0.6) * step(s.y, 2.5); when = page * 0.45 + (id + q.x) / rows * 0.5;
		}
	}
	float on = smoothstep(when - 0.02, when + 0.02, k * 1.1); float hot = on * (1.0 - smoothstep(when + 0.04, when + 0.42, k * 1.1));
	vec3 col = mix(paper, vec3(0.24, 0.13, 0.40), ink * on);
	col = mix(col, vec3(1.0, 0.72, 0.22), ink * hot);
	ALBEDO = col + vec3(1.0, 0.75, 0.3) * hot * 0.10;
}"""

func _init() -> void:
	top_level = true
	var kit := preload("res://scripts/village_kit.gd").new(); kit.at(Vector3.ZERO)
	var cv := Color(0.30, 0.16, 0.42); var au := Color(0.92, 0.72, 0.32)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(s * 0.088, -0.006, 0), Vector3(0.172, 0.012, 0.236), cv, Vector3(0, 0, s * 0.10)); kit.box(Vector3(s * 0.083, 0.010, 0), Vector3(0.156, 0.020, 0.216), Color(0.93, 0.88, 0.76), Vector3(0, 0, s * 0.10))
		for z in [-1.0, 1.0]: kit.box(Vector3(s * 0.160, 0.003, z * 0.104), Vector3(0.034, 0.018, 0.034), au, Vector3(0, 0, s * 0.10))
	kit.box(Vector3(0, -0.012, 0), Vector3(0.03, 0.012, 0.238), au)
	kit.done(self)
	var sh := Shader.new(); sh.code = SH; _m = ShaderMaterial.new(); _m.shader = sh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:   # ゆるく盛り上がった見開き
		var a := i / 8.0; var b := (i + 1) / 8.0
		var y := func(u: float) -> float: return 0.022 + 0.016 * absf(u - 0.5) * 2.0 + 0.010 * sin(absf(u - 0.5) * 2.0 * PI)
		for t in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			st.set_uv(Vector2(t[0], t[1])); st.add_vertex(Vector3((t[0] - 0.5) * 0.316, y.call(t[0]), (t[1] - 0.5) * 0.212))
	var pg := MeshInstance3D.new(); pg.mesh = st.commit(); pg.material_override = _m; pg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pg)
	_leaf = Node3D.new(); add_child(_leaf); _leaf.position.y = 0.024
	var lf := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(0.15, 0.208); lf.mesh = pm; lf.position.x = 0.075
	var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.albedo_color = Color(0.95, 0.90, 0.78); lm.cull_mode = BaseMaterial3D.CULL_DISABLED; lf.material_override = lm; _leaf.add_child(lf)

func _process(_d: float) -> void:
	_leaf.visible = flip > 0.01 and flip < 0.99; _leaf.rotation.z = flip * PI
	if hand == null: return
	var p := hand.global_position + Vector3(-0.07, 0.045, 0.05)
	var up := (look - p).normalized().lerp(Vector3.UP, 0.45).normalized()   # 頁は読む人の顔を向く
	var x := Vector3.LEFT; x = (x - up * x.dot(up)).normalized()
	global_transform = Transform3D(Basis(x, up, x.cross(up)), p)
