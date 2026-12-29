# 旧い砦の舞台の動き: 破れた旗、燃えるかがり火、舞う火の粉
class_name FortLife
extends Node3D

const Kit := preload("res://scripts/village_kit.gd")
const CLOTH := """shader_type spatial; render_mode cull_disabled, diffuse_toon, specular_disabled;
uniform float seed = 0.0; varying float sh;
float h(float n) { return fract(sin(n * 127.1 + seed * 7.0) * 43758.5453); }
void vertex() {
	float k = UV.y; float w = sin(TIME * 2.1 + seed * 5.0 - UV.y * 4.2 + UV.x * 1.6); float w2 = sin(TIME * 3.7 + seed - UV.y * 7.0 + UV.x * 3.0);
	VERTEX.z += (w * 0.30 + w2 * 0.09 + 0.22) * k * k * 1.3; VERTEX.x += w * 0.06 * k; sh = cos(TIME * 2.1 + seed * 5.0 - UV.y * 4.2 + UV.x * 1.6);
}
void fragment() {
	vec2 u = UV; float x = u.x * 7.0; float id = floor(x);   // 裾は破れてぎざぎざ
	float end = 0.80 + 0.18 * h(id) - abs(fract(x) - 0.5) * 0.16;
	if (u.y > end) discard;
	vec2 c = (u - vec2(0.5, 0.40)) * vec2(1.0, 2.3); float r = length(c);
	if (length((u - vec2(0.72, 0.66)) * vec2(1.0, 2.0)) < 0.09 + 0.02 * sin(atan(u.y - 0.66, u.x - 0.72) * 5.0)) discard;   // 穴
	vec3 col = mix(vec3(0.46, 0.055, 0.09), vec3(0.29, 0.03, 0.09), step(0.5, u.y + 0.12 * sin(u.x * 9.0)));
	float gold = step(0.05, u.x) * step(u.x, 0.10) + step(0.90, u.x) * step(u.x, 0.95) + step(abs(r - 0.29), 0.018) + step(abs(c.x), 0.022) * step(r, 0.29) + step(abs(c.y), 0.03) * step(r, 0.29);
	col = mix(col, vec3(0.78, 0.52, 0.16), min(gold, 1.0));
	ALBEDO = col * (sh > 0.25 ? 1.12 : (sh < -0.45 ? 0.70 : 0.92));
}"""

func setup(poles: Array, fires: Array) -> FortLife:
	var k := Kit.new(); var sd := Shader.new(); sd.code = CLOTH; var i := 0
	for p in poles:   # [足元, 向き, 高さ]
		k.at(p[0], p[1]); var h: float = p[2]
		k.cyl(Vector3(0, h * 0.5, 0), 0.055, 0.09, h, Color(0.30, 0.22, 0.22), 7); k.beam(Vector3(-0.85, h - 0.25, 0), Vector3(0.85, h - 0.25, 0), 0.08, Color(0.30, 0.22, 0.22))
		k.blob(Vector3(0, h + 0.1, 0), Vector3(0.13, 0.16, 0.13), Color(0.62, 0.42, 0.16), Color(0.95, 0.74, 0.34), 7, 0.0)
		var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.orientation = PlaneMesh.FACE_Z; pm.size = Vector2(1.45, 3.1); pm.subdivide_depth = 14; pm.subdivide_width = 5; mi.mesh = pm
		var m := ShaderMaterial.new(); m.shader = sd; m.set_shader_parameter("seed", i * 1.7); mi.material_override = m; add_child(mi); mi.extra_cull_margin = 1.0
		mi.transform = Transform3D(Basis(Vector3.UP, p[1]), p[0] + Vector3(0, h - 0.27 - 1.55, 0) + Basis(Vector3.UP, p[1]) * Vector3(0, 0, 0.06)); i += 1
	var ink := Color(0.22, 0.20, 0.27)
	for p in fires:   # 三脚のかがり火
		k.at(p)
		for j in 3: k.beam(Vector3(cos(j * 2.094) * 0.42, 0, sin(j * 2.094) * 0.42), Vector3(cos(j * 2.094 + 0.5) * 0.12, 1.15, sin(j * 2.094 + 0.5) * 0.12), 0.06, ink)
		k.cyl(Vector3(0, 1.18, 0), 0.42, 0.22, 0.32, ink.lightened(0.08), 9)
		for j in 5: k.beam(Vector3(cos(j * 1.3) * 0.25, 1.28, sin(j * 1.3) * 0.25), Vector3(-cos(j * 1.3) * 0.12, 1.5, -sin(j * 1.3) * 0.12), 0.09, Color(0.26, 0.15, 0.12))
		for j in 3:
			var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.95, 1.7) * [1.0, 0.7, 0.62][j]; q.center_offset = Vector3(0, q.size.y * 0.5, 0); f.mesh = q
			var fm := ShaderMaterial.new(); fm.shader = preload("res://shaders/flame.gdshader"); fm.set_shader_parameter("seed", p.x + j * 2.3); f.material_override = fm; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.position = p + [Vector3(0, 1.22, 0), Vector3(-0.2, 1.22, 0.1), Vector3(0.2, 1.22, -0.1)][j]; add_child(f)
		_sparks(p + Vector3(0, 1.7, 0), Vector3(0.2, 0.1, 0.2), 9, 1.5, 2.4)
	k.done(self)
	_sparks(Vector3(0, 0.6, -3), Vector3(16, 0.6, 14), 46, 0.45, 6.0)
	return self

func _sparks(at: Vector3, ext: Vector3, n: int, up: float, life: float) -> void:   # ふわふわ昇る火の粉
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = ext
	var q := QuadMesh.new(); q.size = Vector2(0.055, 0.055); p.mesh = q; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.62, 0.26); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 1.0; m.distance_fade_max_distance = 2.2; m.disable_fog = true; p.material_override = m
	p.direction = Vector3(0.45, 1, 0.1); p.spread = 28.0; p.initial_velocity_min = up * 0.6; p.initial_velocity_max = up * 1.3; p.gravity = Vector3(0.10, 0.05, 0); p.angle_max = 360.0
	var c := Curve.new(); c.add_point(Vector2(0, 0)); c.add_point(Vector2(0.15, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.position = at; add_child(p)
