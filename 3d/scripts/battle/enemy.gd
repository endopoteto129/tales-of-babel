# 敵。予兆（床の赤い範囲）→攻撃→硬直のくり返し。種類ごとの弱点をブースト攻撃で突ける
class_name Enemy
extends Actor

const D := preload("res://data/battle_data.gd")
const TELE := preload("res://shaders/telegraph.gdshader")

var kind := ""
var data: Dictionary
var body: Creature
var state := "idle"     # idle / windup / active / recover
var st_t := 0.0
var atk_cur: Dictionary = {}
var cools := {}
var target: Node3D
var think := 0.0
var tele: MeshInstance3D
var tele_mat: ShaderMaterial
var atk_dir := Vector3.FORWARD
var atk_origin := Vector3.ZERO
var hit_done := {}
var armor := 0.0
var armor_max := 0.0
var armor_broken := 0.0
var shot_down := 0.0
var phase := 0
var dash_left := 0.0
var counter_ok := false   # 今カウンター可能か（突進中など）
var strike_done := false
var repeat_left := 0      # 連続突進などの残り回数
var leap_from := Vector3.ZERO

func setup(k: String, b: Node) -> Enemy:
	kind = k
	battle = b
	team = "enemy"
	data = D.ENEMIES[k]
	disp_name = data.name
	max_hp = data.hp
	hp = max_hp
	atk = data.atk
	radius = data.radius
	armor_max = data.get("armor", 0.0)
	armor = armor_max
	body = Creature.new().setup(data.model)
	add_child(body)
	model = body
	if data.get("fly", false):
		fly_height = 1.0
	for a in data.attacks:
		cools[a.id] = randf_range(0.5, 2.0) + (1.6 if battle.calls else 0.0)   # 開始の題字が消えてから合図を出す
	return self

func center() -> Vector3:
	var h := 0.8
	match kind:
		"beast": h = 2.6
		"golem": h = 1.8
		"bat": h = 1.3 if shot_down <= 0.0 else 0.4
	return global_position + Vector3(0, h, 0)

func is_flying() -> bool:
	return data.get("fly", false) and shot_down <= 0.0

func _physics_process(delta: float) -> void:
	if battle == null or battle.paused_for_cut or dead:
		return
	phys(delta)
	if frozen:
		return
	st_t += delta
	shot_down = max(0.0, shot_down - delta)
	if armor_broken > 0.0:
		armor_broken -= delta
		if armor_broken <= 0.0:
			armor = armor_max
	for k in cools.keys():
		cools[k] -= delta
	if data.get("boss", false) and phase == 0 and hp < max_hp * 0.5:
		phase = 1
		battle.banner("グランバウロスが怒り狂っている！", Color(1, 0.5, 0.3))
	if down > 0.0 or stun > 0.0:
		_cancel_attack()
		body.moving = 0.0
		if down > 0.0 and kind != "bat":
			if kind in ["beast", "golem"]:
				if body.anim != "down":
					body.play("down")   # 大きな敵は、前脚や膝が折れて倒れこむ動きで見せる
			else:
				body.rotation_degrees.z = lerp(body.rotation_degrees.z, 20.0, 0.2)
		return
	if body.anim == "down":
		body.play("idle")
	body.rotation_degrees.z = lerp(body.rotation_degrees.z, 0.0, 0.2)
	match state:
		"idle": _idle(delta)
		"windup": _windup(delta)
		"active": _active(delta)
		"recover":
			if st_t >= float(atk_cur.recovery) * _tempo():
				state = "idle"
				body.play("idle")
				_follow_up()

func _idle(delta: float) -> void:
	think -= delta
	if target == null or not is_instance_valid(target) or target.dead or think <= 0.0:
		target = battle.enemy_pick_target(self)
		think = randf_range(1.5, 3.0)
	if target == null:
		body.moving = 0.0
		return
	var d = global_position.distance_to(target.global_position) - target.radius - radius
	var to := flat_dir_to(target.global_position)
	face_dir(to, 0.12)
	# 使える攻撃を選ぶ
	var choice: Dictionary = {}
	for a in data.attacks:
		if cools[a.id] > 0.0: continue
		if a.get("chain_only", false): continue
		if a.has("phase") and phase < int(a.phase): continue
		var da: float = d
		if a.get("far_target", false):
			# 後衛狙いの技は「いちばん遠い仲間」までの距離で判定する
			da = 0.0
			for f in battle._alive_party():
				da = max(da, global_position.distance_to(f.global_position) - radius)
		if da > float(a.range): continue
		# 仲間コール：同じ印が続かないようにし、突進と跳躍は近い間合いからも出す（呼ぶ相手を毎回選んでもらう）
		if battle.calls and kind == "beast" and a.get("call", "-") == last_call and battle.elapsed < last_call_t + 14.0: continue
		if da < float(a.get("min", 0.0)) * (0.35 if battle.calls and kind == "beast" else 1.0): continue
		if battle.force_attack != "" and a.id == battle.force_attack:
			choice = a
			break
		if choice.is_empty() or randf() < 0.5:
			choice = a
	if not choice.is_empty() and battle.enemy_can_attack(self):
		_start_attack(choice)
		return
	# 近づく（少し回り込む）
	var spd: float = data.speed
	var want := 1.6 if kind != "beast" else 3.0
	if d > want:
		var side := to.cross(Vector3.UP) * sin(st_t * 0.7 + get_instance_id()) * 0.4
		position += (to + side).normalized() * spd * delta
		body.moving = 1.0
	else:
		body.moving = 0.0
	# 仲間同士で重ならない
	for e in battle._alive_enemies():
		if e == self or e.dead: continue
		var off: Vector3 = global_position - e.global_position
		off.y = 0
		var md: float = radius + e.radius
		if off.length() < md and off.length() > 0.01:
			position += off.normalized() * (md - off.length()) * 0.5

# 体の長い敵（狼）は、丸い当たりのほかに背骨から尻尾までの線でも押し分ける。相手をどけるための移動量を返す
func spine_push(p: Vector3, r: float) -> Vector3:
	if kind == "beast" and not dead:
		# 巨獣の頭は体の前へ出ている。頭の下にもぐった相手を、顔の横へ出す
		var hf := forward()
		hf.y = 0
		hf = hf.normalized()
		var ho := p - global_position
		ho.y = 0
		var hs := hf.cross(Vector3.UP)
		var lat := ho.dot(hs)
		var ha := ho.dot(hf)
		if ha < 1.0 or ha > 4.2 or absf(lat) > 1.5:
			return Vector3.ZERO
		return hs * (1.0 if lat >= 0.0 else -1.0) * minf(1.5 - absf(lat), 0.12)
	if kind != "wolf" or dead:
		return Vector3.ZERO
	var f := forward()
	f.y = 0
	f = f.normalized()
	var off := p - global_position
	off.y = 0
	var along := off.dot(f)
	var near := f * clampf(along, -1.45, 0.75)
	var gap := off - near
	var md := r + 0.38
	if gap.length() >= md:
		return Vector3.ZERO
	var side := f.cross(Vector3.UP)
	side *= 1.0 if off.dot(side) >= 0.0 else -1.0
	# 尻尾の先では横へ回り込ませる（後ろから攻める人が届かなくならないように）
	return (gap.normalized() + side).normalized() * (md - gap.length()) * 0.5

var last_call := ""       # 直前に出した合図（続けて同じ印を出さない）
var last_call_t := -99.0

func _start_attack(a: Dictionary, chained := false) -> void:
	atk_cur = a
	# 仲間コール：合図の出る大技は、読んで呼べるだけの間をとる
	if battle.calls and a.has("call"):
		atk_cur = a.duplicate()
		atk_cur.windup = float(a.windup) * 1.35 + 0.2
		atk_cur.power = float(a.power) * 1.4   # 放っておくと痛い
		last_call = a.call
		last_call_t = battle.elapsed
	state = "windup"
	st_t = 0.0
	cools[a.id] = float(a.cool)
	hit_done.clear()
	if not chained:
		repeat_left = int(a.get("repeat", [1, 1])[min(phase, 1)]) - 1 if a.has("repeat") else 0
	atk_dir = forward()
	if target == null or not is_instance_valid(target) or target.dead:
		target = battle.enemy_pick_target(self)
	if a.get("far_target", false):
		var far := -1.0
		for f in battle._alive_party():
			var dd: float = global_position.distance_to(f.global_position)
			if dd > far:
				far = dd; target = f
	if target:
		atk_dir = flat_dir_to(target.global_position)
		face_dir(atk_dir, 1.0)
	atk_origin = global_position
	if a.get("leap", false) and target:
		# 跳躍：狙った仲間の足元に予兆を出し、そこへ飛び込む
		leap_from = global_position
		atk_origin = Vector3(target.global_position.x, global_position.y, target.global_position.z)
		atk_dir = flat_dir_to(target.global_position)
	body.play(a.get("anim", "windup") + ("_windup" if a.get("anim", "") == "swipe" else ""))
	if a.get("anim", "") == "roar":
		body.play("roar")
		Game.sfx("roar", -4, 0.85)
	counter_ok = a.get("counterable", false)
	_make_telegraph(a)
	if a.has("warn"):
		battle.banner(a.warn, Color(1, 0.4, 0.35))
	battle.on_enemy_windup(self, a)
	Game.sfx("warn", -14 if kind != "beast" else -8, 1.0)

func _make_telegraph(a: Dictionary) -> void:
	_clear_tele()
	tele = MeshInstance3D.new()
	var q := QuadMesh.new()
	tele_mat = ShaderMaterial.new()
	tele_mat.shader = TELE
	tele_mat.render_priority = -1
	if a.shape == "circle":
		q.size = Vector2.ONE * float(a.size)
		tele_mat.set_shader_parameter("shape", 0)
	else:
		q.size = Vector2(float(a.size), float(a.length))
		q.center_offset = Vector3(0, float(a.length) * 0.5, 0)
		tele_mat.set_shader_parameter("shape", 1)
		tele_mat.set_shader_parameter("band_size", q.size)
	q.orientation = PlaneMesh.FACE_Z
	tele.mesh = q
	tele.material_override = tele_mat
	tele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	battle.add_child(tele)
	var c := atk_origin + atk_dir * float(a.get("offset", 0.0))
	tele.global_position = Vector3(c.x, 0.04, c.z)
	tele.rotation = Vector3(-PI * 0.5, atan2(-atk_dir.x, -atk_dir.z), 0)
	if a.get("leap", false):
		# 跳びかかりの着地点：光の柱と、縮んでいく照準の輪
		var beam := MeshInstance3D.new()
		var cy := CylinderMesh.new(); cy.top_radius = 0.22; cy.bottom_radius = 0.4; cy.height = 9.0; cy.cap_top = false; cy.cap_bottom = false
		beam.mesh = cy
		var bm := Toon.fx_mat(Color(1.0, 0.25, 0.22), 11)
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tele.add_child(beam)
		beam.global_position = tele.global_position + Vector3(0, 4.5, 0)
		beam.global_rotation = Vector3.ZERO
		var ring := MeshInstance3D.new()
		var rq := QuadMesh.new(); rq.size = Vector2.ONE * float(a.size) * 2.2
		ring.mesh = rq
		var rm := Toon.fx_mat(Color(1.0, 0.25, 0.22), 2)
		rm.set_shader_parameter("thick", clampf(1.6 / rq.size.x, 0.08, 1.0))
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tele.add_child(ring)
		ring.position = Vector3(0, 0, 0.02)
		var w := float(a.windup) * _tempo()
		var tw := ring.create_tween()
		tw.tween_property(ring, "scale", Vector3.ONE * 0.45, w).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if a.shape == "line":
		# 帯は向いている方向へ伸びる。QuadMesh の +Y がワールドの前方になるよう回す
		tele.basis = Basis.looking_at(Vector3.DOWN, atk_dir)
		tele.global_position = Vector3(atk_origin.x, 0.04, atk_origin.z)

func _clear_tele() -> void:
	if tele and is_instance_valid(tele):
		tele.queue_free()
	tele = null

# 怒り状態のボスは予兆と硬直が短くなる
func _tempo() -> float:
	return 0.82 if data.get("boss", false) and phase >= 1 else 1.0

func _windup(delta: float) -> void:
	var w := float(atk_cur.windup) * _tempo()
	if tele_mat:
		tele_mat.set_shader_parameter("fill", clamp(st_t / w, 0.0, 1.0))
	if atk_cur.get("leap", false):
		# 後半で跳び上がって着地点へ
		var u: float = clamp((st_t / w - 0.45) / 0.55, 0.0, 1.0)
		var p := leap_from.lerp(atk_origin, u * u * (3.0 - 2.0 * u))
		position = Vector3(p.x, position.y, p.z)
		body.position.y = sin(u * PI) * 5.0
	if st_t >= w:
		if atk_cur.get("leap", false):
			position = Vector3(atk_origin.x, position.y, atk_origin.z)
			body.position.y = 0.0
		state = "active"
		st_t = 0.0
		body.play("attack" if atk_cur.get("anim", "") != "swipe" else "swipe")
		if atk_cur.has("dash"):
			dash_left = float(atk_cur.length)
		else:
			_strike_area()
		_impact_fx()

func _impact_fx() -> void:
	var a := atk_cur
	if a.shape == "circle" and not a.has("dash"):
		var c := atk_origin + atk_dir * float(a.get("offset", 0.0))
		Fx.ring(c, Color(1.0, 0.75, 0.5), float(a.size) * 1.1, 0.35)
		if float(a.size) > 5.0:
			HitFeel.add_trauma(0.7)
			Game.sfx("impact_big", -3)
			Fx.dust(c, float(a.size) * 0.5)
		else:
			Game.sfx("hit_heavy", -10)

func _active(delta: float) -> void:
	if atk_cur.has("dash") and dash_left > 0.0:
		var step := float(atk_cur.dash) * delta
		position += atk_dir * step
		dash_left -= step
		body.moving = 1.0
		_strike_area(true)
		# 狼は当てた相手の手前で止まる（頭と胴が相手の中へ入り込まないように）
		if kind == "wolf":
			for f in hit_done:
				if is_instance_valid(f):
					var rel: Vector3 = f.global_position - global_position
					if rel.dot(atk_dir) > 0.0 and rel.dot(atk_dir) < 1.6 and absf(rel.dot(atk_dir.cross(Vector3.UP))) < 0.7:
						dash_left = 0.0
	if st_t >= float(atk_cur.active):
		state = "recover"
		st_t = 0.0
		counter_ok = false
		_clear_tele()
		body.play("idle")

# 予兆の範囲に入っている仲間に当てる
func _strike_area(moving := false) -> void:
	var a := atk_cur
	for f in battle.party:
		if f.dead or hit_done.has(f):
			continue
		if not _in_shape(f.global_position, moving):
			continue
		hit_done[f] = true
		battle.enemy_hits(self, f, float(a.power))

func _in_shape(p: Vector3, moving: bool) -> bool:
	var a := atk_cur
	if a.shape == "circle":
		var c := atk_origin + atk_dir * float(a.get("offset", 0.0))
		if moving:
			c = global_position
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		return d <= float(a.size) * 0.5
	var rel := p - atk_origin
	if moving:
		var rel2 := p - global_position
		return Vector2(rel2.x, rel2.z).length() < radius + 0.9
	var along := rel.dot(atk_dir)
	var side := abs(rel.dot(atk_dir.cross(Vector3.UP)))
	return along >= -0.5 and along <= float(a.length) and side <= float(a.size) * 0.5

# 範囲内か（AIの回避用）
func danger_for(p: Vector3) -> bool:
	if state != "windup":
		return false
	return _in_shape(p, false)

func time_to_hit() -> float:
	if state != "windup":
		return 99.0
	return float(atk_cur.windup) - st_t

# 連携技：同じ攻撃をくり返す(連続突進)か、続けて別の技を出す(返し爪など)
func _follow_up() -> void:
	if dead or down > 0.0 or stun > 0.0:
		repeat_left = 0
		return
	if repeat_left > 0:
		repeat_left -= 1
		_start_attack(atk_cur, true)
		return
	var nx: String = atk_cur.get("next", "")
	var ch := float(atk_cur.get("next_chance", 1.0))
	if phase >= 1:
		ch = float(atk_cur.get("next_chance_rage", ch))
	if nx == "" or randf() > ch:
		return
	for a in data.attacks:
		if a.id == nx:
			_start_attack(a, true)
			return

func _cancel_attack() -> void:
	repeat_left = 0
	if atk_cur.get("leap", false):
		body.position.y = 0.0
	if state in ["windup", "active"]:
		state = "recover"
		st_t = 0.0
		atk_cur = {"recovery": 0.5}
		counter_ok = false
		_clear_tele()
		body.play("hurt")   # 振り上げた腕のまま固まらない

# 被弾
func on_hit(dmg: int, kb: Vector3, launch: float, cls: String, brk := 0.0) -> void:
	hp = max(0, hp - dmg)
	combo_taken += 1
	combo_timer = 1.6
	body.hit_flash(Color(1.0, 0.92, 0.85))
	var heavy := cls == "heavy"
	if armor > 0.0 and armor_broken <= 0.0:
		# ブレイクゲージ：術技・交代攻撃だけが削る（通常攻撃は 0）
		armor = max(0.0, armor - brk)
		if armor <= 0.0:
			break_armor(false)
		vel += kb * 0.15
	else:
		var weight := 1.0 if kind != "beast" else 0.15
		vel = kb * 3.0 * weight
		# 仲間コール：予兆に入った敵は、殴っても止まらない（避けるか、仲間に止めてもらう）
		# 大きな敵は倒れるまでひるまない。小さな敵も、殴られ続けると踏みとどまって反撃に出る（一方的に殴れない）
		var firm: bool = kind in ["golem", "beast"] or combo_taken >= 14
		if battle.calls and down <= 0.0 and armor_broken <= 0.0 and (firm or state in ["windup", "active"]):
			vel *= 0.2
			if hp <= 0:
				die()
			return
		if launch > 0.0 and kind in ["wolf", "bat"]:
			vy = launch; air = true
			down = 0.9
		elif heavy:
			stun = max(stun, 0.5)
		else:
			stun = max(stun, 0.3)
		if body.anim != "down":
			body.play("hurt")
	if hp <= 0:
		die()

func break_armor(by_boost: bool) -> void:
	armor = 0.0
	armor_broken = 10.0 if not data.get("boss", false) else 7.0
	down = 2.5 if not data.get("boss", false) else 3.5
	if battle.calls:
		armor_broken = down   # 仲間コールでは、倒れている間だけが大きな稼ぎどころ
	_cancel_attack()
	battle.on_break(self)

func shoot_down() -> void:
	shot_down = 6.0
	down = 3.0
	_cancel_attack()

func die() -> void:
	if dead:
		return
	dead = true
	_clear_tele()
	body.play("die")
	died.emit(self)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func(): Fx.burst(center(), Color(1, 0.9, 0.7), 2.0, 0.3))
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(queue_free)
