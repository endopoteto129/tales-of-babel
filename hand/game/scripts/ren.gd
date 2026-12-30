# 主人公レン。素手では弱いパンチだけ。十字キーで仲間の力を借りる
class_name Ren
extends CharacterBody3D

signal style_changed(k: String, mates: Array)

const SPEED := 6.2
const MAX_HP := 600.0
var battle: Node
var body: Body
var hp := MAX_HP
var style := "fist"
var mates: Array = []          # 憑依中の仲間
var double_ok := true          # ダブルスタイル解放
var ovl_ok := true             # OVL解放
var ovl := 0.0                 # 0..1
const OVL_T := 14.0
var ovl_t := 0.0               # OVL の残り秒
var mystic := 0.0              # OVL中だけたまる
var state := "move"            # move / attack / act / dodge / hurt / mystic / down
var st_t := 0.0
var step: Dictionary = {}
var combo_i := 0
var queued := false
var _hits_done := 0
var _step_dur := 0.0
const ACT_CD := 5.0            # △は5秒に1回。一度に多く看破するほど得になる
var act_cd := 0.0
var invuln := 0.0
var just_t := 0.0              # ジャスト回避の受付が残っている秒
var buf := {}                  # 画面を止めている間に押されたボタン -> 効く残り秒
var just_atk_t := 0.0          # ジャスト回避の後、□で反撃できる残り秒
var _weapons := {}             # style -> Node3D
var _spirits: Array = []
var _spirit_cache := {}
var _link_t := 0.0             # つながった直後、霊をはっきり見せる残り秒

func _spirit(who: String, m: Dictionary) -> Body:
	if _spirit_cache.has(who):
		return _spirit_cache[who]
	var g := make_spirit(who, m.col)
	add_child(g)
	_spirit_cache[who] = g
	return g

# 半透明に光る仲間の姿。オートガードでも使う
static func make_spirit(who: String, col: Color) -> Body:
	var g := Body.new().setup_model(who)
	var sh := preload("res://shaders/ghost_rim.gdshader")
	if who == "raiga":   # 本人の剣も持たせる
		var h := Node3D.new(); g.hand_r.add_child(h); h.rotation_degrees.z = 90
		h.add_child(load("res://assets/weapons/sword56.glb").instantiate()); g.atk.blade = h
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_overlay = null
		var face := g.hum.face3d != null and mi == g.hum.face3d.mi
		if not face:
			var gm := ShaderMaterial.new(); gm.shader = sh; gm.set_shader_parameter("col", col)
			var o = mi.material_override
			if o is ShaderMaterial and o.get_shader_parameter("atlas"):
				gm.set_shader_parameter("tex", o.get_shader_parameter("atlas")); gm.set_shader_parameter("has_tex", true)
			mi.material_override = gm; g.ghost_mats.append(gm)
			continue
		for i in mi.mesh.get_surface_count():   # 顔：肌、瞳、線を本人の絵のまま染める
			var src := mi.get_surface_override_material(i) as ShaderMaterial
			var gm := ShaderMaterial.new(); gm.shader = sh; gm.set_shader_parameter("col", col)
			gm.set_shader_parameter("tex", src.get_shader_parameter("tex")); gm.set_shader_parameter("has_tex", true)
			gm.set_shader_parameter("cut", int(src.get_shader_parameter("part")) >= 3)
			gm.render_priority = src.render_priority
			mi.set_surface_override_material(i, gm); g.ghost_mats.append(gm)
	return g

var cut := 1.0                 # いまの段の被ダメージ倍率
var face_dir := Vector3.FORWARD
var bot := false
var bot_in := {}

func setup(b: Node) -> Ren:
	battle = b
	body = Body.new().setup_model("ren")
	add_child(body)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 1.7
	col.shape = cap; col.position.y = 0.85
	add_child(col)
	_make_weapons()
	body.atk.blade = _weapons["sword"]
	_apply_style("fist", [])
	return self

# 赤いマフラー（レンの目印）

func _wmat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c
	m.emission_enabled = true; m.emission = Color(0.94, 0.78, 0.37) * 0.35
	return m

func _make_weapons() -> void:
	var gold := Color(0.95, 0.8, 0.45)
	# 剣：ひびの入った片刃剣（金色に光る＝借りた武器）
	var sw: Node3D = load("res://assets/weapons/sword56.glb").instantiate()
	sw.scale = Vector3.ONE * 1.0
	_weapons["sword"] = _holder(sw, body.hand_r, Vector3(0, 0.05, 0), Vector3(0, 0, -90))
	# 魔導書：左手の前に浮かぶ
	var book := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.32, 0.05, 0.24)
	book.mesh = bm; book.material_override = _wmat(Color(0.25, 0.2, 0.5))
	var pages := MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(0.3, 0.06, 0.2)
	pages.mesh = pm; pages.material_override = _wmat(Color(1, 0.96, 0.86)); pages.position.y = 0.01
	book.add_child(pages)
	_weapons["magic"] = _holder(book, body.hand_l, Vector3(0, 0.12, 0.15), Vector3(20, 0, 0))
	# 盾：左腕
	var sh := MeshInstance3D.new()
	var sm := BoxMesh.new(); sm.size = Vector3(0.62, 0.95, 0.07)
	sh.mesh = sm; sh.material_override = _wmat(Color(0.42, 0.55, 0.36))
	var rim := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = Vector3(0.7, 1.03, 0.05)
	rim.mesh = rm; rim.material_override = _wmat(gold); rim.position.z = -0.02
	sh.add_child(rim)
	_weapons["shield"] = _holder(sh, body.hand_l, Vector3(0.05, 0.05, 0.12), Vector3(0, 90, 0))
	# 銃：右手
	var gn: Node3D = load("res://assets/weapons/gun56.glb").instantiate()
	_weapons["gun"] = _holder(gn, body.hand_r, Vector3(0, 0.03, 0.02), Vector3(0, 0, 0))

func _holder(n: Node3D, at: Node3D, pos: Vector3, rot: Vector3) -> Node3D:
	var h := Node3D.new()
	at.add_child(h)
	h.add_child(n)
	h.position = pos
	h.rotation_degrees = rot
	h.visible = false
	return h

func _apply_style(k: String, ms: Array) -> void:
	style = k
	mates = ms
	var ps := Styles.parts(k)
	for s in _weapons:
		_weapons[s].visible = s in ps
	# 両手とも剣と銃なら、銃は左手へ
	if "sword" in ps and "gun" in ps:
		_reparent(_weapons["gun"], body.hand_l)
	else:
		_reparent(_weapons["gun"], body.hand_r)
	if "sword" in ps and "shield" in ps: pass
	for g in _spirit_cache.values():
		g.visible = false
	_spirits.clear()
	for w in ms:
		var g: Body = _spirit(w, Styles.MATE[w])
		g.visible = false; g.fade = 1.0; g.set_fade(0.0)
		g.scale = Vector3.ONE
		_spirits.append(g)
	spirits_home()
	_link_t = 1.0
	_show.clear()
	_aura_col(ms)
	combo_i = 0
	style_changed.emit(k, ms)

func gather() -> void:   # 体験版の最後は、4人の仲間がそろって並ぶ
	for w in ["raiga", "lilica", "bram", "sierra"]:
		var g: Body = _spirit(w, Styles.MATE[w])
		if not g in _spirits: _spirits.append(g); g.position = Vector3.ZERO
		g.visible = true; g.scale = Vector3.ONE; g.top_level = false

func cheer() -> void:   # 勝利の笑顔
	state = "cheer"; st_t = 0.0; velocity = Vector3.ZERO; body.play("idle", 1.0, 0.25); _link_t = 0.0
	var c: Vector3 = battle.cam.global_position - global_position; c.y = 0; _face(c.normalized().rotated(Vector3.UP, 0.22 * battle._side))
	body.hum.act("smile", battle.cam, 0.06); body.hum.gest("cheer")
	for g: Body in _spirits: g.play("yes", 0.9, 0.2)
	put_away()
	_glow = OmniLight3D.new(); _glow.light_color = Color(1.0, 0.90, 0.78); _glow.light_energy = 0.0; _glow.omni_range = 5.0; _glow.shadow_enabled = false; battle.add_child(_glow); _glow.global_position = global_position + c.normalized() * 2.4 + Vector3(0, 2.0, 0)
	_glow.create_tween().tween_property(_glow, "light_energy", 1.3, 0.5)
var _put := []
func put_away() -> void:   # 剣と本はしまって、両手を空ける
	for w in _weapons.values():
		if w.visible: w.visible = false; _put.append(w)
func take_out() -> void:
	for w in _put: w.visible = true
	_put.clear()
var _glow: OmniLight3D

func cheer_off() -> void:
	if state != "cheer": return
	state = "move"; body.hum.act_off(); body.hum.gest("")
	take_out()
	if is_instance_valid(_glow): _glow.queue_free()

# 仲間の霊をレンのそばへ戻す
func spirits_home() -> void:
	for g in _spirit_cache.values():
		g.top_level = false
		g.rotation = Vector3.ZERO
	for i in _spirits.size():
		_spirits[i].position = _spirit_at(i)
		_spirits[i].play("idle")
		if ovl_t > 0.0: _spirits[i].visible = false

# 霊の立つ所：レンの肩ごし。敵と重ならないよう、カメラから見て敵と反対の側
func _spirit_at(i: int) -> Vector3:
	if _spirits.size() > 2: return body.basis * Vector3([-0.85, 0.85, -1.65, 1.65][i], 0.10, [0.30, 0.30, 0.62, 0.62][i])
	var side: float = -battle._side if _spirits.size() < 2 else (-1.0 if i == 0 else 1.0)   # ダブルは、一人が左、一人が右
	# ロックオン中は狙う敵が画面の中心に来るので、敵の側に立つ一人は、敵に重ならない所まで離れる
	var x := 1.85 if _spirits.size() == 2 and battle.lock and state != "cheer" and side == battle._side else 0.92
	return body.basis * Vector3(x * side, 0.14, 0.42)
var guarded := 0.0   # オートガードで仲間が庇っている間は、寄りそう霊を出さない

# ---------- アイテム：○を離した時に使う。押している間に十字キー左右で持ち替えたら、使わない
var _item_hold := false
var _item_turned := false
var _item_cd := 0.0
func _item_input(delta: float) -> void:
	_item_cd = maxf(0.0, _item_cd - delta)
	if bot: return
	if Input.is_action_just_pressed("item"): _item_hold = true; _item_turned = false
	if _item_hold:
		for q in [["dpad_left", -1], ["dpad_right", 1]]:
			if Input.is_action_just_pressed(q[0]): Items.turn(q[1]); _item_turned = true; Se.play("select", -8.0); battle.hud.item.bump()
		if not Input.is_action_pressed("item"):
			_item_hold = false
			if not _item_turned: use_item()
	battle.hud.item.held = _item_hold

func use_item() -> void:
	if state in ["mystic", "down", "cheer"] or _item_cd > 0.0 or battle._wave_clear: return
	var it: Dictionary = Items.LIST[Items.sel]
	if Items.stock[Items.sel] <= 0 or hp >= MAX_HP:
		Se.play("cancel", -8.0); _item_cd = 0.3
		Fx.number(global_position + Vector3(0, 2.0, 0), "HPは満タン" if hp >= MAX_HP else "もう残っていない", Color(0.9, 0.9, 1.0), 34); return
	Items.stock[Items.sel] -= 1; _item_cd = 0.8
	var v: float = roundf(MAX_HP * it.heal)
	hp = minf(MAX_HP, hp + v)
	battle.hud.item.bump(); Se.play("item", -3.0); Se.play("heal", -8.0)
	Fx.number(global_position + Vector3(0, 2.0, 0), "+%d" % int(v), Color(0.55, 1.0, 0.65), 60)
	Fx.rise_sparks(global_position, it.col.lightened(0.25), 14); Fx.ring(global_position + Vector3(0, 0.05, 0), Color(0.55, 1.0, 0.65), 2.4, 0.4)
	battle._log("[item] %s at %.1f" % [it.name, battle._t])
	var g := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.13; sm.height = 0.22; g.mesh = sm   # 口元へ放りこむ
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = it.col; g.material_override = m
	add_child(g); g.position = body.basis * Vector3(0.35, 1.1, -0.35)
	var tw := g.create_tween(); tw.tween_property(g, "position", body.basis * Vector3(0.1, 1.95, -0.3), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "position", Vector3(0, 1.5, 0), 0.12).set_ease(Tween.EASE_IN); tw.tween_callback(g.queue_free)

# 霊が、カメラとレン・カメラと狙う敵の間に立っているか
func _spirit_hides(g: Body) -> bool:
	var c: Vector3 = battle.cam.global_position; var p := g.global_position + Vector3(0, 1.0, 0)
	var see := [global_position + Vector3(0, 1.0, 0)]
	var tg := target() as Foe
	if tg: see.append(tg.center())
	for t: Vector3 in see:
		var ray := t - c; var u := (p - c).dot(ray) / ray.length_squared()
		if u > 0.0 and u < 0.92 and (c + ray * u).distance_to(p) < 0.55: return true
	return false

# レンと一緒に技を出す。前へ踏み込んで、すぐ戻る
var _sp_t := 9.0
func _spirit_act(act: bool) -> void:
	var us := [] if ovl_t > 0.0 else Styles.users(style, step, act)
	_sp_t = 0.0
	for i in _spirits.size():
		var g: Body = _spirits[i]; var st: String = Styles.MATE[mates[i]].style if i < mates.size() else ""
		if g.top_level: continue
		if not st in us: _show[g] = minf(_show.get(g, 0.0), 0.06); continue
		var clip: String = step.clip if us.size() < 2 or (st == "sword" and String(step.clip).begins_with("sw_")) else Styles.MATE_CLIP[st]
		if _show.get(g, 0.0) <= 0.0: g.position = _spirit_at(i) * Vector3(0.35, 1, 0.35)   # レンの体から抜け出るように現れる
		_show[g] = _step_dur + 0.10
		g.visible = guarded <= 0.0
		# ひとりで出す技はレンと同じ動き。二人の技は、それぞれの得意な動きで合わせる
		g.motion(Duo.MATE_MO[st] if step.get("duo", false) else Moves.pick(step) if us.size() < 2 and g.hum else Moves.BY_CLIP[clip], _step_dur)
var _show := {}   # 実体化している仲間 -> 残り秒

# いま実体化して、技を出している仲間か
func acting(g: Body) -> bool:
	return g.visible and not g.top_level and _show.get(g, 0.0) > 0.0

var _aura: ShaderMaterial
var _aura_k := 0.0
func _aura_col(ms: Array) -> void:
	if _aura == null:
		var ink := (body.hum._face_mi.material_override as ShaderMaterial).next_pass as ShaderMaterial
		_aura = ShaderMaterial.new(); _aura.shader = preload("res://shaders/aura.gdshader"); ink.next_pass = _aura
	if ms.is_empty(): return
	if ms.size() > 2:   # OVL：4人分が一つの金の光になる
		_aura.set_shader_parameter("col_a", Color(1.0, 0.78, 0.28)); _aura.set_shader_parameter("col_b", Color(1.0, 0.93, 0.62)); return
	_aura.set_shader_parameter("col_a", Styles.MATE[ms[0]].col.lightened(0.15)); _aura.set_shader_parameter("col_b", Styles.MATE[ms[-1]].col.lightened(0.15))
func _exit_tree() -> void:   # 材質は村や森のレンと共用なので、戦いの外では消しておく
	if _aura: _aura.set_shader_parameter("power", 0.0)

func _reparent(n: Node3D, to: Node3D) -> void:
	if n.get_parent() != to:
		n.get_parent().remove_child(n)
		to.add_child(n)

# ---------- 入力
func _in(a: String) -> bool:
	if bot: return bot_in.get(a, false)
	return buf.erase(a) or Input.is_action_just_pressed(a)

func _move_vec() -> Vector2:
	if bot: return bot_in.get("move", Vector2.ZERO)
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)   # 画面の更新ごとに動かす(60回/秒の固定だと、144Hzなどの画面でがたついて見える)
	if battle == null or battle.frozen:
		return
	st_t += delta
	act_cd = maxf(0.0, act_cd - delta)
	invuln = maxf(0.0, invuln - delta)
	just_t = maxf(0.0, just_t - delta)
	just_atk_t = maxf(0.0, just_atk_t - delta)
	for a in buf.keys():
		buf[a] -= delta
		if buf[a] <= 0.0: buf.erase(a)
	if ovl_t > 0.0:
		ovl_t -= delta
		if ovl_t <= 0.0:
			_end_ovl()
	_item_input(delta)
	if state != "cheer" and not _item_hold: _style_input()
	if ovl_ok and ovl >= 1.0 and ovl_t <= 0.0 and state in ["move", "attack"] and _ovl_pressed():
		_start_ovl()
	match state:
		"move": _st_move(delta)
		"attack", "act": _st_attack(delta)
		"dodge": _st_dodge(delta)
		"hurt":
			velocity = velocity.move_toward(Vector3.ZERO, 20 * delta)
			if st_t > 0.45: state = "move"
		"mystic", "down", "cheer":
			velocity = Vector3.ZERO
	velocity.y = 0
	move_and_slide()
	var hp2 := Vector2(global_position.x, global_position.z).limit_length(15.5)   # 柱の輪の内側
	global_position.x = hp2.x; global_position.z = hp2.y
	global_position.y = 0
	for i in _spirits.size():
		var g: Body = _spirits[i]
		if g.top_level: continue   # リンクカウンターで攻撃中
		_show[g] = maxf(0.0, _show.get(g, 0.0) - delta)
		_sp_t += delta / _spirits.size()
		var k := 0.0 if _sp_t > 0.5 else sin(PI * clampf(_sp_t / 0.5, 0.0, 1.0))
		var at := _spirit_at(i) + body.basis * Vector3(0, 0, -0.75 * k)
		at.y += sin(Time.get_ticks_msec() / 400.0 + i) * 0.05
		g.position = g.position.lerp(at, minf(1.0, delta * 12.0))
		g.rotation.y = lerp_angle(g.rotation.y, body.rotation.y, minf(1.0, delta * 14.0))
		# 技を出す間だけ実体になる。ふだんは姿を消し、レンのまわりの色の気配だけを残す
		var on: bool = _show[g] > 0.0 or state == "cheer"
		g.set_fade(move_toward(g.fade, (0.5 if state != "cheer" and _spirit_hides(g) else 1.0) if on else 0.0, delta * (12.0 if on else 6.0)))
		g.visible = ovl_t <= 0.0 and guarded <= 0.0 and g.fade > 0.01
	guarded = maxf(0.0, guarded - delta)
	_aura_k = move_toward(_aura_k, 0.0 if state in ["cheer", "down", "mystic"] or mates.is_empty() else 1.0 if _link_t > 0.0 or ovl_t > 0.0 else 0.62, delta * 3.0)
	if _aura: _aura.set_shader_parameter("power", _aura_k)
	_link_t = maxf(0.0, _link_t - delta)

func _ovl_pressed() -> bool:
	if bot: return bot_in.get("ovl", false)
	var l3 := Input.is_action_pressed("l3"); var r3 := Input.is_action_pressed("r3")
	return (l3 and r3 and (Input.is_action_just_pressed("l3") or Input.is_action_just_pressed("r3"))) or Input.is_action_just_pressed("ovl_key")

# 十字キーを押した瞬間に、その仲間の力へ切り替わる
func _style_input() -> void:
	for d in Styles.DIR:
		if _in("dpad_" + d): link(Styles.DIR[d])

# mates は古い順。ダブル解放後は2人まで持ち、3人目を選ぶと古い側が押し出される
func link(m: String) -> void:
	if m not in battle.unlocked and state != "down": battle.locked_note()
	if m not in battle.unlocked or ovl_t > 0.0 or state in ["mystic", "down"]: return
	var fresh := not m in mates
	var ms := mates.duplicate()
	ms.erase(m); ms.append(m)
	while ms.size() > (2 if double_ok else 1): ms.pop_front()
	if ms == mates: return
	var ss := ms.map(func(w): return Styles.MATE[w].style)
	_apply_style(Styles.key(ss[0], ss[1] if ss.size() > 1 else ""), ms)
	if fresh:
		battle.on_style(m)

func _can_act() -> bool:
	if style == "fist" and ovl_t <= 0.0: return false
	if act_cd <= 0.0: return true
	battle.hud.ring.deny(); Se.play("cancel", -6.0, 0.8)   # まだ使えない時に押された
	return false

func _st_move(delta: float) -> void:
	var mv := _move_vec()
	var dir: Vector3 = battle.cam_dir(mv)
	if dir.length() > 0.1:
		velocity = dir * SPEED * minf(1.0, mv.length() * 1.3)
		face_dir = face_dir.slerp(dir.normalized(), minf(1.0, delta * 14.0))
		body.play("run", 1.15)
	else:
		velocity = velocity.move_toward(Vector3.ZERO, 40 * delta)
		body.play("idle")
	_face(face_dir)
	if st_t > 0.7: combo_i = 0
	if _in("attack"):
		if not _start_just(): _start_step(false)
	elif _in("action") and _can_act():
		_start_step(true)
	elif _in("dodge"):
		_start_dodge(dir)

func _face(d: Vector3) -> void:
	if d.length() > 0.01:
		body.rotation.y = atan2(-d.x, -d.z)

func target() -> Node3D:
	return battle.target_for(self)

func _start_step(act: bool) -> void:
	var cmb: Array
	if ovl_t > 0.0 and not act:
		cmb = _ovl_combo()
	else:
		cmb = Styles.STYLES[style].combo
	if act:
		var over := ovl_t > 0.0
		step = (Styles.OVL_ACT if over else Styles.STYLES[style].act).duplicate()
		# 出した時点の看破を持たせる。弾が届く前にスタイルを替えても効き目は変わらない
		step.stops = Styles.STOPS.values() if over else Styles.stops(style)
		step.col = Color(1.0, 0.85, 0.4) if over else Styles.act_col(style)
		state = "act"
		act_cd = ACT_CD
	else:
		if combo_i >= cmb.size(): combo_i = 0
		step = cmb[combo_i]
		combo_i += 1
		state = "attack"
		var tg := target()
		# ringは踏み込まないので、届かない距離なら遠距離の段に替える
		var near: float = 4.2
		if tg and step.kind == "ring": near = step.r + tg.size * 0.6
		if step.has("far") and tg and tg.global_position.distance_to(global_position) > near:
			step = step.far
	st_t = 0.0
	_hits_done = 0
	queued = false
	cut = step.get("cut", 1.0)
	var tg2 := target()
	if tg2:
		var to := tg2.global_position - global_position; to.y = 0
		if to.length() > 0.1:
			face_dir = to.normalized()
			_face(face_dir)
		# 近接は少し踏み込む
		if step.kind == "melee" and to.length() > 1.6 and to.length() < 5.0:
			velocity = face_dir * clampf(to.length() - maxf(1.4, tg2.size + 0.1), 0.0, 3.0) / 0.12   # 大きな敵の体へは入り込まない
	var spd := 1.0
	if ovl_t > 0.0 and not act: spd = 1.6
	_step_dur = step.dur / spd
	body.motion(Moves.pick(step), _step_dur)
	_spirit_act(act)
	if step.get("duo", false): Duo.begin(self, step)
	elif Moves.pick(step) in ["breaker", "koga", "cast_bolt", "snipe"]: battle.zoom(0.45, float(step.hits[0]) / spd)
	if step.get("mag", false) and not step.get("duo", false): Spell.cast(self, step, float(step.hits[0]) / spd, target())
	if step.n != "":
		battle.hud.arte(step.n, step.col if act or step.get("duo", false) else Color.WHITE)

# ジャスト回避の後の□：敵の前へ踏み込み、リンク中の仲間と同時に攻撃する
func _start_just() -> bool:
	var tg := target() as Foe
	if just_atk_t <= 0.0 or tg == null: return false
	just_atk_t = 0.0
	step = Styles.JUST
	state = "attack"
	st_t = 0.0; _hits_done = 0; queued = false; combo_i = 0
	cut = 1.0
	invuln = maxf(invuln, 0.9)
	velocity = Vector3.ZERO
	_step_dur = step.dur
	var off := global_position - tg.global_position; off.y = 0
	off = off.normalized() if off.length() > 0.1 else -face_dir
	face_dir = -off
	_face(face_dir)
	create_tween().tween_property(self, "global_position", tg.global_position + off * (tg.size + 0.8), 0.1)
	body.motion("breaker" if "sword" in Styles.parts(style) else "hook", _step_dur * 0.8)
	battle.hud.arte(step.n, step.col)
	battle.link_attack(self, tg)
	return true

func _clip_speed(s: Dictionary) -> float:
	var c: String = Body.CLIPS.get(s.clip, s.clip)
	if not body.ap.has_animation(c): return 1.0
	var seg: Array = Body.SEG.get(c, [0.0, body.ap.get_animation(c).length])
	return clampf((seg[1] - seg[0]) / s.dur, 0.5, 2.6)

func _st_attack(delta: float) -> void:
	velocity = velocity.move_toward(Vector3.ZERO, 30 * delta)
	var hits: Array = step.hits
	var sp: float = step.dur / _step_dur
	while _hits_done < hits.size() and st_t * sp >= hits[_hits_done]:
		battle.player_hit(self, step, _hits_done, state == "act")
		_hits_done += 1
	if state == "attack" and _in("attack"):
		queued = true
	if state == "attack" and st_t > _step_dur * 0.5 and _in("action") and _can_act():
		_start_step(true); return
	if _in("dodge") and st_t > _step_dur * 0.35:
		cut = 1.0
		_start_dodge(battle.cam_dir(_move_vec())); return
	if st_t >= _step_dur:
		cut = 1.0
		if queued:
			_start_step(false)
		else:
			state = "move"
			st_t = 0.0
	# コンボの受付：攻撃の後半で押せば次へ
	if state == "move" and _in("attack"):
		_start_step(false)

func _start_dodge(dir: Vector3) -> void:
	if dir.length() < 0.1:
		dir = -face_dir   # 方向なしなら後ろへ
	state = "dodge"
	st_t = 0.0
	_dodge_v = dir.normalized() * DODGE_V
	velocity = _dodge_v
	face_dir = dir.normalized()
	_face(face_dir)
	body.play("roll", 1.6); Se.play("swing1", -9.0, 1.35)
	invuln = 0.42
	just_t = Styles.passive(style).dodge
	combo_i = 0
	battle.check_just(self)

# 回避：一瞬で大きく滑り込む。バベルと同じ約5.5m(0.38秒)
const DODGE_T := 0.38
const DODGE_V := 43.2
var _dodge_v := Vector3.ZERO
func _st_dodge(delta: float) -> void:
	var k := maxf(0.0, 1.0 - st_t / DODGE_T)
	velocity = _dodge_v * k * k
	if st_t < DODGE_T * 0.8 and int(st_t / 0.05) != int((st_t - delta) / 0.05): Fx.streak(global_position + Vector3(0, 0.9, 0), Color(0.80, 0.88, 1.0), _dodge_v.normalized())
	if st_t > 0.12 and _in("attack") and _start_just():
		return
	if st_t > 0.42:
		state = "move"; velocity = Vector3.ZERO

func on_just() -> void:
	just_t = 0.0
	invuln = 0.9
	just_atk_t = 1.3
	add_ovl(0.18)

# ---------- 被弾
# sure=true は回避もオートガードもできない攻撃(特殊詠唱)
func take_hit(dmg: float, from: Node3D, mag := false, sure := false) -> void:
	if state in ["mystic", "down", "cheer"] or battle._wave_clear or (invuln > 0.0 and not sure):
		return
	# オートガード：憑依中の仲間が確率で庇う
	if mates.size() > 0 and ovl_t <= 0.0 and not sure:
		if battle.force_guard or randf() < 0.2:
			var who: String = mates[randi() % mates.size()]
			battle.auto_guard(self, who, from)
			invuln = 0.6
			return
	var p2 := Styles.passive(style)
	dmg *= (p2.mdef if mag else p2.pdef) * cut
	if ovl_t > 0.0: dmg *= 0.5
	hp = maxf(0.0, hp - dmg)
	add_ovl(0.04)
	battle.on_player_damaged(self, dmg)
	if hp <= 0.0:
		state = "down"
		body.play("die")
		battle.on_player_down()
		return
	# 盾のパッシブ：攻撃している間はスーパーアーマー。ダメージは受けるが、ひるまず技を続ける
	if state in ["attack", "act"] and Styles.passive(style).armor:
		battle._log("[armor] %s at %.1f" % [style, battle._t])
		Fx.burst(global_position + Vector3(0, 1.1, 0), Styles.MATE.bram.col.lightened(0.45), 1.1); Se.play("guard", -9.0, 1.25)
		return
	if cut >= 0.99 and ovl_t <= 0.0:
		state = "hurt"
		st_t = 0.0
		body.play("hurt", 1.3)
		var away := global_position - from.global_position; away.y = 0
		velocity = away.normalized() * 5.0

func heal(v: float) -> void:
	Se.play("heal", -12.0)
	hp = minf(MAX_HP, hp + v)

func add_ovl(v: float) -> void:
	if not ovl_ok or ovl_t > 0.0: return
	ovl = minf(1.0, ovl + v)

# ---------- OVL
var _pre_ovl_style := "fist"
var _pre_ovl_mates: Array = []
func _start_ovl() -> void:
	_pre_ovl_style = style; _pre_ovl_mates = mates.duplicate()
	ovl = 0.0
	ovl_t = OVL_T
	mystic = 0.0
	_apply_style("fist", ["raiga", "lilica", "bram", "sierra"])
	battle.on_ovl()

func _end_ovl() -> void:
	ovl_t = 0.0
	mystic = 0.0
	_apply_style(_pre_ovl_style, _pre_ovl_mates)
	battle.hud.ovl_end()

func _ovl_combo() -> Array:
	return [
		{"n": "烈破掌", "clip": "jab", "dur": 0.2, "hits": [0.07], "dmg": 17, "kind": "melee", "r": 2.4, "ovl": true},
		{"n": "", "clip": "cross", "dur": 0.2, "hits": [0.07], "dmg": 17, "kind": "melee", "r": 2.4, "ovl": true},
		{"n": "", "clip": "jab", "dur": 0.2, "hits": [0.07], "dmg": 17, "kind": "melee", "r": 2.4, "ovl": true},
		{"n": "", "clip": "cross", "dur": 0.2, "hits": [0.07], "dmg": 17, "kind": "melee", "r": 2.4, "ovl": true},
		{"n": "獅子戦吼", "clip": "hook", "dur": 0.38, "hits": [0.16], "dmg": 45, "hv": true, "kind": "ring", "r": 3.2, "push": 3.0, "col": Color(1.0, 0.85, 0.4), "ovl": true},
	]

func add_mystic(v: float) -> void:
	if ovl_t <= 0.0 or state == "mystic": return
	mystic = minf(1.0, mystic + v)
	if mystic >= 1.0:
		battle.start_mystic(self)
