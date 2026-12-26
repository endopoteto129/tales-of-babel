# 飛び道具（魔神剣の衝撃波・火球・弾丸・グレネード）
class_name Projectile
extends Node3D

var owner_f: Fighter
var dir := Vector3.FORWARD
var spd := 20.0
var life := 1.0
var rad := 0.4
var shape := "bullet"
var power := 1.0
var cls := "light"
var col := Color.WHITE
var pierce := false
var homing := 0.0
var lob := false
var blast := 0.0
var vy := 0.0
var tg: Node3D
var hit := {}
var done := false
var trail_t := 0.0
var mesh: MeshInstance3D

func setup(f: Fighter, from: Vector3, d: Vector3, pj: Dictionary, pw: float, c: String, color: Color, target: Node3D) -> void:
	owner_f = f
	position = from
	dir = d.normalized()
	spd = pj.speed
	life = pj.life
	rad = pj.radius
	shape = pj.shape
	pierce = pj.get("pierce", false)
	homing = pj.get("homing", 0.0)
	lob = pj.get("lob", false)
	blast = pj.get("blast", 0.0)
	power = pw
	cls = c
	col = color
	tg = target
	if lob:
		var flat := dir
		flat.y = 0
		var dist := 8.0
		if tg and is_instance_valid(tg):
			dist = clamp(from.distance_to(tg.global_position), 3.0, 14.0)
		dir = flat.normalized()
		spd = dist / 0.75
		vy = 6.0
	mesh = MeshInstance3D.new()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match shape:
		"bullet":
			var q := QuadMesh.new(); q.size = Vector2(0.12, 0.9)
			mesh.mesh = q
			mesh.material_override = Toon.fx_mat(col, 9)
		"wave":
			var q := QuadMesh.new(); q.size = Vector2(2.2, 1.5)
			q.center_offset = Vector3(0, 0.15, 0)
			mesh.mesh = q
			mesh.material_override = Toon.fx_mat(col, 7)
		"fire":
			mesh = Fx.fireball(0.44)
		"grenade":
			mesh.mesh = Toon.sphere(0.16, 6, 10)
			mesh.material_override = Toon.mat(Color(0.3, 0.35, 0.3), 0.01, 0.2)
	add_child(mesh)

func _ready() -> void:
	_orient()

func _orient() -> void:
	if shape == "bullet":
		look_at(global_position + dir, Vector3.UP if abs(dir.y) < 0.95 else Vector3.RIGHT)
		mesh.rotation = Vector3(PI * 0.5, 0, 0)
	elif shape == "fire":
		look_at(global_position + dir, Vector3.UP if abs(dir.y) < 0.95 else Vector3.RIGHT)
	elif shape == "wave":
		look_at(global_position + dir, Vector3.UP)
		mesh.rotation = Vector3(0, 0, 0)

func step(delta: float, b: Node) -> void:
	life -= delta
	if life <= 0.0:
		if lob: _explode(b)
		done = true
		return
	if homing > 0.0 and tg and is_instance_valid(tg) and not tg.dead:
		var want: Vector3 = (tg.center() - global_position).normalized()
		dir = dir.slerp(want, clamp(homing * delta, 0.0, 1.0)).normalized()
	if lob:
		vy -= 16.0 * delta
		position += dir * spd * delta + Vector3(0, vy * delta, 0)
		if position.y <= 0.05:
			_explode(b)
			done = true
		return
	position += dir * spd * delta
	_orient()
	if shape == "fire":
		trail_t -= delta
		if trail_t <= 0.0:   # 通った後に残る火の粉（コマ数ではなく時間で出す）
			trail_t = 0.05
			Fx.ember(global_position - dir * 0.5, -dir)
	if shape == "wave":
		position.y = 0.6
		if randf() < 0.5:
			Fx.sparks(global_position - Vector3(0, 0.5, 0), col, 1, 3.0)
	for e in b._alive_enemies():
		if not is_instance_valid(e) or e.dead or hit.has(e):
			continue
		var d: Vector3 = e.center() - global_position
		if shape == "wave":
			d.y = 0
		if d.length() <= rad + e.radius:
			hit[e] = true
			var kb := dir
			kb.y = 0
			b.resolve_hit(owner_f, e, power, cls, kb.normalized() * (1.0 if shape != "wave" else 2.0), 0.0, col, true)
			if not pierce:
				if shape == "fire":
					Fx.fire_hit(global_position, dir)
				done = true
				return

func _explode(b: Node) -> void:
	Fx.burst(global_position, Color(1.0, 0.6, 0.25), 2.4, 0.3)
	for i in 10:   # 爆炎：炎の塊が上と横へはじけ飛ぶ
		var a := TAU * i / 10.0 + randf_range(-0.2, 0.2)
		var up := randf_range(0.3, 1.3)
		Fx.ember(global_position + Vector3(0, 0.3, 0), Vector3(cos(a), up, sin(a)).normalized(), 0.42, blast * randf_range(0.6, 1.0), 0.45)
	Fx.ring(global_position, Color(1.0, 0.7, 0.4), blast * 2.2, 0.35)
	Game.sfx("explode", -6)
	HitFeel.add_trauma(0.3)
	for e in b._alive_enemies():
		if not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.global_position - global_position
		d.y = 0
		if d.length() <= blast + e.radius:
			b.resolve_hit(owner_f, e, power, cls, d.normalized() * 2.5, 0.0, col, true)
