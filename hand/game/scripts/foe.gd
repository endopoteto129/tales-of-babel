# 敵。厄介な行動（バリア・特殊詠唱・呪い・リジェネ）をそれぞれ持つ
class_name Foe
extends Node3D

const KINDS := {
	"wolf": {"name": "ウルフ", "hp": 640, "model": "wolf", "atk": 38, "reach": 2.0, "speed": 4.6, "size": 0.8, "body_r": 1.0, "gimmicks": [], "moves": ["pounce"], "circle": 3.5},
	"soldier": {"name": "鎧の兵士", "hp": 2200, "model": "body", "col": [Color(0.25, 0.28, 0.42), Color(0.18, 0.2, 0.3)], "atk": 58, "reach": 2.3, "speed": 2.8, "size": 1.0, "gimmicks": ["barrier"], "weapon": "sword", "moves": ["swing", "rush"]},
	"mage": {"name": "詠唱する魔導師", "hp": 1800, "model": "body", "col": [Color(0.32, 0.2, 0.48), Color(0.22, 0.14, 0.34)], "atk": 44, "reach": 2.0, "speed": 2.0, "size": 1.0, "gimmicks": ["chant"], "keep": 7.0, "moves": ["lance", "nova"]},
	"boar": {"name": "魂を喰う大狼", "hp": 2600, "model": "wolf", "scale": 1.7, "atk": 64, "reach": 2.8, "speed": 3.0, "size": 1.5, "gimmicks": ["curse"], "tint": Color(0.9, 0.6, 0.5)},
	"treant": {"name": "再生する岩人形", "hp": 3000, "model": "golem", "scale": 0.8, "atk": 66, "reach": 2.8, "speed": 1.8, "size": 1.4, "gimmicks": ["regen"]},
	"boss": {"name": "異界の守護獣", "hp": 12000, "model": "beast", "scale": 0.85, "atk": 85, "reach": 4.0, "speed": 2.8, "size": 2.6, "body_r": 3.1, "gimmicks": ["barrier", "chant", "curse", "regen"], "boss": true, "stops": 4, "far": ["charge", "leap"], "moves": ["claw", "stomp"], "rage": 0.5},
	# 1章のボス。ノクス王の「黒い籠手」と同じ手を持つ、砦に残った影
	"shadow": {"name": "砦の影", "hp": 12000, "model": "body", "scale": 1.9, "col": [Color(0.10, 0.09, 0.17), Color(0.06, 0.05, 0.11)], "atk": 85, "reach": 3.6, "speed": 2.8, "size": 1.9, "gimmicks": ["barrier", "chant"], "weapon": "sword", "boss": true, "moves": ["sweep", "cleave", "hand"], "rage": 0.5, "stops": 3, "far": ["dashcut", "leap"]},
}
# 大技。wind=予兆の長さ、range=仕掛けてくる距離。床の印がそのまま当たる範囲
# kind: fan=前の扇 / band=前へ伸びる帯 / spot=狙った場所の円 / ring=自分の周りの円
const MOVES := {
	"sweep": {"name": "薙ぎ払い", "kind": "fan", "wind": 0.95, "range": 5.0, "r": 5.0, "ang": 1.25, "atk": 1.0, "rec": 1.0},
	"cleave": {"name": "兜割り", "kind": "band", "wind": 1.15, "range": 8.5, "w": 2.6, "len": 10.0, "atk": 1.25, "rec": 1.25},
	"hand": {"name": "拒む手", "kind": "spot", "wind": 1.35, "range": 13.0, "r": 2.7, "atk": 1.15, "rec": 1.0},
	"quake": {"name": "影の大波", "kind": "ring", "wind": 1.30, "range": 6.5, "r": 5.6, "atk": 1.2, "rec": 1.25},   # 後半だけ
	# ボスが離れた相手へ詰める技。dash は最大の距離で、相手の手前で止まる
	"charge": {"name": "突進", "kind": "band", "wind": 0.85, "range": 99.0, "w": 4.0, "len": 14.0, "atk": 1.1, "rec": 1.0, "dash": 12.0, "hit": 0.42},
	"dashcut": {"name": "影走り", "kind": "band", "wind": 0.80, "range": 99.0, "w": 2.8, "len": 14.0, "atk": 1.05, "rec": 0.9, "dash": 12.0, "hit": 0.34},
	"leap": {"name": "飛びかかり", "kind": "spot", "wind": 0.75, "range": 99.0, "r": 3.6, "atk": 1.15, "rec": 1.1, "hit": 0.55},
	# 異界の守護獣。fang と howl は後半だけ
	"claw": {"name": "大爪", "kind": "fan", "wind": 0.80, "range": 6.2, "r": 6.0, "ang": 1.10, "atk": 1.0, "rec": 0.8},
	"stomp": {"name": "地ならし", "kind": "ring", "wind": 1.05, "range": 6.5, "r": 6.2, "atk": 1.1, "rec": 1.0},
	"fang": {"name": "裂き走り", "kind": "band", "wind": 0.70, "range": 99.0, "w": 4.0, "len": 14.0, "atk": 1.0, "rec": 0.8, "dash": 12.0, "hit": 0.34},
	"howl": {"name": "異界の咆哮", "kind": "ring", "wind": 1.25, "range": 99.0, "r": 7.6, "atk": 1.25, "rec": 1.2},
	# 鎧の兵士
	"swing": {"name": "なぎ斬り", "kind": "fan", "wind": 0.80, "range": 2.9, "r": 3.0, "ang": 1.15, "atk": 1.0, "rec": 0.9},
	"rush": {"name": "踏み込み斬り", "kind": "band", "wind": 0.95, "range": 5.6, "w": 1.7, "len": 5.4, "atk": 1.1, "rec": 1.2, "dash": 2.6},
	# 狼
	"pounce": {"name": "とびかかり", "kind": "band", "wind": 0.80, "range": 5.4, "w": 1.5, "len": 4.8, "atk": 1.0, "rec": 1.25, "dash": 3.0, "hit": 0.28},
	# 詠唱する魔導師
	"lance": {"name": "影の槍", "kind": "spot", "wind": 1.15, "range": 13.0, "r": 1.7, "atk": 1.0, "rec": 1.0},
	"nova": {"name": "闇の輪", "kind": "ring", "wind": 0.95, "range": 2.8, "r": 3.0, "atk": 1.0, "rec": 1.1},
}
const TELE := preload("res://shaders/telegraph.gdshader")
const GCOL := Styles.STOP_COL
const CHANT_TIME := 6.8   # 特殊詠唱の長さ。スタイルを替えて止めに行ける長さにする
const CURSE_WIND := 1.2
const GNAME := {"barrier": "バリア", "chant": "特殊詠唱", "curse": "呪い", "regen": "リジェネ"}

var battle: Node
var kind := ""
var d: Dictionary
var hp := 1.0
var max_hp := 1.0
var body: Body
var cre: Creature
var state := "idle"     # idle / chase / windup / strike / stun / chant / curse_cast / dead
var st_t := 0.0
var cd := 1.5
var g_cd := {}          # 厄介な行動ごとの次までの秒
var power := 1.0         # 波ごとの攻撃力の倍率(特殊詠唱にも掛ける)
var barrier := false
var regen_on := false
var regen_off_t := 0.0
var chant_len := CHANT_TIME
var pair_cd := 3.0     # ボス：次に要看破の行動を重ねて始めるまでの秒
var _far_t := -2.0      # ボス：レンに離れられている秒
var _cast_n := 0
var need := 0          # ボス：あと何回看破されるとダウンするか
var weak_t := 0.0       # 止めた後、ダメージが増える秒
var size := 1.0
var rage := false       # 砦の影の後半戦
var _combo := 0         # 後半: 続けて出す残りの技の数
var _moves_n := 0       # ボス: 前に息をついてから出した技の数
const TIRE := 4         # この数だけ攻めたら、息を切らして大きな隙を見せる
var _dome: MeshInstance3D
var _aura: MeshInstance3D
var _circle: MeshInstance3D
var _field: MeshInstance3D   # 特殊詠唱：場の全体に広がる陣
var curse_on := false        # レンたちの魂を削っている
var hitstop := false
var flash := 0.0
var move := ""           # いま出している大技
var _mark: MeshInstance3D
var _mark_m: ShaderMaterial
var _aim := Vector3.ZERO  # 大技の中心
var _from := Vector3.ZERO # 帯の根元。踏み込んでも、当たる範囲は動かさない
var _last_move := ""
var _fist: VoidHand       # 上から落ちてくる黒い手
var label: Label3D
var _label_y := 2.0

# いまねらっている相手。レンか、戦場に出ている仲間
var foc: Node3D = null
var foc_t := 0.0
var _fist_side := 1.0
func focus() -> Node3D:
	if foc is Ally and foc.out(): return foc
	return battle.ren
func taunt(a: Ally) -> void:
	if state in ["idle", "chase"] and randf() < 0.5: foc = a; foc_t = 5.0
func _refocus() -> void:
	foc_t = randf_range(2.5, 4.5); foc = null
	var pool := [[battle.ren, 1.4 if d.get("boss", false) else 1.0]]
	for a: Ally in battle.allies.values():
		if a.out(): pool.append([a, a.d.wt * clampf(7.0 / maxf(global_position.distance_to(a.global_position), 1.0), 0.4, 1.6)])
	var sum := 0.0
	for q in pool: sum += q[1]
	var x := randf() * sum
	for q in pool:
		x -= q[1]
		if x <= 0.0: foc = q[0]; return

func setup(b: Node, k: String) -> Foe:
	battle = b; kind = k; d = KINDS[k]
	max_hp = d.hp; hp = max_hp
	size = d.size; need = d.get("stops", 0)
	if d.model == "body":
		var c: Array = d.col
		body = Body.new().setup(c[0], c[1])
		body.scale = Vector3.ONE * d.get("scale", 1.12)
		add_child(body)
		arm(body, k)
	else:
		cre = Creature.new()
		add_child(cre)
		cre.setup(d.model)
		cre.scale = Vector3.ONE * d.get("scale", 1.0)
	for g in d.gimmicks:
		g_cd[g] = {"barrier": 0.3, "chant": 3.5, "curse": 2.5}.get(g, 5.0) + randf_range(0.0, 1.5)
	if "regen" in d.gimmicks and not d.has("stops"):
		regen_on = true
	_make_marks()
	if d.get("boss", false) and d.has("moves"): cd = 3.6   # 名乗りの文字が消えてから仕掛ける
	if "hand" in d.get("moves", []):   # 戦いの途中で作ると一瞬止まるので、先に作っておく
		_fist = VoidHand.new(); _fist.scale = Vector3.ONE * 3.6; _fist.visible = false; _fist.top_level = true
		add_child(_fist)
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

static func arm(b: Body, k: String) -> void:   # 鎧や服と、手に持つ物
	if FoeModel.has(k): FoeModel.wear(b, k); return   # 剣も形に入っている
	dress(b, k)
	if KINDS[k].has("weapon"):
		var sw: Node3D = load("res://assets/weapons/sword56.glb").instantiate()
		var h := Node3D.new(); b.hand_r.add_child(h); h.add_child(sw); h.rotation_degrees.z = -90
		if k == "shadow": sw.scale *= Vector3(1.7, 1.25, 1.7)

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

	elif k == "shadow":
		var iron := _tm(Color(0.17, 0.16, 0.27)); var black := _tm(Color(0.05, 0.04, 0.09)); var gold := _tm(Color(0.72, 0.54, 0.26))
		var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(1.0, 0.25, 0.36)
		var horn := CylinderMesh.new(); horn.top_radius = 0.0; horn.bottom_radius = 0.5; horn.height = 1.0; horn.radial_segments = 8
		# 兜：細い目の光、左右へ反る角、額の飾り
		_part(head, sp, iron, Vector3(0, 0.1, 0.0), Vector3.ZERO, Vector3(0.27, 0.32, 0.3))
		_part(head, horn, iron, Vector3(0, -0.02, 0.10), Vector3(195, 0, 0), Vector3(0.2, 0.2, 0.14))
		_part(head, bx, black, Vector3(0, 0.1, 0.125), Vector3.ZERO, Vector3(0.21, 0.055, 0.07))
		_part(head, horn, gold, Vector3(0, 0.28, 0.1), Vector3(-12, 0, 0), Vector3(0.05, 0.24, 0.05))
		for x in [-1.0, 1.0]:
			_part(head, bx, glow, Vector3(0.05 * x, 0.105, 0.162), Vector3(0, 0, 14 * x), Vector3(0.062, 0.016, 0.01))
			_part(head, horn, black, Vector3(0.17 * x, 0.2, -0.02), Vector3(0, 0, -58 * x), Vector3(0.09, 0.2, 0.09))
			_part(head, horn, black, Vector3(0.27 * x, 0.34, -0.03), Vector3(-6, 0, -14 * x), Vector3(0.065, 0.26, 0.065))
		# 胴：胸当てと、割れ目からもれる赤い光
		var plate := CylinderMesh.new(); plate.top_radius = 0.5; plate.bottom_radius = 0.34; plate.height = 1.0; plate.radial_segments = 8
		_part(chest, plate, iron, Vector3(0, 0.05, 0.01), Vector3(0, 22.5, 0), Vector3(0.5, 0.4, 0.36))
		_part(chest, plate, gold, Vector3(0, 0.24, 0.01), Vector3(0, 22.5, 0), Vector3(0.52, 0.035, 0.38))
		_part(chest, bx, glow, Vector3(0, 0.09, 0.168), Vector3(14, 0, 45), Vector3(0.075, 0.075, 0.012))
		_part(chest, bx, glow, Vector3(0.02, -0.04, 0.150), Vector3(0, 0, 12), Vector3(0.014, 0.16, 0.01))
		_part(chest, bx, glow, Vector3(-0.08, 0.15, 0.176), Vector3(0, 0, 58), Vector3(0.012, 0.13, 0.01))
		_part(hips, cy, gold, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(0.42, 0.05, 0.34))
		# 腰の垂れと破れた外套：長さの違う帯
		for i in 9:
			var a := TAU * i / 9.0
			_part(hips, horn, black if i % 2 == 0 else iron, Vector3(sin(a) * 0.2, -0.28 - 0.05 * (i % 3), cos(a) * 0.16), Vector3(180, rad_to_deg(a), 0), Vector3(0.22, 0.52 + 0.12 * (i % 3), 0.06))
		for i in 5:
			var x := (i - 2) * 0.11
			_part(chest, horn, _tm(Color(0.42, 0.07, 0.13)) if i % 2 == 0 else black, Vector3(x, -0.28 - 0.06 * (i % 2), -0.2 - 0.02 * absf(i - 2)), Vector3(188, 0, x * -60), Vector3(0.19, 1.05 + 0.16 * (i % 2), 0.05))
		for u in [[ua_l, 1.0], [ua_r, -1.0]]:
			_part(u[0], sp, iron, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(0.26, 0.22, 0.26))
			_part(u[0], horn, black, Vector3(0.09 * u[1], -0.08, 0), Vector3(0, 0, 150 * u[1]), Vector3(0.09, 0.26, 0.09))
		# 左手：大きすぎる黒い籠手。王の「拒む手」のうつし
		var la := b.attach("LeftLowerArm"); var hn := b.attach("LeftHand")
		_part(la, cy, black, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(0.2, 0.26, 0.2))
		_part(la, cy, gold, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.22, 0.03, 0.22))
		_part(hn, sp, black, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(0.24, 0.26, 0.18))
		_part(hn, sp, glow, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(0.10, 0.10, 0.19))
		for i in 4:
			_part(hn, horn, black, Vector3((i - 1.5) * 0.055, 0.25, 0.02), Vector3(18, 0, (1.5 - i) * 9), Vector3(0.055, 0.2, 0.055))
		_part(b.attach("RightLowerArm"), cy, iron, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(0.15, 0.22, 0.15))
		for l in ["LeftLowerLeg", "RightLowerLeg"]:
			_part(b.attach(l), cy, iron, Vector3(0, 0.2, 0.01), Vector3.ZERO, Vector3(0.17, 0.34, 0.18))
			_part(b.attach(l), horn, gold, Vector3(0, 0.02, 0.08), Vector3(20, 0, 0), Vector3(0.09, 0.16, 0.06))

func _make_marks() -> void:
	_dome = _sphere(GCOL.barrier, size * 1.5)
	var dm := ShaderMaterial.new(); dm.shader = preload("res://shaders/dome.gdshader"); dm.set_shader_parameter("col", GCOL.barrier); dm.set_shader_parameter("fill", 0.08 if size > 1.6 else 0.13); _dome.material_override = dm   # 大きい敵では視界を赤く埋めない
	_dome.visible = false
	_aura = _sphere(GCOL.regen, size * 1.3)
	_aura.visible = regen_on
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 52; label.outline_size = 18
	label.pixel_size = 0.006
	_label_y = 2.0 * size + 0.45 if size < 1.6 else 1.6 * size + 0.3
	label.position.y = _label_y   # 大きい敵は画面の外や技名の下に出ないよう低め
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

var _shiver := 0.0        # 当たって止まっている間の小刻みな震え
var _home = null
func set_hitstop(on: bool) -> void:
	hitstop = on
	var n: Node3D = body if body else cre
	if n == null: return
	_set_anim_stop(on)
	if on and _home == null: _home = n.position
	elif not on and _home != null: n.position = _home; _home = null

func _shake_body(delta: float) -> void:
	var n: Node3D = body if body else cre
	if n == null or _home == null: return
	_shiver += delta
	var k := (0.045 if not d.get("boss", false) else 0.02) * size
	var side: Vector3 = battle.cam.global_basis.x if battle else Vector3.RIGHT
	n.position = _home + global_basis.inverse() * (side * sin(_shiver * 95.0) * k)

func _set_anim_stop(on: bool) -> void:
	if body: body.set_hitstop(on)

func center() -> Vector3:
	return global_position + Vector3(0, 1.0 * size, 0)

func _play(a: String) -> void:
	if body:
		body.play({"idle": "idle", "walk": "run", "windup": "block", "attack": "sw_b" if d.has("weapon") else "cast", "hurt": "hurt", "down": "die", "cast": "cast_hold"}.get(a, "idle"))
	elif cre:
		if a == "hurt" and state == "tired": return   # 息切れの姿勢を崩さない(揺れと光で当たりを見せる)
		var map := {"cast": "roar" if kind == "boss" else "idle", "down": "down" if kind in ["boss", "treant"] else "hurt"}
		cre.play(map.get(a, a))

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)   # 画面の更新ごとに動かす(60回/秒の固定だと、144Hzなどの画面でがたついて見える)
	if cre and battle and is_instance_valid(battle.ren): cre.see_through(battle.ren.global_position + Vector3(0, 1.0, 0), battle.ev_cam.is_empty(), delta)
	if hitstop: _shake_body(delta)
	if battle == null or battle.frozen or hitstop or state == "dead":
		return
	st_t += delta
	weak_t = maxf(0.0, weak_t - delta)
	if label.text != "ダウン": label.position.y = _label_y
	if cre and d.get("boss", false):   # 息切れの間は前脚を折って頭を下げ、肩で大きく息をする
		var tk := 1.0 if state == "tired" else 0.0
		cre.rotation.x = lerpf(cre.rotation.x, -0.15 * tk, minf(1.0, delta * 6.0))
		cre.scale.y = lerpf(cre.scale.y, cre.scale.x * (1.0 - tk * (0.07 + 0.045 * sin(st_t * 8.4))), minf(1.0, delta * 8.0))
	flash = maxf(0.0, flash - delta * 4.0)
	label.pixel_size = 0.006 * clampf(battle.cam.global_position.distance_to(label.global_position) / 5.5, 0.25, 1.0)   # カメラの近くで文字が巨大にならないように
	if body and body.mesh:
		body.mesh.set_instance_shader_parameter("flash", flash)
		body.mesh.set_instance_shader_parameter("see", 1.0 if battle.ev_cam.is_empty() else 0.0)
	foc_t -= delta
	if state in ["idle", "chase"] and foc_t <= 0.0: _refocus()
	var to := focus().global_position - global_position; to.y = 0
	var dist := to.length()
	# リジェネ
	if "regen" in d.gimmicks:
		if not regen_on:
			regen_off_t -= delta
			if regen_off_t <= 0.0 and not d.has("stops") and battle.stops_on().size() < 2: regen_on = true   # ボスは、ほかの行動と重ねた時だけ
		elif state != "stun":
			hp = minf(max_hp, hp + max_hp * 0.012 * delta)
		_aura.visible = regen_on
		_aura.scale = Vector3.ONE * (1.0 + 0.04 * sin(st_t * 6.0))
	_dome.visible = barrier
	_apart(delta)
	if d.has("stops") and state not in ["stun", "chant", "curse_cast", "tired"]:   # 技を出している間も数える
		pair_cd -= delta
		var rd: float = global_position.distance_to(battle.ren.global_position) - body_r()
		_far_t = _far_t + delta if rd > FAR else maxf(_far_t - delta, minf(_far_t, 0.0))
	match state:
		"tired":   # 攻め時: 肩で息をして動けない。受けるダメージも増える
			weak_t = maxf(weak_t, 0.1)
			if fmod(st_t, 0.75) < delta: Fx.dust(global_position + _fwd() * (body_r() + 0.5) + Vector3(0, 0.7 * minf(size, 1.6), 0), 0.45); if body: body.play("ual1/Crouch_Idle", 1.6, 0.2)
			if st_t > (3.0 if rage else 2.6): state = "chase"; cd = 0.8; label.text = ""; _moves_n = 0
		"idle", "chase" when _moves_n >= TIRE and d.has("stops") and need > 0 and _combo <= 0: _tire()
		"idle", "chase" when need <= 0 and d.has("stops"): _go_down()   # 詠唱中に最後の球が割れていたら、詠唱が終わった所で倒れる
		"idle", "chase":
			for g in g_cd.keys():
				g_cd[g] -= delta
			var keep: float = d.get("keep", 0.0)
			var ring: float = d.get("circle", 0.0)   # 狼：重ならないよう、周りを回りながら順番を待つ
			if ring > 0.0 and dist < ring + 0.6:
				if _orbit == 0.0: _orbit = 1.0 if get_index() % 2 == 0 else -1.0
				var side := to.normalized().cross(Vector3.UP) * _orbit
				global_position += (side * 1.5 - to.normalized() * clampf((ring - dist) * 1.6, -1.0, 1.8)) * delta
				global_position = global_position.limit_length(15.5)
				_play("walk"); _turn(to, delta)
			elif keep > 0.0 and dist < keep - 1.0:
				_move(-to.normalized(), d.speed * 0.8, delta)
				_play("walk")
			elif dist > d.reach * 0.85 and (keep == 0.0 or dist > keep + 1.5):
				_move(to.normalized(), d.speed, delta)
				_play("walk")
			else:
				_play("idle")
				_turn(to, delta)
			cd -= delta
			var g := "" if d.has("stops") else _ready_gimmick(dist)
			if g != "":
				_start_gimmick(g)
			elif d.has("stops") and pair_cd <= 0.0:
				_start_pair()
			elif d.has("far") and _far_t > 0.7:   # 離れて撃たれ続けないよう、すぐ飛び込む
				foc = battle.ren; foc_t = 4.0; _far_t = randf_range(-1.2, -0.4)
				_begin_move(d.far.pick_random())
			elif cd <= 0.0 and d.has("moves"):
				_pick_move(dist, to)
			elif cd <= 0.0 and dist < d.reach + 0.5:
				state = "windup"; st_t = 0.0
				bot_roll = randf()
				_play("windup")
				battle.telegraph(self, 0.7)
		"windup" when move != "":
			_wind_move(to, delta)
		"strike" when move != "":
			if st_t >= _hd() and not _hit_done:
				_hit_done = true; _land_move()
			if _combo > 0 and st_t > maxf(0.55, _hd() + 0.25):   # 後半は、薙ぎ払いか兜割りから次の技へつなぐ
				_combo -= 1; move = ""
				_pick_move(dist, to)
				if move == "": state = "chase"; cd = 0.6
			elif st_t > MOVES[move].rec:
				state = "chase"; cd = randf_range(0.6, 1.2) if d.get("boss", false) else randf_range(1.0, 2.0); move = ""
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
				global_position = global_position.limit_length(15.5)
			elif not _hit_done:
				_hit_done = true
				_strike_hit()
			if st_t > 0.6:
				state = "chase"; cd = randf_range(0.7, 1.5) * (0.7 if d.get("boss", false) else 1.0)
		"stun":
			if st_t > 2.6:
				state = "chase"; cd = 1.0; need = d.get("stops", 0)
				label.text = ""
		"flinch":   # ボス：看破されて一瞬ひるむ。まだ倒れない
			if st_t > 0.75: state = "chase"; cd = maxf(cd, 0.5)
		"chant":
			_play("cast")
			var p := st_t / chant_len
			if _circle:
				_circle.scale = Vector3.ONE * (1.0 + 0.05 * sin(st_t * 10.0))
				_circle.rotation.y += delta * 1.5
			label.text = "特殊詠唱 %d%%" % int(p * 100)
			label.modulate = GCOL.chant.lightened(0.65)
			if p >= 1.0:
				clear_marks()
				battle.chant_blast(self)
				state = "chase"; cd = 1.5
		"curse_cast":
			_turn(to, delta)
			if st_t > CURSE_WIND:
				clear_marks()
				curse_on = true
				battle.curse_begin(self)
				state = "chase"; cd = 1.2

func _move(dir: Vector3, spd: float, delta: float) -> void:
	global_position += dir * spd * delta
	_turn(dir, delta)
	global_position = global_position.limit_length(15.5)

# 敵どうしが重ならないように離れる。大技の間は動かない
var _orbit := 0.0
func body_r() -> float:
	return d.get("body_r", size * 0.6)
func _apart(delta: float) -> void:
	if state not in ["idle", "chase"]: return
	for f in battle.alive_foes():
		if f == self: continue
		var o: Vector3 = global_position - f.global_position; o.y = 0
		var need: float = body_r() + f.body_r()
		if o.length() >= need: continue
		if o.length() < 0.05: o = Vector3(cos(get_index()), 0, sin(get_index()))
		global_position += o.normalized() * minf(need - o.length(), 4.0 * delta)
		if _orbit != 0.0 and randf() < delta * 2.0: _orbit = -_orbit   # ぶつかったら逆回り

func _turn(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01: return
	var want := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want, minf(1.0, delta * 6.0))

var bot_roll := 1.0   # テスト用ボットが避けるかどうか(攻撃ごとに1回)
var _lunge := Vector3.ZERO
var _hit_done := true
func _strike_hit() -> void:
	for w in [battle.ren] + battle.allies.values():
		var to: Vector3 = w.global_position - global_position; to.y = 0
		if to.length() < d.reach + 0.6 and (-global_basis.z).dot(to.normalized()) > (-0.1 if w == focus() else 0.55):
			if w is Ally: w.take_hit(self)
			else: battle.foe_hits_player(self, d.atk, false)
	foc_t = minf(foc_t, 0.0)

# ---------- 大技：床の印を出して構え、溜まりきったら振る
# 振り始めてから当たるまでの秒
func _hd() -> float:
	return MOVES[move].get("hit", 0.16) if move != "" else 0.16

func _pick_move(dist: float, to: Vector3) -> void:
	var can: Array = d.moves.filter(func(m): return dist < MOVES[m].range and m != _last_move or not d.get("boss", false) and dist < MOVES[m].range)
	if can.is_empty(): return
	for f in battle.alive_foes():   # 大技は一度に一体だけ。印が重なって読めなくならないように
		if f != self and f.move != "": cd = 0.4; return
	_begin_move(can.pick_random())

func _tire() -> void:
	state = "tired"; st_t = 0.0; _moves_n = 0; _play("tired")
	label.text = "息切れ！"; label.modulate = Color(0.70, 0.92, 1.0)
	Se.play("down", -9.0, 1.2); battle._log("[tired] %s at %.1f" % [kind, battle._t]); battle.chat.say("tired")

func _begin_move(m: String) -> void:
	move = m; _last_move = move; _moves_n += 1
	if rage and state != "strike": _combo = {"sweep": 1, "cleave": 1, "claw": 2, "fang": 1, "leap": 1}.get(move, 0)
	for a in OS.get_cmdline_user_args():   # 確認用: --move=hand で同じ技だけを出す
		if a.begins_with("--move="): move = a.split("=")[1]; _last_move = ""
	var mv: Dictionary = MOVES[move]
	state = "windup"; st_t = 0.0; bot_roll = randf(); _hit_done = false
	_fist_side = float(battle._side)
	if move == "hand" and focus() != battle.ren:   # 仲間をねらう時は、腕がカメラとレンの間に立たない側から出す
		var c: Vector3 = battle.cam.global_position; var r: Vector3 = battle.ren.global_position; c.y = 0; r.y = 0
		var f := (focus().global_position - global_position).normalized(); var s := f.cross(Vector3.UP) * 2.3; var b0 := global_position - f * 1.2
		var gap := func(p: Vector3) -> float: return p.distance_to(Geometry3D.get_closest_point_to_segment(p, c, r))
		_fist_side = 1.0 if gap.call(b0 + s) > gap.call(b0 - s) else -1.0
	_aim = focus().global_position; _aim.y = 0; _from = global_position
	_mark = MeshInstance3D.new(); var q := QuadMesh.new()
	q.size = Vector2(mv.w, mv.len) if mv.has("w") else Vector2.ONE * mv.r * 2.0
	_mark.mesh = q; _mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mark.top_level = true
	_mark_m = ShaderMaterial.new(); _mark_m.shader = TELE; _mark.material_override = _mark_m
	_mark_m.set_shader_parameter("shape", {"fan": 2, "band": 1, "spot": 0, "ring": 0}[mv.kind])
	_mark_m.set_shader_parameter("half_ang", mv.get("ang", 1.0)); _mark_m.set_shader_parameter("band_size", q.size)
	add_child(_mark); _put_mark()
	match move:
		"sweep", "swing": body.span("ual2/Zombie_Scratch", 0.0, 0.32, mv.wind * 0.6)
		"lance", "nova":
			body.play("cast_hold"); Se.play("charge", -12.0, 1.1)
		"pounce":
			_play("windup"); Se.play("roar", -12.0, 1.5)
		"cleave", "rush", "quake": body.span("ual1/Sword_Attack", 0.0, 0.27, mv.wind * 0.6)
		"charge", "fang": _play("windup"); Se.play("roar", -8.0, 1.0)
		"claw", "stomp": _play("windup"); Se.play("roar", -11.0, 1.25)
		"howl": _play("cast"); Se.play("hand_roar", -7.0, 1.2)
		"dashcut": body.span("ual1/Sword_Attack", 0.0, 0.27, mv.wind * 0.6); Se.play("charge", -10.0, 1.2)
		"leap":
			if body: body.span("ual1/Sword_Attack", 0.0, 0.27, mv.wind * 0.6)
			else: _play("windup")
			Se.play("roar" if cre else "charge", -8.0, 1.15)
		"hand":
			body.play("cast_hold"); Se.play("charge", -9.0, 0.7)
			_fist.visible = true; _fist.pose([0.0, -0.05, 0.0, 0.05, -0.05], 1.1, 0.4); _fist.light_core(0.9, 0.8)
	battle.telegraph(self, mv.wind, mv.name)
	battle._log("[move] %s at %.1f" % [move, battle._t])

# 向きが決まるまで(前半)は狙いを追い、後半は止める。見てから避けられるように
func _wind_move(to: Vector3, delta: float) -> void:
	var mv: Dictionary = MOVES[move]; var k: float = st_t / mv.wind
	if k < 0.55:
		_turn(to, delta)
		if mv.kind == "spot": _aim = _aim.lerp(focus().global_position * Vector3(1, 0, 1), minf(1.0, delta * 5.0))
	_from = global_position; _put_mark()
	_mark_m.set_shader_parameter("fill", clampf((st_t) / (mv.wind + _hd()), 0.0, 1.0))
	if move == "hand": _put_fist(0.10 * smoothstep(0.0, 0.5, k) - 0.10 * smoothstep(0.75, 1.0, k), smoothstep(0.0, 0.35, k))
	if st_t < mv.wind: return
	state = "strike"; st_t = 0.0
	match move:
		"sweep", "swing": body.span("ual2/Zombie_Scratch", 0.32, 0.95, 0.30, 0.03)
		"lance", "nova": body.play("ual1/Spell_Simple_Shoot")
		"pounce":
			_play("attack")
			var hop := create_tween(); hop.tween_property(cre, "position:y", 0.75, _hd() * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			hop.tween_property(cre, "position:y", 0.0, _hd() * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			_dash(mv)
		"charge", "fang": _play("attack"); _dash(mv)
		"claw", "howl": _play("attack")
		"stomp":   # 前脚を持ち上げて踏みつける
			_play("attack"); var up := create_tween(); up.tween_property(cre, "position:y", 1.1, _hd() * 0.6).set_ease(Tween.EASE_OUT); up.tween_property(cre, "position:y", 0.0, _hd() * 0.4).set_ease(Tween.EASE_IN)
		"leap" when body == null: _play("attack"); _leap()
		"cleave", "rush", "quake", "dashcut", "leap":
			if move == "leap": _leap()
			elif mv.has("dash"): _dash(mv)
			body.span("ual1/Sword_Attack", 0.27, 0.62, 0.20, 0.03)
			var tw := create_tween()   # この動きは左へ流れて終わるので、体をひねって刃を印の向きへ合わせる
			tw.tween_property(body, "rotation:y", -1.05, 0.17); tw.tween_interval(0.6); tw.tween_property(body, "rotation:y", 0.0, 0.35)
		"hand":
			body.play("ual1/Spell_Simple_Shoot")
			create_tween().tween_method(_put_fist, 0.0, 1.0, _hd()).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Se.play("swing1", -1.0, 0.7)

func _leap() -> void:   # 大きく跳んで、狙った場所の手前に降りる
	var o := _aim - global_position; o.y = 0
	var n: Node3D = body if body else cre
	create_tween().tween_property(self, "global_position", _aim - o.normalized() * minf(o.length(), body_r() * 0.75), _hd())
	var hop := create_tween(); hop.tween_property(n, "position:y", 3.2, _hd() * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(n, "position:y", 0.0, _hd() * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Fx.dust(global_position, 1.4)

func _dash(mv: Dictionary) -> void:   # 印の上を踏み込む
	var go: float = mv.dash
	if d.has("far") and move in d.far:
		go = clampf(global_position.distance_to(focus().global_position) - body_r() * 0.8, 2.0, go)
		for i in 4: get_tree().create_timer(_hd() * i / 4.0, false).timeout.connect(func() -> void: Fx.dust(global_position, 1.0); Fx.streak(center(), Color(0.85, 0.40, 0.50), _fwd()))
	create_tween().tween_property(self, "global_position", (global_position + _fwd() * go).limit_length(15.5), _hd()).set_ease(Tween.EASE_OUT)

func _fwd() -> Vector3:
	var f := -global_basis.z; f.y = 0
	return f.normalized()

func _put_mark() -> void:
	if _mark == null: return
	var at := global_position; var yaw := global_rotation.y
	var mv: Dictionary = MOVES[move]
	if mv.kind == "band": at = _from + _fwd() * (mv.len * 0.5 + 0.4); yaw += PI   # 帯は手前から奥へ溜まる
	elif mv.kind == "spot": at = _aim; yaw = 0.0
	_mark.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2), Vector3(at.x, 0.07, at.z))

# 黒い手の位置。k=0 で影の背中に立ち上がり、1 で狙った場所へ手のひらを叩きつける。up=0 は床の下
func _put_fist(k: float, up := 1.0) -> void:
	var f := _aim - global_position; f.y = 0
	f = f.normalized() if f.length() > 0.1 else _fwd()
	var side: Vector3 = f.cross(Vector3.UP) * _fist_side   # カメラから見えるよう、影の体の横から出す
	var back := global_position - f * 1.2 + side * 2.3 + Vector3(0, 0.7, 0)
	var hit := _aim - f * 1.6 + Vector3(0, 0.45, 0)
	var a := k * PI * 0.5
	var w := back.lerp(hit, k) + Vector3(0, sin(clampf(k, 0.0, 1.0) * PI) * 1.6 - (1.0 - up) * 7.0, 0)
	_fist.place(w, (Vector3.UP * cos(a) + f * sin(a)).normalized(), (f * cos(a) - Vector3.UP * sin(a)).normalized(), Vector3(w.x, -5.0, w.z) - f * 5.0 * k)

# 印の中にいるか(margin で少し広げる)
func in_move(p: Vector3, margin := 0.0) -> bool:
	var mv: Dictionary = MOVES[move]; var o := p - (_aim if mv.kind == "spot" else (_from if mv.kind == "band" else global_position)); o.y = 0
	match mv.kind:
		"fan": return o.length() < mv.r + margin and (o.length() < 1.2 or _fwd().angle_to(o) < mv.ang + margin * 0.3)
		"band":
			var z := o.dot(_fwd())
			return z > -margin and z < mv.len + 0.4 + margin and absf(o.cross(_fwd()).y) < mv.w * 0.5 + margin
	return o.length() < mv.r + margin

# 攻撃が当たるまでの秒。構えていなければ大きな値
func time_to_hit() -> float:
	if state == "windup": return (MOVES[move].wind if move != "" else 0.7) + _hd() - st_t
	if state == "strike" and st_t < _hd(): return _hd() - st_t
	return 99.0

func threatens(p: Vector3) -> bool:
	if move != "": return in_move(p, 0.8)
	return global_position.distance_to(p) < d.reach + 2.4

func _land_move() -> void:
	var mv: Dictionary = MOVES[move]; var f := _fwd(); var c: Color = Color(0.52, 0.22, 0.72)
	if _mark: _mark.queue_free(); _mark = null
	var big: bool = d.get("boss", false)
	if big: Se.play("hand_boom", -3.0, 1.15)
	else: Se.play("explode" if mv.kind in ["spot", "ring"] else "slash", -5.0, 0.85)
	HitFeel.add_trauma(0.45 if big else 0.18)
	match move:
		"lance":
			for i in 5:
				var a := TAU * i / 5.0
				Fx.pillar(_aim + Vector3(cos(a), 0, sin(a)) * mv.r * 0.55, GCOL.chant, 0.55, 2.6, 0.4)
			Fx.pillar(_aim, GCOL.chant, 0.9, 4.2, 0.45); Fx.ring(_aim, GCOL.chant, mv.r * 2.4, 0.4)
		"nova": Fx.ring(global_position, GCOL.chant, mv.r * 2.2, 0.45); Fx.burst(center(), GCOL.chant, 1.6); Fx.dust(global_position, 0.9)
		"pounce": Fx.dust(global_position + f * 0.6, 0.6)
		"rush":
			Fx.slash(Transform3D(Basis(f.cross(Vector3.UP), Vector3.UP, -f), global_position + Vector3(0, 1.2, 0)), Color(0.85, 0.30, 0.34), 2.3, 2.3, PI / 2, 0.6, 0.22)
			Fx.dust(global_position + f * 1.8, 0.7)
		"sweep", "swing":
			if not big: c = Color(0.85, 0.30, 0.34)
			Fx.slash(Transform3D(global_basis.orthonormalized(), global_position + Vector3(0, 1.1 * minf(size, 1.0), 0)).rotated_local(Vector3.RIGHT, 0.10), c, mv.r, mv.ang * 2.0, 0.0, 1.9 if big else 0.9, 0.34 if big else 0.24)
			if big:
				for i in 5: Fx.dust(global_position + f.rotated(Vector3.UP, lerpf(-1.0, 1.0, i / 4.0)) * mv.r * 0.8, 0.45)
		"cleave":
			Fx.slash(Transform3D(Basis(global_basis.orthonormalized().x, PI / 2) * Basis(f.cross(Vector3.UP), Vector3.UP, -f), global_position + Vector3(0, 1.4, 0)), c, 4.0, 2.4, PI / 2, 1.1, 0.26)
			_shock(f, c)
		"claw":
			for i in 3: Fx.slash(Transform3D(global_basis.orthonormalized(), global_position + Vector3(0, 0.7 + i * 0.55, 0)).rotated_local(Vector3.RIGHT, 0.12), Color(1.0, 0.30, 0.34), mv.r - i * 0.35, mv.ang * 2.0, 0.0, 0.75, 0.30)
			for i in 4: Fx.dust(global_position + f.rotated(Vector3.UP, lerpf(-0.9, 0.9, i / 3.0)) * mv.r * 0.8, 0.5)
		"stomp", "howl":
			var hc := Color(1.0, 0.72, 0.42) if move == "stomp" else Color(1.0, 0.25, 0.36)
			Fx.ring(global_position, hc, mv.r * 2.2, 0.45); Fx.ring(global_position, hc, mv.r * 1.3, 0.35); HitFeel.add_trauma(0.4)
			for i in 10:
				var a := TAU * i / 10.0; var q: Vector3 = global_position + Vector3(cos(a), 0, sin(a)) * float(mv.r) * (0.6 if i % 2 == 0 else 0.88)
				if move == "howl": Fx.pillar(q, hc if i % 2 == 0 else c, 0.7, 3.0, 0.42)
				elif i % 2 == 0: Fx.dust(q, 0.9)
		"charge", "fang": Fx.ring(global_position + f * body_r(), Color(1.0, 0.75, 0.5), 5.0, 0.35); Fx.dust(global_position + f * body_r(), 1.5)
		"dashcut":
			Fx.slash(Transform3D(global_basis.orthonormalized(), global_position + Vector3(0, 1.3, 0) + f * 0.8).rotated_local(Vector3.RIGHT, 0.10), c, 4.2, 2.6, 0.0, 1.6, 0.30); Fx.dust(global_position + f, 1.0)
		"leap": Fx.ring(_aim, Color(1.0, 0.45, 0.45), mv.r * 2.4, 0.45); Fx.dust(_aim, 1.6); HitFeel.add_trauma(0.35)
		"quake":
			var at := global_position; Fx.ring(at, Color(1.0, 0.25, 0.36), mv.r * 2.2, 0.5); Fx.ring(at, c, mv.r * 1.4, 0.4); HitFeel.add_trauma(0.4)
			for i in 10:
				var a := TAU * i / 10.0; var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * float(mv.r) * (0.5 if i % 2 == 0 else 0.86)
				Fx.pillar(q, c if i % 2 == 0 else Color(0.90, 0.22, 0.36), 0.7, 2.6, 0.4)
				if i % 3 == 0: Fx.dust(q, 0.7)
		"hand":
			Fx.ring(_aim, VoidHand.VOID, mv.r * 2.6, 0.5); Fx.dust(_aim, 1.3); HitFeel.add_trauma(0.3)
			var id := _fist
			_fist.light_core(0.0, 0.5)
			get_tree().create_timer(0.86, false).timeout.connect(func() -> void:
				if is_instance_valid(id) and state != "windup": id.visible = false)
			create_tween().tween_method(func(k: float) -> void: _put_fist(1.0, k), 1.0, 0.0, 0.4).set_delay(0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	foc_t = minf(foc_t, 0.0)
	for a: Ally in battle.allies.values(): if in_move(a.global_position): a.take_hit(self, big)
	if in_move(battle.ren.global_position): battle.foe_hits_player(self, d.atk * mv.atk, mv.kind in ["spot", "ring"] and not big)

# 地面を走る衝撃：手前から奥へ順に噴き上がる
func _shock(f: Vector3, c: Color) -> void:
	var at := global_position
	for i in 6:
		var p := at + f * (1.8 + i * 1.6)
		get_tree().create_timer(0.03 * i, false).timeout.connect(func() -> void:
			Fx.pillar(p, c, 0.9, 2.4, 0.35)
			if i % 2 == 0: Fx.dust(p, 0.6))

func _ready_gimmick(dist: float) -> String:
	if battle.stops_on().size() >= 2: return ""   # 同時に出るのは、敵が何体いても二つまで
	for g in g_cd:
		if g_cd[g] > 0.0: continue
		if g == "barrier" and not barrier: return g
		if g == "chant": return g
		if g == "curse" and not battle.cursed(): return g
	return ""

# ボスは、看破の要る行動を必ず二つ以上重ねる(バリアと詠唱、バリアと呪いなど)
const FAR := 3.6   # レンが体の外からこれ以上離れたら、突進か飛びかかりで詰める
func _start_pair() -> void:   # 残っている分も合わせて、場の要看破はちょうど二つまで
	var on: Array = battle.stops_on()
	var casts: Array = d.gimmicks.filter(func(q): return q == "chant" or q == "curse" and not "curse" in on)
	if on.size() >= 2 or casts.is_empty(): pair_cd = 1.5; return
	var c: String = casts[_cast_n % casts.size()]; _cast_n += 1
	if on.is_empty():
		var o: String = "regen" if "regen" in d.gimmicks and _cast_n % 3 == 0 else "barrier"
		if o == "barrier": barrier = true
		else: regen_on = true
		on.append(o)
	_start_gimmick(c); on.append(c)
	pair_cd = randf_range(8.0, 11.0)
	battle.notify_pair(self, on)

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
			_field = Fx.circle(Vector3.ZERO, GCOL.chant, 34.0, 999.0)
			if not d.has("stops"): battle.notify_gimmick(self, g)
		"curse":
			state = "curse_cast"; st_t = 0.0
			_play("windup")
			_circle = Fx.circle(global_position, GCOL.curse, size * 4.0, 999.0)
			label.text = "呪い"
			label.modulate = GCOL.curse.lightened(0.5)
			if not d.has("stops"): battle.notify_gimmick(self, g)
		"regen":
			pass

# 予兆の印をすべて消す。どんな止められ方をしても必ずここを通す
func clear_marks() -> void:
	for c in [_circle, _field]:
		if c and is_instance_valid(c): c.queue_free()
	_circle = null; _field = null
	if _mark and is_instance_valid(_mark): _mark.queue_free()
	_mark = null; move = ""
	if _fist: _fist.visible = false
	if label: label.text = ""

func _exit_tree() -> void:
	clear_marks()

# スタイルアクションが届いた。止められるものがあれば止める。止めた名前を返す
func try_stop(stops: Array) -> Array:
	var done := []
	if state == "dead": return done
	if "barrier" in stops and barrier:
		barrier = false; done.append("barrier")
	if "chant" in stops and state == "chant":
		done.append("chant")
	if "curse" in stops and (curse_on or state == "curse_cast"):
		curse_on = false; g_cd["curse"] = randf_range(11.0, 14.0); done.append("curse")
	if "regen" in stops and regen_on:
		regen_on = false; regen_off_t = 12.0; done.append("regen")
	if done.is_empty() or state == "stun" and d.has("stops"): return done
	if d.has("stops"): need = maxi(0, need - done.size())
	# 詠唱そのものを止めていないなら、バリアなどを壊しても詠唱は続く
	if state == "chant" and not "chant" in done or state == "curse_cast" and not "curse" in done: return done
	if d.has("stops") and need > 0:
		clear_marks(); state = "flinch"; st_t = 0.0; _play("hurt")
	else: _go_down()
	return done

func _go_down() -> void:
	clear_marks()
	state = "stun"; st_t = 0.0
	weak_t = 5.0
	_play("down")
	label.text = "ダウン"; label.position.y = 1.35 * minf(size, 1.4)   # 倒れた体のすぐ上。画面上の大きな文字と重ねない
	label.modulate = Color(1, 0.85, 0.4)

# ダメージ。バリア中は通らない
func hurt(v: float, from_dir: Vector3, push := 0.0) -> float:
	if state == "dead": return 0.0
	if barrier:
		return -1.0
	if weak_t > 0.0: v *= 1.5
	hp -= v
	flash = 0.5 if d.get("boss", false) else 1.0   # 大きな敵は、連続で当てると白一色に見えるので弱く
	if cre: cre.hit_flash()
	if push > 0.0 and not d.get("boss", false):
		global_position += from_dir * push * 0.5
	if d.has("rage") and not rage and hp <= max_hp * float(d.rage):   # 半分で必ず止まり、本気になる
		hp = max_hp * float(d.rage); _enrage(); return v
	if hp <= 0.0:
		hp = 0.0
		state = "dead"; Se.play("impact_big", -2.0)
		clear_marks()
		curse_on = false; barrier = false
		_dome.visible = false; _aura.visible = false
		_play("down")
		var tw := create_tween()
		if not d.get("boss", false):   # 最後の一撃で後ろへ飛ぶ
			var away := Vector3(from_dir.x, 0, from_dir.z).normalized() * 1.7
			tw.tween_property(self, "global_position", global_position + away, 0.42).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).set_delay(0.06)
			Fx.streak(center(), Color(1.0, 0.92, 0.72), from_dir); Fx.dust(global_position + away * 0.5, 1.2)
			tw.tween_interval(0.35)
		else: tw.tween_interval(0.8)
		if kind == "shadow" and battle.story: battle.on_foe_dead(self); return v   # 砦の影は倒れたまま。結びの場面で膝をつく
		var gd := 1.5 if d.get("boss", false) else 0.85
		tw.tween_callback(func() -> void: FoeFade.play(self, size, gd))
		tw.tween_interval(gd)
		tw.tween_callback(queue_free)
		battle.on_foe_dead(self)
	elif state in ["idle", "chase"] and not d.get("boss", false) and kind != "treant":
		_play("hurt")
	return v

func _enrage() -> void:
	rage = true; barrier = false; weak_t = 0.0; need = d.get("stops", 0); _dome.visible = false; flash = 0.0
	if body and body.mesh: body.mesh.set_instance_shader_parameter("flash", 0.0)
	clear_marks(); state = "chase"; st_t = 0.0; cd = 1.0; _combo = 0
	pair_cd = maxf(pair_cd, 6.0)
	_moves_n = 0; regen_on = false
	d = d.duplicate(); d.speed = d.speed * 1.25
	if kind == "boss": d.moves = ["claw", "stomp", "howl"]; d.far = ["fang", "leap"]
	else: d.moves = ["sweep", "cleave", "hand", "quake"]
	battle.shadow_rage(self)

func rage_glow() -> void:   # 体から立ちのぼる赤い火の粉と、足元の光
	var p := CPUParticles3D.new(); p.amount = 44; p.lifetime = 1.5
	var m := QuadMesh.new(); m.size = Vector2(0.09, 0.09); p.mesh = m
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(1.0, 0.24, 0.30); mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; p.material_override = mt
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(0.8, 1.5, 0.6) if body else Vector3(1.6, 1.3, 2.0); p.position.y = 1.6
	p.direction = Vector3.UP; p.spread = 14.0; p.gravity = Vector3.ZERO; p.initial_velocity_min = 0.8; p.initial_velocity_max = 2.4
	var c := Curve.new(); c.add_point(Vector2(0, 0.1)); c.add_point(Vector2(0.25, 1.0)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.20, 0.32); l.light_energy = 0.5; l.omni_range = 6.0; l.position = Vector3(0, 1.0, -1.4) if body else Vector3(0, 2.0, -3.2); add_child(l)

func alive() -> bool:
	return state != "dead" and is_instance_valid(self)
