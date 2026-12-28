extends Node
# 第1層の3つの場面（高台の眺め・焚き火の会話・ナイン救出）の芝居とカメラ。field.gd から呼ぶ
const FOV_WALK := 62.0
var f: Node3D            # field.gd
var cam: Camera3D
var ren: Humanoid
var nine: Humanoid
var pots: Creature
var who := {}

var _pos := Vector3.ZERO      # カメラの置き場所
var _look := Vector3.ZERO     # 見る点
var _from := Vector3.ZERO     # 動かす前
var _from_look := Vector3.ZERO
var _dur := 0.0
var _t := 0.0
var _push := 0.0              # 1秒に近づく距離（m）。止まった画を作らない
var _hand := 1.0              # 手持ちの揺れの強さ
var _on := false
var _shake := 0.0
var _noise := FastNoiseLite.new()
var _bars: Array = []
var _hid := []
var _veil: ColorRect
const CAST := 1 << 11
var _rim: OmniLight3D
var _cs := -1
var _cs_done := -1
var _cs_wait := 0
var _cs_at := 0.7
var _cs_out := ""

func setup(field: Node3D) -> Node:
	f = field
	cam = f.cam
	ren = f.party[0]
	nine = f.nine
	pots = f.pots
	who = {"ren": ren, "nine": nine}
	_noise.frequency = 0.35
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cutshots="):
			_cs_out = a.substr(11)
		if a.begins_with("--cutat="):
			_cs_at = float(a.substr(8))
			RenderingServer.render_loop_enabled = false
	f.add_child(self)
	return self

# ---------------- カメラ
func _process(delta: float) -> void:
	if not _on:
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	_t += real
	if _cs_out != "":
		_cutshot()
	_shake = move_toward(_shake, 0.0, real * 1.4)
	var u := 1.0
	if _dur > 0.0:
		u = smoothstep(0.0, 1.0, clampf(_t / _dur, 0.0, 1.0))
	var p := _from.lerp(_pos, u)
	var l := _from_look.lerp(_look, u)
	var d := (l - p).normalized()
	p += d * _push * _t
	var s := 0.006 * _hand + _shake * _shake * 0.16
	var n := func(i: int, sp: float) -> float: return _noise.get_noise_2d(_t * sp, i * 37.0)
	var sp := 3.0 + _shake * 60.0
	p += Vector3(n.call(1, sp), n.call(2, sp), n.call(3, sp)) * s
	cam.global_position = p
	cam.look_at(l + Vector3(n.call(4, sp), n.call(5, sp), 0) * s * 1.6, Vector3.UP)

func cut(pos: Vector3, look: Vector3, fov := 40.0, push := 0.06, hand := 1.0) -> void:
	_from = pos; _pos = pos; _from_look = look; _look = look
	_dur = 0.0; _t = 0.0; _push = push; _hand = hand
	if _cs_out != "":
		_cs += 1
	if _rim: _rim.visible = false
	if f.post: (cam.attributes as CameraAttributesPractical).dof_blur_near_enabled = false
	HitFeel.base_fov = fov
	cam.fov = fov
	_focus(pos.distance_to(look))

func glide(pos: Vector3, look: Vector3, dur: float, fov := -1.0) -> void:
	_from = _pos; _from_look = _look
	_pos = pos; _look = look; _dur = dur; _t = 0.0; _push = 0.0
	if fov > 0.0:
		create_tween().tween_property(HitFeel, "base_fov", fov, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_focus(pos.distance_to(look))

# 人物の寄り。yaw=顔の正面から何度ずらすか（＋で本人の左側へ）、side=画面の中で人物を左右へ寄せる量（m）
func on(h: Humanoid, yaw: float, dist: float, up := 0.0, fov := 30.0, side := 0.0, push := 0.05, drop := 0.05) -> void:
	var fw := -h.global_basis.z
	fw.y = 0
	fw = fw.normalized().rotated(Vector3.UP, deg_to_rad(yaw))
	var hd: Vector3 = h.head_at() - Vector3(0, drop, 0)
	var rt := fw.cross(Vector3.UP)
	cut(hd + fw * dist + Vector3(0, up, 0) + rt * side * 0.3, hd + rt * side * 0.8, fov, push)
	_kick(h, hd - fw * 0.75 + rt * (0.75 if yaw >= 0.0 else -0.75) + Vector3(0, 0.45, 0))

# 肩ごし：聞き手の頭を手前にぼかして入れ、その向こうの話し手を撮る。side=聞き手を画面のどちらへ寄せるか（＋で左）
func ots(speaker: Humanoid, listener: Humanoid, side := 1.0, back := 1.0, fov := 26.0, off := 0.34, up := 0.10, push := 0.04) -> void:
	var a: Vector3 = listener.head_at()
	var b: Vector3 = speaker.head_at() - Vector3(0, 0.16, 0)
	var d := b - a
	d.y = 0.0
	d = d.normalized()
	var rt := d.cross(Vector3.UP)
	cut(a - d * back + rt * side * off + Vector3(0, up, 0), b - rt * side * 0.22, fov, push)
	if f.post:   # 手前の頭もぼかす
		var at := cam.attributes as CameraAttributesPractical
		at.dof_blur_near_enabled = true
		at.dof_blur_near_distance = back + 0.5
		at.dof_blur_near_transition = 0.6
	_kick(speaker, b + d * 0.75 + rt * 0.75 + Vector3(0, 0.6, 0))

# 人物だけに当たる、斜め後ろからの縁の光。寄りのカットで髪と肩を背景から切り離す
func _kick(h: Humanoid, from: Vector3, power := 1.7) -> void:
	if "--nokick" in OS.get_cmdline_user_args(): return   # 確認用：最初の光の準備を待たない
	if _rim == null:
		_rim = OmniLight3D.new()
		_rim.omni_range = 2.6
		_rim.omni_attenuation = 0.6
		_rim.light_color = Color(1.0, 0.86, 0.66)
		_rim.light_volumetric_fog_energy = 0.0
		f.add_child(_rim)
		for k: Humanoid in [ren, nine]:   # 隣の人まで明るくならないよう、1人ずつ別の層にする
			for mi in k.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).layers |= CAST if k == ren else CAST << 1
	_rim.light_cull_mask = CAST if h == ren else CAST << 1
	_rim.global_position = from
	_rim.light_energy = power * (0.8 if h == ren else 0.6)
	_rim.light_color = Color(0.80, 0.86, 1.0) if h == ren else Color(1.0, 0.86, 0.66)   # 黒髪は冷たい光、金髪は暖かい光
	_rim.visible = power > 0.0

func _focus(d: float) -> void:
	if f.post:
		var a := cam.attributes as CameraAttributesPractical
		a.dof_blur_amount = clampf(0.16 / maxf(d, 0.8), 0.02, 0.12)   # 寄るほど背景を溶かす
		a.dof_blur_far_distance = maxf(d * 1.35, d + 0.8)
		a.dof_blur_far_transition = maxf(d * 1.6, 2.0)

func shake(v: float) -> void:
	_shake = minf(1.0, _shake + v)

# 確認用：--cutshots=場所 で、カットごとに1枚だけ描いて保存する（それ以外のコマは描かないので速い）
func _cutshot() -> void:
	if _cs < 0 or _cs_done == _cs or _t < _cs_at:
		return
	if not RenderingServer.render_loop_enabled:
		RenderingServer.render_loop_enabled = true
		_cs_wait = 0
	_cs_wait += 1
	if _cs_wait > 3:
		_cs_done = _cs
		get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [_cs_out, _cs], 0.92)
		RenderingServer.render_loop_enabled = false

# ---------------- 場面の始まりと終わり
func begin() -> void:
	f.prompt.visible = false
	for nm in ["help", "area", "goal"]:
		f.ui.get_child(0).get_node(nm).visible = false
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -999, 0))
	_on = true
	get_tree().call_group("banner", "queue_free")
	for g in f.symbols:   # 遠くの敵の群れは、場面の間だけ隠す
		var gn: Node3D = f.symbols[g].node
		if is_instance_valid(gn) and gn.visible:
			gn.visible = false
			_hid.append(gn)
	# 上下の細い帯で「場面」に切り替わったことを示す
	for i in 2:
		var b := ColorRect.new()
		b.color = Color(0.03, 0.035, 0.09)
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		b.offset_top = 0.0; b.offset_bottom = 0.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.ui.add_child(b)
		create_tween().tween_property(b, "offset_bottom" if i == 0 else "offset_top", 52.0 if i == 0 else -52.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_bars.append(b)

func finish() -> void:
	_on = false
	if _rim: _rim.visible = false
	if f.post: (cam.attributes as CameraAttributesPractical).dof_blur_amount = 0.006
	if f.post: (cam.attributes as CameraAttributesPractical).dof_blur_near_enabled = false
	pots.look_to = null
	pots.mood = 0
	HitFeel.base_fov = FOV_WALK
	cam.fov = FOV_WALK
	for h: Humanoid in [ren, nine]:
		h.act_off()
	for i in _bars.size():
		var tw := create_tween()
		tw.tween_property(_bars[i], "offset_bottom" if i == 0 else "offset_top", 0.0, 0.35)
		tw.tween_callback(_bars[i].queue_free)
	_bars.clear()
	for g in _hid:
		if is_instance_valid(g):
			g.visible = true
	_hid.clear()
	_subtitle(false)
	for nm in ["help", "area", "goal"]:
		f.ui.get_child(0).get_node(nm).visible = true

func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout

func veil(to: float, dur: float, col := Color(0.965, 0.915, 0.8)) -> void:
	if _veil == null:
		_veil = ColorRect.new()
		_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_veil.color = Color(col, 0.0)
		f.ui.add_child(_veil)
	_veil.color = Color(col, _veil.color.a)
	if dur <= 0.0:
		_veil.color.a = to
		return
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", to, dur)
	await tw.finished

# 会話枠を、顔絵のない中央そろえの字幕にする（3Dの顔そのものを見せる）
func _subtitle(on_: bool) -> void:
	for l: Label in [f.skit_name, f.skit_text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if on_ else HORIZONTAL_ALIGNMENT_LEFT
	f.skit_name.position = Vector2(340, 84) if on_ else Vector2(308, 70)
	f.skit_name.custom_minimum_size.x = 600.0 if on_ else 0.0
	f.skit_text.position = Vector2(140, 114) if on_ else Vector2(292, 106)
	f.skit_text.size = Vector2(1000, 60) if on_ else Vector2(840, 80)

# 台詞。loud=1 ふつう、2 大声。文字数に合わせて口が動き、話し終えると閉じる
func say(cid: String, text: String, loud := 1.0) -> void:
	_subtitle(true)
	f.skit_box.visible = true
	f.skit_face.visible = false
	f.skit_accent.color = Color(1, 1, 1, 0)
	if cid == "":
		f.skit_name.text = ""
	else:
		var col := {"nine": Color(1.0, 0.62, 0.3), "pots": Color(0.45, 0.75, 0.9), "ren": Color(0.95, 0.4, 0.42)}
		f.skit_name.text = {"nine": "ナイン", "pots": "ポッツ", "ren": "レン"}[cid]
		f.skit_name.add_theme_color_override("font_color", (col[cid] as Color).lerp(Color.WHITE, 0.35))
		Game.sfx("chat", -14)
	f.skit_text.text = text
	f.skit_box.modulate.a = 0.0
	create_tween().tween_property(f.skit_box, "modulate:a", 1.0, 0.12)
	var h: Humanoid = who.get(cid)
	var voiced := 0
	for c in text:
		if not c in "……。、！？―　":
			voiced += 1
	var talk := 0.25 + voiced * 0.115
	var hold := maxf(1.5, talk + 0.7)
	var tt := 0.0
	while true:
		await get_tree().process_frame
		tt += get_process_delta_time() / maxf(Engine.time_scale, 0.001)
		if h:
			h.speaking = loud if tt < talk or loud > 2.5 else 0.0
		elif cid == "pots":
			pots.speaking = 1.0 if tt < talk else 0.0
		if tt > 0.25 and (Input.is_action_just_pressed("confirm") or (f.auto and tt > hold)):
			break
	if h:
		h.speaking = 0.0
	pots.speaking = 0.0
	f.skit_box.visible = false

func face(n: Node3D, at: Vector3) -> void:
	var d := at - n.global_position
	n.rotation.y = atan2(-d.x, -d.z)

func turn(n: Node3D, at: Vector3, dur := 0.5) -> void:
	var d := at - n.global_position
	create_tween().tween_property(n, "rotation:y", n.rotation.y + wrapf(atan2(-d.x, -d.z) - n.rotation.y, -PI, PI), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func hop(h: Node3D, up := 0.16, times := 2) -> void:
	var y := h.position.y
	var tw := create_tween()
	for i in times:
		tw.tween_property(h, "position:y", y + up, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "position:y", y, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

# ---------------- 高台の眺め
func view() -> void:
	begin()
	var V: Vector3 = f.VIEW
	for h: Humanoid in [ren, nine]:
		h.run = 0.0
		h.play("idle")
	f._weapons(ren, false)
	for r in [[nine, -0.75], [pots, 1.5], [ren, 0.45]]:
		var n: Node3D = r[0]
		var px: float = V.x + float(r[1])
		var pz: float = V.z + (0.25 if n == ren else 0.0)
		n.position = Vector3(px, Terrain.walk_y(px, pz), pz)
		n.rotation.y = PI * 0.22   # 北西の寝床の方を向く
	var top: float = Terrain.ground(V.x, V.z)
	var pillar := Vector3(66.0, 80.0, -330.0)
	var lair := Vector3(-6.0, top - 2.0, -34.0)
	# 1. ナインの寄り。目の前の景色に息をのむ
	nine.act("surprise", lair, 0.0, 0.0, -0.05)
	nine.gest("clasp")
	ren.act("", lair)
	on(nine, 24.0, 1.55, 0.02, 32.0, 0.22, 0.09)
	await wait(0.9)
	await say("nine", "わあ……ここからだと、草原がぜんぶ見える！")
	# 2. 背中ごしの大きな景色
	var eye := Vector3(V.x + 2.6, top + 3.3, V.z + 5.6)
	cut(eye, Vector3(0.0, top - 8.5, -34.0), 60.0, 0.0, 0.6)
	glide(eye + Vector3(-0.7, 0.6, 0.9), Vector3(5.0, top - 5.5, -34.0), 4.6)
	if f.post: (cam.attributes as CameraAttributesPractical).dof_blur_amount = 0.0   # 広い眺めは奥の塔までくっきり見せる
	nine.act("", lair)
	nine.gest("point", lair + Vector3(0, 2, 0))
	await wait(0.8)
	await say("pots", "北の川の向こうに、巨獣の反応。渡れるのは、あの橋だけです")
	nine.gest("")
	# 3. 光の柱を見上げる2人
	nine.act("", pillar, 0.0, -0.1)
	ren.act("", pillar)
	nine.gest("clasp")
	for n: Node3D in [nine, ren, pots]:
		n.rotation.y = -0.15
	on(nine, -12.0, 2.1, -0.35, 46.0, 0.62, 0.05, -0.08)
	await wait(0.5)
	await say("nine", "光の柱……近くで見るほど、遠く感じるね")
	cut(Vector3(V.x - 0.9, top + 1.6, V.z + 5.2), Vector3(66.0, 88.0, -330.0), 60.0, 0.0, 0.6)
	await wait(1.3)
	# 塔の頂から天へ昇る光の柱
	cut(Vector3(V.x - 0.9, top + 1.4, V.z - 1.6), Vector3(66.0, 235.0, -330.0), 62.0, 0.0, 0.3)
	if f.post: (cam.attributes as CameraAttributesPractical).dof_blur_amount = 0.0   # 遠くの塔をくっきり見せる
	await wait(2.0)
	# 4. レンの寄り。ナインを見てから、前へ向き直る
	nine.act("", ren)
	ren.act("", nine, 0.0, 0.0, 0.0, 4.0)
	on(ren, -20.0, 1.15, -0.04, 30.0, -0.14, 0.05)
	await wait(0.9)
	ren.act("", pillar, 0.0, 0.0, 0.0, 6.0)
	await wait(0.35)
	await say("ren", "……行くぞ")
	f._weapons(ren, true)
	finish()

# ---------------- 焚き火の会話（第1層はレンとナインの2人とポッツ）
func camp() -> void:
	begin()
	var C: Vector3 = f.CAMP
	var fire := C + Vector3(0, 0.45, 0)
	var sky := nine.global_position + Vector3(2.0, 9.0, 3.5)
	nine.act("", sky)
	ren.act("", fire)
	# 1. 引き：火を囲む2人。ゆっくり寄る
	cut(C + Vector3(5.0, 1.75, 0.2), C + Vector3(-0.6, 0.72, 0.0), 40.0, 0.12, 0.7)
	await wait(1.6)
	# 2. 空を見上げるナイン
	nine.act("", sky, 0.0, -0.05)
	on(nine, 26.0, 1.25, -0.05, 32.0, 0.16)
	await wait(0.5)
	nine.gest("point", sky)
	await say("nine", "ねえレン、ここって塔の中なんだよね？　なんで空があるの？")
	nine.gest("")
	# 3. 塔の中の空
	# 話しているポッツを手前に入れて、塔と空を見上げる
	var pp: Vector3 = pots.global_position
	cut(pp + Vector3(0.1, 0.45, 2.1), pp + Vector3(-6.5, 6.0, -14.0), 54.0, 0.0, 0.6)
	glide(pp + Vector3(0.1, 0.45, 2.1), pp + Vector3(-6.0, 7.0, -14.0), 4.5)
	await say("pots", "当機の観測では、天井までおよそ四百メートル。あの青は光の層です")
	# 4. 見とれて、笑う
	nine.act("surprise", sky)
	on(nine, -18.0, 1.0, -0.02, 30.0, -0.12)
	await wait(0.5)
	nine.act("", sky, 0.12)
	nine.gest("clasp")
	create_tween().tween_callback(func(): nine.act("smile", sky, 0.16)).set_delay(2.0)
	await say("nine", "作り物の空なんだ……。でも、きれい！")
	# 5. 火を見つめるレン
	nine.act("", ren)
	ren.act("", fire, 0.0, 0.08)
	on(ren, 34.0, 1.15, -0.04, 32.0, -0.36)   # 火を見ている側に空きを取る
	await wait(0.6)
	await say("ren", "……空が本物かどうかは、どうでもいい。上に行けば分かる")
	# 6. 首をかしげるナイン。レンはちらりと見る
	nine.gest("")
	nine.act("angry", ren, 0.22, 0.0, 0.12)
	pots.visible = false   # レンの頭の真上に重なるので、このカットだけ外す
	ots(nine, ren, 1.0, 1.25, 20.0, 0.40)
	await wait(0.3)
	await say("nine", "レンって、いつもそういう言い方するよね")
	ren.act("", nine, 0.0, 0.0, 0.0, 7.0)
	pots.visible = true
	on(ren, 10.0, 0.90, -0.02, 27.0, 0.16)   # 前の寄りより一段近く
	await wait(0.8)
	ren.act("blink", fire, 0.0, 0.12, 0.0, 4.0)
	await wait(0.25)
	ren.act("", fire, 0.0, 0.1)
	await say("ren", "……そうか")
	# 7. ポッツの知らせで、2人とも北を見る
	var north := C + Vector3(-8.0, 3.0, -30.0)
	cut(pots.global_position + Vector3(1.9, 1.5, 0.75), pots.global_position + Vector3(0, 1.22, 0), 36.0, 0.05)
	face(pots, pots.global_position + Vector3(1.0, 0, 0.3))
	await say("pots", "補足。上層へ続く光の柱は、北にいる巨獣の縄張りの先です")
	nine.act("", ren)
	ren.act("", north, 0.0, -0.02, -0.04, 5.0)
	on(ren, -32.0, 1.3, -0.2, 34.0, -0.34, 0.12)   # あおりで、見ている北側に空きを取る
	await wait(0.5)
	ren.act("angry", north)
	await say("ren", "なら、そいつを片付けるまでだ")
	# 8. 引いて終わる
	nine.act("smile", ren, 0.1)
	cut(C + Vector3(4.3, 1.5, 0.3), C + Vector3(-0.6, 0.78, 0.0), 40.0, -0.12, 0.7)
	await wait(1.3)
	_on = false
	f._end_skit()
	await wait(0.36)
	finish()

# ---------------- 宝箱を開ける（2秒半。ひざをつき、ふたが開いて、金の光が顔を照らす）
func chest(c: Node3D, item: String) -> void:
	begin()
	var fw := c.global_basis.z.normalized()
	var rt := fw.cross(Vector3.UP).normalized()
	# 斜面のとき、カメラは開けた側（低い草の側）へ置く
	var sd := 1.0 if f._walk_y((c.global_position + rt * 2.4).x, (c.global_position + rt * 2.4).z) <= f._walk_y((c.global_position - rt * 2.4).x, (c.global_position - rt * 2.4).z) else -1.0
	var at := func(a: float, b: float) -> Vector3:
		var q := c.global_position + fw * a + rt * b * sd
		return Vector3(q.x, f._walk_y(q.x, q.z), q.z)
	ren.global_position = at.call(0.98, 0.0)
	nine.global_position = at.call(1.05, -0.85)
	pots.global_position = at.call(0.2, -1.25)
	var mid := c.global_position + Vector3(0, 0.45, 0)
	for n: Node3D in [ren, nine, pots]:
		face(n, c.global_position)
		if n is Humanoid:
			(n as Humanoid).run = 0.0
			(n as Humanoid).play("idle")
	ren.play("kneel")
	ren.act("", mid)
	nine.act("", mid, 0.0, 0.0, 0.12)
	nine.gest("clasp")
	cut(at.call(0.95, 2.35) + Vector3(0, 0.95, 0), at.call(0.42, -0.1) + Vector3(0, 0.72, 0), 42.0, 0.10)
	await wait(0.75)
	Game.sfx("select", -6, 0.8)
	var lid := _lid(c)
	var tw := create_tween()
	tw.tween_property(lid, "rotation:x", deg_to_rad(6.0), 0.12)
	tw.tween_property(lid, "rotation:x", deg_to_rad(-104.0), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(0.2)
	for nm in ["glint", "beam"]:
		if c.has_node(nm): c.get_node(nm).queue_free()
	var gl := c.get_node_or_null("glow") as OmniLight3D
	if gl:
		gl.position = Vector3(0, 0.75, 0.1)
		gl.omni_range = 3.0
		var gt := create_tween()
		gt.tween_property(gl, "light_energy", 2.2, 0.25)
		gt.tween_interval(1.4)
		gt.tween_property(gl, "light_energy", 0.0, 0.7)
		gt.tween_callback(gl.queue_free)
	Game.sfx("select", -2, 1.25)
	Fx.burst(mid + Vector3(0, 0.25, 0), Color(1.0, 0.9, 0.5), 0.8, 0.3)
	f._toast(item)
	nine.act("smile", mid, 0.05, 0.0, 0.1)
	nine.gest("cheer")
	await wait(1.75)
	ren.play("idle")
	nine.gest("")
	finish()

# ふたの部品をちょうつがい（箱の後ろの上の縁）に集めて、まとめて回せるようにする
func _lid(c: Node3D) -> Node3D:
	var body := c.get_node("closed")
	var hinge: Node3D = null
	var parts := []
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var b := mi.mesh.get_aabb()
		if b.position.z > -0.1 and b.end.z > 0.7:   # 原点がちょうつがいにある部品＝ふた
			parts.append(mi)
	for mi: MeshInstance3D in parts:
		if hinge == null:
			hinge = Node3D.new()
			mi.get_parent().add_child(hinge)
			hinge.transform = Transform3D(Basis.IDENTITY, mi.position)
		mi.reparent(hinge)
	return hinge if hinge else Node3D.new()

# ---------------- 巨獣との出会い（台詞は2D版 f1_boss_pre のまま）。終わるとそのまま戦闘へ入る
func meet(node: Node3D, beast: Creature) -> void:
	begin()
	_hid.erase(node)
	node.visible = true
	var bp: Vector3 = beast.global_position
	var south := Vector3(0.12, 0, 1).normalized()   # 一行の来た側
	var east := south.cross(Vector3.UP) * -1.0
	var at := func(e: float, s_: float) -> Vector3:
		var q := bp + east * e + south * s_
		return Vector3(q.x, f._walk_y(q.x, q.z), q.z)
	face(beast, bp + south * 8.0)
	ren.global_position = at.call(-1.75, 8.0)
	nine.global_position = at.call(-0.75, 8.7)
	pots.global_position = at.call(-2.9, 9.0)
	var head := bp + Vector3(0, 2.3, 0) + south * 1.6
	for n: Node3D in [ren, nine, pots]:
		face(n, bp)
		if n is Humanoid:
			(n as Humanoid).run = 0.0
			(n as Humanoid).play("idle")
	ren.act("", head)
	nine.act("", head)
	f._weapons(ren, false)
	# 1. 骨の並ぶ寝床で、巨獣が眠っている。2人の背中ごしに、地面すれすれから
	beast.play("down")
	await wait(0.05)
	if beast.ap: beast.ap.seek(0.75, true)
	cut(at.call(0.75, 12.0) + Vector3(0, 0.85, 0), bp + Vector3(0, 1.5, 0), 44.0, 0.22, 0.7)
	Game.bgm("boss", -22)
	await wait(1.0)
	shake(0.55)
	Game.sfx("impact_big", -10, 0.6)
	Fx.dust(bp + south * 2.0, 1.6)
	await say("", "地面が、大きく揺れた。")
	# 2. ナインの寄り。見上げていく
	nine.act("surprise", head, 0.0, 0.0, -0.1)
	nine.gest("chest")
	on(nine, 16.0, 1.15, -0.06, 32.0, 0.12, 0.12)
	await wait(0.45)
	await say("nine", "な、なにあれ……おっきい……！", 1.6)
	# 3. 天へ吠える巨獣。のけぞった顔と口が見えるよう、正面の高い所から
	Game.bgm("boss", -12)
	beast.play("roar")
	cut(at.call(1.1, 6.6) + Vector3(0, 4.7, 0), bp + Vector3(0, 2.6, 0) + south * 1.2, 46.0, 0.45, 1.6)
	await wait(0.34)
	Game.sfx("roar", -3)
	shake(0.95)
	create_tween().tween_callback(func(): shake(0.6)).set_delay(0.5)
	await wait(0.85)
	# 3b. 吠え終えて頭を下げ、こちらをにらむ。角が顔にかからない低い正面から
	beast.play("idle")
	cut(at.call(1.5, 8.4) + Vector3(0, 0.9, 0), bp + Vector3(0, 2.35, 0) + south * 1.0, 42.0, 0.4, 1.4)
	await say("pots", "警告。大型の塔内生物。個体名、グランバウロス。")
	# 4. レンがナインの前へ出て、剣を抜く
	var guard: Vector3 = at.call(0.1, 7.4)
	face(ren, guard)
	f._weapons(ren, true)
	ren.run = 0.5
	nine.act("surprise", ren, 0.0, 0.0, -0.05)
	cut(at.call(0.75, 4.7) + Vector3(0, 1.2, 0), at.call(-0.55, 8.0) + Vector3(0, 1.12, 0), 38.0, 0.08)
	var tw := create_tween()
	tw.tween_property(ren, "global_position", guard, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	ren.run = 0.0
	ren.stance = true
	turn(ren, bp, 0.2)
	ren.act("angry", head)
	await wait(0.3)
	await say("ren", "ナイン、俺の後ろに。……離れるなよ。")
	# 5. 怖さをこらえて、こぶしを握る
	nine.act("", ren, 0.06, 0.0, 0.05)
	nine.gest("cheer")
	on(nine, 34.0, 0.92, 0.10, 34.0, 0.1, 0.08)
	await say("nine", "う、うん！　がんばれ、レン！", 1.6)
	# 6. にらみ合い。レンの肩ごしに巨獣
	beast.play("windup")
	var eye: Vector3 = at.call(0.85, 9.7)
	eye.y = ren.global_position.y + 1.62
	cut(eye, bp + Vector3(0, 1.75, 0), 42.0, 0.3, 1.0)
	await wait(1.0)
	for h: Humanoid in [ren, nine]:
		h.act_off()
		h.gest("")
	_on = false

# ---------------- ナイン救出（台詞は2D版 f1_boss_post のまま）
func rescue() -> void:
	begin()
	var bp: Vector3 = f.GROUPS.g_boss.pos
	var beast: Node3D = f.beast
	var roar_at := bp + Vector3(0, 2.4, 2.4)
	ren.position = bp + Vector3(-2.5, 0, 8.0)
	nine.position = bp + Vector3(-0.8, 0, 5.0)
	pots.position = bp + Vector3(-3.9, 0, 8.6)
	for n: Node3D in [ren, nine, pots]:
		face(n, bp)
		if n is Humanoid:
			(n as Humanoid).run = 0.0
			(n as Humanoid).play("idle")
	ren.stance = true
	ren.act("angry", roar_at)
	nine.act("surprise", roar_at, 0.0, 0.0, -0.12)
	nine.gest("chest")
	beast.anim = "idle"
	Game.bgm("boss", -14)
	# 1. ナインの背中ごしに、巨獣を見上げる
	cut(nine.global_position + Vector3(0.95, 0.62, 2.0), bp + Vector3(-0.1, 2.15, 1.5), 58.0, 0.12)
	create_tween().tween_property(nine, "position", nine.position + Vector3(0, 0, 0.35), 2.2)
	await say("", "弱りきった巨獣が、最後の力で腕を振るった。")
	beast.anim = "swipe_windup"
	Game.sfx("roar", -6)
	shake(0.5)
	await wait(0.35)
	# 2. 目を見開くナイン（短く）
	on(nine, 14.0, 0.85, 0.02, 32.0, 0.0, 0.5)
	await wait(0.5)
	# 3. 横から：掴まれる
	cut(bp + Vector3(-7.4, 1.2, 7.4), bp + Vector3(-0.9, 2.2, 3.0), 50.0, 0.0)
	beast.anim = "grab"
	nine.gest("")
	nine.act("hurt")
	nine.play("hurt", 0.5)
	var tw := create_tween()
	tw.tween_property(nine, "global_position", beast.claw_point() + f.HELD, 0.22).set_ease(Tween.EASE_OUT)
	await tw.finished
	f.nine_held = true
	beast.anim = "hold"
	shake(0.8)
	Game.sfx("impact_big", -8)
	await wait(0.45)
	# 4. 宙づりのナイン
	nine.act("surprise", null, 0.2, 0.0, 0.1, 9.0)
	nine.gest("cheer")   # こぶしを握ってもがく
	var held: Vector3 = nine.global_position
	nine.rotation.y = PI * 0.93
	cut(held + Vector3(-1.75, 0.4, 1.95), held + Vector3(0.05, 1.04, 0), 21.0, 0.1, 2.0)
	if f.post:   # すぐ後ろの毛並みをぼかして、ナインを浮き立たせる
		var near_fur := cam.attributes as CameraAttributesPractical
		near_fur.dof_blur_far_distance = 2.95
		near_fur.dof_blur_far_transition = 0.7
	shake(0.5)
	await say("nine", "きゃああっ！？", 3.0)
	# 5. ポッツの警告。奥でレンの目が変わる
	ren.act("angry", nine, 0.0, 0.05, 0.1)
	cut(bp + Vector3(-4.9, 1.5, 5.6), bp + Vector3(-3.1, 1.35, 8.5), 38.0, 0.08)
	await say("pots", "警告。ナインが捕獲されました。")
	# 6. レンの叫び
	ren.act("angry", nine, 0.0, 0.05, 0.22, 9.0)
	on(ren, 16.0, 1.0, -0.12, 32.0, 0.0, 0.16)
	await wait(0.35)
	shake(0.35)
	await say("ren", "――ナインを、離せ！！", 2.0)
	# 7. 踏み込んで一閃
	var hit_at: Vector3 = beast.claw_point() + Vector3(-0.4, 0, 1.3)
	hit_at.y = bp.y
	face(ren, hit_at)
	cut(bp + Vector3(-6.2, 0.9, 7.6), bp + Vector3(-1.3, 1.5, 3.8), 46.0, 0.0)
	ren.play("atk4", 0.6, 0.24)
	var tw2 := create_tween()
	tw2.tween_property(ren, "global_position", hit_at, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw2.finished
	Fx.flash_in(0.09, Color(1.0, 0.93, 0.86))   # スロー中（0.2倍）なので、一瞬で消える白い打撃光にする
	Fx.slash(Transform3D(Basis.looking_at(Vector3(0, 0, -1)), beast.claw_point()), Color(1.0, 0.5, 0.4), 2.4, 2.6, 0.9)
	Fx.sparks(beast.claw_point(), Color(1.0, 0.7, 0.5), 14, 8.0)
	Game.sfx("hit_slash_heavy", -2)
	Game.sfx("impact_big", -4)
	shake(1.0)
	Engine.time_scale = 0.2
	await wait(0.5)
	Engine.time_scale = 1.0
	f.nine_held = false
	beast.anim = "die"
	Game.sfx("roar", -10, 0.7)
	nine.play("idle")
	var tw3 := create_tween()
	tw3.tween_property(nine, "global_position:y", bp.y + 0.35, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.24)
	# 8. 落ちる瞬間をクリーム色の光でつなぎ、抱きとめた後から始める
	await veil(1.0, 0.1)
	tw3.kill()
	Game.sfx("impact_big", -14, 1.3)
	beast.visible = false
	var P := bp + Vector3(-1.4, 0, 6.6)
	ren.global_position = P + Vector3(0, 0.055, 0)   # ひざが地面にめり込まない高さ
	nine.global_position = P + Vector3(0.74, 0, 0.0)
	pots.global_position = P + Vector3(0.6, 0, 4.2)
	ren.stance = false
	f._weapons(ren, false)
	face(ren, nine.global_position)
	face(nine, ren.global_position)
	face(pots, nine.global_position)
	ren.play("kneel")
	ren.act("", nine, 0.0, 0.0, -0.8)
	nine.act("surprise", ren, 0.0, 0.06)
	nine.gest("chest")
	ren.gest("reach", nine.global_position + Vector3(-0.1, 0.96, -0.17), "Left")
	Game.bgm("field1", -14)
	await wait(0.5)
	cut(P + Vector3(0.45, 0.85, 3.0), P + Vector3(0.36, 0.72, 0), 36.0, 0.07)
	await veil(0.0, 0.6)
	await wait(0.5)
	# 9. ひざをついて、目の高さで問いかける
	cut(P + Vector3(0.72, 1.0, 2.05), P + Vector3(0.36, 0.92, 0.0), 34.0, 0.08)   # 2人の顔が入る高さ
	await wait(0.4)
	await say("ren", "……怪我は。")
	on(nine, 40.0, 1.2, -0.04, 32.0, -0.1)
	nine.act("", ren, 0.0, 0.05)
	await wait(0.7)
	await say("nine", "……レン。")
	# 10. こらえていた声があふれる
	nine.gest("cheer")
	nine.act("", ren, 0.08, 0.0, 0.08, 8.0)
	on(nine, 30.0, 1.15, -0.03, 38.0, 0.0, 0.08)
	create_tween().tween_callback(func(): nine.act("smile", ren, 0.12, 0.0, 0.06)).set_delay(3.0)
	await say("nine", "レン、レッドマンみたい……！　ほんとに、ほんとに来てくれた！", 2.0)
	# 11. 目をそらすレン
	ren.gest("")
	var aside := ren.global_position + Vector3(0.9, 0.35, 1.6)
	ren.act("", aside, 0.0, 0.0, -0.8, 6.0)
	on(ren, -62.0, 1.2, 0.0, 32.0, 0.1)
	await wait(0.55)
	await say("ren", "……大げさだ。")
	ren.act("smirk", nine, 0.0, 0.0, -0.8, 4.0)
	await wait(0.8)
	# 12. 頭に手を置く
	nine.act("smile", ren, 0.12)
	ren.play("idle")
	ren.global_position = P
	ren.act("", nine)
	cut(P + Vector3(0.45, 1.0, 3.1), P + Vector3(0.36, 0.95, 0), 36.0, 0.08)
	hop(nine)
	await say("nine", "レッドマンだよ！　ナインのレッドマン！", 2.0)
	nine.gest("front")
	nine.global_position = P + Vector3(0.24, 0, 0.0)
	ren.rotation.y += 0.7   # 右肩を前へ出して、手を届かせる
	ren.act("smirk", nine, 0.0, 0.0, 0.34)
	nine.act("smile", ren, 0.06, 0.05)
	ren.gest("pat", nine.head_at() + Vector3(0.03, 0.135, 0.0), "Right")
	on(nine, 100.0, 2.35, -0.10, 36.0, -0.1, 0.05, -0.12)   # 2人の横顔と手、奥の塔が入る側から
	await wait(1.0)
	f._banner("称号「ナインのレッドマン」を手に入れた", 400.0)
	await wait(2.2)
	await _lift(bp)

# 光の柱が降りて、上の層へのエレベーターになる
func _lift(bp: Vector3) -> void:
	var lift := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 2.6; cm.bottom_radius = 2.6; cm.height = 60.0; cm.cap_top = false; cm.cap_bottom = false
	lift.mesh = cm
	lift.material_override = Toon.add_mat(Color(0.4, 0.68, 1.1), 6, 0.3)
	lift.position = bp + Vector3(0, 90, 0)
	f.add_child(lift)
	ren.gest("")
	nine.gest("")
	ren.play("idle")
	var P: Vector3 = ren.global_position
	nine.global_position = P + Vector3(0.95, 0, 0.15)
	pots.global_position = P + Vector3(-1.2, 0, 0.3)
	for n: Node3D in [ren, nine, pots]:
		face(n, bp)
	var sky := bp + Vector3(0, 11.0, 0)
	ren.act("", sky)
	nine.act("surprise", sky)
	# 見上げる2人の正面から、背中ごしの光へ
	cut(P + Vector3(0.75, 0.75, -2.7), P + Vector3(0.45, 1.3, 0), 38.0, 0.05)
	create_tween().tween_property(lift, "position:y", 30.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Game.sfx("charge", -6, 0.7)
	await wait(1.3)
	cut(P + Vector3(-0.7, 0.7, 3.5), bp + Vector3(0.1, 3.4, 0), 52.0, 0.1)
	await wait(1.1)
	Fx.ring(bp, Color(0.8, 0.9, 1.0), 6.0, 0.8)
	shake(0.3)
	# ナインが先に駆け出し、レンが歩いて続く
	nine.act("smile")
	ren.act("", nine)
	nine.run = 0.5
	create_tween().tween_property(nine, "global_position", bp + Vector3(0.5, 0, 0.6), 2.0)
	create_tween().tween_property(pots, "global_position", bp + Vector3(-1.0, 0, 0.6), 3.2)
	create_tween().tween_callback(func():
		ren.play("walk")
		create_tween().tween_property(ren, "global_position", bp + Vector3(-0.3, 0, 1.4), 3.6)).set_delay(0.5)
	create_tween().tween_callback(func():
		nine.run = 0.0
		turn(nine, ren.global_position, 0.3)
		nine.act("smile", ren, 0.1)).set_delay(2.0)
	# 3人が光の中を浮き上がり、カメラが見上げて追う
	var campos := P + Vector3(-0.7, 0.7, 3.5)
	create_tween().tween_callback(func():
		ren.play("idle")
		nine.act("surprise", ren, 0.1)
		Fx.ring(bp + Vector3(0, 0.1, 0), Color(0.8, 0.9, 1.0), 4.0, 0.6)
		Game.sfx("charge", -8, 1.2)
		for n: Node3D in [ren, nine, pots]:
			create_tween().tween_property(n, "global_position:y", n.global_position.y + 9.0, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		glide(campos + Vector3(0, -0.3, 0.6), bp + Vector3(0.1, 11.5, 0), 3.4, 60.0)).set_delay(4.15)
	say("", "一行を乗せて、エレベーターが光の中を昇っていく。")
	await wait(7.0)
	await veil(1.0, 0.9)
	_on = false
	_subtitle(false)
