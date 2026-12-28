# 敵。厄介な行動（バリア・特殊詠唱・突進・リジェネ）をそれぞれ持つ
class_name Foe
extends Node3D

const KINDS := {
	"wolf": {"name": "ウルフ", "hp": 640, "model": "wolf", "atk": 38, "reach": 2.0, "speed": 4.6, "size": 0.8, "gimmicks": []},
	"soldier": {"name": "鎧の兵士", "hp": 2200, "model": "body", "col": [Color(0.25, 0.28, 0.42), Color(0.18, 0.2, 0.3)], "atk": 58, "reach": 2.3, "speed": 2.8, "size": 1.0, "gimmicks": ["barrier"], "weapon": "sword"},
	"mage": {"name": "詠唱する魔導師", "hp": 1800, "model": "body", "col": [Color(0.32, 0.2, 0.48), Color(0.22, 0.14, 0.34)], "atk": 44, "reach": 2.0, "speed": 2.0, "size": 1.0, "gimmicks": ["chant"], "keep": 7.0},
	"boar": {"name": "突進する大猪", "hp": 2600, "model": "wolf", "scale": 1.7, "atk": 64, "reach": 2.8, "speed": 3.0, "size": 1.5, "gimmicks": ["charge"], "tint": Color(0.9, 0.6, 0.5)},
	"treant": {"name": "再生する岩人形", "hp": 3000, "model": "golem", "scale": 0.8, "atk": 66, "reach": 2.8, "speed": 1.8, "size": 1.4, "gimmicks": ["regen"]},
	"boss": {"name": "異界の守護獣", "hp": 12000, "model": "beast", "scale": 0.85, "atk": 85, "reach": 4.0, "speed": 2.8, "size": 2.6, "gimmicks": ["barrier", "chant", "charge", "regen"], "boss": true},
}
const GCOL := {"barrier": Color(0.5, 0.85, 1.0), "chant": Color(0.78, 0.55, 1.0), "charge": Color(1.0, 0.3, 0.35), "regen": Color(0.55, 1.0, 0.6)}
const GNAME := {"barrier": "バリア", "chant": "特殊詠唱", "charge": "突進", "regen": "リジェネ"}

var battle: Node
var kind := ""
var d: Dictionary
var hp := 1.0
var max_hp := 1.0
var body: Body
var cre: Creature
var state := "idle"     # idle / chase / windup / strike / stun / chant / charge_wind / charge / dead
var st_t := 0.0
var cd := 1.5
var g_cd := {}          # 厄介な行動ごとの次までの秒
var barrier := false
var regen_on := false
var regen_off_t := 0.0
var weak_t := 0.0       # 止めた後、ダメージが増える秒
var size := 1.0
var _dome: MeshInstance3D
var _aura: MeshInstance3D
var _circle: MeshInstance3D
var _line: MeshInstance3D
var _charge_dir := Vector3.ZERO
var _charge_hit := false
var hitstop := false
var flash := 0.0
var label: Label3D

func setup(b: Node, k: String) -> Foe:
	battle = b; kind = k; d = KINDS[k]
	max_hp = d.hp; hp = max_hp
	size = d.size
	if d.model == "body":
		var c: Array = d.col
		body = Body.new().setup(c[0], c[1])
		body.scale = Vector3.ONE * 1.12
		add_child(body)
		dress(body, k)
		if d.has("weapon"):
			var sw: Node3D = load("res://assets/weapons/sword56.glb").instantiate()
			var h := Node3D.new(); body.hand_r.add_child(h); h.add_child(sw); h.rotation_degrees.z = -90
	else:
		cre = Creature.new()
		add_child(cre)
		cre.setup(d.model)
		cre.scale = Vector3.ONE * d.get("scale", 1.0)
	for g in d.gimmicks:
		g_cd[g] = {"barrier": 0.3, "chant": 3.5, "charge": 3.0}.get(g, 5.0) + randf_range(0.0, 1.5)
	if "regen" in d.gimmicks:
		regen_on = true
	_make_marks()
	return self

# マネキンに鎧やローブを着せる(トゥーン＋輪郭線)
static func _tm(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.45
	var o := StandardMaterial3D.new()
	o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	o.albedo_color = Color(0.08, 0.06, 0.12)
	o.cull_mode = BaseMaterial3D.CULL_FRONT
	o.grow = true; o.grow_amount = 0.012
	m.next_pass = o
	return m

static func _part(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh; mi.material_override = m
	parent.add_child(mi)
	mi.position = pos; mi.rotation_degrees = rot; mi.scale = sc
	return mi

static func dress(b: Body, k: String) -> void:
	var head := b.attach("Head"); var chest := b.attach("Chest"); var hips := b.attach("Hips")
	var ua_l := b.attach("LeftUpperArm"); var ua_r := b.attach("RightUpperArm")
	var sp := SphereMesh.new(); sp.radius = 0.5; sp.height = 1.0; sp.radial_segments = 14; sp.rings = 8
	var bx := BoxMesh.new()
	var cy := CylinderMesh.new(); cy.radial_segments = 14
	if k == "soldier":
		var steel := _tm(Color(0.36, 0.38, 0.48)); var dark := _tm(Color(0.13, 0.13, 0.2)); var red := _tm(Color(0.55, 0.1, 0.14))
		_part(head, sp, steel, Vector3(0, 0.1, 0.0), Vector3.ZERO, Vector3(0.27, 0.3, 0.3))
		_part(head, bx, dark, Vector3(0, 0.1, 0.13), Vector3.ZERO, Vector3(0.2, 0.04, 0.06))
		_part(head, bx, red, Vector3(0, 0.27, -0.02), Vector3.ZERO, Vector3(0.04, 0.1, 0.26))
		_part(chest, bx, steel, Vector3(0, 0.05, 0.02), Vector3.ZERO, Vector3(0.38, 0.36, 0.28))
		_part(hips, cy, dark, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(0.4, 0.28, 0.32))
		for ua in [ua_l, ua_r]:
			_part(ua, sp, steel, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.2, 0.16, 0.2))
	elif k == "mage":
		var robe := _tm(Color(0.28, 0.14, 0.38)); var trim := _tm(Color(0.85, 0.66, 0.3)); var shade := _tm(Color(0.06, 0.04, 0.1))
		var cone := CylinderMesh.new(); cone.top_radius = 0.12; cone.bottom_radius = 0.5; cone.height = 1.0; cone.radial_segments = 16
		_part(hips, cone, robe, Vector3(0, -0.42, 0), Vector3(180, 0, 0) * 0, Vector3(0.8, 0.95, 0.75))
		_part(chest, cy, robe, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(0.36, 0.42, 0.3))
		var hood := CylinderMesh.new(); hood.top_radius = 0.0; hood.bottom_radius = 0.5; hood.height = 1.0; hood.radial_segments = 14
		_part(head, hood, robe, Vector3(0, 0.14, -0.03), Vector3(-10, 0, 0), Vector3(0.34, 0.34, 0.34))
		_part(head, sp, shade, Vector3(0, 0.06, 0.07), Vector3.ZERO, Vector3(0.22, 0.24, 0.16))
		_part(hips, cy, trim, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(0.36, 0.05, 0.3))

func _make_marks() -> void:
	_dome = _sphere(GCOL.barrier, size * 1.5)
	_dome.visible = false
	_aura = _sphere(GCOL.regen, size * 1.3)
	_aura.visible = regen_on
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 44; label.outline_size = 12
	label.pixel_size = 0.006
	label.position.y = 2.2 * size + 0.6
	label.font = UiKit.title_font()
	add_child(label)

func _sphere(c: Color, r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.2
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c, 0.22)
	m.rim_enabled = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position.y = r * 0.9
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func set_hitstop(on: bool) -> void:
	hitstop = on
	if body: body.set_hitstop(on)

func center() -> Vector3:
	return global_position + Vector3(0, 1.0 * size, 0)

func _play(a: String) -> void:
	if body:
		body.play({"idle": "idle", "walk": "run", "windup": "block", "attack": "sw_b" if d.has("weapon") else "cast", "hurt": "hurt", "down": "die", "cast": "cast_hold"}.get(a, "idle"))
	elif cre:
		var map := {"cast": "roar" if kind == "boss" else "idle", "down": "down" if kind in ["boss", "treant"] else "hurt"}
		cre.play(map.get(a, a))

func _physics_process(delta: float) -> void:
	if battle == null or battle.frozen or hitstop or state == "dead":
		return
	st_t += delta
	weak_t = maxf(0.0, weak_t - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	var ren: Ren = battle.ren
	var to := ren.global_position - global_position; to.y = 0
	var dist := to.length()
	# リジェネ
	if "regen" in d.gimmicks:
		if not regen_on:
			regen_off_t -= delta
			if regen_off_t <= 0.0: regen_on = true
		elif state != "stun":
			hp = minf(max_hp, hp + max_hp * 0.012 * delta)
		_aura.visible = regen_on
		_aura.scale = Vector3.ONE * (1.0 + 0.04 * sin(st_t * 6.0))
	_dome.visible = barrier
	match state:
		"idle", "chase":
			for g in g_cd.keys():
				g_cd[g] -= delta
			var keep: float = d.get("keep", 0.0)
			if keep > 0.0 and dist < keep - 1.0:
				_move(-to.normalized(), d.speed * 0.8, delta)
				_play("walk")
			elif dist > d.reach * 0.85 and (keep == 0.0 or dist > keep + 1.5):
				_move(to.normalized(), d.speed, delta)
				_play("walk")
			else:
				_play("idle")
				_turn(to, delta)
			cd -= delta
			var g := _ready_gimmick(dist)
			if g != "":
				_start_gimmick(g)
			elif cd <= 0.0 and dist < d.reach + 0.5:
				state = "windup"; st_t = 0.0
				bot_roll = randf()
				_play("windup")
				battle.telegraph(self, 0.7)
		"windup":
			_turn(to, delta * 0.5)
			if st_t > 0.7:
				state = "strike"; st_t = 0.0
				_play("attack")
				_hit_done = false
				_lunge = to.normalized() * clampf(dist - d.reach * 0.6, 0.0, 1.6) / 0.16
		"strike":
			# 踏み込んでから当てる。離れていても少しなら追ってくる
			if st_t < 0.16:
				global_position += _lunge * delta
				global_position = global_position.limit_length(16.5)
			elif not _hit_done:
				_hit_done = true
				_strike_hit()
			if st_t > 0.6:
				state = "chase"; cd = randf_range(0.7, 1.5) * (0.7 if d.get("boss", false) else 1.0)
		"stun":
			if st_t > 2.6:
				state = "chase"; cd = 1.0
				label.text = ""
		"chant":
			_play("cast")
			var p := st_t / 3.4
			if _circle:
				_circle.scale = Vector3.ONE * (1.0 + 0.05 * sin(st_t * 10.0))
				_circle.rotation.y += delta * 1.5
			label.text = "特殊詠唱 %d%%" % int(p * 100)
			label.modulate = GCOL.chant
			if p >= 1.0:
				_end_circle()
				label.text = ""
				battle.chant_blast(self)
				state = "chase"; cd = 1.5
		"charge_wind":
			_turn(to, delta * 2.0)
			_charge_dir = -global_basis.z
			if _line:
				_line.global_rotation.y = global_rotation.y
			if st_t > 1.1:
				state = "charge"; st_t = 0.0
				_charge_hit = false
				_play("attack")
		"charge":
			global_position += _charge_dir * 15.0 * delta
			global_position = global_position.limit_length(17.0)
			if not _charge_hit and global_position.distance_to(ren.global_position) < size + 0.6:
				_charge_hit = true
				battle.foe_hits_player(self, d.atk * 1.4, false)
			if st_t > 0.75:
				_end_line()
				state = "chase"; cd = 1.4
				label.text = ""

func _move(dir: Vector3, spd: float, delta: float) -> void:
	global_position += dir * spd * delta
	_turn(dir, delta)
	global_position = global_position.limit_length(16.5)

func _turn(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01: return
	var want := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want, minf(1.0, delta * 6.0))

var bot_roll := 1.0   # テスト用ボットが避けるかどうか(攻撃ごとに1回)
var _lunge := Vector3.ZERO
var _hit_done := true
func _strike_hit() -> void:
	var ren: Ren = battle.ren
	var to := ren.global_position - global_position; to.y = 0
	if to.length() < d.reach + 0.6 and (-global_basis.z).dot(to.normalized()) > -0.1:
		battle.foe_hits_player(self, d.atk, false)

func _ready_gimmick(dist: float) -> String:
	for g in g_cd:
		if g_cd[g] > 0.0: continue
		if g == "barrier" and not barrier: return g
		if g == "chant": return g
		if g == "charge" and dist > 4.0 and dist < 14.0: return g
	return ""

func _start_gimmick(g: String) -> void:
	g_cd[g] = randf_range(9.0, 13.0)
	match g:
		"barrier":
			barrier = true
			battle.notify_gimmick(self, g)
			g_cd[g] = 14.0
		"chant":
			state = "chant"; st_t = 0.0
			_circle = Fx.circle(global_position, GCOL.chant, size * 6.0, 999.0)
			battle.notify_gimmick(self, g)
		"charge":
			state = "charge_wind"; st_t = 0.0
			_play("windup")
			_line = _make_line()
			label.text = "突進"
			label.modulate = GCOL.charge
			battle.notify_gimmick(self, g)
		"regen":
			pass

func _make_line() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(size * 1.6, 12.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.2, 0.28, 0.45)
	mi.material_override = m
	add_child(mi)
	mi.position = Vector3(0, 0.06, -6.0)
	return mi

func _end_line() -> void:
	if _line: _line.queue_free(); _line = null

func _end_circle() -> void:
	if _circle and is_instance_valid(_circle): _circle.queue_free()
	_circle = null

# スタイルアクションが届いた。止められるものがあれば止める。止めた名前を返す
func try_stop(stops: Array) -> Array:
	var done := []
	if "barrier" in stops and barrier:
		barrier = false; done.append("barrier")
	if "chant" in stops and state == "chant":
		_end_circle(); done.append("chant")
	if "charge" in stops and state in ["charge", "charge_wind"]:
		_end_line(); done.append("charge")
	if "regen" in stops and regen_on:
		regen_on = false; regen_off_t = 12.0; done.append("regen")
	if done.size() > 0:
		state = "stun"; st_t = 0.0
		weak_t = 5.0
		_play("down")
		label.text = "ダウン"
		label.modulate = Color(1, 0.85, 0.4)
	return done

# ダメージ。バリア中は通らない
func hurt(v: float, from_dir: Vector3, push := 0.0) -> float:
	if state == "dead": return 0.0
	if barrier:
		return -1.0
	if weak_t > 0.0: v *= 1.5
	hp -= v
	flash = 1.0
	if cre: cre.hit_flash()
	if push > 0.0 and not d.get("boss", false):
		global_position += from_dir * push * 0.5
	if hp <= 0.0:
		hp = 0.0
		state = "dead"
		_end_circle(); _end_line()
		_dome.visible = false; _aura.visible = false
		label.text = ""
		_play("down")
		var tw := create_tween()
		tw.tween_interval(0.8)
		tw.tween_property(self, "scale", Vector3(1, 0.01, 1), 0.3)
		tw.tween_callback(queue_free)
		battle.on_foe_dead(self)
	elif state in ["idle", "chase"] and not d.get("boss", false) and kind != "treant":
		_play("hurt")
	return v

func alive() -> bool:
	return state != "dead" and is_instance_valid(self)
