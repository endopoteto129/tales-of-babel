# 2章：霧の港町。住人だけが消えた町を、レン、ライガ、リリカの3人で歩く。通りを抜けると岸壁と桟橋、霧の向こうに消えた灯台
extends "res://scripts/forest.gd"

const ZS := 46.0   # 町の入口
var lilica: Pal
const WALK := [[-3.4, 3.4, 5.0, 48.0], [-17.0, 17.0, -6.2, 6.4], [-9.0, -7.2, -20.0, -5.0], [6.6, 8.4, -15.0, -5.0]]   # 歩ける四角 [x0, x1, z0, z1]
const DOOR := Vector3(13.6, 0, 6.6)

func _world() -> void:
	super._world()
	_sky.set_shader_parameter("below_k", 1.0); _sky.set_shader_parameter("top_col", Color(0.11, 0.15, 0.33)); _sky.set_shader_parameter("mid_col", Color(0.24, 0.32, 0.52)); _sky.set_shader_parameter("hor_col", Color(0.44, 0.52, 0.68))
	_sky.set_shader_parameter("cloud_lit", Color(0.46, 0.54, 0.70)); _sky.set_shader_parameter("cloud_dark", Color(0.20, 0.27, 0.46)); _sky.set_shader_parameter("red_k", 0.0)
	_env.ambient_light_color = Color(0.56, 0.64, 0.86); _env.ambient_light_energy = 0.40
	_env.fog_light_color = Color(0.33, 0.41, 0.58); _env.fog_density = 0.024; _env.fog_sky_affect = 0.55
	_env.glow_intensity = 0.5
	_sun.rotation_degrees = Vector3(-52, 150, 0); _sun.light_color = Color(0.78, 0.86, 1.0); _sun.light_energy = 0.34

func _village() -> void:
	for c in get_children():
		if c is MeshInstance3D and c.material_override is ShaderMaterial: c.queue_free()   # 草の地面は使わない
	var ground := func(size: Vector2, at: Vector3, sh: Shader) -> void:
		var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = size; mi.mesh = pm
		var m := ShaderMaterial.new(); m.shader = sh; mi.material_override = m; mi.position = at; add_child(mi)
	ground.call(Vector2(130, 70), Vector3(0, 0, 28.0), preload("res://shaders/cobble.gdshader"))
	ground.call(Vector2(700, 500), Vector3(0, -1.15, -256.0), preload("res://shaders/harbor_sea.gdshader"))
	obst = []
	var Kit := preload("res://scripts/village_kit.gd")
	var glow := Kit.new(); var ks := []
	for i in 3: ks.append(Kit.new()); ks[i].rng.seed = 31 + i; ks[i].lit = glow
	var roofs := [Color(0.22, 0.34, 0.46), Color(0.40, 0.22, 0.26), Color(0.26, 0.38, 0.40), Color(0.34, 0.28, 0.44)]
	var paints := [Color(0.80, 0.80, 0.80), Color(0.80, 0.68, 0.56), Color(0.62, 0.72, 0.78), Color(0.82, 0.76, 0.62), Color(0.76, 0.62, 0.62)]
	for i in 7:   # 通りの両側
		var z := 46.0 - i * 6.0; var k = ks[0] if i < 4 else ks[1]
		for s in [-1.0, 1.0]:
			var j := i * 2 + int(s > 0)
			k.wall_col = paints[(j * 3) % 5]
			k.house(Vector3(s * 7.0, 0, z), -s * PI * 0.5, 5.0, 3.8, 3.2 + (j * 7 % 3) * 0.5, roofs[(j * 5 + 1) % 4]); walls.append(Rect2(s * 7.0 - 2.6, z - 3.2, 5.2, 6.4))
			if i % 2 == 0 and i < 6: k.house(Vector3(s * 14.0, 0, z - 2.0), -s * PI * 0.5, 5.4, 4.0, 4.0, roofs[j % 4], true)
	var q = ks[1]
	for d in [[Vector3(-13.5, 0, 9.2), 5.6, 3.5, 0], [Vector3(-20.0, 0, 8.6), 5.0, 4.2, 2], [Vector3(13.6, 0, 9.2), 5.6, 3.6, 1], [Vector3(20.2, 0, 8.8), 5.2, 4.0, 3]]:   # 岸壁に面した家。右の手前が診療所
		q.wall_col = Color(0.90, 0.90, 0.88) if d[3] == 1 else paints[d[3]]
		q.house(d[0], PI, d[1], 4.0, d[2], roofs[d[3]] if d[3] != 1 else Color(0.20, 0.40, 0.40)); walls.append(Rect2(d[0].x - d[1] * 0.5 - 0.6, d[0].z - 2.7, d[1] + 1.2, 5.4))
	for x in [-27.0, 27.0]: q.wall_col = paints[2]; q.house(Vector3(x, 0, 7.0), PI, 5.0, 4.0, 3.6, roofs[0], true)
	# 診療所の看板(銀の十字)
	q.at(DOOR + Vector3(-1.9, 0, -0.1)); q.beam(Vector3(0, 2.7, 0.6), Vector3(0, 2.7, -0.5), 0.06, Color(0.2, 0.2, 0.28)); q.cyl(Vector3(0, 2.25, -0.3), 0.36, 0.36, 0.06, Color(0.22, 0.44, 0.44), 16, Vector3(0, 0, PI * 0.5))
	q.glow_box(Vector3(0, 2.25, -0.3), Vector3(0.09, 0.42, 0.13), Color(0.95, 0.97, 0.92)); q.glow_box(Vector3(0, 2.25, -0.3), Vector3(0.09, 0.13, 0.42), Color(0.95, 0.97, 0.92))
	# 暮らしの跡
	var k0 = ks[0]
	q.table_set(Vector3(-7.6, 0, 3.2), 0.35); obst.append([Vector3(-7.6, 0, 3.2), 1.25]); q.table_set(Vector3(-11.6, 0, 4.4), -0.2); obst.append([Vector3(-11.6, 0, 4.4), 1.25])
	q.board(Vector3(6.6, 0, 5.2), PI); obst.append([Vector3(6.6, 0, 5.2), 0.9])
	k0.barrel(Vector3(3.5, 0, 37.6)); k0.barrel(Vector3(3.6, 0, 36.8), 0.85); k0.crate(Vector3(-3.7, 0, 31.0), 0.3, 0.7, Color(0.62, 0.70, 0.78)); k0.crate(Vector3(-3.6, 0, 30.1), 0.0, 0.62, Color(0.90, 0.55, 0.26)); k0.cart(Vector3(3.4, 0, 25.2), 1.4); obst.append([Vector3(3.4, 0, 25.2), 1.2])
	q.barrel(Vector3(-3.6, 0, 14.0)); q.crate(Vector3(3.7, 0, 12.4), 0.2, 0.66, Color(0.62, 0.70, 0.78)); q.barrel(Vector3(12.0, 0, -5.4)); q.barrel(Vector3(12.8, 0, -5.2), 0.85); q.crate(Vector3(-13.6, 0, -4.8), 0.4, 0.8); q.crate(Vector3(-13.7, 0.72, -4.8), 0.7, 0.55, Color(0.62, 0.70, 0.78)); q.crate(Vector3(-14.7, 0, -5.0), 0.0, 0.7)
	k0.flags(Vector3(-5.1, 4.3, 40.0), Vector3(5.1, 4.5, 38.0)); k0.flags(Vector3(-5.1, 4.5, 28.0), Vector3(5.1, 4.2, 30.0)); q.flags(Vector3(-5.1, 4.2, 18.0), Vector3(5.1, 4.4, 16.0))
	q.net(Vector3(-15.4, 0, 1.6), 1.2); q.net(Vector3(15.6, 0, -1.5), -1.3)
	q.at(Vector3(-1.9, 0, 21.5)); q.blob(Vector3(0, 0.17, 0), Vector3.ONE * 0.17, Color(0.66, 0.20, 0.22), Color(0.95, 0.42, 0.34), 10, 0.0); q.box(Vector3(0, 0.17, 0), Vector3(0.345, 0.05, 0.345), Color(0.96, 0.90, 0.76))   # 子どもの毬
	# 岸壁、桟橋、船
	var w = ks[2]; w.at(Vector3.ZERO)
	for i in 44:
		w.box(Vector3(-32.0 + i * 1.5, -0.55, -7.0), Vector3(1.46, 1.3, 0.7), w.jit(Color(0.44, 0.45, 0.53), 0.1)); w.box(Vector3(-32.0 + i * 1.5, 0.08, -7.0), Vector3(1.47, 0.16, 0.8), w.jit(Color(0.54, 0.55, 0.62), 0.08))
	w.pier(Vector3(-8.1, 0.1, -7.0), 14.0, 2.2); w.pier(Vector3(7.5, 0.1, -7.0), 9.0, 2.2)
	for b in [[Vector3(-11.0, -0.95, -13.0), 0.1, Color(0.24, 0.42, 0.52), true], [Vector3(-5.4, -0.95, -16.5), -0.15, Color(0.62, 0.26, 0.24), true], [Vector3(10.4, -0.95, -12.2), 0.06, Color(0.76, 0.56, 0.26), true], [Vector3(4.6, -0.95, -11.5), -0.1, Color(0.32, 0.46, 0.36), false], [Vector3(17.0, -0.95, -10.0), 1.5, Color(0.36, 0.34, 0.52), true], [Vector3(-18.0, -0.95, -10.4), 1.65, Color(0.56, 0.52, 0.46), false]]: w.boat(b[0], b[1], b[2], b[3])
	for x in [-13.0, -4.0, 1.0, 11.0]: w.bollard(Vector3(x, 0, -6.2)); obst.append([Vector3(x, 0, -6.2), 0.4])
	# 岬と灯台
	w.at(Vector3(27.0, -1.4, -46.0))
	for i in 9: w.blob(Vector3(cos(i * 0.7) * 7.0, 0.5, sin(i * 0.7) * 4.0), Vector3(5.0, 2.6 + (i % 3) * 0.7, 4.0), Color(0.24, 0.27, 0.38), Color(0.44, 0.47, 0.54), 8, 0.2)
	w.lighthouse(Vector3(27.0, 1.4, -46.0), 1.45)
	var tris := 0
	for k in ks: tris += int(k.done(self).mesh.surface_get_array_len(0) / 3)
	var lamps := []   # 街灯。近くの石畳だけ照らす
	var lk := Kit.new(); lk.lit = glow
	for l in [[Vector3(-3.9, 0, 40.0), 0.0], [Vector3(3.9, 0, 32.5), PI], [Vector3(-3.9, 0, 23.0), 0.0], [Vector3(3.9, 0, 14.5), PI], [Vector3(-3.4, 0, 3.4), 0.0], [Vector3(10.0, 0, -4.8), PI], [Vector3(-10.2, 0, -5.0), 0.0]]:
		lamps.append(lk.lamp(l[0], l[1])); obst.append([l[0], 0.35])
	lk.done(self); glow.done_glow(self)
	for p in lamps:
		var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.72, 0.38); o.light_energy = 4.5; o.omni_range = 7.0; o.omni_attenuation = 1.3; o.position = p + Vector3(0, -0.3, 0); add_child(o)
		o.distance_fade_enabled = true; o.distance_fade_begin = 22.0; o.distance_fade_length = 6.0
	print("[harbor] tris %d" % tris)
	Kit.mist(self, Vector3(18, 1.0, 26), Color(0.50, 0.59, 0.76, 0.17), 18)
	var far := Node3D.new(); add_child(far); far.position = Vector3(4, 0, -34); Kit.mist(far, Vector3(34, 2.0, 12), Color(0.42, 0.51, 0.69, 0.34), 16)

func _cast() -> void:
	player.position = Vector3(0, 0, ZS); player.rotation.y = 0.0
	raiga = _pal("raiga", "ライガ"); lilica = _pal("lilica", "リリカ")
	raiga.position = Vector3(1.4, 0, ZS - 0.6); lilica.position = Vector3(-1.4, 0, ZS + 0.5)
	_marks = [
		[ZS - 0.5, true, [["リリカ", "……静かすぎない？ 港町って、もっとうるさいものでしょ", "normal", "sky"],
			["ライガ", "飯屋くらい開いてんだろ。腹が減って、剣も出ねえぞ", "angry", "lean"],
			["レン", "すみませーん！ 誰か、いませんか！", "surprise", "cheer"],
			["リリカ", "……返事、ないわね", "hurt", "shake"]], Callable()],
		[38.0, false, [["リリカ", "窓の明かり、ついたままよ"], ["ライガ", "鍋の匂いもする。ついさっきまで、いたみてえだ"], ["レン", "みんな、どこに行ったんだろう"],
			["リリカ", "……レン。手、貸して。霧ではぐれるから"], ["ライガ", "怖いなら怖いって言え"], ["リリカ", "言ってない！"]], Callable()],
		[-4.6, true, [["レン", "灯台だ……。灯りが、消えてる", "surprise", "front"],
			["リリカ", "霧の港で灯台が消えたら、船は帰ってこられないわ", "hurt", "front"],
			["ライガ", "しっ。……今、子どもの声がしなかったか", "surprise", "lean"],
			["レン", "桟橋のほうだ。行こう！", "angry", "nod"]], func() -> void: _leave()]]

func _opening() -> void:
	_say_hint("霧の港町　(□ / J で調べる)")
	cam_pitch = -0.14; talk_d = 3.1
	if not "--look" in " ".join(OS.get_cmdline_user_args()): _fade(1.0, 0.0, 0.9)

const H_SPOTS := [
	{"id": "ball", "cam": Vector3(0.4, 1.7, 25.0), "p": Vector3(-1.9, 0, 21.5), "lines": [["レン", "ボールだ。……転がったまま、置いていかれてる"], ["ライガ", "ガキが自分のおもちゃを置いて逃げるかよ"]]},
	{"id": "table", "cam": Vector3(-4.6, 1.9, -0.6), "p": Vector3(-7.6, 0, 3.2), "lines": [["レン", "スープが、まだ温かい……"], ["ライガ", "椅子が倒れてる。立つ間もなかったって感じだな"], ["リリカ", "逃げたんじゃない。人だけ、取られたのよ"]]},
	{"id": "board", "cam": Vector3(4.2, 1.9, 1.4), "p": Vector3(6.6, 0, 5.2), "lines": [["リリカ", "尋ね人の張り紙……。何十枚もある"], ["レン", "一番古いのは、七日前だ"], ["リリカ", "こっちに書いてある。「灯台の灯が消えた夜から」って"]]},
	{"id": "clinic", "cam": Vector3(10.2, 1.8, 1.6), "p": DOOR, "lines": [["レン", "「診療中」の札……。奥に、明かりが見える"], ["ライガ", "返事はねえな。鍵もかかってる"], ["リリカ", "中で、誰か動いた気がする。……また来ましょ"]]},
	{"id": "boat", "cam": Vector3(-6.6, 2.3, -14.6), "p": Vector3(-8.1, 0, -18.6), "lines": [["ライガ", "船は全部残ってる。海へ逃げたわけでもねえ"], ["レン", "じゃあ、町の人は……"], ["リリカ", "あの黒い手よ。きっと"]]},
]
func _spots() -> Array:
	return H_SPOTS

func _nearest():
	var n = super._nearest()
	return n

func _line_up() -> void:
	var o := player.position
	raiga.position = o + Vector3(1.35, 0, -0.2); lilica.position = o + Vector3(-1.25, 0, -0.35)
	talk_at = o + Vector3(0.5, 0, 0.0)
	var to := Vector3(1.0, 0, 0.0); player.rotation.y = atan2(-to.x, -to.z)
	for p in [raiga, lilica]:
		var d: Vector3 = o - p.position; p.rotation.y = atan2(-d.x, -d.z)

func _show_line() -> void:   # 話す人が替わったら、身ぶりの相手も替える
	if _with != null:
		for n in npcs:
			if n.d.name == _talk[_talk_i][0]: _with = n
	super._show_line()

func _follow(delta: float) -> void:   # ライガは右の少し前、リリカは左の少し後ろ
	if _talk.size() > 0 and _with != null: return
	talk_at = null
	var f := -player.global_basis.z; var r := f.cross(Vector3.UP)
	for q in [[raiga, r * 1.4 + f * 0.5], [lilica, r * -1.3 - f * 0.7]]:
		var p: Pal = q[0]; var want := _in_town(player.position + q[1])
		var to := want - p.position; to.y = 0
		var d := to.length()
		if d < (0.9 if p.position.distance_to(player.position) < 2.4 and pace > 5.0 and _still else 0.35): continue
		var step := minf(d, delta * clampf(d * 3.0, 1.2, 6.6))
		p.position += to / d * step
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 7.0))
	_still = _last_p.distance_to(player.position) < 0.002; _last_p = player.position
var _still := true
var _last_p := Vector3.ZERO

func _in_town(p: Vector3) -> Vector3:
	var best := p; var bd := INF
	for q in WALK:
		var c := Vector3(clampf(p.x, q[0], q[1]), 0, clampf(p.z, q[2], q[3])); var d := c.distance_to(p)
		if d < bd: bd = d; best = c
	return best

func _limit(p: Vector3) -> Vector3:
	return _in_town(p)

func _auto_dir() -> Vector3:   # テスト用：全部調べてから岸壁の会話へ
	if _walk.is_empty():
		for s in [H_SPOTS[0], H_SPOTS[1], H_SPOTS[2], H_SPOTS[3]]:
			if talked.has(s.id) or player.position.z > float(s.p.z) + 6.0: continue
			var goal: Vector3 = s.p
			if player.position.z > 7.0 and s.id != "ball": goal = Vector3(0, 0, 4.0)
			return (goal - player.position).normalized()
	return (Vector3(0, 0, player.position.z - 1.5) - player.position).normalized() if player.position.z > 5.5 or absf(player.position.x) < 0.6 else (Vector3(0, 0, player.position.z) - player.position).normalized()

func _camera(delta: float) -> void:   # 調べている間は、物とレンが見える所から写す
	if _talk.size() > 0 and _with == null and _spot != null:
		cam.position = cam.position.lerp(_spot.cam, minf(1.0, delta * 6.0)) if cam.position.distance_to(_spot.cam) < 3.0 else _spot.cam
		cam.look_at((_spot_pos(_spot) * 0.55 + player.position * 0.45) + Vector3(0, 1.05, 0))
	else: super._camera(delta)
	for p in [raiga, lilica]: p.hum.visible = p.position.distance_to(Vector3(cam.position.x, 0, cam.position.z)) > 0.85
