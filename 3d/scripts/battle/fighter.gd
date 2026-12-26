# 仲間（操作キャラにも、AIにもなる）
class_name Fighter
extends Actor

const D := preload("res://data/battle_data.gd")
const AG_MAX := 5.0          # 旧仕様の名残（AI の判定用）。いまの AG は ag_max() 段

var cid := ""
var data: Dictionary
var body: Humanoid
var controlled := false
var state := "free"        # free / move / cast / dodge / boost / strike / dead
var st_t := 0.0
var cur: Dictionary = {}
var cur_is_arte := false
var combo_i := -1
var hit_i := 0
var buffer := ""
var buffer_t := 0.0
var ag := 1.0                # AG：通常攻撃を当ててためる（1段で術技1つ）
var boost := 100.0
var target: Node3D
var move_in := Vector3.ZERO
var speed := 6.0
var dodge_dir := Vector3.ZERO
var perfect_window := 0.0
var counter_bonus := 0.0   # ジャスト回避のあとの反撃ボーナス
var cast_fx: Node3D
var arte_chain := 0
# AI
var ai_t := 0.0
var ai_strafe := 1.0
var ai_dodge_cd := 0.0
var ai_plan := ""
var low_said := false
# ガードでため → □連打で術技をつなぐ（2D版のため撃ち）
var chain_idx := 0          # 術技チェーンの何番目か（△を押すたびに次の術技）
var chain_n := 0
var assist_mul := 1.0
var ag_flash := 0.0         # AG が満タンになった瞬間の光（HUD 用）

func setup(id: String, b: Node) -> Fighter:
	cid = id
	battle = b
	data = D.CHARS[id]
	disp_name = data.name
	max_hp = data.hp
	hp = max_hp
	atk = data.atk
	speed = data.speed
	radius = 0.45
	body = Humanoid.new().setup(id)
	body.stance = true
	add_child(body)
	model = body
	ai_strafe = 1.0 if randf() < 0.5 else -1.0
	return self

func is_busy() -> bool:
	return state != "free" or stun > 0.0 or down > 0.0

func press(action: String) -> void:
	buffer = action
	buffer_t = 0.3

func _physics_process(delta: float) -> void:
	if battle == null or battle.paused_for_cut:
		return
	if dead:
		return
	phys(delta)
	if frozen:
		return
	st_t += delta
	buffer_t -= delta
	if buffer_t <= 0.0:
		buffer = ""
	perfect_window = max(0.0, perfect_window - delta)
	counter_bonus = max(0.0, counter_bonus - delta)
	ag_flash = max(0.0, ag_flash - delta)
	# AG は自然には増えない（仲間のAIだけ、術技を出せるよう少しずつ）
	if not controlled:
		ag = min(ag_max(), ag + delta * 0.12)
	# 交代攻撃のゲージ：約4.5秒でたまる（どんどん入れ替えて戦えるように）
	boost = min(100.0, boost + delta * 22.0)
	if controlled:
		# 自動テストでは操作キャラの移動も AI（battle._process）が決めるので、入力で上書きしない
		if not battle.auto:
			_read_input()
	else:
		_ai(delta)
	if down > 0.0:
		_set_anim("down")
		state = "free"
		return
	if stun > 0.0:
		_set_anim("hurt", 0.3)
		state = "free"
		return
	match state:
		"free":
			_free(delta)
		"move":
			_move(delta)
		"cast":
			_cast(delta)
		"dodge":
			_dodge(delta)

# ---------------- 入力
func _read_input() -> void:
	var v: Vector2 = Game.move_vector()
	move_in = battle.cam_relative(v)
	if battle.calls and battle.calls.open:
		return   # 仲間を選んでいる間のボタンは、選択に使う
	for a in ["attack", "dodge"] if battle.calls else ["attack", "arte", "dodge"]:
		if Input.is_action_just_pressed(a) and not (a == "attack" and battle.calls and battle.calls.shut_t > 0.2):   # 仲間を選んだ□で斬りかからない
			press(a)

# ---------------- AG（術技ゲージ）
func ag_max() -> float:
	return float(battle.chain_max)

# 通常攻撃が当たった：AG がたまる
func gain_ag(x: float) -> void:
	var before := int(ag)
	ag = min(ag_max(), ag + x)
	if int(ag) > before:
		battle.on_ag_step(self, int(ag), ag >= ag_max())

# ジャスト回避：AG が一気に最大
func fill_ag() -> void:
	ag = ag_max()
	ag_flash = 1.0
	battle.on_ag_step(self, int(ag), true)

# △：AG 1段で術技を1つ。術技中に△を押すたびに次の術技へつなぐ
func _chain_arte() -> bool:
	if ag < 1.0:
		if controlled:
			battle.toast_small(self, "AGが足りない（□でためる）")
		return false
	if state != "move" or not cur_is_arte:
		chain_idx = 0
		chain_n = 0
	ag -= 1.0
	var ar: Dictionary = data.artes[chain_idx % data.artes.size()]
	chain_idx += 1
	chain_n += 1
	_start_arte(ar, true)
	battle.on_chain(self, chain_n, ag < 1.0)
	return true

func _free(delta: float) -> void:
	arte_chain = 0
	if buffer != "":
		if _try_action(buffer):
			buffer = ""
			return
	var mv := move_in
	if mv.length() > 1.0:
		mv = mv.normalized()
	var spd := speed * mv.length()
	position += mv * speed * delta
	if mv.length() > 0.1:
		face_dir(mv, 0.25)
		body.run = clamp(mv.length(), 0.3, 1.0)
		_set_anim("run")
	else:
		body.run = 0.0
		_set_anim("idle")
		if target and is_instance_valid(target) and global_position.distance_to(target.global_position) < 12.0:
			face_dir(flat_dir_to(target.global_position), 0.08)

func _try_action(a: String) -> bool:
	match a:
		"attack":
			if state == "free":
				_start_combo(0)
				return true
			if state == "move" and not cur_is_arte and combo_i >= 0 and combo_i + 1 < data.combo.size() and _can_cancel():
				_start_combo(combo_i + 1)
				return true
			# 仲間コールのバトル：□だけで、通常攻撃の締めから術技へつながる
			if battle.calls and state == "move" and not cur_is_arte and combo_i + 1 >= data.combo.size() and _can_cancel():
				var ar: Dictionary = data.artes[chain_idx % data.artes.size()]
				chain_idx += 1
				_start_arte(ar, true)
				return true
		"arte":
			if state == "free" or (state == "move" and _can_cancel()):
				return _chain_arte()
		"arte1", "arte2", "arte3":
			var idx := int(a.substr(4)) - 1
			var ar: Dictionary = data.artes[idx]
			# 仲間のAI用：AG 1段で好きな術技を1つ
			if ag < 1.0:
				return false
			if state == "free" or (state == "move" and _can_cancel() and cur.get("id", "") != ar.id):
				ag -= 1.0
				chain_n = 0
				_start_arte(ar, true)
				return true
		"dodge":
			if state == "free" or (state == "move" and _can_cancel()):
				_start_dodge()
				return true
	return false

func _can_cancel() -> bool:
	var hits: Array = cur.get("hit", [0.1])
	return st_t >= float(hits[hits.size() - 1]) + 0.03

func _face_target_now() -> void:
	var tg = battle.pick_target(self)
	if tg:
		target = tg
		if global_position.distance_to(tg.global_position) < 14.0:
			face_dir(flat_dir_to(tg.global_position), 1.0)
	elif move_in.length() > 0.2:
		face_dir(move_in, 1.0)

func _start_combo(i: int) -> void:
	combo_i = i
	cur = data.combo[i]
	cur_is_arte = false
	_begin_move()
	if data.role == "gunner":
		Game.sfx("shot", -10, randf_range(0.95, 1.1))
	else:
		Game.sfx("swing%d" % (1 + i % 3), -8, randf_range(0.95, 1.1) * (1.25 if data.role == "brawler" else 1.0))

func _start_arte(ar: Dictionary, free := false) -> void:
	if not free:
		ag -= float(ar.ag)
	if controlled:
		battle.tut_note("arte")
	cur = ar
	cur_is_arte = true
	combo_i = -1
	arte_chain += 1
	_face_target_now()
	if ar.has("cast"):
		state = "cast"
		st_t = 0.0
		hit_i = 0
		_set_anim("cast")
		cast_fx = Fx.circle(global_position, ar.color, 2.4, float(ar.cast) + 0.2)
		Game.sfx("cast", -8)
		battle.arte_name(self, ar.name, ar.color)
		return
	battle.arte_name(self, ar.name, ar.color)
	_begin_move()
	Game.sfx("charge", -10, 1.2)
	if data.role != "gunner":
		Game.sfx("swing3", -6, 0.9)
	# 術技の発動：足元に技の色の輪と光
	Fx.ring(global_position, ar.color, 3.0, 0.3)
	Fx.burst(center(), ar.color, 0.9, 0.14)

var magnet_t := 0.0
var magnet_v := Vector3.ZERO

func _begin_move() -> void:
	_face_target_now()
	state = "move"
	st_t = 0.0
	hit_i = 0
	var anim: String = cur.anim
	swing_i = -1
	if cur.has("swings"):
		_next_swing()
	else:
		body.play(anim, float(cur.len), float(cur.hit[0]) if (cur.hit as Array).size() == 1 else -1.0)
	if cur.has("dash"):
		vel = forward() * float(cur.dash)
	# 吸い付き踏み込み：近接技は、届きそうで届かない敵へ最初の0.14秒で間合いを詰める（空振りに見せない）
	magnet_t = 0.0
	if data.role != "gunner" and not cur.has("proj") and not cur.has("heal") and target and is_instance_valid(target) and target.alive():
		var to: Vector3 = target.global_position - global_position
		to.y = 0
		var dist := to.length() - float(target.radius)
		var reach := float(cur.get("reach", 2.0))
		if dist > reach * 0.6 and dist < reach + 3.0 and forward().dot(to.normalized()) > 0.5:
			magnet_t = 0.14
			magnet_v = to.normalized() * min(dist - reach * 0.55, 2.6) / magnet_t

# 連続技：1ヒットごとに別の振りを出す（swings=動きの並び）。武器が届く瞬間を、それぞれの当たる時刻に合わせる
var swing_i := -1
func _next_swing() -> void:
	swing_i += 1
	var hits: Array = cur.hit
	var to_hit: float = maxf(float(hits[swing_i]) - st_t, 0.04)
	var end: float = _swing_from(swing_i + 1) if swing_i + 1 < hits.size() else float(cur.len)
	body.play(cur.swings[swing_i], maxf(end - st_t, to_hit + 0.12), to_hit)

# i 発目の振りかぶりを始める時刻：前の当たりのすぐ後。間が空く時は、前の振りの残心を見せてから
func _swing_from(i: int) -> float:
	return maxf(float(cur.hit[i - 1]) + 0.02, float(cur.hit[i]) - 0.16)

func _cast(delta: float) -> void:
	if move_in.length() > 0.1 and controlled:
		face_dir(move_in, 0.1)
	if st_t >= float(cur.cast):
		_begin_move()

func _move(delta: float) -> void:
	var hits: Array = cur.hit
	if magnet_t > 0.0:
		var dt: float = min(delta, magnet_t)
		position += magnet_v * dt * (magnet_t / 0.14) * 2.0
		magnet_t -= delta
	if cur.has("lunge") and st_t < float(cur.len) * 0.6:
		position += forward() * float(cur.lunge) * delta
	if cur.has("swings") and swing_i + 1 < hits.size() and hit_i > swing_i and st_t >= _swing_from(swing_i + 1):
		_next_swing()
	while hit_i < hits.size() and st_t >= float(hits[hit_i]):
		_do_hit(hit_i)
		hit_i += 1
	# コンボ・術技のつなぎ
	if buffer != "" and _try_action(buffer):
		buffer = ""
		return
	if st_t >= float(cur.len):
		# つなぎの受付：術技のあと少しだけ待つ（△の押し遅れを拾う）
		if cur_is_arte and ag >= 1.0 and st_t < float(cur.len) + 0.3:
			return
		if cur_is_arte:
			battle.on_chain_end(self, chain_n)
		state = "free"
		combo_i = -1 if st_t > float(cur.len) + 0.25 else combo_i
		cur = {}

func _start_dodge() -> void:
	if controlled:
		battle.tut_note("dodge")
	state = "dodge"
	st_t = 0.0
	var d := move_in if move_in.length() > 0.2 else -forward()
	dodge_dir = d.normalized()
	invuln = 0.34
	perfect_window = 0.22
	face_dir(dodge_dir, 1.0)
	body.play("dash", 0.42)
	Game.sfx("jump", -12, 1.3)
	Fx.dust(global_position, 1.1)

# 回避：一瞬で大きく滑り込むダッシュ（約5m）。残像を残す
const DODGE_T := 0.38
const DODGE_SPEED := 27.0
func _dodge(delta: float) -> void:
	var k := 1.0 - st_t / DODGE_T
	position += dodge_dir * DODGE_SPEED * k * k * delta * 1.6
	if int(st_t / 0.035) != int((st_t - delta) / 0.035) and st_t < DODGE_T * 0.8:
		Fx.streak(center(), data.color, dodge_dir)
	if st_t >= DODGE_T:
		state = "free"

func _set_anim(a: String, len := 0.0) -> void:
	if body.anim != a or (len > 0.0 and body.anim_len <= 0.0):
		body.play(a, len)

# ---------------- 攻撃の当たり
func _do_hit(i: int) -> void:
	var last := i == (cur.hit as Array).size() - 1
	var cls: String = cur.get("class", "light")
	if last and cur.has("finish_class"):
		cls = cur.finish_class
	var col: Color = cur.get("color", data.color)
	if cur.has("heal"):
		for f in battle.party:
			if f.alive():
				f.heal(int(f.max_hp * float(cur.heal)))
				Fx.pillar(f.global_position, Color(0.5, 1.0, 0.6), 0.6, 3.0, 0.6)
		Game.sfx("heal", -6)
		battle.chat_event("heal")
		return
	if cur.has("proj"):
		var pj: Dictionary = cur.proj
		var left: bool = pj.get("left", false) or (pj.get("alt", false) and i % 2 == 1)
		var from := body.muzzle(left) if data.role == "gunner" else center() + forward() * 0.6
		if cur.get("anim", "") == "wave":
			from = global_position + forward() * 0.8 + Vector3(0, 0.3, 0)
		var dir := forward()
		var tg = target if target and is_instance_valid(target) and target.alive() else battle.pick_target(self)
		if tg and pj.get("shape", "") != "wave":
			dir = (tg.center() - from).normalized()
		battle.spawn_projectile(self, from, dir, pj, float(cur.power), cls, col, tg)
		var snd := "shot" if pj.shape == "bullet" else ("fire" if pj.shape == "fire" else "magic")
		Game.sfx(snd, -9 if snd != "fire" else -5, randf_range(0.95, 1.1))
		if pj.shape == "wave":
			_swing_fx(col, 1.8, PI * 0.5 - 0.3)
			Fx.dust(global_position + forward() * 1.0, 1.2)
		return
	if cur.has("at_target"):
		var tg = target if target and is_instance_valid(target) and target.alive() else battle.pick_target(self)
		var p = tg.global_position if tg else global_position + forward() * 5.0
		battle.area_attack(self, p, cur.at_target, float(cur.power), cls, col)
		return
	# 近接
	var reach := float(cur.get("reach", 2.0))
	var arc := deg_to_rad(float(cur.get("arc", 100)))
	var any := false
	for e in battle._alive_enemies():
		if not e.alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0
		var dist = to.length() - e.radius
		if dist > reach:
			continue
		if to.length() > 0.3 and forward().angle_to(to.normalized()) > arc * 0.5:
			continue
		var kb := to.normalized() * float(cur.get("knock", 1.0))
		battle.resolve_hit(self, e, float(cur.power), cls, kb, float(cur.get("launch", 0.0)), col)
		any = true
	_melee_fx(i, col, any)

# 斬撃の光：武器の通り道に沿わせる。素手などで道が無い時は決まった弧
func _swing_fx(col: Color, radius: float, roll: float) -> void:
	var tr: ArrayMesh = body.trail_mesh()
	if tr:
		Fx.blade(body.global_transform, tr, col)
	else:
		Fx.slash(Transform3D(global_basis, global_position + Vector3(0, 1.1, 0)), col, radius, 2.4, roll, 0.6)

func _melee_fx(i: int, col: Color, any: bool) -> void:
	var xf := Transform3D(global_basis, global_position + Vector3(0, 1.1, 0))
	var reach := float(cur.get("reach", 2.0))
	match cur.get("fx", "slash"):
		"slash":
			_swing_fx(col, reach * 0.8, float(cur.get("roll", 0.0)))
		"thrust", "stab":
			Fx.slash(xf.translated_local(Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0)), col, reach, 0.25, PI * 0.5, reach * 0.8, 0.14)
			if cur_is_arte and i == (cur.hit as Array).size() - 1:
				Fx.ring(global_position + forward() * reach * 0.8 + Vector3(0, 1.1, 0), col, 2.6, 0.25, false)
		"rise":
			_swing_fx(col, reach * 0.8, PI * 0.5 + 0.2)
			# 打ち上げ：上へ噴き上がる火の粉と足元の衝撃
			Fx.rise_sparks(global_position + forward() * 1.2, col, 10)
			if i == 0:
				Fx.dust(global_position + forward() * 1.0, 1.4)
		"punch", "punch_big":
			var big: bool = cur.get("fx", "") == "punch_big"
			Fx.burst(global_position + forward() * 1.2 + Vector3(0, 1.2, 0), col, 0.9 if big else 0.5, 0.15)
			if big:
				Fx.ring(global_position + forward() * 1.2 + Vector3(0, 1.2, 0), col, 2.0, 0.25, false)
				Fx.dust(global_position + forward() * 1.0, 1.0)
			elif cur_is_arte:
				Fx.ring(global_position + forward() * 1.2 + Vector3(0, 1.2, 0), col, 1.1, 0.15, false)

# 被弾（battle から呼ばれる）
func on_hit(dmg: int, kb: Vector3, cls: String) -> void:
	hp = max(0, hp - dmg)
	body.hit_flash(Color(1.0, 0.35, 0.3))
	vel = kb * 4.0
	if state in ["cast"]:
		if cast_fx and is_instance_valid(cast_fx):
			cast_fx.queue_free()
	if cls == "heavy":
		down = 1.0
		vy = 4.0; air = true
	else:
		stun = 0.35
	state = "free"
	if hp <= 0:
		_die()
	elif hp < max_hp * 0.3 and not low_said:
		low_said = true
		battle.chat_char("low", cid)

func _die() -> void:
	dead = true
	state = "dead"
	body.play("down")
	died.emit(self)

func revive(frac: float) -> void:
	dead = false
	hp = int(max_hp * frac)
	state = "free"
	body.play("idle")

# ---------------- AI
func _ai(delta: float) -> void:
	ai_t -= delta
	ai_dodge_cd -= delta
	move_in = Vector3.ZERO
	var cfg: Dictionary = D.AI[cid]
	var tg: Node3D = battle.ai_target(self)
	target = tg
	if tg == null:
		if battle.tut_solo:
			# 操作ガイドの間は、その場で見守る（近い敵の方を向くだけ）
			var en: Array = battle._alive_enemies()
			if not en.is_empty():
				face_dir(flat_dir_to(en[0].global_position), 0.05)
			# 近すぎたら一歩さがって、レンの戦いをカメラからふさがない
			var lead: Node3D = battle.leader()
			if lead and global_position.distance_to(lead.global_position) < 4.5:
				move_in = -flat_dir_to(lead.global_position) * 0.5
			return
		# 敵がいないときは操作キャラについていく
		var lead: Node3D = battle.leader()
		if lead and lead != self and global_position.distance_to(lead.global_position) > 3.0:
			move_in = flat_dir_to(lead.global_position) * 0.7
		return
	# 床の予兆を避ける
	var danger: Vector3 = battle.danger_escape(self)
	if danger != Vector3.ZERO:
		if ai_dodge_cd <= 0.0 and battle.danger_soon(self) and randf() < 0.6 and state in ["free", "move"]:
			move_in = danger
			_start_dodge_ai(danger)
			ai_dodge_cd = 1.0
			return
		move_in = danger
		if state == "free":
			return
	var d = global_position.distance_to(tg.global_position) - tg.radius
	var keep: float = cfg.keep
	var to := flat_dir_to(tg.global_position)
	if state != "free" and state != "move":
		return
	# 総攻撃の間は持ち場を守る（操作キャラのまわりに固まらない）
	if battle.calls and tg.armor_broken > 0.0 and battle.calls.posts.has(cid):
		var off: Vector3 = battle.calls.posts[cid] - global_position
		off.y = 0
		if off.length() > 0.7 and off.length() < 9.0:
			move_in = off.normalized()
			return
	# 間合い
	if d > keep + 0.6:
		move_in = to
	elif d < keep - 1.5 and data.role in ["caster", "gunner"]:
		move_in = -to + to.cross(Vector3.UP) * ai_strafe * 0.5
	elif data.role in ["caster", "gunner"]:
		move_in = to.cross(Vector3.UP) * ai_strafe * 0.35
	# 前衛の仲間は、操作中の1人と同じ側から殴らない。敵を回り込んで別の側に立つ
	if data.role in ["melee", "brawler"] and state == "free" and battle.ctrl != self and not battle.ctrl.dead:
		var mine: Vector3 = -to
		var theirs: Vector3 = tg.global_position.direction_to(battle.ctrl.global_position)
		theirs.y = 0
		var lead_near: bool = battle.ctrl.global_position.distance_to(tg.global_position) < tg.radius + 3.5
		if lead_near and d < keep + 2.5 and theirs.length() > 0.1:
			var ang := theirs.signed_angle_to(mine, Vector3.UP)
			if absf(ang) < deg_to_rad(65.0):
				var tangent := Vector3.UP.cross(mine) * (1.0 if ang >= 0.0 else -1.0)
				move_in = (tangent + mine * (0.5 if d < keep * 0.6 else 0.0)).normalized()
				return
	if ai_t > 0.0:
		return
	ai_t = randf_range(0.12, 0.3)
	# 回復
	if cid == "sona" and ag >= 1.0 and battle.party_needs_heal():
		_try_action("arte2")
		return
	var in_range = d <= keep + 0.8
	if not in_range:
		return
	if randf() < float(cfg.arte_rate) and ag >= 1.0:
		var idx := randi() % 3
		if cid == "sona" and idx == 1:
			idx = 0
		press("arte%d" % (idx + 1))
		_try_action(buffer)
		buffer = ""
		return
	if data.role == "caster" and ag >= 1.0 and randf() < 0.7:
		_try_action("arte1")
		return
	if not _try_action("attack"):
		press("attack")

func _start_dodge_ai(d: Vector3) -> void:
	state = "dodge"
	st_t = 0.0
	dodge_dir = d.normalized()
	invuln = 0.32
	body.play("dodge", 0.4)
