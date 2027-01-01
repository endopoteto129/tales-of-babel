# 「手をつなぐ」場面。レンが手を差し出し、相手がためらってから握り、光の糸が腕から腕へ渡る
class_name LinkScene
extends Node3D

const GOLD := Color(1.0, 0.82, 0.38)
const REN_AT := Vector3(0, 0, 4.0)
const PAL_AT := Vector3(0.06, 0, 3.17)

var battle: Node
var ren: Ren
var me: Humanoid       # レン
var pal: Humanoid
var pal_name := ""
var kneel := false
var _drift := Vector3.ZERO
var _speak := 0.0
var _speaker: Humanoid
var _shot := 0
var _m := Vector3.ZERO    # つないだ手の位置
var book: SpellBook
var _fill: OmniLight3D   # 逆光で顔が沈まないよう、カメラ側から弱く当てる

# 手と手をつなぐ光の糸：点の列をなめらかにつなぐ細い管を毎コマ作り直す
class Cord extends MeshInstance3D:
	var grow := 0.0
	var pts: Callable      # u(0〜1) -> 世界座標
	var width := 0.0034
	func _init() -> void:
		mesh = ImmediateMesh.new()
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.84, 0.42); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = m
	func _process(_d: float) -> void:
		var im := mesh as ImmediateMesh
		im.clear_surfaces()
		if grow < 0.02: return
		var n := 48
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var last: Array = []
		for i in n + 1:
			var u := grow * i / n
			var p: Vector3 = pts.call(u)
			var d: Vector3 = (pts.call(u + 0.01) - p).normalized()
			var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
			var w := width * minf(1.0, minf(u, grow - u) * 12.0 + 0.15)   # 先を細く
			var ringp: Array = []
			for k in 5: ringp.append(p + s.rotated(d, TAU * k / 5.0) * w)
			if last.size() > 0:
				for k in 5:
					var q := (k + 1) % 5
					for v in [last[k], ringp[k], last[q], last[q], ringp[k], ringp[q]]: im.surface_add_vertex(v)
			last = ringp
		im.surface_end()

func setup(b: Node, who: String, pose: String, face: String) -> LinkScene:
	battle = b; ren = b.ren; me = ren.body.hum
	kneel = pose == "kneel"
	pal_name = Styles.MATE[who].name
	pal = Humanoid.new(); add_child(pal); pal.setup(who)
	if pal.weapon_l: pal.weapon_l.visible = false
	if pal.weapon and who == "raiga": pal.weapon.scale = Vector3(1, 0.45, 1)   # 折れた剣
	elif pal.weapon: pal.weapon.visible = false
	pal.position = PAL_AT - Vector3(0, 0, 0.22 if kneel else 0.0); pal.rotation.y = PI
	pal.play(pose); pal.act(face, null, 0.0, 0.18)
	ren.global_position = REN_AT
	ren._face(Vector3.FORWARD); ren.body.play("idle")
	me.act("normal", pal)
	if who == "lilica":   # 白紙の魔導書を左手に載せている。ライガの霊はレンの後ろで見ている
		book = SpellBook.new(); add_child(book)
		var ba := BoneAttachment3D.new(); ba.bone_name = "LeftHand"; (pal._face_mi.get_parent() as Skeleton3D).add_child(ba); book.hand = ba
		pal._look.hands["Left"] = {"at": PAL_AT + Vector3(0.10, 1.10, 0.34), "reach": 0.99, "el": Vector3(0.5, -1.0, -0.2), "palm": 0.1}
		pal.act("hurt", PAL_AT + Vector3(0.02, 1.05, 0.40), 0.0, 0.15)
		var g: Body = ren._spirit("raiga", Styles.MATE["raiga"]); g.visible = true; g.top_level = false; g.position = Vector3(-0.72, 0.05, 0.62); g.rotation = Vector3.ZERO; g.play("ual2/Idle_FoldArms"); g.set_fade(0.9)
	_fill = OmniLight3D.new(); _fill.light_color = Color(1, 0.93, 0.85); _fill.light_energy = 0.13; _fill.omni_range = 5.0; add_child(_fill)
	return self

func _process(delta: float) -> void:
	_servo(delta)
	if book: book.look = pal.head_at()
	if not battle.ev_cam.is_empty(): battle.ev_cam[0] += _drift * delta
	_drift *= exp(-delta * 0.4)   # 台詞を読む間に寄りすぎて、頭が切れないように
	if not battle.ev_cam.is_empty(): _fill.global_position = battle.ev_cam[0] + Vector3(0, 0.4, 0)
	_speak -= delta
	if _speaker and _speak <= 0.0:
		_speaker.speaking = 0.0; _speaker = null

func cut(tag: String, pos: Vector3, at: Vector3, fov := 40.0, drift := Vector3.ZERO) -> void:
	battle.ev_cam = [pos, at]
	HitFeel.base_fov = fov
	battle.cam.fov = fov
	_drift = drift
	battle._log("[sc_%s] at %.1f" % [tag, battle._t])

# 二人を横から
func two_shot() -> void:
	cut("two", Vector3(2.75, 1.25, 4.15), Vector3(0.0, 0.92 if kneel else 1.06, 3.4), 42.0, Vector3(-0.05, 0, -0.04))

# 開いた魔導書を、読んでいる本人の肩の横から
func book_shot() -> void:
	var p := book.global_position if book.global_position.length() > 0.1 else PAL_AT + Vector3(0.03, 1.15, 0.40)
	if not _grip.is_empty(): p = PAL_AT + Vector3(0.12, 1.12, 0.55); cut("book", p + Vector3(0.34, 0.54, 0.10), p, 32.0, Vector3(-0.03, -0.02, 0)); return
	cut("book", p + Vector3(0.40, 0.46, -0.16), p + Vector3(-0.01, 0.02, 0.0), 38.0, Vector3(-0.03, -0.02, 0))

func _book_to(o: Vector3, sec: float) -> void:   # 本を載せた左手を動かす(握手の時は脇へ下げる)
	var h: Dictionary = pal._look.hands["Left"]
	create_tween().tween_method(func(v: Vector3) -> void: h.at = v, h.at, PAL_AT + o, sec).set_trans(Tween.TRANS_SINE)

func _turn_pages() -> void:   # 何度めくっても白紙
	for i in 3:
		await _wait(0.5)
		if not is_instance_valid(book): return
		Se.play("page", -9.0)
		create_tween().tween_property(book, "flip", 1.0, 0.42).from(0.0).set_trans(Tween.TRANS_SINE)

# 話している人の顔へ寄る。相手の肩ごしから
func close(h: Humanoid) -> void:
	var o := pal if h == me else me
	var a := h.head_at(); var b := o.head_at()
	var d := b - a; d.y = 0; d = d.normalized()
	var side := Vector3.RIGHT
	if kneel and _grip.is_empty():   # 見上げる・見下ろす位置関係のまま、相手の脚が画面に入らないように回り込む
		var up := -0.42 if h == me else 0.12
		cut("pal" if h == pal else "ren", a + d * 1.0 + side * 0.95 + Vector3(0, up, 0), a + Vector3(0, -0.06, 0), 34.0, -d * 0.03)
		return
	cut("pal" if h == pal else "ren", a + d * 1.25 + side * 0.62 + Vector3(0, 0.02, 0), a + Vector3(0, -0.06, 0) + side * 0.02, 34.0, -d * 0.03)

# 台詞が変わるたびに、話し手へカメラと口の動きを合わせる
func on_line(who: String, text: String) -> void:
	if _speaker: _speaker.speaking = 0.0
	_speaker = me if who == "レン" else (pal if who in ["？？？", pal_name] else null)
	_shot += 1
	if book and _shot == 1: book_shot(); _turn_pages()
	elif book and who == "ライガ": cut("raiga", Vector3(-1.05, 1.42, 2.55), Vector3(-0.50, 1.36, 4.4), 36.0, Vector3(0.03, 0, 0.04)); pal.act("surprise", me)
	elif book and "戻ってくる" in text:
		_book_to(Vector3(0.17, 1.08, 0.38), 0.01); book_shot(); create_tween().tween_property(book, "letters", 1.0, 2.2); _motes(book.global_position + Vector3(0, 0.05, 0), 14); Se.play("levelup", -14.0, 1.3)
	elif _speaker == null or _shot == 1: two_shot()
	else: close(_speaker)
	if _speaker == me: me.expr = "hurt" if kneel and _grip.is_empty() else "smile"
	if _speaker == pal and book and "消えちゃった" in text: pal.act("hurt", me, 0.0, 0.05)
	if _speaker == pal and book and "戻ってくる" in text: pal.act("smile", book)
	if _speaker == pal and book and pal_name in text: pal.act("smile", me); _book_to(Vector3(0.20, 1.02, 0.24), 0.01)   # 魔法を取り戻して、自信のある顔に
	if _speaker == pal and kneel and _grip.is_empty(): pal.act("hurt", me, 0.0, -0.25, -0.35)
	if _speaker:
		_speaker.speaking = 1.0
		_speak = 0.05 * text.length() + 0.12 * text.count("…") + 0.2 * text.count("。")

# 手から立ちのぼる金の粒
func _motes(at: Vector3, n: int) -> void:
	for i in n:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = randf_range(0.006, 0.014); sm.height = sm.radius * 2.0; sm.radial_segments = 8; sm.rings = 4
		mi.mesh = sm
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.9, 0.55)
		mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_position = at + Vector3(randf_range(-0.2, 0.2), randf_range(-0.12, 0.1), randf_range(-0.35, 0.35))
		var tw := mi.create_tween()
		var d := randf_range(1.2, 2.6)
		tw.tween_property(mi, "global_position", mi.global_position + Vector3(randf_range(-0.2, 0.2), randf_range(0.4, 1.0), randf_range(-0.2, 0.2)), d).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * 0.05, d).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)

# 二人の手首を、つなぐ位置の両側へ運ぶ。腕の計算は少しずれるので、実際の手の位置を見ながら _process で寄せる
var grip := 0.0          # 指で相手の手を包む強さ
var _grip := {}          # 人 -> {bone, want, at}
func _reach(h: Humanoid, want: Vector3) -> void:
	if not _grip.has(h):
		var sk := h._face_mi.get_parent() as Skeleton3D
		var ba := BoneAttachment3D.new(); ba.bone_name = "RightHand"; sk.add_child(ba)
		_grip[h] = {"bone": ba, "at": want}
	else:
		_grip[h].at += want - _grip[h].want
	_grip[h].want = want

func _hold_at(m: Vector3) -> void:
	_m = m
	_reach(me, m + Vector3(0.025, 0.0, 0.075))
	_reach(pal, m + Vector3(-0.025, 0.0, -0.095 if book else -0.075))

func _servo(delta: float) -> void:
	for h in _grip:
		var g: Dictionary = _grip[h]
		var err: Vector3 = g.want - (g.bone as Node3D).global_position
		g.at = g.want + ((g.at + err * minf(1.0, delta * 5.0)) - g.want).limit_length(0.35)
		h._look.hands["Right"] = {"at": g.at, "reach": 0.99, "el": Vector3(0.4, -1.0, -0.2), "palm": 0.0, "shake": grip}

func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

# 手をつなぐ。終わるまで待つ
func join() -> Array:
	var m := Vector3(0.03, 0.93 if kneel else 1.08, 3.60 if kneel else 3.57)
	var who_l := pal_name == "リリカ"   # 腕が短いので、手と体を互いに近づける
	if who_l: m = Vector3(0.03, 1.05, 3.50)
	_m = m
	if pal.weapon: pal.weapon.visible = false
	if book: _book_to(Vector3(0.40, 0.84, 0.02), 0.6)
	# 1 レンが手を差し出す
	me.act("smile", pal, 0.0, 0.0, 0.42 if kneel else 0.06)
	_reach(me, m + Vector3(0.025, 0, 0.075))
	cut("offer", Vector3(1.55, m.y + 0.28, 4.05), m + Vector3(0, 0.10, 0.05), 40.0, Vector3(-0.10, 0, -0.05))
	await _wait(0.9)
	# 2 相手は手を見て、ためらう
	pal.act("surprise", me if kneel or who_l else m, 0.0, -0.2 if kneel else 0.05, -0.6 if kneel else 0.0)
	close(pal)
	await _wait(1.1)
	# 3 手元へ寄る。二人とも半歩近づき、相手の手が届く(腕の長さが足りないため)
	# リリカは前に垂れた髪が手を隠すので、腕が手前に来る反対側から見る
	if who_l: cut("hands", m + Vector3(-0.72, 0.24, 0.10), m + Vector3(0, 0.03, 0), 36.0, Vector3(-0.04, 0, -0.03))
	else: cut("hands", m + Vector3(0.78, 0.20, 0.22), m, 36.0, Vector3(-0.05, 0, -0.03))
	for _i in 4: await get_tree().process_frame   # 画面が切り替わってから歩み寄る(前の画面に脚が映り込む)
	create_tween().tween_property(ren, "global_position", REN_AT + Vector3(0, 0, -0.26 if kneel else (-0.29 if who_l else -0.21)), 0.3)
	create_tween().tween_property(pal, "position", PAL_AT + Vector3(0, 0, -0.10 if kneel else (0.15 if who_l else 0.13)), 0.3)
	_hold_at(m)
	await _wait(0.45)
	create_tween().tween_property(self, "grip", 0.62, 0.35).set_trans(Tween.TRANS_SINE)
	await _wait(0.25)
	# 4 触れた瞬間：金の粒と光の輪、腕を巻く二本の糸
	battle._log("[sc_touch] at %.1f" % battle._t); Se.play("just", -3.0, 0.8); Se.play("link", -4.0)
	HitFeel.add_trauma(0.25)
	_motes(m, 22)
	Fx.ring(m, GOLD, 0.9, 0.6, false)
	var cords: Array = []
	for i in 2:
		var c := Cord.new(); add_child(c)
		var ph := PI * i
		c.pts = func(u: float) -> Vector3:
			# レンのひじ -> つないだ手 -> 相手のひじ。まわりをらせんに巻く
			var a := _m + Vector3(0.10, -0.06, 0.40); var b := _m + Vector3(-0.10, -0.06, -0.40); var mid := _m
			var p := a.lerp(mid, u * 2.0) if u < 0.5 else mid.lerp(b, u * 2.0 - 1.0)
			var ang: float = u * 15.0 + ph - battle._t * 2.2
			return p + (Vector3.UP * sin(ang) + Vector3.RIGHT * cos(ang)) * (0.060 + 0.012 * sin(battle._t * 3.0 + ph))
		create_tween().tween_property(c, "grow", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
		cords.append(c)
	var lt := OmniLight3D.new(); lt.light_color = GOLD; lt.omni_range = 2.6; lt.light_energy = 0.0; add_child(lt); lt.global_position = m + Vector3(0.25, 0.1, 0)
	create_tween().tween_property(lt, "light_energy", 0.05, 0.5)
	await _wait(1.1)
	for h in _grip: battle._log("[sc_grip] %s ずれ %.3f" % [h == me, (_grip[h].bone.global_position - _grip[h].want).length()])
	# 5 膝をついていた相手は、手を引かれて立ち上がる
	if kneel:
		pal.play("idle")
		create_tween().tween_property(pal, "position", PAL_AT + Vector3(0, 0, 0.13), 0.5)
		me.act("smile", pal, 0.0, 0.0, 0.05)
		var up := Vector3(0.03, 1.08, 3.57)
		create_tween().tween_method(_hold_at, m, up, 0.7).set_trans(Tween.TRANS_SINE)
		lt.global_position = up + Vector3(0.25, 0.1, 0)
	pal.act("surprise", me)
	cut("joined", Vector3(1.9, 1.3, 4.35), Vector3(0.0, 1.12, 3.55), 34.0, Vector3(-0.08, 0, -0.06))
	_motes(_m, 26)
	await _wait(1.3)
	pal.act("smile", me)
	return cords

# 相手が光になってレンの力になる
func merge(style: String, who: String) -> void:
	cut("merge", Vector3(1.9, 1.3, 4.35), Vector3(0.0, 1.12, 3.55), 34.0)
	_motes(pal.global_position + Vector3(0, 1.0, 0), 40)
	await _wait(0.35)
	Fx.flash_in(0.7, Color(1, 0.9, 0.6)); Se.play("levelup", -5.0)
	HitFeel.add_trauma(0.4)
	pal.visible = false
	if book: book.visible = false; pal._look.hands["Left"] = null
	for c in get_children():
		if c is Cord or (c is OmniLight3D and c != _fill): c.queue_free()
	_grip.clear()
	me.act("normal"); me.gest("")
	ren._apply_style(style, [who])
	ren.body.play("idle")
	cut("after", Vector3(1.15, 1.35, 1.35), Vector3(0.28, 1.12, 4.1), 40.0, Vector3(-0.05, 0, 0.03))
	await _wait(0.8)

func after_line(who: String, text: String) -> void:
	if who == "レン":
		_speaker = me; me.speaking = 1.0; _speak = 0.05 * text.length() + 0.12 * text.count("…") + 0.2 * text.count("。"); me.expr = "smile" if "ありがとう" in text else "angry"

func finish() -> void:
	me.act_off()
	battle.ev_cam = []
	HitFeel.base_fov = 58.0; battle.cam.fov = 58.0
	queue_free()
