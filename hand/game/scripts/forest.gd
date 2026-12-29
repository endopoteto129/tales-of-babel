# 1章：森を抜ける。レンとライガが、村はずれから旧い砦まで歩く(歩きながらの会話、調べる場所、途中の群れ)
extends "res://scripts/village.gd"

const Z0 := 62.0          # 入口
const ZF := 0.0           # 群れが出る所
const Z1 := -62.0         # 砦の前
var part := 0             # 0 = 入口から / 1 = 群れとの戦いの後から
var raiga: Pal
var _marks: Array = []
var _walk: Array = []     # 歩きながらの会話の残り
var _walk_t := 0.0
var _packs: Array = []

const ZB := 34.0          # 小川と板の橋
const BAYS := [[24.0, 1.0], [-50.0, -1.0]]   # 寄り道の空き地 [z, 右(1)か左(-1)]
const BAY_W := 5.6

static func bay(z: float, s: float) -> float:   # その側に、道がどれだけ広がっているか
	var w := 0.0
	for b in BAYS:
		if b[1] == s: w = maxf(w, BAY_W * smoothstep(3.8, 2.2, absf(z - b[0])))
	return w

class Pal extends Node3D:   # 一緒に歩く仲間
	var hum: Humanoid

static func px(z: float) -> float:   # 道の中心
	return sin(z * 0.11) * 4.0

static func mood(env: Environment, sky: ShaderMaterial, sun: DirectionalLight3D) -> void:   # 空が裂けた後の森。戦いの舞台とそろえる
	sky.set_shader_parameter("top_col", Color(0.16, 0.18, 0.38)); sky.set_shader_parameter("mid_col", Color(0.42, 0.34, 0.50))
	sky.set_shader_parameter("hor_col", Color(0.96, 0.70, 0.44)); sky.set_shader_parameter("cloud_lit", Color(0.95, 0.72, 0.60)); sky.set_shader_parameter("cloud_dark", Color(0.36, 0.30, 0.48))
	sky.set_shader_parameter("crack_k", 0.0); sky.set_shader_parameter("red_k", 0.25)
	env.ambient_light_color = Color(0.56, 0.60, 0.74); env.ambient_light_energy = 0.42
	env.fog_enabled = true; env.fog_light_color = Color(0.52, 0.50, 0.42); env.fog_density = 0.011; env.fog_sky_affect = 0.35
	sun.rotation_degrees = Vector3(-48, 52, 0); sun.light_color = Color(1.0, 0.91, 0.76); sun.light_energy = 0.95; sun.shadow_enabled = true

func _world() -> void:
	super._world()
	mood(_env, _sky, _sun)

func _village() -> void:
	for c in get_children():   # 地面の道を森の道に合わせる
		if c is MeshInstance3D and c.material_override is ShaderMaterial:
			var g: ShaderMaterial = c.material_override
			g.set_shader_parameter("plaza_r", -20.0); g.set_shader_parameter("path_amp", 4.0); g.set_shader_parameter("path_freq", 0.11); g.set_shader_parameter("path_w", 1.5)
			g.set_shader_parameter("grass_a", Color(0.20, 0.28, 0.15)); g.set_shader_parameter("grass_b", Color(0.38, 0.44, 0.20))
	obst = []
	var Kit := preload("res://scripts/village_kit.gd")
	var ks := []   # 奥行きで6つに分ける(見えない所を描かないように)
	for i in 6: ks.append(Kit.new()); ks[i].rng.seed = 11 + i
	var at_z := func(zz: float): return ks[clampi(int((Z0 + 14.0 - zz) / 24.0), 0, 5)]
	var k; var rng := RandomNumberGenerator.new(); rng.seed = 11
	var z := Z0 + 12.0
	var open := func(q: Vector3, s: float) -> bool: return absf(q.z - ZB) < 2.3 or absf(q.x - px(q.z)) < 11.5 and BAYS.any(func(b): return b[1] == s and absf(q.z - b[0]) < 4.4)   # 木を置かない所
	while z > Z1 + 6.0:   # 道の両わきの木
		k = at_z.call(z)
		for s in [-1.0, 1.0]:
			var p := Vector3(px(z) + s * rng.randf_range(5.6, 7.0), 0, z + rng.randf_range(-1.0, 1.0))
			if not (s < 0 and absf(z - 14.0) < 3.0) and not open.call(p, s):
				if absf(z + 21.0) < 7.5: k.dead_wood(p, rng.randf_range(0.95, 1.3))   # 影が通った跡
				else: k.wood(p, rng.randf_range(0.95, 1.3), 0.85 if rng.randf() < 0.14 else 0.0)
				obst.append([p, 0.7, 0.8])
			for j in 2:
				var q := Vector3(px(z) + s * rng.randf_range(4.0, 5.6), 0, z + rng.randf_range(-2.0, 2.0))
				if s < 0 and absf(q.z - 14.0) < 3.0 or open.call(q, s) or absf(q.z + 21.0) < 7.0: continue
				if rng.randf() < 0.5: k.bush(q, rng.randf_range(0.8, 1.3))
				else: k.fern(q, rng.randf_range(0.9, 1.4))
			for j in 2:
				var q := Vector3(px(z) + s * (10.0 + j * 5.0 + rng.randf_range(-1.5, 1.5)), 0, z + rng.randf_range(-1.6, 1.6)); var sc := rng.randf_range(1.1, 1.6); var tn := 0.7 if rng.randf() < 0.1 else 0.0
				if open.call(q, s): continue
				if j == 0 and absf(z + 21.0) < 6.0: k.dead_wood(q, sc)
				else: k.wood(q, sc, tn, true)
			k.bush(Vector3(px(z) + s * rng.randf_range(17.5, 19.0), 0, z), rng.randf_range(2.4, 3.4))
			var bq := Vector3(px(z) + s * rng.randf_range(8.0, 9.5), 0, z + 1.7); var bs := rng.randf_range(1.2, 2.0)
			if not open.call(bq, s) and absf(bq.z + 21.0) > 7.0: k.bush(bq, bs)
		z -= 3.6
	k = ks[0]
	for i in 12: k.wood(Vector3(-22 + i * 4.0, 0, Z0 + 16 + (i % 2) * 3.0), 1.5, 0.0, true)
	for q in [[Vector3(px(38.0) + 3.7, 0, 38.0), 1.9, 3.2], [Vector3(px(-32.0) - 3.8, 0, -32.0), 1.2, 3.8]]: at_z.call(q[0].z).log_tree(q[0], q[1], q[2]); obst.append([q[0], 1.1])
	for i in 16:
		var rz := 58.0 - i * 7.6; at_z.call(rz).rock(Vector3(px(rz) + (3.6 if i % 2 else -3.6), 0, rz), rng.randf_range(0.5, 1.0))
	at_z.call(57.0).sign_post(Vector3(px(57.0) - 3.3, 0, 57.0), 0.5); obst.append([Vector3(px(57.0) - 3.3, 0, 57.0), 0.4])
	at_z.call(14.0).monument(Vector3(px(14.0) - 3.9, 0, 14.0), 1.0); obst.append([Vector3(px(14.0) - 3.9, 0, 14.0), 0.9])
	# 見どころ: 小川と板の橋、ライガの稽古場、影が通って枯れた木、道をまたぐ倒木、リリカの野営の跡
	k = at_z.call(ZB); k.plank_bridge(Vector3(px(ZB), 0, ZB), 3.7, 2.3)
	for i in 22:
		var rx := -21.0 + i * 2.0 + rng.randf_range(-0.6, 0.6); var sd := 1.0 if i % 2 else -1.0
		if absf(rx - px(ZB)) > 1.9: k.rock(Vector3(rx, -0.05, ZB + sd * rng.randf_range(1.4, 1.75)), rng.randf_range(0.35, 0.75))
		if absf(rx - px(ZB)) > 5.0 and i % 3 == 0: k.fern(Vector3(rx, 0, ZB - sd * 2.0), rng.randf_range(0.9, 1.4))
	_brook()
	k = at_z.call(24.0); var tp := Vector3(px(24.0) + 7.6, 0, 24.0)
	k.training(tp, -PI * 0.5); obst.append([tp, 0.55])
	for i in 4: k.bush(tp + Vector3(3.4, 0, -4.0 + i * 2.7), rng.randf_range(1.4, 1.9))
	for i in 3: k.wood(tp + Vector3(5.4, 0, -3.6 + i * 3.6), 1.4, 0.0, true)
	k = at_z.call(-44.0); k.log_arch(Vector3(px(-42.0), 0, -42.0), 0.12)
	for s in [-1.0, 1.0]: obst.append([Vector3(px(-42.0) + s * 4.3, 0, -42.0), 1.0])
	k = at_z.call(-50.0); var cp := Vector3(px(-50.0) - 7.4, 0, -50.0)
	k.camp(cp, PI * 0.5); obst.append([cp, 0.7])
	for i in 4: k.bush(cp + Vector3(-3.6, 0, -4.0 + i * 2.7), rng.randf_range(1.4, 1.9))
	for i in 3: k.wood(cp + Vector3(-5.6, 0, -3.6 + i * 3.6), 1.4, 0.0, true)
	var gl = Kit.new(); gl.rng.seed = 4
	for i in 26:   # 枯れた木のそばに残る、影のかけら
		var gz := rng.randf_range(-27.5, -14.5); var gs := 1.0 if i % 2 else -1.0
		gl.at(Vector3(px(gz) + gs * rng.randf_range(2.6, 6.5), 0.0, gz), rng.randf() * TAU, rng.randf_range(0.6, 1.5)); gl.box(Vector3(0, 0.16, 0), Vector3(0.09, 0.42, 0.09), Color(0.62, 0.20, 0.78) if i % 3 else Color(0.90, 0.24, 0.42), Vector3(0.35, 0.4, 0.3))
	gl.done_glow(self)
	k = ks[5]
	# 森の出口。木が切れて、旧い砦が見える
	var gx := px(-74.0)
	k.arch(Vector3(gx, 0, -74.0), 0.0, 5.4, 5.0, true)
	k.rampart(Vector3(gx - 3.4, 0, -74.6), Vector3(gx - 13.0, 0, -73.4), 6.4); k.rampart(Vector3(gx + 3.4, 0, -74.6), Vector3(gx + 11.0, 0, -73.8), 5.2)
	k.rampart(Vector3(gx - 17.0, 0, -74.0), Vector3(gx - 34.0, 0, -69.0), 5.4); k.rampart(Vector3(gx + 15.0, 0, -74.0), Vector3(gx + 32.0, 0, -68.0), 6.0)
	k.tower(Vector3(gx - 15.0, 0, -74.0), 2.6, 11.0); k.tower(Vector3(gx + 13.0, 0, -74.0), 2.4, 8.0); k.tower(Vector3(gx + 3.0, 0, -84.0), 4.2, 17.0)
	for i in 7: k.rock(Vector3(gx + 7.0 + rng.randf_range(-3, 3), 0, -71.5 + rng.randf_range(-1, 1)), rng.randf_range(0.8, 1.5))
	k.drum(Vector3(px(-67.0) + 4.6, 0, -67.0), 0.5, 2.6); obst.append([Vector3(px(-67.0) + 4.6, 0, -67.0), 1.4])
	var tris := 0
	for q in ks: tris += int(q.done(self).mesh.surface_get_array_len(0) / 3)
	print("[forest] tris %d" % tris)
	Kit.hills(self, [[96.0, 7.0, 8.0, Color(0.21, 0.30, 0.29), 5.0], [120.0, 13.0, 20.0, Color(0.30, 0.30, 0.46), 4.0], [180.0, 26.0, 40.0, Color(0.42, 0.36, 0.54), 5.0]], Color(0.42, 0.40, 0.42))
	for i in 5:
		var cz := 52.0 - i * 28.0; var patch := Node3D.new(); patch.position.z = cz; add_child(patch)
		var blocked := func(p: Vector3) -> bool: return absf(p.z) > 14.0 or absf(p.x - px(p.z + cz)) < 1.9 or absf(p.x - px(p.z + cz)) > 9.0 or absf(p.z + cz - ZB) < 1.9 or absf(p.z + cz + 21.0) < 6.5
		ks[i]._grass(patch, Kit.F_GRASS, 800, 0.0, 17.0, blocked)
		ks[i]._flowers(patch, 80, 0.0, 17.0, blocked, [Color(1, 1, 1), Color(0.80, 0.80, 1.0), Color(1.0, 0.86, 0.5)])
	var sh := []
	for i in 24: sh.append([Vector3(px(59.0 - i * 5.4) + [-2.5, 2.8, -4.2, 4.0][i % 4], 0, 59.0 - i * 5.4), rng.randf_range(0.8, 1.6)])
	for b in BAYS:
		for i in 3: sh.append([Vector3(px(b[0]) + b[1] * (6.0 + i * 1.3), 0, b[0] - 1.6 + i * 1.5), 1.7])
	sh = sh.filter(func(q): return absf(q[0].z + 21.0) > 6.0)   # 枯れた所には光が差さない
	Kit.shafts(self, sh)

func _brook() -> void:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(46, 3.6); mi.mesh = pm
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/brook.gdshader"); mi.material_override = m
	mi.position = Vector3(0, 0.02, ZB); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	if part != 0: return
	var a := AudioStreamPlayer3D.new(); var s: AudioStreamOggVorbis = load("res://assets/se/brook.ogg"); s.loop = true
	a.stream = s; a.bus = "se"; a.volume_db = -8.0; a.unit_size = 3.5; a.max_distance = 26.0; a.position = Vector3(px(ZB), 0.3, ZB); a.autoplay = true; add_child(a)

func _pal(id: String, nm: String) -> Pal:
	var p := Pal.new(); add_child(p)
	p.hum = Humanoid.new(); p.add_child(p.hum); p.hum.setup(id)
	for w in [p.hum.weapon, p.hum.weapon_l]:
		if w: w.visible = false
	p.add_child(Label3D.new())   # 村の人と同じ並び(最後の子が名札。会話中は隠れる)
	npcs.append({"d": {"id": id, "name": nm, "scale": 1.0, "follow": true}, "b": p})
	return p

func _cast() -> void:
	var z := Z0 if part == 0 else ZF - 1.0
	player.position = Vector3(px(z), 0, z); player.rotation.y = 0.0
	raiga = _pal("raiga", "ライガ")
	raiga.position = Vector3(px(z) + 1.3, 0, z - 0.6)
	preload("res://scripts/village_kit.gd").leaves(player, Vector3(9, 2.5, 9), 34).position = Vector3(0, 4.0, -4.0)
	# [道のり z, 立ち止まるか, 台詞, 終わったら]
	if part == 0:
		_marks = [
			[Z0 - 0.5, true, [["ライガ", "獣は、この森の奥から湧いてくる。旧い砦だ。……俺の剣も、あそこで折られた", "angry", "front"],
				["レン", "じゃあ、止めないと。放っておいたら、また村に来る", "normal", "nod"],
				["ライガ", "おい、わかってんのか。俺の剣はもう、お前の手の中でしか振れねえんだぞ", "normal", "lean"],
				["レン", "うん。だから、一緒に行こう", "smile", "palm"],
				["ライガ", "……チッ。前見て歩け、前", "smirk", "shake"]], Callable()],
			[52.0, false, [["ライガ", "なあ。お前、トリガーがねえんだってな"], ["レン", "うん。いつか出るよって、みんな言ってくれるけど"],
				["ライガ", "俺のは、出たその日に自慢して、その日に折った"], ["レン", "えっ"], ["ライガ", "直したんだよ、三回な。……笑うな"]], Callable()],
			[ZF + 6.5, true, [["ライガ", "止まれ。……いるぞ、三匹", "angry", "front"], ["レン", "囲まれる前に、行こう。ライガ、手を！", "angry", "palm"], ["ライガ", "おう。今度は折らねえ！", "smirk", "nod"]], func() -> void: _leave()]]
	else:
		_marks = [
			[-3.0, false, [["ライガ", "……刃、欠けてねえだろうな"], ["レン", "見ようか？"], ["ライガ", "いい。……いや、見ろ。ちゃんと見ろ"],
				["レン", "大丈夫。きれいだよ"], ["ライガ", "……そうかよ。なら、いい"]], Callable()],
			[-35.0, false, [["レン", "ライガは、どうして一人で砦に？"], ["ライガ", "強えやつがいるって聞いた。それだけだ"], ["ライガ", "……一人なら、折れても誰にも見られねえしな"],
				["レン", "今度は、ちゃんと見てるよ"], ["ライガ", "それが嫌だっつってんだよ"]], Callable()],
			[-59.0, true, [["レン", "森が、終わる……。あれが、旧い砦？", "surprise", "own"], ["ライガ", "ああ。……待て、誰かいるぞ。帽子のやつだ", "surprise", "front"],
				["レン", "一人で……！？ 急ごう！", "hurt", "nod"]], func() -> void: _leave()]]

func _opening() -> void:
	_say_hint("森の道を進もう　(□ / J で調べる)" if part == 0 else "森を抜けて、旧い砦へ向かおう")
	cam_pitch = -0.16; talk_d = 2.7
	if not "--look" in " ".join(OS.get_cmdline_user_args()): _fade(1.0, 0.0, 0.7)
	if part == 0:
		var at := []
		for i in 9: at.append(Vector3(px(47.0) + [-1.2, 0.5, 1.5, -0.3, 2.2, -2.1, 0.9, -0.9, 1.9][i], 0.0, 47.0 + [0.0, 0.6, -0.4, -0.9, 0.7, -0.5, -1.5, 1.2, -1.3][i]))
		add_child(Birds.new().setup(at, player))
		for i in 3:   # 先に見えている群れ
			var c := Creature.new().setup("wolf"); add_child(c); var z := ZF - 1.5 - (i % 2) * 1.6
			c.position = Vector3(px(z) + (i - 1) * 2.0, 0, z); c.rotation.y = PI + (i - 1) * 0.5; c.scale = Vector3.ONE * 0.8; _packs.append(c)

# 調べられる場所
const SPOTS := [
	{"id": "sign", "z": 57.0, "dx": -3.3, "lines": [["レン", "「この先、旧砦。日が暮れたら引き返すこと」……だって"], ["ライガ", "引き返す気は？"], ["レン", "ないよ"]]},
	{"id": "stone", "z": 14.0, "dx": -3.9, "lines": [["レン", "手の形の石碑だ。「手を取る者に、道はひらく。手を拒む者は」……"], ["ライガ", "続きは？"], ["レン", "欠けてる。削られた、みたいに見える"]]},
	{"id": "post", "z": 24.0, "dx": 7.6, "who": "raiga", "lines": [["レン", "打ち込みの丸太だ。傷だらけだね", "surprise", "own"], ["ライガ", "……俺のだ。ガキの頃から、ここで振ってた", "normal", ""],
		["レン", "高いところの傷ほど、新しい", "smile", "own"], ["ライガ", "背が伸びたからな。……丸太は、折れねえんだよ。何べん打っても", "hurt", "shake"],
		["レン", "次は、ぼくにも打たせて。ライガの剣で", "smile", "palm"], ["ライガ", "……腰から教えてやる。覚悟しとけ", "smirk", "nod"]]},
	{"id": "camp", "z": -50.0, "dx": -7.4, "lines": [["レン", "たき火の跡。まだ、あたたかい"], ["ライガ", "本のページが落ちてるぞ。……字が細けえ。読めねえ"],
		["レン", "「試し書き五十二回目、失敗。詠唱が遅い。五十三回目」……ここで切れてる"], ["ライガ", "しつけえやつだな"], ["レン", "うん。……ちょっと、ライガみたい"]]},
	{"id": "log", "z": -32.0, "dx": -3.8, "lines": [["レン", "大きな爪あと……。倒れた木が、まだ新しい"], ["ライガ", "獣じゃねえな。こいつは、もっとでかい"]]},
]
func _spots() -> Array:
	return SPOTS

var _spot = null

func _nearest():
	for s in _spots():
		if talked.has(s.id): continue
		var p := _spot_pos(s)
		if p.distance_to(player.position) < 2.5:
			_spot = s; return {"b": self_at(p), "d": {"scale": 0.8, "id": s.id, "spot": true}}
	return null

var _rest: Array = []
var _pt: Node3D
func self_at(p: Vector3) -> Node3D:
	if _pt == null: _pt = Node3D.new(); add_child(_pt)
	_pt.position = p
	return _pt

func _start_talk(n) -> void:
	talked[n.d.id] = true; _with = null
	if not _walk.is_empty(): _rest = _walk; _walk = []; _portrait("")   # 歩きながらの会話は、調べ終わったら続きから
	var to: Vector3 = _spot_pos(_spot) - player.position; player.rotation.y = atan2(-to.x, -to.z)
	if _spot.has("who"):   # 立ち止まって、顔を見て話す
		for q in npcs:
			if q.d.id == _spot.who: _with = q
		_line_up(); talk(_spot.lines); return
	talk(_spot.lines)
	player.look_target = _pt

func _spot_pos(s: Dictionary) -> Vector3:
	return s.p if s.has("p") else Vector3(px(s.z) + s.dx, 0, s.z)

func _process(delta: float) -> void:
	super._process(delta)
	_prompt.text = "□ 調べる"
	if _busy: return
	_follow(delta)
	if _talk.size() > 0: return
	if not _rest.is_empty(): _walk = _rest; _rest = []; _walk_show()
	if not _walk.is_empty(): _walk_tick(delta)
	pace = 5.2 if _walk.is_empty() else 2.7   # 話しながらは、ゆっくり歩く
	if _marks.size() > 0 and player.position.z <= _marks[0][0] and _walk.is_empty():
		var m: Array = _marks.pop_front()
		if m[1]:   # 立ち止まって話す
			_walk = []; _with = npcs[0]; _line_up()
			talk(m[2], m[3])
		else:
			_walk = m[2].duplicate(); _walk_show()

func _line_up() -> void:   # 立ち止まって話す時の立ち位置
	var d := raiga.position.distance_to(player.position)
	if d > 2.4 or d < 0.9: raiga.position = player.position + Vector3(1.25, 0, -0.35)
	var to := raiga.position - player.position
	player.rotation.y = atan2(-to.x, -to.z); raiga.rotation.y = atan2(to.x, to.z)

# 歩く間は後ろ姿しか見えないので、話す人の顔を字幕の横に出す。立ち止まる会話では隠す
var _pic: TextureRect
func _show_line() -> void:
	super._show_line()
	_portrait(_talk[_talk_i][0] if _with == null else "")   # 調べた時の会話も後ろ姿なので、顔を出す
const FACE := {"レン": ["ren", Color(0.70, 0.16, 0.22)], "ライガ": ["raiga", Color(0.70, 0.16, 0.18)], "リリカ": ["lilica", Color(0.42, 0.24, 0.62)]}
func _portrait(who: String) -> void:
	if _pic: _pic.queue_free(); _pic = null
	if not FACE.has(who): return
	var tex: Texture2D = load("res://assets/faces/face_%s.webp" % FACE[who][0])
	_pic = UiKit.face_tile(tex, Vector2(128, 128), FACE[who][1]); UiKit.set_face(_pic, FACE[who][0], tex, FACE[who][1])
	_dlg.add_child(_pic); _pic.position = Vector2(66, 562)
	_pic.modulate.a = 0.0; create_tween().tween_property(_pic, "modulate:a", 1.0, 0.12)

# 歩きながらの会話: 止まらず、台詞は自動で送る
func _walk_show() -> void:
	_with = null; _dlg.visible = true
	var l: Array = _walk[0]
	_portrait(l[0])
	_name_l.text = l[0]; _text_l.text = l[1]; _text_l.visible_ratio = 0.0; Se.play("text", -16.0)
	_walk_t = 1.2 + 0.075 * String(l[1]).length()
	create_tween().tween_property(_text_l, "visible_ratio", 1.0, 0.02 * String(l[1]).length())
	player.speaking = 1.0 if l[0] == "レン" else 0.0
	if l[0] == "レン": player.look_target = raiga.hum
	for n in npcs:   # 話している人を、ほかの人が見る
		var h: Humanoid = n.b.hum
		h.speaking = 1.0 if n.d.name == l[0] else 0.0; h.look_target = player
		if n.d.name == l[0]: player.look_target = h

func _walk_tick(delta: float) -> void:
	_walk_t -= delta
	if _walk_t < 0.8: _hush()
	if _walk_t > 0.0: return
	_walk.pop_front()
	if _walk.is_empty():
		_dlg.visible = false; player.look_target = null; _portrait("")
		for n in npcs: n.b.hum.look_target = null
	else: _walk_show()

func _follow(delta: float) -> void:   # ライガは少し前の右を歩く。レンが止まると止まる
	if _talk.size() > 0 and _with != null: return
	var z := player.position.z - 0.5
	var want := Vector3(clampf(player.position.x + 1.5, px(z) - 3.2 - bay(z, -1.0), px(z) + 3.2 + bay(z, 1.0)), 0, z)
	if want.x - player.position.x < 1.0: want.x = player.position.x - 1.5
	if absf(z - ZB) < 3.6 or absf(raiga.position.z - ZB) < 1.9: want = Vector3(px(ZB), 0, player.position.z - 1.7 if player.position.z > ZB - 1.0 else player.position.z + 1.6)   # 橋は一列で渡る
	var to := want - raiga.position; to.y = 0
	var d := to.length()
	if d < 0.35: return
	var step := minf(d, delta * clampf(d * 3.2, 1.2, 6.4))
	raiga.position += to / d * step
	raiga.rotation.y = lerp_angle(raiga.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 7.0))

func _limit(p: Vector3) -> Vector3:
	p.z = clampf(p.z, Z1 if part == 1 else ZF + 4.5, Z0 + 2.0 if part == 0 else ZF)
	var w := lerpf(1.0, 3.9, clampf((absf(p.z - ZB) - 1.7) / 2.2, 0.0, 1.0))   # 小川は橋だけ渡れる
	p.x = clampf(p.x, px(p.z) - w - bay(p.z, -1.0), px(p.z) + w + bay(p.z, 1.0))
	return p

func _auto_dir() -> Vector3:   # テスト用：調べる場所に寄りながら進む
	for s in _spots():
		if not talked.has(s.id) and absf(player.position.z - float(s.z)) < 2.5: return (_spot_pos(s) - player.position).normalized()
	var z := player.position.z - 1.5
	return (Vector3(px(z), 0, z) - player.position).normalized()

func _leave() -> void:
	_busy = true
	_say_hint("")
	await _fade(0.0, 1.0, 0.5)
	to_battle.emit()

func _fade(a: float, b: float, t: float) -> void:
	var r := ColorRect.new(); r.color = Color(0.03, 0.03, 0.08, a); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(r)
	var tw := create_tween(); tw.tween_property(r, "color:a", b, t)
	await tw.finished
	if b == 0.0: r.queue_free()
