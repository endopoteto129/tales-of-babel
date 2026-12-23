# 戦闘キャラクター（味方・敵共通）。移動・攻撃・被弾・AIを扱う。
class_name Fighter
extends Node2D

const GRAVITY := 1800.0
const ArtScript := preload("res://scripts/battle/fighter_art.gd")

var battle: Node
var team := 0                 # 0=味方 1=敵
var cid := ""                 # キャラ or 敵ID
var data: Dictionary = {}
var is_player := false
var role := "melee"
var display_name := ""

var max_hp := 100.0
var hp := 100.0
var max_tp := 0.0
var tp := 0.0
var atk := 10.0
var def := 10.0
var matk := 10.0
var mdef := 10.0
var agi := 10.0

var x := 0.0
var h := 0.0                  # 地面からの高さ
var vx := 0.0
var vy := 0.0
var facing := 1
var body := Vector2(48, 96)
var speed := 260.0
var fly_h := 0.0

var state := "idle"
var state_t := 0.0
var act: Dictionary = {}
var act_t := 0.0
var act_level := 0
var act_name := ""
var act_hits: Dictionary = {}
var act_hit_any := false
var act_spawned := 0
var combo_idx := 0
var chain_count := 0
var buffered := ""
var buffer_t := 0.0
var cast_id := ""
var cast_t := 0.0
var cast_time := 0.0
var cast_target: Fighter
var hitstun := 0.0
var invul := 0.0
var armor := 0.0
var armor_max := 0.0
var armor_regen_t := 0.0
var held := false       # HP1で踏みとどまり、とどめ演出を待っているボス
var break_t := 0.0       # ブレイク中の残り時間。終わると装甲が全快する
var resist_t := 0.0      # のけぞらない時間（ブレイク明け・連続被弾の後）
var stun_chain := 0.0    # 敵がのけぞり続けている時間
var stun_free_t := 0.0
const STUN_LIMIT := 3.5
const BREAK_TIME := 3.5
var flash_t := 0.0
var guard_t := 0.0
var guard_pressed_at := -10.0
# ガードため：ガードを押し続けると段階がたまり、攻撃ボタンで術技スロット1〜段階数を続けて放つ
# ため段階のしきい値（秒）。何段までためられるかは層で決まる（一層2・二層3…七層8）
const NORMAL_POWER := 0.4
const CHARGE_STEPS := [0.45, 0.9, 1.3, 1.7, 2.1, 2.5, 2.9, 3.3]
var charge_t := 0.0
var charge_keep_t := 0.0      # ガードを離した直後も少しだけ段階を残す
var charge_shown := 0
var chain_total := 0   # 術技コンボ：全部で何個つなぐか（0 = コンボ中でない）
var chain_pos := 0     # いま何個目か（1から）
var ghost_t := 0.0     # 残像を出す間隔
var arte_queue: Array = []    # ため撃ちで続けて出す残りのスロット
var dodge_t := 0.0       # 回避（方向＋ガード）中の残り時間
var dodge_cd := 0.0
var dodge_at := -10.0     # 回避を出した時刻（ジャスト回避の判定）
var z := 0.0             # 2.5D の奥行き（0 が手前）
var vz := 0.0
var down_t := 0.0
var dead := false
var fade := 1.0
var buffs: Dictionary = {}    # stat -> [mult, time]
var target: Fighter
var ai_t := 0.0
var ai_cd := 0.0
var cooldowns: Dictionary = {}
var cast_dmg := 0.0          # 詠唱（interrupt つきの技）の溜め中に受けたダメージ
var phase := 0
var warned := false
var arte_slots: Array = []
var arte_cd: Dictionary = {}  # 味方AI：術技ごとの次に使える時刻
var combo: Array = []
var skills: Dictionary = {}
var weak: Array = []
var resist: Array = []
var guard_rate := 0.0
var anim_t := 0.0
var landed_t := 0.0
var phoenix_used := false
var air_actions := 0
var shortcut_req := ""
var hurt_this_battle := false
var stun_mult := 1.0
var enemy_speed_mult := 1.0


func setup_party(b: Node, member: Dictionary, player: bool) -> void:
	battle = b
	team = 0
	cid = member["id"]
	data = DB.chara(cid)
	is_player = player
	role = data["role"]
	display_name = data["name"]
	max_hp = Game.max_hp(cid)
	hp = clamp(member["hp"], 0, max_hp)
	max_tp = Game.max_tp(cid)
	tp = clamp(member["tp"], 0, max_tp)
	atk = Game.stat(cid, "atk") * Game.bmod("atk_mult")
	def = Game.stat(cid, "def")
	matk = Game.stat(cid, "matk")
	mdef = Game.stat(cid, "mdef")
	agi = Game.stat(cid, "agi")
	# 案A のドット（立ち 45〜49ドット）に合わせ、当たりも少し大きく
	body = Vector2(48, 108) if cid != "john" else Vector2(58, 116)
	speed = 270.0 + agi * 1.5
	combo = data["combo"].duplicate(true)
	for k in ["combo_plus", "perfect_guard", "crit_up", "chain_plus", "fast_cast", "iron_cast", "tp_regen"]:
		if Game.has_skill(cid, k):
			skills[k] = true
	if skills.has("combo_plus"):
		var extra: Dictionary = combo[combo.size() - 2].duplicate(true)
		combo.insert(combo.size() - 1, extra)
	arte_slots = member["slots"].duplicate()
	if hp <= 0:
		hp = 0
		dead = true
		state = "down"


func setup_enemy(b: Node, eid: String, scale: float) -> void:
	battle = b
	team = 1
	cid = eid
	data = DB.enemy(eid)
	if battle.depth:
		data = DB.DepthAttacks.augment(data, battle.kind, Game.floor_num)
	role = data["ai"]
	display_name = data["name"]
	var st: Dictionary = data["stats"]
	var hp_scale = scale * (1.0 + (scale - 1.0) * 0.35) * DB.Floors.ENEMY_HP_MULT * DB.Floors.DURABILITY[clampi(Game.floor_num, 0, 7)]
	var pow_scale = scale * DB.Floors.ENEMY_POWER_MULT
	if data.get("boss", false):
		hp_scale *= DB.floor_data(Game.floor_num).get("boss_hp", 1.0)
		pow_scale *= DB.Floors.BOSS_POWER_MULT
	if Game.flags.get("allies_captured", false):
		# 頂上の一本道はレンひとり。ナインの「ヒーローは負けない」という認識が敵を弱らせている
		hp_scale *= DB.Floors.SOLO_HP_MULT
		pow_scale *= DB.Floors.SOLO_POWER_MULT
	max_hp = st["hp"] * hp_scale
	hp = max_hp
	atk = st["atk"] * pow_scale
	def = st["def"] * scale
	matk = st["matk"] * pow_scale
	mdef = st["mdef"] * scale
	agi = st["agi"]
	body = data["size"]
	speed = data["speed"]
	fly_h = data.get("fly", 0.0)
	h = fly_h
	armor_max = data.get("armor", 0.0) * scale * (1.7 if data.get("boss", false) else 1.0)
	armor = armor_max
	weak = data.get("weak", [])
	resist = data.get("resist", [])
	guard_rate = data.get("guard", 0.0)
	facing = -1
	enemy_speed_mult = Game.bmod("enemy_speed_mult")


# ------------------------------------------------------------ 基本
func ground_y() -> float:
	return battle.GROUND_Y - z * battle.Z_TO_Y if battle.depth else battle.GROUND_Y


func on_ground() -> bool:
	return h <= 0.5 and fly_h <= 0.0


func body_rect() -> Rect2:
	return Rect2(x - body.x / 2.0, ground_y() - h - body.y, body.x, body.y)


func center() -> Vector2:
	return Vector2(x, ground_y() - h - body.y / 2.0)


var _art_h := -1.0
func head() -> Vector2:
	return Vector2(x, ground_y() - h - top_h() - 10)


# 足元から頭のてっぺんまで（当たりの高さと絵の高さの大きい方）
func top_h() -> float:
	if _art_h < 0.0:
		_art_h = ArtScript.art_height(self)
	return maxf(body.y, _art_h * 0.92)


func alive() -> bool:
	return not dead


func hp_ratio() -> float:
	return hp / max_hp if max_hp > 0 else 0.0


func stat_mult(stat: String) -> float:
	if buffs.has(stat):
		return buffs[stat][0]
	return 1.0


func is_busy() -> bool:
	return state in ["act", "cast", "hit", "down", "dead", "win", "link"]


func can_act() -> bool:
	return not dead and state in ["idle", "move", "jump", "guard"] and battle.started


func set_state(s: String) -> void:
	state = s
	state_t = 0.0


# ------------------------------------------------------------ 毎フレーム
func tick(dt: float) -> void:
	anim_t += dt
	state_t += dt
	flash_t = max(0.0, flash_t - dt)
	invul = max(0.0, invul - dt)
	dodge_t = max(0.0, dodge_t - dt)
	dodge_cd = max(0.0, dodge_cd - dt)
	buffer_t = max(0.0, buffer_t - dt)
	if buffer_t <= 0.0:
		buffered = ""
	for k in cooldowns.keys():
		cooldowns[k] = max(0.0, cooldowns[k] - dt)
	for k in buffs.keys():
		buffs[k][1] -= dt
		if buffs[k][1] <= 0:
			buffs.erase(k)
	if break_t > 0.0:
		break_t -= dt
		if break_t <= 0.0 and not dead:
			_recover_from_break()
	elif armor_max > 0.0 and armor < armor_max:
		armor_regen_t -= dt
		if armor_regen_t <= 0.0:
			armor = min(armor_max, armor + armor_max * dt * 0.5)
	resist_t = max(0.0, resist_t - dt)
	if team == 1:
		if state == "hit" and break_t <= 0.0:
			stun_chain += dt
			stun_free_t = 0.0
		else:
			stun_free_t += dt
			if stun_free_t > 1.2:
				stun_chain = 0.0
	# 「循環」系のスキル（旧TP回復）：戦闘中、HPが少しずつ回復する
	if team == 0 and not dead and skills.has("tp_regen") and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.004 * dt)

	if dead:
		if team == 1:
			fade = max(0.0, fade - dt * 1.2)
		_physics(dt)
		queue_redraw()
		return

	match state:
		"hit":
			hitstun -= dt
			if hitstun <= 0.0 and on_ground_or_flyer():
				set_state("idle")
		"down":
			down_t -= dt
			if down_t <= 0.0:
				set_state("idle")
				invul = 0.5
		"act":
			if not _cancel_by_defense():
				_tick_act(dt)
		"cast":
			if not _cancel_by_defense():
				_tick_cast(dt)
		"guard":
			guard_t += dt
		"win", "link":
			pass

	if is_player:
		_tick_chain(dt)
	elif chain_total > 0:
		chain_total = 0
	if state in ["idle", "move", "jump", "guard"] and battle.started and not battle.frozen and not (team == 0 and battle.ambush_t > 0.0):
		if is_player:
			_player_control(dt)
		elif battle.combo_tut >= 0 and not (team == 1 and battle.combo_tut_attacker == self):
			vx = 0.0   # 術技コンボの練習中は、仲間も敵も待つ
		elif team == 0:
			_ally_ai(dt)
		else:
			if battle.first_strike_t <= 0.0:
				_enemy_ai(dt)
		if battle.depth and not is_player:
			_ai_depth()
			if team == 0:
				_ai_escape()
	elif battle.depth and not is_player:
		vz = 0.0
	_physics(dt)
	queue_redraw()


func on_ground_or_flyer() -> bool:
	return on_ground() or fly_h > 0.0


func _physics(dt: float) -> void:
	var grav = GRAVITY * battle.law.grav_mult(self)
	if state == "act" and act.get("float", false):
		grav *= 0.25
	if fly_h > 0.0 and not dead:
		# 飛行する敵は目標高度へ戻る
		if not (state == "act" and act.get("dive", false)):
			h = lerp(h, fly_h, min(1.0, dt * 3.0))
			vy = 0.0
	else:
		if h > 0.0 or vy > 0.0:
			vy -= grav * dt
			h += vy * dt
			if h <= 0.0:
				h = 0.0
				if vy < -300.0:
					landed_t = 0.15
				vy = 0.0
				air_actions = 0
				if state == "jump":
					set_state("idle")
				elif state == "hit" and hitstun <= 0.0:
					set_state("idle")
	landed_t = max(0.0, landed_t - dt)
	x += vx * dt
	var fr = 600.0 if on_ground() else 120.0
	if state in ["move", "act"] and act.get("dash_now", false):
		fr = 0.0
	if state != "move":
		vx = move_toward(vx, 0.0, fr * dt * 3.0)
	x = clamp(x, battle.LEFT + body.x / 2.0, battle.RIGHT - body.x / 2.0)
	if battle.depth:
		z = clampf(z + vz * dt, 0.0, battle.Z_MAX)
		# 奥ほど小さく、手前のキャラが上に重なるように描く
		var sc: float = 1.0 - z / battle.Z_MAX * 0.26
		scale = Vector2(sc, sc)
		z_index = int(battle.Z_MAX - z)
		# 攻撃を構えている敵は、技の演出より手前に（予兆を最優先で見せる）
		if team == 1 and state == "act" and act_t < float(act.get("startup", 0.0)):
			z_index += 400
		# 操作キャラは仲間より手前に（重なっても自分を見失わない）
		if is_player:
			z_index += 140
		if is_player and get_parent() is CanvasGroup:
			# 輪郭線の入れ物ごと奥行き順に並べる
			get_parent().z_index = z_index
			z_index = 0
	position = Vector2(x, ground_y() - h)


# ------------------------------------------------------------ プレイヤー操作
func _player_control(dt: float) -> void:
	# 移動はスティック（丸い遊びで読む：斜めや奥行きが取りこぼされないように）とキーボード。
	# 戦闘中の十字キーは仲間スキルなので、移動には使わない
	var mv := _move_vec()
	var dir: float = mv.x
	var dz: float = mv.y if battle.depth else 0.0
	var mag: float = Vector2(dir, dz).length()
	var slide_edge: bool = mag >= 0.6 and slide_prev < 0.6
	slide_prev = mag
	if dodge_t > 0.0:
		return
	# 回避ボタン（パッドは RT）：倒している方向へ。倒していなければ後ろへ
	if Input.is_action_just_pressed("dodge") and on_ground() and dodge_cd <= 0.0 and state in ["idle", "move", "guard"]:
		_dodge(Vector2(dir, dz) if Vector2(dir, dz).length() > 0.35 else Vector2(-facing, 0))
		return
	# タッチの［術技］は、押し続けてため、離して放つ
	if Input.is_action_just_released("arte") and on_ground():
		if fire_charge(charge_max() if in_just_window() else maxi(1, charge_stage())):
			return
	var guarding = (Input.is_action_pressed("guard") or Input.is_action_pressed("arte")) and on_ground()
	if Input.is_action_just_pressed("guard"):
		guard_pressed_at = battle.time
		# キーボードでは、方向を入れながらガードでも回避できる（パッドは RT）
		if on_ground() and Vector2(dir, dz).length() > 0.35 and dodge_cd <= 0.0:
			_dodge(Vector2(dir, dz))
			return
	if guarding:
		if state != "guard":
			set_state("guard")
			guard_t = 0.0
		vx = 0.0
		vz = 0.0
		charge_t += dt
		charge_keep_t = 0.25
		var cs := charge_stage()
		if cs > charge_shown:
			charge_shown = cs
			battle.on_charge_stage(self, cs)
		# ガード中に倒した瞬間、倒した向きへ回避（スティックの向きそのまま。奥・手前も横に取られない）
		if dodge_cd <= 0.0 and slide_edge:
			_dodge(Vector2(dir, dz))
			return
		if not Input.is_action_just_pressed("attack"):
			return
	elif state == "guard":
		set_state("idle")
	if not guarding:
		if is_player:
			Sfx.stop_charge()
		charge_keep_t -= dt
		if charge_keep_t <= 0.0:
			charge_t = 0.0
			charge_shown = 0

	if Input.is_action_just_pressed("jump") and on_ground():
		vy = 720.0
		h = 1.0
		set_state("jump")
		Sfx.play("jump")
	if Input.is_action_just_pressed("attack"):
		# ジャストの直後は最大段階、ガードでためていればその段階の術技を続けて放つ
		var n: int = charge_max() if in_just_window() else charge_stage()
		if n >= 1 and fire_charge(n):
			if in_just_window():
				battle.just_t = -10.0
			return
		_auto_face()
		_depth_assist()
		start_normal()
		return
	vz = dz * speed * 1.0
	if abs(dir) > 0.2 or abs(dz) > 0.2:
		if abs(dir) > 0.2:
			facing = 1 if dir > 0 else -1
		vx = dir * speed * (0.85 if not on_ground() else 1.0)
		if on_ground() and state != "move":
			set_state("move")
	else:
		if on_ground():
			vx = move_toward(vx, 0.0, 3000 * dt)
			if state == "move":
				set_state("idle")


# 回避：倒した方向へ一瞬で移動し、そのあいだは無敵
func _dodge(v: Vector2) -> void:
	var n := v.normalized()
	if not battle.depth:
		n = Vector2(signf(v.x) if v.x != 0.0 else float(-facing), 0)
	dodge_t = 0.16
	dodge_cd = 0.32
	dodge_at = battle.time
	invul = max(invul, 0.3)
	vx = n.x * 1150.0
	vz = n.y * 950.0
	set_state("move")
	Sfx.play("jump", 0.7)
	battle.spawn_fx("dust", Vector2(x, ground_y()), Color(1, 1, 1, 0.8), 0.8)


# 2.5D：AI は狙う相手と同じ奥行きへ寄っていく
func _ai_depth() -> void:
	var t: Fighter = target if team == 1 else battle.nearest_enemy(self)
	if t == null or not t.alive() or state not in ["idle", "move"]:
		vz = 0.0
		return
	var tz: float = t.z
	if team == 0:
		# 12-23：仲間は敵を囲むように奥行きをずらして立つ（術・銃は大きく、近接は当たる範囲で少し）
		var idx: int = maxi(0, battle.party.find(self))
		var sgn: float = 1.0 if idx % 2 == 0 else -1.0
		var off: float = (130.0 if role in ["caster", "gunner"] else 36.0) * sgn
		tz = clampf(t.z + off, 0.0, battle.Z_MAX)
		if tz == 0.0 or tz == battle.Z_MAX:
			tz = clampf(t.z - off, 0.0, battle.Z_MAX)
	var dz: float = tz - z
	vz = clampf(dz * 4.0, -speed * 0.9, speed * 0.9) if abs(dz) > battle.DEPTH_HIT * 0.4 else 0.0


# 2.5D：味方AIは、床に予告された敵の技の範囲から逃げる
func _ai_escape() -> void:
	var v: Vector2 = battle.danger_escape(self)
	if v == Vector2.ZERO:
		return
	vx = v.x * speed
	vz = v.y * speed
	if abs(v.x) > 0.1:
		facing = 1 if v.x > 0 else -1
	if state != "move" and on_ground():
		set_state("move")


static func _dpad_down() -> bool:
	for dev in Input.get_connected_joypads():
		for b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			if Input.is_joy_button_pressed(dev, b):
				return true
	return false


var slide_prev := 0.0


# 移動の向き（x：右が＋、y：奥が＋）。スティックは丸い遊び 0.22 で読み、キーボードの入力と合わせる
static func _move_vec() -> Vector2:
	var v := Vector2.ZERO
	if not _dpad_down():
		v = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up"))
	for dev in Input.get_connected_joypads():
		var st := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), -Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
		if st.length() > 0.22:
			var k: float = clampf((st.length() - 0.22) / 0.7, 0.0, 1.0)
			v = st.normalized() * k
			break
	if v.length() > 1.0:
		v = v.normalized()
	return v


static func _stick() -> Vector2:
	for dev in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
		if v.length() > 0.4:
			return v
	return Vector2.ZERO


# 2.5D：攻撃を出すとき、近くの狙っている敵の奥行きへ少し寄せる（空振りしにくく）
func _depth_assist() -> void:
	var t = battle.player_target
	if not battle.depth or t == null or not t.alive():
		return
	var dz: float = t.z - z
	if abs(dz) < 180.0:
		z += clampf(dz, -60.0, 60.0)


func _auto_face() -> void:
	var t = battle.player_target
	if t and t.alive():
		var d: float = t.x - x
		if abs(d) > 4 and not (abs(Input.get_axis("move_left", "move_right")) > 0.2):
			facing = 1 if d > 0 else -1


func charge_max() -> int:
	return Game.arte_slot_count()


func charge_speed() -> float:
	var sp: float = 1.0
	if skills.has("charge_fast"):
		sp *= 1.3
	if skills.has("charge_3"):
		sp *= 1.15
	if skills.has("charge_4"):
		sp *= 1.15
	# オーバーリミッツ中は、ためが超高速
	if is_player and battle.ovl_t > 0.0:
		sp *= 5.0
	return sp * Game.bmod("charge_speed_mult") * battle.law.charge_mult(self)


func charge_stage() -> int:
	var n := 0
	for i in range(charge_max()):
		if charge_t * charge_speed() >= CHARGE_STEPS[i]:
			n = i + 1
	return n


# ジャストガード／ジャスト回避の直後か（このときの攻撃は最大段階のため撃ち）
func in_just_window() -> bool:
	return battle.time - battle.just_t < 0.6 and battle.just_t > 0.0


# ため撃ち：スロット1〜n を続けて放つ。撃てたら true
func fire_charge(n: int) -> bool:
	if is_player and battle.just_slow:
		battle.combo_tut_just = in_just_window()
		battle.end_just_slow()
	n = mini(CHARGE_STEPS.size(), battle.law.charge_bonus(self, n))
	# 1番目から n 番目の枠の術技を、順につなげる（空の枠は飛ばす）
	var slots: Array = []
	for i in range(mini(n, arte_slots.size())):
		if arte_slots[i] != "":
			slots.append(i)
	if slots.is_empty():
		return false
	charge_t = 0.0
	charge_keep_t = 0.0
	Sfx.stop_charge(0.05)
	if state == "guard":
		set_state("idle")
	_face_input()
	_depth_assist()
	arte_queue = slots.slice(1)
	chain_total = slots.size()
	chain_pos = 1
	if not use_slot_forced(slots[0]):
		arte_queue = []
		chain_total = 0
		return false
	battle.on_chain_step(self)
	if slots.size() > 1:
		battle.on_charge_fire(self, slots.size())
	return true


func use_slot_forced(slot: int) -> bool:
	var aid: String = arte_slots[slot] if slot < arte_slots.size() else ""
	if aid == "":
		return false
	return use_arte(aid, true)


# 術技（コンボの途中も）と詠唱は、ガードか回避でいつでも止められる。
# ここで行動を止めて待機に戻すと、同じフレームの操作処理がガード／回避を出す
func _cancel_by_defense() -> bool:
	if not is_player or team != 0:
		return false
	if state == "act" and act_level < 1 and arte_queue.is_empty():
		return false
	var want_dodge: bool = Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0
	var want_jump: bool = Input.is_action_just_pressed("jump")
	if not (want_dodge or want_jump or Input.is_action_just_pressed("guard")):
		return false
	arte_queue = []
	buffered = ""
	if chain_total > 0:
		battle.on_chain_end(self, false)
		chain_total = 0
		chain_pos = 0
	act = {}
	act_level = 0
	combo_idx = 0
	chain_count = 0
	cast_id = ""
	vx = 0.0
	if on_ground():
		set_state("idle")
	else:
		# 空中：コンボをやめて落ちる。回避なら空中でそのまま身をかわす
		set_state("jump")
		if want_dodge:
			var dx: float = Input.get_axis("move_left", "move_right")
			_dodge(Vector2(dx if absf(dx) > 0.35 else float(-facing), 0))
			set_state("jump")
	return true


# 術技コンボの途中か（次の技が控えている、または最後の技を出している）
func in_chain() -> bool:
	return chain_total > 0 and state in ["act", "cast"] and (not arte_queue.is_empty() or act_level >= 1 or state == "cast")


# コンボが終わったか、止められたかを見て片づける
func _tick_chain(dt: float) -> void:
	if chain_total <= 0:
		return
	if in_chain():
		# 術技中は残像
		if state == "act" and act_level >= 1 and act.has("arte_id"):
			ghost_t -= dt
			var fx: String = act.get("fx", "")
			var fast: bool = act.get("dash_now", false) or fx in ["iai", "thrust", "rise", "punch"]
			if ghost_t <= 0.0 and fast and act_t >= act.get("startup", 0.0) * 0.5:
				ghost_t = 0.035
				battle.spawn_ghost(self)
		return
	var done: bool = chain_pos >= chain_total and arte_queue.is_empty()
	battle.on_chain_end(self, done)
	arte_queue = []
	chain_total = 0
	chain_pos = 0


# スティック（キーボードは左右）を倒している向きを向く。倒していなければ狙っている敵の方へ
func _face_input() -> void:
	var dir: float = _move_vec().x
	if absf(dir) > 0.3:
		facing = 1 if dir > 0.0 else -1
	else:
		_auto_face()


# コンボの次の近接技が届かない距離なら、踏み込んで間合いを詰める（スティックを倒していないときだけ）
func _chain_step_in(sl: int) -> void:
	var aid: String = arte_slots[sl] if sl < arte_slots.size() else ""
	var a: Dictionary = DB.arte(aid) if aid != "" else {}
	if a.is_empty() or a.has("projectile") or a.has("cast") or a.has("aoe") or not a.has("reach"):
		return
	if absf(_move_vec().x) > 0.3:
		return
	var t = battle.player_target
	if t == null or not t.alive():
		return
	var d: float = t.x - x
	var reach: float = float(a["reach"]) + float(a.get("dash", 0.0)) * 0.25
	if absf(d) <= reach * 0.9 or absf(d) > 360.0:
		return
	facing = 1 if d > 0.0 else -1
	battle.spawn_ghost(self)
	x = t.x - facing * float(a["reach"]) * 0.6
	battle.spawn_ghost(self)


# 硬直に入ったら、ため撃ちの残りを出す
func _next_queued() -> bool:
	while not arte_queue.is_empty():
		var sl: int = arte_queue.pop_front()
		# 技ごとの出だしで、スティックを倒している向きへ向き直る（倒していなければ狙っている敵へ）
		_face_input()
		_depth_assist()
		_chain_step_in(sl)
		if use_slot_forced(sl):
			chain_pos = mini(chain_pos + 1, chain_total)
			battle.on_chain_step(self)
			return true
	return false


func handle_buffered_input() -> void:
	# 行動中に押されたボタンを次の行動へ繋ぐ（先行入力）
	if not is_player:
		return
	if Input.is_action_just_pressed("attack"):
		# ジャストの直後に押した攻撃は、硬直が明けたら最大段階のため撃ちになる
		buffered = "charge" if in_just_window() else "attack"
		buffer_t = 0.3


# ------------------------------------------------------------ 行動
func start_normal() -> bool:
	if combo.is_empty():
		return false
	var idx = 0
	if state == "act" and act_level == 0:
		idx = combo_idx + 1
		if idx >= combo.size():
			return false
	var spec: Dictionary = combo[idx].duplicate()
	spec["normal"] = true
	# 通常攻撃は術技より弱く（12-09：今の4割。術技コンボを撃つほうが強いように）
	if team == 0:
		spec["power"] = float(spec.get("power", 1.0)) * NORMAL_POWER
	if not on_ground():
		spec["float"] = true
	combo_idx = idx
	chain_count = 0
	_begin_act(spec, 0, "")
	return true


func use_slot(slot: int) -> bool:
	var aid: String = arte_slots[slot] if slot < arte_slots.size() else ""
	if aid == "":
		aid = arte_slots[0] if arte_slots.size() > 0 else ""
	if aid == "":
		return false
	return use_arte(aid)


# TPは廃止（2026-12-04）。術技はガードためで出す。味方AIだけ、術技ごとの待ち時間で連発を抑える
func ai_ready(aid: String) -> bool:
	return battle.time >= float(arte_cd.get(aid, -1.0))


func _set_ai_cd(aid: String, a: Dictionary) -> void:
	if is_player:
		return
	arte_cd[aid] = battle.time + clampf(float(a.get("tp", 10)) * 0.22, 1.2, 7.0)


func arte_level(a: Dictionary) -> int:
	match a["kind"]:
		"tech":
			return 1
		"arcane":
			return 2
		"mystic":
			return 3
	return 1


func can_chain_to(level: int) -> bool:
	if state != "act":
		return true
	var phase_ok = act_t >= act.get("startup", 0.0)
	if not phase_ok:
		return false
	if level > act_level:
		return true
	if act_level == 2 and level == 1 and (skills.has("chain_plus") or Game.bmod("endless_chain") > 0.0) and chain_count < 6:
		return true
	return false


func use_arte(aid: String, forced := false) -> bool:
	var a: Dictionary = DB.arte(aid)
	var kind: String = a["kind"]
	if kind in ["spell", "heal", "support"]:
		if not on_ground():
			return false
		if state == "act" and not forced and not can_chain_to(1):
			return false
		var tgt = _pick_cast_target(a)
		if tgt == null:
			return false
		_set_ai_cd(aid, a)
		cast_id = aid
		cast_t = 0.0
		var ct: float = a["cast"] * Game.bmod("cast_mult") * battle.law.cast_mult(self)
		if skills.has("fast_cast"):
			ct *= 0.8
		cast_time = ct
		cast_target = tgt
		act = {}
		set_state("cast")
		vx = 0.0
		Sfx.play("cast")
		return true
	var lvl = arte_level(a)
	if state == "act" and not forced and not can_chain_to(lvl):
		return false
	if state == "act" and lvl <= act_level:
		chain_count += 1
	_set_ai_cd(aid, a)
	var spec: Dictionary = a.duplicate()
	spec["arte_id"] = aid
	if not on_ground():
		spec["float"] = true
	_begin_act(spec, lvl, a["name"])
	return true


func _pick_cast_target(a: Dictionary) -> Fighter:
	if a["kind"] == "heal":
		if a.get("revive", false):
			return battle.weakest_ally(self, true)
		return battle.weakest_ally(self, false)
	if a["kind"] == "support":
		return self
	if team == 0 and is_player and battle.player_target and battle.player_target.alive():
		return battle.player_target
	return battle.nearest_enemy(self)


func _begin_act(spec: Dictionary, level: int, name: String) -> void:
	act = spec
	act_t = 0.0
	act_level = level
	act_name = name
	act_hits = {}
	act_hit_any = false
	act_spawned = 0
	set_state("act")
	if spec.has("jump"):
		vy = spec["jump"]
		h = max(h, 1.0)
	if not on_ground() and not spec.has("jump"):
		vy = max(vy, 60.0)
	if name != "":
		battle.on_arte_used(self, name, level, str(spec.get("arte_id", "")))
		Sfx.play("slash", 0.8)
	elif spec.has("projectile"):
		pass
	else:
		Sfx.play("slash", 1.1 + combo_idx * 0.08, -6)


func _tick_act(dt: float) -> void:
	act_t += dt
	handle_buffered_input()
	var su: float = act.get("startup", 0.1)
	var ac: float = act.get("active", 0.1)
	var rc: float = act.get("recovery", 0.2)
	if act_t >= su and not act.get("_arte_fx", false) and act.has("arte_id"):
		act["_arte_fx"] = true
		battle.on_arte_strike(self)
	if act_t >= su and act_t < su + ac:
		act["dash_now"] = act.has("dash")
		if act.has("dash"):
			vx = facing * act["dash"]
		if act.get("dive", false):
			h = move_toward(h, 0.0, 900.0 * dt)
		if team == 1 and act.get("support", false) and not act.get("_fx_done", false):
			act["_fx_done"] = true
			battle.enemy_special(self, act)
		if act.has("projectile"):
			_spawn_projectiles()
		elif act.has("aoe") and act_spawned == 0:
			act_spawned = 1
			var tx = x + facing * act["aoe"].get("range", 260)
			var tgt = battle.nearest_enemy(self) if team == 0 else target
			var tz: float = z
			if tgt and abs(tgt.x - x) < act["aoe"].get("range", 260) + 200:
				tx = tgt.x
				tz = tgt.z
			if act["aoe"].has("pattern"):
				battle.spawn_depth_pattern(self, act, tx, tz, tgt)
			else:
				battle.spawn_aoe(self, act, tx, act.get("power", 1.0), tz)
		if act.has("reach") or (not act.has("projectile") and not act.has("aoe") and not act.get("support", false)):
			_melee_hits()
	else:
		act["dash_now"] = false
	if act_t >= su + ac:
		if team == 0 and not arte_queue.is_empty() and _next_queued():
			return
		# 硬直中はキャンセル受付
		if team == 0 and buffered != "":
			var b = buffered
			buffered = ""
			if b == "attack" and act_level == 0:
				if start_normal():
					return
			elif b == "charge":
				battle.just_t = -10.0
				if fire_charge(charge_max()):
					return
			elif b.begins_with("arte"):
				if use_slot(int(b.substr(4))):
					return
		if not is_player and team == 0 and _ai_follow_up():
			return
	if team == 1 and act.get("chain_left", 0) > 0 and act_t >= su + ac + act.get("chain_gap", 0.12):
		# 連撃：短い間で同じ技を続けて出す（見切りの練習台）
		var nx: Dictionary = act.duplicate(true)
		nx["chain_left"] = act["chain_left"] - 1
		nx["startup"] = act.get("chain_windup", 0.3) / enemy_speed_mult
		nx.erase("_fx_done")
		var tgt2 = target
		if tgt2 and is_instance_valid(tgt2):
			facing = 1 if tgt2.x > x else -1
		_begin_act(nx, 1, "")
		return
	if act_t >= su + ac + rc:
		act = {}
		act_level = 0
		combo_idx = 0
		chain_count = 0
		set_state("idle" if on_ground() else "jump")


func _spawn_projectiles() -> void:
	var p: Dictionary = act["projectile"]
	var count: int = p.get("count", 1)
	var interval: float = p.get("interval", 0.1)
	var su: float = act.get("startup", 0.1)
	while act_spawned < count and act_t >= su + act_spawned * interval:
		battle.spawn_projectile(self, act, act.get("power", 1.0))
		act_spawned += 1
		if act.get("normal", false) or p.get("shape", "") == "bullet":
			Sfx.play("shot", 1.0 + randf() * 0.1, -4)
		else:
			Sfx.play("magic", 1.3, -8)
	# active 時間内に撃ち切れない分を延長
	if act_spawned < count:
		act["active"] = max(act.get("active", 0.1), act_t - su + interval)


func _melee_hits() -> void:
	var reach: float = act.get("reach", 70)
	var height: float = act.get("height", body.y)
	var off: float = act.get("offset", 0.0)
	var cx = x + facing * (body.x / 2.0 + reach / 2.0 + off)
	if off < 0:
		cx = x + facing * (body.x / 2.0 + reach / 2.0) + off * facing
		if act.get("fx", "") in ["quake", "mystic"]:
			cx = x
	var top = ground_y() - h - body.y / 2.0 - height / 2.0
	var r = Rect2(cx - reach / 2.0, top, reach, height)
	var hits: int = act.get("hits", 1)
	var interval: float = act.get("hit_interval", 0.1)
	for f in battle.opponents(self):
		if not f.alive():
			continue
		if not r.intersects(f.body_rect()) or not battle.depth_ok(z, f.z):
			continue
		if battle.can_evade(f, act):
			battle.on_evade(f, self)
			continue
		var rec: Array = act_hits.get(f, [0, -10.0])
		if rec[0] >= hits or act_t - rec[1] < interval:
			continue
		rec[0] += 1
		rec[1] = act_t
		act_hits[f] = rec
		act_hit_any = true
		var power: float = act.get("power", 1.0)
		battle.apply_hit(self, f, act, power, false)


# ------------------------------------------------------------ 詠唱
func _tick_cast(dt: float) -> void:
	cast_t += dt
	if cast_target == null or (not cast_target.alive() and not DB.arte(cast_id).get("revive", false)):
		cast_target = _pick_cast_target(DB.arte(cast_id))
		if cast_target == null:
			set_state("idle")
			return
	if cast_t >= cast_time:
		var a: Dictionary = DB.arte(cast_id)
		battle.on_arte_used(self, a["name"], 1, cast_id)
		battle.resolve_spell(self, cast_id, cast_target)
		set_state("act")
		act = {"startup": 0.0, "active": 0.0, "recovery": 0.35}
		act_t = 0.0
		act_level = 1


# ------------------------------------------------------------ 被弾
func take_hit(dmg: int, knock: float, launch: float, from_dir: int, stun: float, heavy: bool) -> void:
	if held:
		return
	if holds_at_one() and hp - dmg < 1.0:
		hp = 1.0
		battle.on_boss_held(self)
		return
	hp = max(0.0, hp - dmg)
	if team == 1 and battle.combo_tut >= 0:
		hp = max_hp
	flash_t = 0.07
	if is_player and state != "guard":
		Sfx.stop_charge()
	if team == 0:
		hurt_this_battle = true
	if hp <= 0.0:
		die(from_dir)
		return
	if is_player and battle.ovl_t > 0.0:
		return  # オーバーリミッツ中はのけぞらない
	if team == 1 and state == "act" and act.has("interrupt") and act_t < act.get("startup", 0.0):
		cast_dmg += dmg
		if cast_dmg >= max_hp * float(act["interrupt"]):
			battle.on_interrupt(self)
			act = {}
			act_level = 0
			_stagger(1.3, from_dir, 140)
			return
		# 詠唱中はのけぞらない（決まった量を殴り込むまで止まらない）
		return
	if armor_max > 0.0 and break_t <= 0.0:
		# ボスは割れにくい（1戦で2〜3回ブレイクする程度。ブレイクを狙って攻める価値を残す）
		armor -= (dmg * 0.6 + 6) * 0.5 * (0.2 if data.get("boss", false) else 1.0)
		armor_regen_t = 3.5 if not data.get("boss", false) else 2.2
		if resist_t > 0.0:
			# ブレイク明けの立て直し中は割れない
			armor = max(armor, 1.0)
		if armor <= 0.0:
			armor = 0.0
			break_t = BREAK_TIME
			stun_chain = 0.0
			battle.on_break(self)
			_stagger(1.6, from_dir, 200)
		return
	if team == 1 and break_t <= 0.0:
		if resist_t > 0.0:
			return
		if stun_chain > STUN_LIMIT:
			# のけぞり続けた敵は踏ん張って抜け出す（無限コンボ防止）
			stun_chain = 0.0
			resist_t = 1.6
			hitstun = 0.0
			battle.popup_text(head(), "踏ん張り！", Color(1.0, 0.75, 0.4), 18)
			if on_ground_or_flyer() and state == "hit":
				set_state("idle")
			return
	if state == "cast" and skills.has("iron_cast"):
		return
	if state == "cast":
		battle.popup_text(head(), "詠唱中断！", Color(1, 0.6, 0.6), 18)
	act = {}
	act_level = 0
	combo_idx = 0
	vx = from_dir * knock
	if launch > 0.0:
		vy = launch
		h = max(h, 2.0)
	elif not on_ground() and fly_h <= 0.0:
		vy = max(vy, 120.0)
	hitstun = (0.28 + knock / 900.0) * stun
	set_state("hit")


# とどめ演出のあるボスは、HP1で踏みとどまる
func holds_at_one() -> bool:
	return team == 1 and data.get("boss", false) and DB.Finishers.DATA.has(cid) and not battle.finishing


func _recover_from_break() -> void:
	armor = armor_max
	resist_t = 6.0 if data.get("boss", false) else 3.0
	stun_chain = 0.0
	hitstun = 0.0
	if state == "hit" and on_ground_or_flyer():
		set_state("idle")
	battle.popup_text(head() + Vector2(0, -30), "装甲回復", Color(0.9, 0.9, 0.6), 22)
	ai_t = 0.0


func _stagger(t: float, from_dir: int, knock: float) -> void:
	act = {}
	act_level = 0
	vx = from_dir * knock
	hitstun = t
	set_state("hit")


func die(from_dir: int) -> void:
	dead = true
	act = {}
	cast_id = ""
	vx = from_dir * 220.0
	vy = 320.0
	h = max(h, 2.0)
	if fly_h > 0.0:
		fly_h = 0.0
	set_state("dead")
	battle.on_death(self)


func revive(ratio: float) -> void:
	dead = false
	hp = max(1.0, max_hp * ratio)
	set_state("idle")
	invul = 1.0
	fade = 1.0


func heal(amount: float) -> void:
	if dead:
		return
	hp = min(max_hp, hp + amount)


func add_buff(stat: String, mult: float, time: float) -> void:
	buffs[stat] = [mult, time]


# ------------------------------------------------------------ 味方AI
func _ally_ai(dt: float) -> void:
	ai_t -= dt
	if shortcut_req != "":
		var aid = shortcut_req
		shortcut_req = ""
		if use_arte(aid):
			return
	var enemy = battle.nearest_enemy(self)
	if enemy == null:
		vx = 0.0
		if state == "move":
			set_state("idle")
		return
	target = enemy
	var d = enemy.x - x
	var dist: float = abs(d)
	# 回復の優先
	if role in ["caster", "gunner"] and ai_t <= 0.0:
		var heal_th = 0.55 if role == "gunner" else 0.38
		for aid in arte_slots:
			if aid == "":
				continue
			var a: Dictionary = DB.arte(aid)
			if a["kind"] == "heal" and ai_ready(aid):
				var w = battle.weakest_ally(self, a.get("revive", false))
				if w and (a.get("revive", false) or w.hp_ratio() < heal_th or (a.get("all", false) and battle.party_avg_hp() < 0.6)):
					if use_arte(aid):
						ai_t = 0.6
						return
	# 跳んでよける大技は、当たる直前に仲間もいっしょに跳ぶ（ひとりずつ少しずらす）
	var w: Array = battle.warning_state()
	if w.size() > 0 and w[0] == "jump" and false:
		if on_ground() and state in ["idle", "move", "guard"] and w[1] < 0.22 + _role_slot() * 0.04 and w[1] > 0.0:
			vy = 720.0
			h = 1.0
			set_state("jump")
			return
		if on_ground():
			vx = 0.0
			if state == "move":
				set_state("idle")
			return
	# 敵の大技にはガードで備える
	if enemy.state == "act" and (enemy.act.get("guardable", false) or enemy.act.get("stop", false) or enemy.act.get("boss_myst", false)) and on_ground():
		if state != "guard":
			set_state("guard")
		vx = 0.0
		return
	if state == "guard" and state_t > 0.6:
		set_state("idle")
	match role:
		"melee":
			# 同じ役割の仲間とは間合いを少しずつ変えて、敵の前で一か所に固まらないようにする
			var want: float = 50.0 + body.x / 2.0 + enemy.body.x / 2.0 + _role_slot() * 40.0
			if dist > want + 6.0:
				_walk(sign(d))
			elif dist < want - 60.0 and on_ground() and x > battle.LEFT + 80 and x < battle.RIGHT - 80:
				_walk(-sign(d))
			elif dist > want:
				_walk(sign(d))
			else:
				facing = 1 if d > 0 else -1
				vx = 0.0
				if ai_t <= 0.0:
					if enemy.state == "act" and enemy.act_t < enemy.act.get("startup", 0.3) and randf() < 0.25 and on_ground():
						set_state("guard")
						ai_t = 0.5
						return
					ai_t = randf_range(0.05, 0.35)
					if battle.depth_ok(z, enemy.z):
						start_normal()
		"caster", "gunner":
			var near = battle.nearest_enemy_dist(self)
			var off: float = _role_slot() * 90.0
			var lo = (220.0 if role == "caster" else 200.0) + off
			var hi = (480.0 if role == "caster" else 420.0) + off
			if near < lo and x > battle.LEFT + 80 and x < battle.RIGHT - 80:
				_walk(-sign(d))
			elif dist > hi:
				_walk(sign(d))
			else:
				facing = 1 if d > 0 else -1
				vx = 0.0
				if ai_t <= 0.0:
					ai_t = randf_range(0.3, 0.8)
					var cands: Array = []
					for aid in arte_slots:
						if aid == "":
							continue
						var a: Dictionary = DB.arte(aid)
						if a["kind"] in ["spell", "tech", "arcane"] and ai_ready(aid):
							cands.append(aid)
						elif a["kind"] == "support" and ai_ready(aid) and not buffs.has(a["buff"]["stat"]) and randf() < 0.3:
							cands.append(aid)
					if role == "gunner" and (cands.is_empty() or randf() < 0.45):
						start_normal()
					elif not cands.is_empty():
						use_arte(cands[randi() % cands.size()])
					else:
						start_normal()


# 生きている味方のうち、自分より前に並んでいる同じ役割の仲間の数（操作キャラは数えない）
func _role_slot() -> int:
	var n := 0
	for f in battle.party:
		if f == self:
			break
		if f != battle.player and f.alive() and f.role == role:
			n += 1
	return n


func _ai_follow_up() -> bool:
	# 味方AIのコンボ継続：通常攻撃 → 特技 → 奥義
	if act_t < act.get("startup", 0.1) + act.get("active", 0.1):
		return false
	if randf() < 0.35:
		return false
	if act_level == 0 and combo_idx < combo.size() - 1:
		return start_normal()
	var want = act_level + 1
	var opts: Array = []
	for aid in arte_slots:
		if aid == "":
			continue
		var a: Dictionary = DB.arte(aid)
		if a["kind"] in ["tech", "arcane"] and arte_level(a) == want and ai_ready(aid):
			opts.append(aid)
	if opts.is_empty():
		return false
	return use_arte(opts[randi() % opts.size()])


func _walk(dir: float) -> void:
	if dir == 0:
		return
	facing = 1 if dir > 0 else -1
	vx = dir * speed * 0.9
	if state != "move" and on_ground():
		set_state("move")


# ------------------------------------------------------------ 敵AI
func _enemy_ai(dt: float) -> void:
	ai_t -= dt * enemy_speed_mult
	if target == null or not target.alive() or randf() < dt * 0.15:
		target = battle.enemy_pick_target(self)
	if target == null:
		vx = 0.0
		return
	var d = target.x - x
	var dist: float = abs(d) - body.x / 2.0 - target.body.x / 2.0
	facing = 1 if d > 0 else -1
	if role == "boss" and not warned and phase == 0 and hp_ratio() < 0.5:
		phase = 1
		battle.on_boss_phase(self)
	var attacks: Array = data["attacks"]
	if ai_t <= 0.0:
		var usable: Array = []
		for i in range(attacks.size()):
			var at: Dictionary = attacks[i]
			if cooldowns.get(i, 0.0) > 0.0:
				continue
			if at.get("phase", 0) > phase_level():
				continue
			if at.get("support", false):
				if battle.support_ok(self, at):
					usable.append(i)
				continue
			if dist <= at["range"] and (at.has("aoe") or battle.depth_ok(z, target.z)):
				usable.append(i)
		if not usable.is_empty():
			# 大技を優先
			var pick: int = usable[randi() % usable.size()]
			for i in usable:
				if attacks[i].has("warn"):
					pick = i
			_enemy_attack(pick)
			return
	var spd = speed * enemy_speed_mult
	match role:
		"ranged":
			var pref: float = attacks[0]["range"] * 0.6
			if dist < pref * 0.6:
				vx = -sign(d) * spd
			elif dist > pref:
				vx = sign(d) * spd
			else:
				vx = 0.0
		"charger":
			var pref2: float = attacks[attacks.size() - 1]["range"] * 0.7
			if dist > pref2:
				vx = sign(d) * spd
			elif dist < 60:
				vx = -sign(d) * spd * 0.6
			else:
				vx = 0.0
		_:
			if dist > 20:
				vx = sign(d) * spd
			else:
				vx = 0.0
	if state != "move" and abs(vx) > 1:
		set_state("move")
	elif state == "move" and abs(vx) <= 1:
		set_state("idle")


func phase_level() -> int:
	if role != "boss":
		return 0
	return 2 if hp_ratio() < 0.5 else (1 if hp_ratio() < 0.85 else 0)


func _enemy_attack(i: int) -> void:
	var at: Dictionary = data["attacks"][i].duplicate(true)
	cooldowns[i] = at.get("cooldown", 2.0)
	ai_t = at.get("recovery", 0.6) + randf_range(0.2, 0.8) * (0.6 if role == "boss" else 1.0)
	at["startup"] = at["windup"] / enemy_speed_mult
	if at.has("warn"):
		# 12-14：跳ぶ・構えるでしのぐ大技は、仲間に入れ替えて止める技になった（ジャスト不可）
		at["stop"] = true
		at["counter"] = "any"
		at["no_just"] = true
		at.erase("guardable")
		at.erase("interrupt")
		# 大技は予告を長めにとり、落ち着いて跳ぶ・構えるができるようにする
		at["startup"] = max(at["startup"], battle.WARN_TIME)
	at["hit_interval"] = at.get("active", 0.2) / max(1, at.get("hits", 1))
	if at.get("magic", false):
		at["magic_attack"] = true
	cast_dmg = 0.0
	if at.has("chain"):
		at["chain_left"] = at["chain"]
	if at.get("glint", false):
		# 居合・溜め斬りの前に目が光る。ここで構えればジャストガード
		battle.popup_text(head() + Vector2(0, -24), "！", Color(1.0, 0.95, 0.5), 30, true)
		Sfx.play("guard", 1.6, -6)
	if at.has("interrupt"):
		battle.popup_text(head() + Vector2(0, -24), "詠唱", Color(0.75, 0.6, 1.0), 18)
	_begin_act(at, 1, at["name"] if (role == "boss" or at.has("warn")) else "")
	if at.has("warn"):
		battle.boss_warning(self, at["warn"], act)
	elif at.has("depth_kind"):
		battle.on_depth_attack(self, at)
	if at.has("aoe") and at["aoe"].get("at_self", false):
		pass
	vx = 0.0


# ------------------------------------------------------------ 描画
func _draw() -> void:
	ArtScript.draw_fighter(self)
