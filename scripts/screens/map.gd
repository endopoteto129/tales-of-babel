# 塔の各層の探索マップ（見下ろし型）。歩いて探索し、敵シンボルに触れると戦闘。
# 宝箱・行商人・焚火・イベント・住人・中盤ストーリー・ボスを配置する。マップは data/fieldmaps.gd
extends Control

const TS := 64.0
const SPEED := 270.0
const DASH_MULT := 1.55
const SOLID_TILES := "#To~ WHKZ"
const OBJ_SOLID := "CMNF?BS"
const VIEW := Vector2(1280, 720)
# 開いた門の切り抜き（assets/field_paint/f<n>_gate_open.png）を置く位置。元の絵のピクセル座標
var gate_patch: Texture2D = null
const GATE_PATCH := {2: Vector2(672, 352), 3: Vector2(704, 416), 4: Vector2(800, 448), 5: Vector2(864, 224), 6: Vector2(256, 224)}
const DETAIL_CELL := 32
const FIELD_DETAIL_ATLAS := Vector2(8, 15) * DETAIL_CELL
# 敵シンボルの動き
const WANDER_SPEED := 70.0
const CHASE_SPEED := 190.0
const SIGHT := 4.5 * 64.0
const LEASH := 7.0 * 64.0
const CONTACT := 46.0

var params: Dictionary = {}
var t := 0.0
var fm: Dictionary = {}
var rows: Array = []
var W := 0
var H := 0
var ftheme := "grass"
var field_backdrop: Texture2D
# 層ごとに描き起こした地面の1枚絵（1マス=32ドット）。あればタイルの代わりに使う。
var field_paint: Texture2D
# 細かい当たり判定（assets/field_paint/<map>_walk.png、1マス4×4、白=通れる）。地形だけに使う
var walk_mask: Image
const WALK_SUB := 4
var ambience: FieldAmbience
var backdrop_mask: PackedByteArray
var field_detail: Texture2D
var view: Node2D
var hud: Control
var _hud_small: StyleBox
var _hud_bar: StyleBox
var ppos := Vector2.ZERO
var pdir := 0  # 0 下 1 左 2 右 3 上
var walk_t := 0.0
var moving := false
var objs: Array = []
var cam := Vector2.ZERO
var locked := true
var invul := 0.0
var near: Dictionary = {}
var fog: PackedByteArray
var skit_btn: Button
var flash := 0.0
var swing_t := 0.0     # マップで剣を振っている残り時間（能動エンカウント）
var swing_cd := 0.0
const SWING_TIME := 0.24
var boss_obj: Dictionary = {}
var bot_input := Vector2.ZERO  # 自動テストプレイ用の入力（0 なら人の入力）
var bot_mode := false
var hint_cd := 0.0
var bot_log: Array = []
var room_p := Vector2i(-1, -1)
var room_people: Dictionary = {}   # 宿の中でくつろぐ仲間 {マス: キャラID}
var room_d := Vector2i(-1, -1)
# 建物の中にいるときの部屋 id（街の扉 D から入る）。空なら層のマップ
var room := ""
var door_cd := 0.0


class View extends Node2D:
	var s
	func _draw() -> void:
		s._draw_world(self)


class Hud extends Control:
	var s
	func _draw() -> void:
		s._draw_hud(self)


# 贈り物を受け取る場面：受け取った仲間のドット絵が、驚く→受け取る→抱えて喜ぶ。そばに贈り物の小物
class GiftScene extends Control:
	const HOLD := [0.45, 0.3, 0.3, 0.4, 0.6]
	var sheet: Texture2D
	var prop: Texture2D
	var title := ""
	var who := ""
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _frame() -> int:
		var acc := 0.0
		for i in range(HOLD.size()):
			acc += HOLD[i]
			if t < acc:
				return i
		return 4 if int((t - acc) / 0.28) % 2 == 0 else 5

	func _draw() -> void:
		var a: float = clampf(t / 0.25, 0.0, 1.0)
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.06, 0.72 * a))
		var c := Vector2(640, 380)
		draw_circle(c + Vector2(0, 4), 150.0, Color(1.0, 0.85, 0.5, 0.08 * a))
		for i in range(10):
			var ang := t * 0.6 + i * TAU / 10.0
			draw_circle(c + Vector2(cos(ang) * 170.0, sin(ang) * 60.0 - 90.0), 3.0, Color(1.0, 0.9, 0.6, 0.5 * a))
		var k := 4.0
		var fr := _frame()
		var feet := c + Vector2(-40, 120)
		draw_ellipse_shadow(feet, k)
		draw_texture_rect_region(sheet, Rect2(feet - Vector2(16, 48) * k, Vector2(32, 48) * k), Rect2(fr * 32, 0, 32, 48), Color(1, 1, 1, a))
		if prop and t > 1.2:
			var pa: float = clampf((t - 1.2) / 0.3, 0.0, 1.0)
			var bob := sin(t * 3.0) * 4.0
			var pk := 3.0
			var pp := c + Vector2(110, 120 - 20 * pa + bob)
			draw_texture_rect(prop, Rect2(pp - Vector2(24, 46) * pk, Vector2(48, 48) * pk), false, Color(1, 1, 1, pa))
		var f := UI.font_head()
		var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string_outline(f, Vector2(640 - w / 2.0, 170), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 7, Color(0, 0, 0, 0.85 * a))
		draw_string(f, Vector2(640 - w / 2.0, 170), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.9, 0.65, a))

	func draw_ellipse_shadow(feet: Vector2, k: float) -> void:
		var pts := PackedVector2Array()
		for i in range(24):
			var ang := TAU * i / 24.0
			pts.append(feet + Vector2(cos(ang) * 12.0 * k, sin(ang) * 3.5 * k))
		draw_colored_polygon(pts, Color(0, 0, 0, 0.35))


func setup(p: Dictionary) -> void:
	params = p


func _ready() -> void:
	UI.full(self)
	Game.prune_skits()
	_load_floor()
	if room == "":
		_load_field_backdrop()
	var detail_path := "res://assets/field_detail/%s.png" % ftheme
	if ResourceLoader.exists(detail_path):
		var atlas := load(detail_path) as Texture2D
		if atlas and atlas.get_size() == FIELD_DETAIL_ATLAS:
			field_detail = atlas
	var paint_path := ("res://assets/field_paint/f%d_%s.png" % [Game.floor_num, room]) if room != "" else "res://assets/field_paint/f%d.png" % Game.floor_num
	if ResourceLoader.exists(paint_path):
		var paint := load(paint_path) as Texture2D
		if paint and paint.get_size() == Vector2(W, H) * DETAIL_CELL:
			field_paint = paint
	_load_walk_mask(paint_path.replace(".png", "_walk.png"))
	_unstick_symbols()
	if walk_mask != null and blocked(ppos):
		ppos = _nudge_free(ppos, false)
	var gp_path := "res://assets/field_paint/f%d_gate_open.png" % Game.floor_num
	if room == "" and GATE_PATCH.has(Game.floor_num) and ResourceLoader.exists(gp_path):
		gate_patch = load(gp_path) as Texture2D
	FieldArt.walker_scale = 1.0
	view = View.new()
	view.s = self
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(view)
	if field_paint != null and room == "":
		ambience = FieldAmbience.new()
		ambience.setup(Game.floor_num, Vector2(W, H) * TS, VIEW)
		view.add_child(ambience)
	hud = Hud.new()
	hud.s = self
	UI.full(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_update_cam(true)
	Game.skit_available.connect(_on_skit_available)
	_arrive()


func _exit_tree() -> void:
	if Game.skit_available.is_connected(_on_skit_available):
		Game.skit_available.disconnect(_on_skit_available)


# ------------------------------------------------------------ マップの読み込み
func _load_floor() -> void:
	if int(Game.map.get("floor", -1)) != Game.floor_num or not Game.map.has("done"):
		Game.init_field()
	fm = DB.FieldMaps.MAPS.get(Game.floor_num, DB.FieldMaps.MAPS[1])
	ftheme = fm["theme"]
	room = str(Game.map.get("room", ""))
	if room != "":
		if fm.get("rooms", {}).has(room):
			fm = fm["rooms"][room]
		else:
			room = ""
			Game.map.erase("room")
	rows = fm["rows"]
	H = rows.size()
	W = rows[0].length()
	objs.clear()
	var done: Dictionary = Game.map["done"]
	for y in range(H):
		var r: String = rows[y]
		for x in range(W):
			var c := r[x]
			if c == "P" and (Game.map.get("pos", []) as Array).is_empty():
				ppos = _tile_center(x, y) + Vector2(0, 20)
			if c == "P" and room != "":
				room_p = Vector2i(x, y)
			if c == "D" and room != "":
				room_d = Vector2i(x, y)
			if c in "ELCMNF?BS":
				var id := ("%s:%d,%d" % [room, x, y]) if room != "" else "%d,%d" % [x, y]
				var props: Dictionary = fm["objects"].get("%d,%d" % [x, y], {})
				var o := {"id": id, "ch": c, "tile": Vector2i(x, y), "pos": _tile_center(x, y) + Vector2(0, 20), "props": props,
					"done": done.has(id), "home": _tile_center(x, y) + Vector2(0, 20), "state": "idle", "wait": randf_range(0.5, 2.0),
					"target": Vector2.ZERO, "face": 1.0, "alert": 0.0, "stun": 0.0, "walk": randf() * 3.0}
				if c in "EL" and done.has(id):
					continue
				if c == "S" and not _spot_here(props):
					continue
				# 贈り物は、レンがみんなに心を開いてから（それまでの分は宿で預かってもらう）
				if c == "C" and props.has("present") and not Game.flags.get("link_unlocked", false):
					var pend: Array = Game.flags.get("gift_pending", [])
					if not str(props["present"]) in pend:
						pend.append(str(props["present"]))
					Game.flags["gift_pending"] = pend
					continue
				# 店は町の中だけ（ダンジョンの行商人は出さない）
				if c == "M" and room == "":
					continue
				objs.append(o)
				if c == "B":
					boss_obj = o
	if room != "":
		# 層に着いたときは町の階段（P）、外から入ったときは門の内側から始める
		if room_p.x >= 0 and Game.map.get("room_spawn", "") == "P":
			ppos = _tile_center(room_p.x, room_p.y) + Vector2(0, 20)
		elif room_d.x >= 0:
			ppos = _free_near(room_d)
		Game.map.erase("room_spawn")
	room_people.clear()
	if room == "inn":
		_place_inn_people()
	var pos: Array = Game.map.get("room_pos" if room != "" else "pos", [])
	if pos.size() == 2:
		ppos = Vector2(float(pos[0]), float(pos[1]))
	pdir = int(Game.map.get("dir", 3))
	var f: String = Game.map.get("fog", "")
	fog = PackedByteArray()
	fog.resize(W * H)
	if room != "":
		fog.fill(1)
		f = ""
	if f.length() == W * H:
		for i in range(W * H):
			fog[i] = 1 if f[i] == "1" else 0
	_reveal()


# 扉のそばの歩けるマス（下・左右・上の順）。扉の上に立つとすぐ出入りしてしまうので避ける
func _free_near(tp: Vector2i) -> Vector2:
	for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var q: Vector2i = tp + d
		var c := ch(q.x, q.y)
		if c in ".P,:\"" and not blocked(_tile_center(q.x, q.y) + Vector2(0, 8)):
			return _tile_center(q.x, q.y) + Vector2(0, 8)
	return _tile_center(tp.x, tp.y + 1) + Vector2(0, 8)


# 見どころ（S）を今出すか：たまり場は、そろっている仲間がいるときだけ
func _spot_here(props: Dictionary) -> bool:
	if props.get("spot", "") == "hangout":
		var h: Dictionary = DB.Towns.HANGOUTS.get(props.get("id", ""), {})
		for c in h.get("need", []):
			if not Game.is_joined(c):
				return false
	return true


# 宿屋：仲間が部屋の真ん中あたりでくつろいでいる（そばに、もらった贈り物）
func _place_inn_people() -> void:
	var who: Array = []
	for m in Game.present_party():
		if m["id"] != Game.leader_id():
			who.append(m["id"])
	if not Game.flags.get("nine_absent", false):
		who.append("nine")
	var start := Vector2i(W / 2, H / 2)
	var seen := {start: true}
	var q: Array = [start]
	var used: Array = []
	while not q.is_empty() and used.size() < who.size():
		var c: Vector2i = q.pop_front()
		var ok := ch(c.x, c.y) == "." and room_d.y - c.y >= 3
		for u in used:
			if absi(u.x - c.x) + absi(u.y - c.y) < 2:
				ok = false
		if ok:
			for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if ch(c.x + d.x, c.y + d.y) != ".":
					ok = false
		if ok:
			used.append(c)
			room_people[c] = who[used.size() - 1]
		for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var n2: Vector2i = c + d
			if not seen.has(n2) and n2.x >= 0 and n2.y >= 0 and n2.x < W and n2.y < H and ch(n2.x, n2.y) != "#":
				seen[n2] = true
				q.append(n2)


func _tile_center(x: int, y: int) -> Vector2:
	return Vector2(x * TS + TS / 2.0, y * TS + TS / 2.0)


func tile_at(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / TS)), int(floor(p.y / TS)))


func ch(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= W or y >= H:
		return "#"
	return rows[y][x]


func gate_open() -> bool:
	var fs: Dictionary = DB.Story.FLOORS.get(Game.floor_num, {})
	return not fs.has("mid") or Game.flags.get("story_" + fs["mid"], false)


func _load_walk_mask(path: String) -> void:
	walk_mask = null
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.get_size() != Vector2i(W, H) * WALK_SUB:
		push_warning("walk mask size mismatch: " + path)
		return
	if img.is_compressed():
		img.decompress()
	walk_mask = img


# 細かい判定で壁の中に置かれてしまった敵シンボルを、近くの空いた場所へずらす
func _unstick_symbols() -> void:
	if walk_mask == null:
		return
	for o in objs:
		if not (o["ch"] in ["E", "L"]) or not blocked(o["pos"], true):
			continue
		o["pos"] = _nudge_free(o["pos"], true)
		o["home"] = o["pos"]


# p のまわりで、いちばん近い通れる場所（4マス以内。なければそのまま）
func _nudge_free(p: Vector2, for_enemy: bool) -> Vector2:
	var r := 12.0
	while r <= TS * 4.0:
		for i in range(16):
			var ang := TAU * i / 16.0
			var q: Vector2 = p + Vector2(cos(ang), sin(ang)) * r
			if not blocked(q, for_enemy):
				return q
		r += 12.0
	return p


# 細かい判定での地形チェック。マスクの外は壁
func _mask_wall(p: Vector2) -> bool:
	var q := Vector2i(int(floor(p.x / TS * WALK_SUB)), int(floor(p.y / TS * WALK_SUB)))
	if q.x < 0 or q.y < 0 or q.x >= walk_mask.get_width() or q.y >= walk_mask.get_height():
		return true
	return walk_mask.get_pixelv(q).r < 0.5


func solid(x: int, y: int, for_enemy: bool = false, skip_terrain: bool = false) -> bool:
	var c := ch(x, y)
	if room_people.has(Vector2i(x, y)):
		return true
	if c in SOLID_TILES:
		return not skip_terrain
	if c == "+":
		return for_enemy or not gate_open()
	if for_enemy and c in "G=":
		return c == "G"
	if c in OBJ_SOLID:
		# 置物は、使い終わっても置いたまま（焚火・宝箱）。イベントは使うと消える
		var o = _obj_at(x, y)
		if o.is_empty():
			return false
		if c == "?" and o["done"]:
			return false
		return true
	return false


func _obj_at(x: int, y: int) -> Dictionary:
	for o in objs:
		if o["tile"] == Vector2i(x, y):
			return o
	return {}


# 足元の四角（幅32×高さ20）が壁に重なるか
func blocked(p: Vector2, for_enemy: bool = false) -> bool:
	for off in [Vector2(-16, -10), Vector2(16, -10), Vector2(-16, 8), Vector2(16, 8)]:
		var tp := tile_at(p + off)
		if walk_mask != null:
			if _mask_wall(p + off) or solid(tp.x, tp.y, for_enemy, true):
				return true
		elif solid(tp.x, tp.y, for_enemy):
			return true
	return false


func move_body(p: Vector2, v: Vector2, for_enemy: bool = false) -> Vector2:
	var steps: int = int(ceil(v.length() / 8.0)) + 1
	var d := v / steps
	for i in range(steps):
		var nx := p + Vector2(d.x, 0)
		if not blocked(nx, for_enemy):
			p = nx
		elif absf(d.y) < absf(d.x) * 0.35:
			p = _corner_slide(p, Vector2(d.x, 0), Vector2(0, 1), for_enemy)
		var ny := p + Vector2(0, d.y)
		if not blocked(ny, for_enemy):
			p = ny
		elif absf(d.x) < absf(d.y) * 0.35:
			p = _corner_slide(p, Vector2(0, d.y), Vector2(1, 0), for_enemy)
	return p


# 角に引っかかったら、近い方（最大20px）へ横に滑らせる
const SLIDE_REACH := 20.0
func _corner_slide(p: Vector2, step: Vector2, side: Vector2, for_enemy: bool) -> Vector2:
	var amt := step.length()
	var off := 4.0
	while off <= SLIDE_REACH:
		for sgn in [1.0, -1.0]:
			var s: Vector2 = side * off * sgn
			if not blocked(p + s, for_enemy) and not blocked(p + s + step, for_enemy):
				var nudge: Vector2 = side * sgn * minf(amt, off)
				if not blocked(p + nudge, for_enemy):
					return p + nudge
		off += 4.0
	return p


# ------------------------------------------------------------ 毎フレーム
func _process(delta: float) -> void:
	t += delta
	flash = max(0.0, flash - delta * 2.0)
	swing_t = maxf(0.0, swing_t - delta)
	swing_cd = maxf(0.0, swing_cd - delta)
	if invul > 0.0:
		invul -= delta
	hint_cd -= delta
	door_cd -= delta
	var can_move: bool = not locked and not Main.inst.busy and is_inside_tree()
	if can_move:
		_move_player(delta)
	else:
		moving = false
	_update_enemies(delta, can_move)
	if can_move:
		_check_triggers()
	_update_near()
	_update_cam(false)
	view.position = -cam
	if ambience != null:
		ambience.step(delta, cam)
	view.queue_redraw()
	hud.queue_redraw()


func _move_player(delta: float) -> void:
	var v := bot_input if bot_mode else Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.25)
	moving = v.length() > 0.1
	if not moving:
		return
	if abs(v.x) > abs(v.y) * 1.1:
		pdir = 1 if v.x < 0 else 2
	elif abs(v.y) > 0.0:
		pdir = 3 if v.y < 0 else 0
	var sp := SPEED * (DASH_MULT if Input.is_action_pressed("guard") or bot_mode else 1.0)
	ppos = move_body(ppos, v.limit_length(1.0) * sp * delta)
	walk_t += delta * (1.4 if sp > SPEED else 1.0)
	_reveal()


func _reveal() -> void:
	if fog.size() != W * H:
		return
	var tp := tile_at(ppos)
	for y in range(tp.y - 5, tp.y + 6):
		for x in range(tp.x - 6, tp.x + 7):
			if x >= 0 and y >= 0 and x < W and y < H:
				fog[y * W + x] = 1


func _update_cam(snap: bool) -> void:
	var want := ppos - VIEW / 2.0 + Vector2(0, -20)
	var mw := W * TS
	var mh := H * TS
	want.x = clamp(want.x, 0.0, max(0.0, mw - VIEW.x)) if mw > VIEW.x else (mw - VIEW.x) / 2.0
	want.y = clamp(want.y, 0.0, max(0.0, mh - VIEW.y)) if mh > VIEW.y else (mh - VIEW.y) / 2.0
	cam = want if snap else cam.lerp(want, 0.18)
	cam = cam.round()


# ------------------------------------------------------------ 敵シンボル
func _update_enemies(delta: float, active: bool) -> void:
	for o in objs:
		if not o["ch"] in "EL" or o["done"]:
			continue
		o["walk"] += delta
		if o["stun"] > 0.0:
			o["stun"] -= delta
			o["alert"] = 0.0
			continue
		if not active:
			continue
		var guard: bool = o["ch"] == "L" or o["props"].get("move", "wander") == "guard"
		var to_p: Vector2 = ppos - o["pos"]
		var dist := to_p.length()
		var sight: float = SIGHT * (0.45 if guard else 1.0)
		var leash: float = LEASH * (0.35 if guard else 1.0)
		var sees: bool = dist < sight and invul <= 0.0 and _line_clear(o["pos"], ppos)
		var home_d: float = (o["pos"] - o["home"]).length()
		if sees and home_d < leash:
			if o["state"] != "chase":
				o["alert"] = 1.0
			o["state"] = "chase"
		elif o["state"] == "chase":
			o["state"] = "return"
		o["alert"] = max(0.0, o["alert"] - delta * 0.6)
		var v := Vector2.ZERO
		match o["state"]:
			"chase":
				# 番の敵は、すぐそばを通ろうとすると飛びかかってくる
				var lunge: bool = guard and dist < TS * 1.8
				v = to_p.normalized() * (310.0 if lunge else CHASE_SPEED * (0.75 if guard else 1.0))
			"return":
				var back: Vector2 = o["home"] - o["pos"]
				if back.length() < 8.0:
					o["state"] = "idle"
				else:
					v = back.normalized() * WANDER_SPEED * 1.5
			"walk":
				var dv: Vector2 = o["target"] - o["pos"]
				o["wait"] -= delta
				if dv.length() < 6.0 or o["wait"] <= 0.0:
					o["state"] = "idle"
					o["wait"] = randf_range(0.8, 2.4)
				else:
					v = dv.normalized() * WANDER_SPEED
			_:
				o["wait"] -= delta
				if o["wait"] <= 0.0 and not guard:
					var ang := randf() * TAU
					o["target"] = o["home"] + Vector2(cos(ang), sin(ang)) * randf_range(0.5, 2.6) * TS
					o["state"] = "walk"
					o["wait"] = 3.0
		if v != Vector2.ZERO:
			o["face"] = sign(v.x) if abs(v.x) > 1.0 else o["face"]
			o["pos"] = move_body(o["pos"], v * delta, true)
		elif guard:
			o["face"] = sign(to_p.x) if abs(to_p.x) > 4.0 else o["face"]
		# 接触。追ってきた敵に背中から触れられたら奇襲される
		if dist < CONTACT * (1.3 if guard else 1.0) and invul <= 0.0 and active:
			var fv: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)][pdir]
			var behind: bool = o["state"] == "chase" and fv.dot((o["pos"] - ppos).normalized()) < -0.3
			_encounter(o, "ambush" if behind else "")
			return


func _line_clear(a: Vector2, b: Vector2) -> bool:
	var n: int = int(a.distance_to(b) / 24.0) + 1
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n) + Vector2(0, -8)
		var tp := tile_at(p)
		var c := ch(tp.x, tp.y)
		if c in "#T ":
			return false
	return true


# 能動エンカウント：マップで剣を振り、先に当てた敵とは有利な状態で戦闘を始める
func _swing() -> void:
	if swing_cd > 0.0 or locked:
		return
	swing_t = SWING_TIME
	swing_cd = 0.4
	Sfx.play("slash", 1.1, -4)
	var fv: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)][pdir]
	var best: Dictionary = {}
	var bd := 9999.0
	for o in objs:
		if not o["ch"] in "EL" or o["done"]:
			continue
		var d: Vector2 = o["pos"] - ppos
		var dist := d.length()
		if dist > TS * 1.6:
			continue
		if dist > TS * 0.7 and d.normalized().dot(fv) < 0.25:
			continue
		if dist < bd:
			bd = dist
			best = o
	if best.is_empty():
		return
	# 気づかれる前（追われていない）なら背後から
	var adv := "strike_back" if best["state"] != "chase" else "strike"
	best["stun"] = 1.0
	if _one_shot(best):
		return
	_encounter(best, adv)


# 格下の雑魚1体は、先制の一撃でそのまま倒して戦闘に入らない（テンポ）
const ONE_SHOT_LV := [3, 5, 8, 10, 13, 15, 17]   # 各層のボス前の目安レベル


func _one_shot(o: Dictionary) -> bool:
	var g: Array = o["props"].get("g", [])
	if o["ch"] != "E" or g.size() != 1 or Game.party.is_empty():
		return false
	var need: int = ONE_SHOT_LV[clampi(Game.floor_num - 1, 0, 6)] + 2
	if int(Game.party[0]["level"]) < need:
		return false
	var e: Dictionary = DB.enemy(g[0])
	var sc: float = DB.floor_data(Game.floor_num)["scale"]
	var exp: int = int(e.get("exp", 10) * sc * DB.Floors.EXP_MULT)
	var gald: int = int(e.get("gald", 10) * sc * Game.bmod("gald_mult"))
	o["done"] = true
	Game.map["done"][o["id"]] = true
	objs.erase(o)
	Game.add_gald(gald)
	var ups: Array = Game.gain_exp(exp)
	Game.count("battles")
	Sfx.play("hit_heavy" if Sfx.has("hit_heavy") else "hit", 1.2, -2)
	Main.inst.toast("一刀両断！　%dEXP・%dガルド" % [exp, gald], "info")
	for u in ups:
		Main.inst.toast("%sはLv%dになった！" % [DB.cname(u["id"]), u["level"]], "info")
	_save_pos()
	Game.save_game()
	return true


func _encounter(o: Dictionary, adv: String = "") -> void:
	if locked:
		return
	if bot_mode:
		bot_log.append(["battle", o["id"], o["ch"]])
		o["done"] = true
		Game.map["done"][o["id"]] = true
		objs.erase(o)
		invul = 1.0
		return
	locked = true
	moving = false
	Game.map["engage"] = o["id"]
	_save_pos()
	if adv.begins_with("strike"):
		# 剣が当たった手応えを見せてから戦闘へ
		Sfx.play("hit_heavy" if Sfx.has("hit_heavy") else "hit", 1.0, -2)
		await get_tree().create_timer(0.14).timeout
	elif adv == "ambush":
		Sfx.play("warn", 0.9, -2)
	else:
		Sfx.play("warn", 1.2, -4)
	flash = 1.0
	var kind := "elite" if o["ch"] == "L" else "battle"
	var g: Array = o["props"].get("g", DB.floor_data(Game.floor_num)["groups"][0])
	await get_tree().create_timer(0.35).timeout
	Main.inst.goto("battle", {"enemies": g, "kind": kind, "adv": adv})


# ------------------------------------------------------------ 触れる・調べる
func _check_triggers() -> void:
	var tp := tile_at(ppos)
	if ch(tp.x, tp.y) == "D" and door_cd <= 0.0 and not bot_mode:
		_use_door(tp)
		return
	if ch(tp.x, tp.y) == "G" and not gate_open():
		_mid_story()
		return
	# 閉じた門に触れたとき
	if not gate_open() and hint_cd <= 0.0:
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var gp: Vector2i = tp + d
			if ch(gp.x, gp.y) == "+" and ppos.distance_to(_tile_center(gp.x, gp.y)) < 62.0:
				if fm.has("gate_hint"):
					Main.inst.toast(fm["gate_hint"], "info")
					hint_cd = 4.0
				else:
					_mid_story()
				return
	if not boss_obj.is_empty() and ppos.distance_to(boss_obj["pos"]) < TS * 1.7:
		_start_boss()


func _update_near() -> void:
	near = {}
	if locked:
		return
	var best := 9999.0
	var face_v: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)][pdir]
	for o in objs:
		if not o["ch"] in "CMNF?S":
			continue
		if o["done"] and o["ch"] in "C?":
			continue
		var d: Vector2 = o["pos"] - ppos
		var dist := d.length()
		if dist > TS * float(o["props"].get("reach", 1.25)):
			continue
		if dist > TS * 0.8 and d.normalized().dot(face_v) < 0.3:
			continue
		if dist < best:
			best = dist
			near = o


func interact() -> void:
	if near.is_empty() or locked:
		return
	var o := near
	if bot_mode and o["ch"] in "MF?NS":
		o["done"] = true
		Game.map["done"][o["id"]] = true
		bot_log.append(["visit", o["id"], o["ch"]])
		return
	match o["ch"]:
		"C":
			_open_chest(o)
		"M":
			locked = true
			_save_pos()
			Sfx.play("confirm")
			Main.inst.goto("shop", {"mode": str(o["props"].get("shop", ""))})
		"F":
			if o["done"]:
				Main.inst.toast("焚火のあとが残っている。（焚火は1つの層で1回だけ）", "info")
				return
			locked = true
			o["done"] = true
			Game.map["done"][o["id"]] = true
			_save_pos()
			Sfx.play("confirm")
			Main.inst.goto("camp", {})
		"?":
			locked = true
			o["done"] = true
			Game.map["done"][o["id"]] = true
			Game.map["engage"] = ""
			_save_pos()
			Sfx.play("confirm")
			Main.inst.goto("event", {})
		"N":
			if o["props"].has("quiz"):
				_quiz(o)
			else:
				_talk(o)
		"S":
			_spot(o)


func _open_chest(o: Dictionary) -> void:
	if o["done"]:
		return
	o["done"] = true
	Game.map["done"][o["id"]] = true
	var p: Dictionary = o["props"]
	var text := ""
	if p.has("present"):
		_present(o, str(p["present"]))
		return
	if p.has("gald"):
		Game.add_gald(int(p["gald"]))
		text = "%d ガルドを手に入れた！" % int(p["gald"])
	elif p.has("item"):
		var n: int = int(p.get("n", 1))
		Game.add_item(p["item"], n)
		text = "%s ×%d を手に入れた！" % [DB.item(p["item"])["name"], n]
	elif p.has("recipe"):
		if not p["recipe"] in Game.known_recipes:
			Game.known_recipes.append(p["recipe"])
		text = "レシピ「%s」を覚えた！" % DB.Items.RECIPES[p["recipe"]]["name"]
	else:
		Game.add_item("apple_gel", 1)
		text = "アップルグミ ×1 を手に入れた！"
	Sfx.play("heal", 1.1, -2)
	Main.inst.toast("宝箱：" + text, "info")
	Game.count("chests")
	Game.save_game()


func _talk(o: Dictionary) -> void:
	var lines: Array = o["props"].get("lines", [])
	if lines.is_empty():
		return
	locked = true
	moving = false
	Sfx.play("select")
	await _say(lines)
	if o["props"].get("inn", false):
		await _inn_pending_gifts()
		# 宿屋：泊まる／厨房で料理（料理は層ごとに1回）
		var can_cook: bool = not Game.flags.get("cooked_f%d" % Game.floor_num, false) and not Game.known_recipes.is_empty()
		var opts: Array = ["泊まる（HP全回復）", "台所で料理する" if can_cook else "台所で料理する（この層ではもう作った）", "やめておく"]
		var pick: int = await Main.inst.ask("宿屋", "どうする？", opts)
		if pick == 1 and can_cook:
			_save_pos()
			Sfx.play("confirm")
			Main.inst.goto("camp", {"mode": "kitchen"})
			return
		if pick != 0:
			locked = false
			return
		Game.full_heal_party()
		Sfx.play("heal")
		flash = 0.6
		Main.inst.toast("ひと休みした。全員の HP が回復した！", "info")
		_save_pos()
		Game.save_game()
		await _inn_gift_talk()
	locked = false


# 心を開く前に通り過ぎた町の贈り物は、宿の主人が預かっていてくれる
func _inn_pending_gifts() -> void:
	if not Game.flags.get("link_unlocked", false):
		return
	var pend: Array = Game.flags.get("gift_pending", [])
	pend = pend.filter(func(g) -> bool: return not Game.flags.get("gift_" + str(g), false))
	if pend.is_empty():
		Game.flags["gift_pending"] = []
		return
	await _say([["towner", "ソウダ。上ノ層ノ住人カラ、アンタタチ宛テノ預カリ物ガアル。", ""], ["nine", "あずかりもの？　だれから？", "surprise"], ["towner", "『仲間ニ渡シテヤレ』ト。……ホラ。", ""]])
	for gid in pend:
		var g: Dictionary = DB.Towns.PRESENTS.get(str(gid), {})
		var to := str(g.get("to", ""))
		if g.is_empty() or to == "":
			continue
		await _present({}, str(gid))
		locked = true
	Game.flags["gift_pending"] = []


# 宿で休んだあと：贈り物をもらった仲間の、ひとこと
func _inn_gift_talk() -> void:
	# その層の宿での、長めのひと幕（一度だけ）。見たあとは贈り物の話
	var night: Dictionary = DB.Towns.INN_NIGHT.get(Game.floor_num, {})
	var nk := "inn_night_f%d" % Game.floor_num
	if not night.is_empty() and not Game.flags.get(nk, false) and night["need"].all(func(c) -> bool: return Game.is_joined(c)):
		Game.flags[nk] = true
		await get_tree().create_timer(0.6).timeout
		await _say(night["lines"])
		return
	var cands: Array = []
	for gid in DB.Towns.GIFT_TALK:
		var to := str(DB.Towns.PRESENTS[gid]["to"])
		if Game.flags.get("gift_" + gid, false) and (to == "ren" or to == "pots" or Game.is_joined(to) or to == "nine"):
			cands.append(gid)
	if cands.is_empty():
		return
	await get_tree().create_timer(0.6).timeout
	await _say(DB.Towns.GIFT_TALK[cands[randi() % cands.size()]])


# ------------------------------------------------------------ 町の見どころ
func _say(lines: Array) -> void:
	var ok: Array = lines.filter(func(l) -> bool: return not (DB.Characters.DATA.has(l[0]) and DB.Characters.DATA[l[0]].get("playable", true) and not Game.is_joined(l[0])))
	if ok.is_empty():
		return
	var fin := [false]
	Main.inst.play_dialogue({"lines": ok, "mode": "talk", "bg": "none"}, func() -> void: fin[0] = true)
	while not fin[0]:
		await get_tree().process_frame


func _spot(o: Dictionary) -> void:
	var p: Dictionary = o["props"]
	locked = true
	moving = false
	Sfx.play("select")
	var fl: int = Game.floor_num
	match str(p.get("spot", "")):
		"concert":
			var key := "concert_%d" % fl
			if not Game.flags.get(key, false) and DB.Towns.CONCERTS.has(fl):
				Main.inst.toast(DB.Towns.CONCERTS[fl]["title"], "skit")
				await _say(DB.Towns.CONCERTS[fl]["lines"])
				Game.flags[key] = true
				if Game.is_joined("nine"):
					Game.add_bond("ren", "nine", 2)
				Main.inst.toast("ナインとの絆が深まった", "info")
			else:
				await _say(DB.Towns.CONCERT_AGAIN.get(fl, DB.Towns.HANGOUT_AGAIN))
		"hangout":
			var hid := str(p.get("id", ""))
			var h: Dictionary = DB.Towns.HANGOUTS.get(hid, {})
			if not h.is_empty() and not Game.flags.get("hang_" + hid, false):
				Main.inst.toast(h["title"], "skit")
				await _say(h["lines"])
				Game.flags["hang_" + hid] = true
				for b in h.get("bond", []):
					if Game.is_joined(b[0]) and Game.is_joined(b[1]):
						Game.add_bond(b[0], b[1], int(b[2]))
				Main.inst.toast("仲間との絆が深まった", "info")
			else:
				await _say(DB.Towns.HANGOUT_AGAIN)
		"lore":
			var l: Dictionary = DB.Towns.LORE.get(str(p.get("id", "")), {})
			if not l.is_empty():
				await _say(l["lines"])
				Game.flags["lore_" + str(p["id"])] = true
	o["done"] = true
	_save_pos()
	Game.save_game()
	locked = false


func _gift_scene(to: String, gid: String, gname: String) -> void:
	var sheet: Texture2D = PixelArt.tex("field/chara_%s_gift.png" % to)
	if sheet == null:
		return
	var gs := GiftScene.new()
	gs.sheet = sheet
	gs.prop = PixelArt.tex("props/gift_%s.png" % gid)
	gs.title = "%s に「%s」" % [DB.cname(to), gname]
	gs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UI.full(gs)
	gs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gs)
	Sfx.play("levelup", 1.4, -8)
	await get_tree().create_timer(2.9).timeout
	var tw := gs.create_tween()
	tw.tween_property(gs, "modulate:a", 0.0, 0.25)
	await tw.finished
	gs.queue_free()


func _present(o: Dictionary, gid: String) -> void:
	var g: Dictionary = DB.Towns.PRESENTS.get(gid, {})
	locked = true
	moving = false
	Sfx.play("heal", 1.1, -2)
	Main.inst.toast("「%s」を見つけた！" % g.get("name", "贈り物"), "info")
	await get_tree().create_timer(0.4).timeout
	var to := str(g.get("to", ""))
	if to == "ren" or Game.is_joined(to):
		await _gift_scene(to, gid, str(g.get("name", "")))
		await _say(g.get("lines", []))
		Game.flags["gift_" + gid] = true
		var other := "nine" if to == "ren" else "ren"
		if Game.is_joined(other):
			Game.add_bond(to, other, 3)
		Main.inst.toast("%sに「%s」を贈った" % [DB.Characters.DATA[to]["name"], g.get("name", "")], "info")
	Game.count("chests")
	_save_pos()
	Game.save_game()
	locked = false


func _quiz(o: Dictionary) -> void:
	var fl: int = int(o["props"]["quiz"])
	var qz: Dictionary = DB.Towns.QUIZ.get(fl, {})
	locked = true
	moving = false
	Sfx.play("select")
	var key := "quiz_%d" % fl
	if qz.is_empty() or Game.flags.get(key, false):
		await _say([[DB.Towns.T, "モウ、教エルコトハナイ。上デ、答エヲ見ツケテクレ。", ""]])
		locked = false
		return
	await _say([[DB.Towns.T, "物知リノ問題ダ。三問、答エテミナ。当タルゴトニ、100ガルドヤロウ。", ""]])
	var right := 0
	var qs: Array = qz["qs"]
	for i in range(qs.size()):
		var q: Array = qs[i]
		var order: Array = range(q[1].size())
		order.shuffle()
		var shown: Array = order.map(func(k) -> String: return str(q[1][k]))
		var pick: int = await Main.inst.ask("物知りの問題　%d / %d" % [i + 1, qs.size()], q[0], shown)
		if int(order[pick]) == int(q[2]):
			right += 1
			Game.add_gald(100)
			Sfx.play("levelup", 1.3, -6)
			Main.inst.toast("正解！　100 ガルド", "info")
		else:
			Sfx.play("cancel")
			Main.inst.toast("ざんねん……正解は「%s」" % q[1][q[2]], "info")
	if right == qs.size():
		Game.flags[key] = true
		Game.add_item(qz["reward"], 1)
		await _say([[DB.Towns.T, "全問正解。……オ前タチ、ヨク知ッテイルナ。コレヲヤロウ。", ""]])
		Main.inst.toast("%s を手に入れた！" % DB.item(qz["reward"])["name"], "info")
	else:
		await _say([[DB.Towns.T, "%d問正解。全部当タッタラ、ゴホウビヲヤロウ。マタ来イ。" % right, ""]])
	_save_pos()
	Game.save_game()
	locked = false


# 扉：街から建物へ、建物から街へ
func _use_door(tp: Vector2i) -> void:
	locked = true
	Sfx.play("door" if Sfx.has("door") else "confirm")
	if room == "":
		var props: Dictionary = fm["objects"].get("%d,%d" % [tp.x, tp.y], {})
		var rid := str(props.get("door", ""))
		if rid == "" or not fm.get("rooms", {}).has(rid):
			locked = false
			return
		# 戻ったときは扉のそばに立つ
		ppos = _free_near(tp)
		pdir = 0
		_save_pos()
		Game.map["room"] = rid
		Game.map["room_pos"] = []
		Game.map.erase("room_spawn")
	else:
		var props2: Dictionary = fm["objects"].get("%d,%d" % [tp.x, tp.y], {})
		var rid2 := str(props2.get("door", ""))
		var all_rooms: Dictionary = DB.FieldMaps.MAPS.get(Game.floor_num, {}).get("rooms", {})
		if rid2 != "" and all_rooms.has(rid2):
			# 町の中の建物へ（出たら町の同じ扉の前に戻る）
			ppos = _free_near(tp)
			pdir = 0
			_save_pos()
			Game.map["room_back"] = {"room": room, "pos": Game.map["room_pos"]}
			Game.map["room"] = rid2
			Game.map["room_pos"] = []
		elif Game.map.has("room_back"):
			var back: Dictionary = Game.map["room_back"]
			Game.map["room"] = back["room"]
			Game.map["room_pos"] = back["pos"]
			Game.map.erase("room_back")
			Game.map["dir"] = 0
		else:
			Game.map.erase("room")
			Game.map.erase("room_pos")
			Game.map["dir"] = 0
	Main.inst.goto("map", {"after": "door"})


func _mid_story() -> void:
	var fs: Dictionary = DB.Story.FLOORS.get(Game.floor_num, {})
	if bot_mode:
		Game._debug_apply_story(fs.get("mid", ""))
		bot_log.append(["mid", "", "G"])
		return
	locked = true
	moving = false
	if fs.has("mid"):
		await _story(fs["mid"])
	Game.check_skits("story_mid")
	for m in Game.party:
		m["hp"] = max(m["hp"], int(Game.max_hp(m["id"]) * 0.5))
	_save_pos()
	Game.save_game()
	if fm.get("gate", false):
		Main.inst.toast("道が開いた！", "info")
	locked = false


func _start_boss() -> void:
	if locked:
		return
	if bot_mode:
		if bot_log.is_empty() or bot_log[-1][0] != "boss":
			bot_log.append(["boss", boss_obj["id"], "B"])
		return
	locked = true
	moving = false
	_save_pos()
	# ボスの前：SPが残っていて覚えられるノードがあれば、ポッツが呼び止める
	if not Game.flags.get("boss_prep_skip_f%d" % Game.floor_num, false) and OS.get_cmdline_user_args().is_empty():
		var who := -1
		for i in range(Game.party.size()):
			if Game.can_learn_any(Game.party[i]["id"]):
				who = i
				break
		if who >= 0:
			var pick: int = await Main.inst.ask("ポッツ", "警告。この先にボスの反応があります。\nSPが残っていて、覚えられるスキルがあります。まだ準備できますが、進みますか？", ["準備する（スキルツリーへ）", "進む"])
			if pick == 0:
				Sfx.play("confirm")
				Main.inst.goto("menu", {"back": "map", "tab": 3, "cidx": who})
				return
			Game.flags["boss_prep_skip_f%d" % Game.floor_num] = true
	var fs2: Dictionary = DB.Story.FLOORS.get(Game.floor_num, {})
	if fs2.has("boss_pre"):
		await _story(fs2["boss_pre"])
	Game.map["engage"] = boss_obj["id"]
	Main.inst.goto("battle", {"enemies": DB.floor_data(Game.floor_num)["boss"], "kind": "boss"})


func _save_pos() -> void:
	Game.map["dir"] = pdir
	if room != "":
		Game.map["room_pos"] = [ppos.x, ppos.y]
		return
	Game.map["pos"] = [ppos.x, ppos.y]
	var s := ""
	for i in range(fog.size()):
		s += "1" if fog[i] == 1 else "0"
	Game.map["fog"] = s


# ------------------------------------------------------------ 到着時の処理（進行の分岐）
func _arrive() -> void:
	locked = true
	var after: String = params.get("after_battle", "")
	var won: bool = params.get("won", false)
	if after == "story":
		# 物語の戦闘のあと：続きの話、それから層の始まり
		var nxt := str(Game.map.get("story_next", ""))
		Game.map.erase("story_next")
		if nxt != "":
			await _story(nxt)
		Game.full_heal_party()
		await _floor_rest()
	elif after != "":
		if after == "prologue":
			await _prologue_after_battle()
			return
		if after == "boss" and won:
			await _after_boss()
			return
		var eng: String = Game.map.get("engage", "")
		if eng != "":
			for o in objs:
				if o["id"] == eng:
					if won:
						o["done"] = true
						Game.map["done"][eng] = true
					else:
						o["stun"] = 3.0
						# 逃げたら少し離れた場所に戻る
						o["pos"] = o["home"]
			if won:
				objs = objs.filter(func(o) -> bool: return not (o["ch"] in "EL" and o["done"]))
		Game.map["engage"] = ""
		invul = 2.0
		if after == "elite" and won:
			if Game.law_level_up():
				await _law_up()
			else:
				await _elite_reward()
			Game.check_skits("after_elite")
		elif won:
			Game.check_skits("after_battle")
	elif params.get("after", "") != "":
		invul = 1.0
		door_cd = 0.6
		Game.check_skits("after_" + params["after"])
	elif params.get("new_floor", false) or not Game.flags.get("floor_started_%d" % Game.floor_num, false):
		if await _floor_start():
			return
	_save_pos()
	Game.save_game()
	_refresh()
	await _map_tutorials()
	locked = false


# チュートリアルは一度にひとつだけ。残りは次にマップへ戻ったときに出す
func _map_tutorials() -> void:
	if Game.should_tutorial("map"):
		await Main.inst.show_tutorial("map")
	elif Game.party.any(func(m) -> bool: return m["sp"] > 0) and Game.counters.get("battles", 0) >= 2 and Game.should_tutorial("menu"):
		await Main.inst.show_tutorial("menu")
	elif Game.party.size() >= 5 and Game.should_tutorial("formation"):
		await Main.inst.show_tutorial("formation")
	elif not Game.pending_skits.is_empty() and Game.should_tutorial("skit"):
		await Main.inst.show_tutorial("skit")


func _floor_start() -> bool:
	Game.flags["floor_started_%d" % Game.floor_num] = true
	var fs: Dictionary = DB.Story.FLOORS.get(Game.floor_num, {})
	if fs.has("intro") and not Game.flags.get("story_" + fs["intro"], false):
		await _story(fs["intro"])
	# 話の途中で戦う層（第四層のジョン）
	if fs.has("duel") and not Game.flags.get("duel_%d" % Game.floor_num, false):
		Game.flags["duel_%d" % Game.floor_num] = true
		Game.map["story_next"] = fs["duel"]["next"]
		_save_pos()
		Game.save_game()
		Main.inst.goto("battle", {"enemies": fs["duel"]["enemies"], "kind": "story", "no_escape": true, "stop_hp": 0.45})
		return true
	await _floor_rest()
	return false


func _floor_rest() -> void:
	_show_floor_title()
	await get_tree().create_timer(1.6).timeout
	if DB.FloorLaws.DATA.has(Game.floor_num):
		await _law_choice()
	Game.take_floor_snapshot()
	Game.check_skits("floor_start")


func _show_floor_title() -> void:
	var fd: Dictionary = DB.floor_data(Game.floor_num)
	var box = VBoxContainer.new()
	box.position = Vector2(0, 260)
	box.size = Vector2(1280, 160)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	var l1 = UI.outlined(UI.label(fd["name"], 52, Color.WHITE, true), 10)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l1)
	var l2 = UI.outlined(UI.label(fd["sub"], 24, fd["accent"]), 6)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l2)
	box.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.4)
	tw.tween_interval(1.2)
	tw.tween_property(box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(box.queue_free)
	Sfx.play("link", 0.8, -6)


func _story(id: String) -> void:
	var done = [false]
	Main.inst.play_story(id, func() -> void: done[0] = true)
	while not done[0]:
		await get_tree().process_frame


func _after_boss() -> void:
	var fs: Dictionary = DB.Story.FLOORS.get(Game.floor_num, {})
	if fs.has("boss_post"):
		await _story(fs["boss_post"])
	if DB.floor_data(Game.floor_num).get("final", false):
		Main.inst.goto("ending", {})
		return
	var ftitle = "floor%d" % Game.floor_num
	if DB.Titles.DATA.has(ftitle):
		Game.award_title(ftitle, "")
	Game.check_skits("after_boss")
	# 層クリア：エレベーターで次の層へ
	for m in Game.party:
		m["sp"] += 2
	Game.notified.emit("層を踏破！ 全員のSPが2増えた", "info")
	Game.next_floor()
	Game.save_game()
	Main.inst.goto("map", {"new_floor": true})


func _prologue_after_battle() -> void:
	await _story("p3_tragedy")
	await _story("p4_prince")
	await _story("p5_lab")
	await _story("p6_entry")
	Game.flags.erase("nine_absent")
	Game.flags.erase("pots_absent")
	Game.full_heal_party()
	Game.gen_map()
	Main.inst.goto("map", {"new_floor": true})


# ------------------------------------------------------------ 層の理
# 層に入ったとき：この層の理を3つの型から1つ選ぶ。強敵を倒すと段階が上がる
func _law_choice() -> void:
	var fd: Dictionary = DB.FloorLaws.DATA[Game.floor_num]
	if Game.should_tutorial("law"):
		await Main.inst.show_tutorial("law")
	var col: Color = fd["color"]
	var picked = [""]
	var layer = Control.new()
	UI.full(layer)
	add_child(layer)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	UI.full(dim)
	layer.add_child(dim)
	var head = UI.outlined(UI.label("この層の理 ―― %s" % fd["name"], 36, col, true), 8)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.position = Vector2(0, 92)
	head.size = Vector2(1280, 50)
	layer.add_child(head)
	var lore = UI.label(fd["lore"], 20, Color(0.9, 0.88, 0.8))
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lore.position = Vector2(0, 146)
	lore.size = Vector2(1280, 30)
	layer.add_child(lore)
	var sub2 = UI.label("型をひとつ選ぶ。強敵を倒すたびに理が強まる（Lv3まで）", 16, UI.C_DIM)
	sub2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub2.position = Vector2(0, 178)
	sub2.size = Vector2(1280, 26)
	layer.add_child(sub2)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	hb.position = Vector2(110, 226)
	layer.add_child(hb)
	for v in fd["variants"]:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(330, 300)
		btn.text = ""
		var vb = VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.position = Vector2(22, 20)
		vb.size = Vector2(286, 260)
		vb.add_theme_constant_override("separation", 10)
		btn.add_child(vb)
		var nl = UI.outlined(UI.label(v["name"], 30, col, true), 5)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nl)
		var dl = UI.label(v["desc"], 19)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(286, 0)
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(dl)
		var vid: String = v["id"]
		btn.pressed.connect(func() -> void:
			Sfx.play("confirm")
			picked[0] = vid)
		btn.focus_entered.connect(func() -> void: Sfx.play("select"))
		btn.mouse_entered.connect(btn.grab_focus)
		hb.add_child(btn)
	UI.focus_first(hb)
	while picked[0] == "":
		await get_tree().process_frame
	Game.set_floor_law(picked[0], 1)
	Game.notified.emit("理『%s』を宿した" % Game.floor_law_info()["name"], "buff")
	layer.queue_free()


func _law_up() -> void:
	var v: Dictionary = Game.floor_law_info()
	var col: Color = DB.FloorLaws.DATA[int(Game.floor_law["floor"])]["color"]
	var lv: int = int(Game.floor_law["lv"])
	var l = UI.outlined(UI.label("理『%s』が強まった！ Lv%d" % [v["name"], lv], 34, col, true), 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 300)
	l.size = Vector2(1280, 60)
	l.modulate.a = 0.0
	add_child(l)
	Sfx.play("link", 1.2, -4)
	var tw = create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
	await get_tree().create_timer(1.2).timeout


# ------------------------------------------------------------ 理を極めた後の強敵
# ランダムな加護の代わりに、絆ゲージ（解放前は道具）を持ち帰る
func _elite_reward() -> void:
	var msg: String
	if Game.flags.get("ovl_unlocked", false):
		Game.flags["ovl_gauge"] = 100.0
		msg = "強敵を倒した！ OVLゲージが満タンに"
	else:
		Game.add_item("life_bottle", 1)
		msg = "強敵を倒した！ ライフボトルを手に入れた"
	var l = UI.outlined(UI.label(msg, 32, Color(1.0, 0.75, 0.9), true), 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 300)
	l.size = Vector2(1280, 60)
	l.modulate.a = 0.0
	add_child(l)
	Sfx.play("link", 1.4, -4)
	var tw = create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
	await get_tree().create_timer(1.0).timeout


# ------------------------------------------------------------ 画面
func _refresh() -> void:
	_update_skit_btn()


func _on_skit_available(_sid: String) -> void:
	Main.inst.toast("スキットが発生しました！ " + Game.btn("skit"), "skit")
	_update_skit_btn()


func _play_next_skit() -> void:
	if Game.pending_skits.is_empty() or locked:
		return
	var sid: String = Game.pending_skits[0]
	var data: Dictionary = DB.Skits.DATA[sid].duplicate()
	data["mode"] = "skit"
	locked = true
	Main.inst.play_dialogue(data, func() -> void:
		Game.mark_skit_seen(sid)
		_refresh()
		locked = false)


func _open_menu() -> void:
	if locked:
		return
	locked = true
	_save_pos()
	Main.inst.goto("menu", {"back": "map"})


func _unhandled_input(event: InputEvent) -> void:
	if locked or Main.inst.busy:
		return
	if event.is_action_pressed("skit"):
		_play_next_skit()
	elif event.is_action_pressed("menu") or event.is_action_pressed("pause"):
		_open_menu()
	elif event.is_action_pressed("attack") and near.is_empty():
		_swing()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		interact()


# ------------------------------------------------------------ 描画（マップ）
func _load_field_backdrop() -> void:
	var path := "res://assets/field_bg/%s.png" % ftheme
	if not ResourceLoader.exists(path):
		return
	field_backdrop = load(path) as Texture2D
	if field_backdrop == null:
		return
	# 歩ける場所を囲む壁は一列以上残し、奥の壁とマップ外から遠景を見せる。
	# このマスクは描画専用。地形データや当たり判定には使わない。
	backdrop_mask.resize(W * H)
	var candidates := PackedByteArray()
	candidates.resize(W * H)
	var frontier: Array[Vector2i] = []
	for y in range(H):
		for x in range(W):
			var tile := ch(x, y)
			if tile == " " or (tile == "#" and _is_deep_wall(x, y)):
				var index := y * W + x
				candidates[index] = 1
				if ftheme == "grass" or tile == " " or x == 0 or x == W - 1 or y == 0 or y == H - 1:
					backdrop_mask[index] = 1
					frontier.append(Vector2i(x, y))
	# 街の屋根や工房の機械のように閉じた地形は、遠景でくり抜かない。
	var head := 0
	while head < frontier.size():
		var point := frontier[head]
		head += 1
		for delta in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next: Vector2i = point + delta
			if next.x < 0 or next.x >= W or next.y < 0 or next.y >= H:
				continue
			var index := next.y * W + next.x
			if candidates[index] == 1 and backdrop_mask[index] == 0:
				backdrop_mask[index] = 1
				frontier.append(next)


func _is_deep_wall(x: int, y: int) -> bool:
	for yy in range(maxi(0, y - 1), mini(H, y + 2)):
		for xx in range(maxi(0, x - 1), mini(W, x + 2)):
			if not FieldArt.is_wallish(ch(xx, yy)):
				return false
	return true


func _draw_field_backdrop(ci: CanvasItem) -> void:
	var travel := (Vector2(W, H) * TS - VIEW).max(Vector2.ONE)
	var progress := (cam / travel).clamp(Vector2.ZERO, Vector2.ONE)
	var overscan := Vector2(160.0, 90.0)
	var area := VIEW + overscan
	# アスペクト比を保って画面を覆い、地形よりゆっくり動かす。
	var source := field_backdrop.get_size()
	var scale_factor := maxf(area.x / source.x, area.y / source.y)
	var size := source * scale_factor
	var pan := overscan * progress * Vector2(1.0, 0.6)
	var offset := ((size - VIEW - overscan) / 2.0 + pan).round()
	ci.draw_texture_rect(field_backdrop, Rect2(cam - offset, size), false, Color(0.90, 0.94, 0.93))


func _shows_backdrop(x: int, y: int) -> bool:
	return x < 0 or x >= W or y < 0 or y >= H or backdrop_mask[y * W + x] == 1


func _draw_backdrop_ledge(ci: CanvasItem, x: int, y: int) -> void:
	# 地形の縁に側面を描き、手前の地形が遠景より高いことを示す。
	var edge := Vector2(x * TS, (y + 1) * TS)
	var open_left := _shows_backdrop(x - 1, y)
	var open_right := _shows_backdrop(x + 1, y)
	if field_detail != null:
		var edges := int(open_left) + int(open_right) * 2
		_draw_detail_tile(ci, edge, Vector2i(edges + ((x + y) % 2) * 4, 13))
		return
	var left := 8.0 if open_left else 0.0
	var right := 8.0 if open_right else 0.0
	var depth_px := 32.0 + 4.0 * ((x * 7 + y * 3) % 3)
	var face: Color = FieldArt.THEMES[ftheme]["face"]
	UI.poly(ci, PackedVector2Array([
		edge, edge + Vector2(TS, 0), edge + Vector2(TS - right, depth_px - right),
		edge + Vector2(TS - right * 2.0, depth_px), edge + Vector2(left * 2.0, depth_px),
		edge + Vector2(left, depth_px - left)
	]), face.darkened(0.46))
	ci.draw_rect(Rect2(edge, Vector2(TS, 8)), face.darkened(0.24))
	for i in range(3):
		var dx := float(12 + i * 16 + (x + y + i) % 2 * 4)
		ci.draw_rect(Rect2(edge + Vector2(dx, 8), Vector2(8, depth_px - 12 - i * 4)), face.darkened(0.32))
		ci.draw_rect(Rect2(edge + Vector2(dx, 8), Vector2(4, 12)), face.darkened(0.16))


func _detail_neighbors(x: int, y: int, tiles: String) -> int:
	var mask := 0
	if ch(x, y - 1) in tiles:
		mask |= 1
	if ch(x + 1, y) in tiles:
		mask |= 2
	if ch(x, y + 1) in tiles:
		mask |= 4
	if ch(x - 1, y) in tiles:
		mask |= 8
	return mask


func _draw_detail_tile(ci: CanvasItem, origin: Vector2, cell: Vector2i) -> void:
	var size_px := Vector2(DETAIL_CELL, DETAIL_CELL)
	var src := Rect2(Vector2(cell) * size_px, size_px)
	ci.draw_texture_rect_region(field_detail, Rect2(origin, Vector2(TS, TS)), src)


func _is_wide_bridge_south(x: int, y: int) -> bool:
	return ch(x, y) == ":" and ch(x, y - 1) == "=" and ch(x, y + 1) == "~"


func _detail_bridge_cell(x: int, y: int, south: bool) -> Vector2i:
	var bridge_y := y - 1 if south else y
	var sides := int(ch(x - 1, bridge_y) == "=") + int(ch(x + 1, bridge_y) == "=") * 2
	if south:
		return Vector2i(sides + 4, 14)
	return Vector2i(sides, 14 if _is_wide_bridge_south(x, y + 1) else 12)


func _draw_detail_ground(ci: CanvasItem, c: String, x: int, y: int) -> bool:
	if field_detail == null:
		return false
	var cell: Vector2i
	var mark := absi(x * 37 + y * 19 + x * y * 11)
	match c:
		":":
			if _is_wide_bridge_south(x, y):
				cell = _detail_bridge_cell(x, y, true)
			else:
				var road := _detail_neighbors(x, y, ":")
				cell = Vector2i(road % 8, 1 + (road >> 3) + (mark % 2) * 2)
		"#":
			var face := not FieldArt.is_wallish(ch(x, y + 1))
			cell = Vector2i(mark % 4 + (4 if face else 0), 7)
		"~":
			# 橋の下も河川としてつなぎ、陸と接する側だけ浅瀬にする。
			var bank := 15 ^ _detail_neighbors(x, y, "~=")
			var wave := (int(t * 2.0) + x + y) % 2
			cell = Vector2i(bank % 8, 8 + (bank >> 3) + wave * 2)
		"=":
			cell = _detail_bridge_cell(x, y, false)
		",":
			cell = Vector2i(6 + mark % 2, 0)
		_:
			if c not in ".\"To+PECLMNF?BG":
				return false
			cell = Vector2i(mark % 6, 0)
	_draw_detail_tile(ci, Vector2(x, y) * TS, cell)
	return true


func _draw_detail_tree(ci: CanvasItem, x: int, y: int) -> void:
	var variant := absi(x * 17 + y * 11 + x * y * 3) % 4
	var src := Rect2(variant * DETAIL_CELL, 5 * DETAIL_CELL, DETAIL_CELL, DETAIL_CELL * 2)
	var dst := Rect2(x * TS, (y - 1) * TS, TS, TS * 2)
	ci.draw_texture_rect_region(field_detail, dst, src)


func _draw_ground_tiles(ci: CanvasItem, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if field_backdrop != null and _shows_backdrop(x, y):
				continue
			var c := ch(x, y)
			if not _draw_detail_ground(ci, c, x, y):
				FieldArt.draw_ground(ci, ftheme, c, x, y, ch(x, y + 1), ch(x, y - 1), t)


func _draw_world(ci: CanvasItem) -> void:
	if field_backdrop != null:
		_draw_field_backdrop(ci)
	var x0: int = max(0, int(cam.x / TS) - 1)
	var y0: int = max(0, int(cam.y / TS) - 1)
	var x1: int = min(W - 1, int((cam.x + VIEW.x) / TS) + 1)
	var y1: int = min(H - 1, int((cam.y + VIEW.y) / TS) + 2)
	if field_paint != null:
		ci.draw_texture_rect(field_paint, Rect2(Vector2.ZERO, Vector2(W, H) * TS), false)
		if gate_open() and room == "":
			# 開いた門：PCで描いた「開いた門」の切り抜きを重ねる。無い層だけ、門の中を暗い通路として描く
			if gate_patch != null:
				var gp := gate_patch
				var org: Vector2 = GATE_PATCH[Game.floor_num] * (TS / DETAIL_CELL)
				ci.draw_texture_rect(gp, Rect2(org, gp.get_size() * (TS / DETAIL_CELL)), false)
			else:
				for gy in range(H):
					for gx in range(W):
						if ch(gx, gy) == "+":
							ci.draw_rect(Rect2(gx * TS, gy * TS, TS, TS), Color(0.08, 0.06, 0.05, 0.82))
	elif field_backdrop != null:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if ch(x, y) == "#" and not _shows_backdrop(x, y) and _shows_backdrop(x, y + 1):
					_draw_backdrop_ledge(ci, x, y)
	if room != "" and field_paint == null:
		_draw_room_base(ci)
	elif field_paint == null:
		_draw_ground_tiles(ci, x0, y0, x1, y1)
	# 中盤ストーリーの地点
	if not gate_open():
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if ch(x, y) == "G":
					var cc := _tile_center(x, y)
					ci.draw_circle(cc, 20.0 + sin(t * 4.0) * 4.0, Color(1.0, 0.75, 0.9, 0.22))
					ci.draw_arc(cc, 26.0 + sin(t * 4.0) * 4.0, 0, TAU, 24, Color(1.0, 0.8, 0.95, 0.5), 2.0)
	# 入れる建物の扉（近づくと光る）
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if ch(x, y) == "D":
				_draw_door_mark(ci, x, y)
	# 奥から手前の順に、背の高いもの・置物・キャラを描く
	var items: Array = []
	for y in range(y0, min(H - 1, y1 + 2) + 1):
		for x in range(x0, x1 + 1):
			var c2 := ch(x, y)
			if room != "" and field_paint == null:
				if c2 in "ToKZH":
					items.append([y * TS + TS - 6, 0, Vector2i(x, y), c2])
			elif field_paint == null and (c2 == "T" or c2 == "o" or (c2 == "+" and not gate_open())):
				items.append([y * TS + TS - 6, 0, Vector2i(x, y), c2])
	for o in objs:
		var p: Vector2 = o["pos"]
		if p.x < cam.x - 200 or p.x > cam.x + VIEW.x + 200 or p.y < cam.y - 100 or p.y > cam.y + VIEW.y + 260:
			continue
		if o["ch"] == "?" and o["done"]:
			continue
		items.append([p.y, 1, o])
	for tp in room_people:
		items.append([_tile_center(tp.x, tp.y).y + 20, 3, room_people[tp], tp])
	items.append([ppos.y, 2])
	items.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	for it in items:
		match it[1]:
			0:
				var pos: Vector2i = it[2]
				if room != "":
					_draw_furniture(ci, it[3], pos.x, pos.y)
				elif field_detail != null and it[3] == "T":
					_draw_detail_tree(ci, pos.x, pos.y)
				elif field_detail != null and it[3] == "o":
					_draw_detail_tile(ci, Vector2(pos) * TS, Vector2i(4, 12))
				else:
					FieldArt.draw_tall(ci, ftheme, it[3], pos.x, pos.y, t)
			1:
				_draw_obj(ci, it[2])
			3:
				var tp3: Vector2i = it[3]
				var feet := _tile_center(tp3.x, tp3.y) + Vector2(0, 20)
				var face := 0 if feet.y > ppos.y + 40 else (3 if feet.y < ppos.y - 40 else (1 if feet.x > ppos.x else 2))
				FieldArt.walker_outline = true
				FieldArt.draw_walker(ci, "chara_" + it[2], it[2], feet, face, t, false)
				FieldArt.walker_outline = false
				DB.Towns.draw_gifts(ci, it[2], feet + Vector2(0, 8), 1.0 if tp3.x < W / 2 else -1.0, 1.4)
			2:
				var blink: bool = invul > 0.0 and fmod(t, 0.2) < 0.1
				FieldArt.walker_outline = field_paint != null
				FieldArt.draw_walker(ci, "chara_" + Game.leader_id(), Game.leader_id(), ppos, pdir, walk_t, moving, Color(1, 1, 1, 0.45) if blink else Color.WHITE)
				FieldArt.walker_outline = false
				if swing_t > 0.0:
					_draw_swing(ci)
	# 調べられる物の吹き出し
	if not near.is_empty():
		var label := _near_label(near)
		var bp: Vector2 = near["pos"] + Vector2(0, -96 - sin(t * 5.0) * 3.0)
		var txt := "%s %s" % [Game.btn("accept"), label]
		var w := UI.FONT_BOLD.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 24
		ci.draw_rect(Rect2(bp - Vector2(w / 2.0, 18), Vector2(w, 32)), Color(0.05, 0.06, 0.12, 0.9))
		ci.draw_rect(Rect2(bp - Vector2(w / 2.0, 18), Vector2(w, 32)), UI.C_GOLD, false, 2.0)
		ci.draw_string(UI.FONT_BOLD, bp + Vector2(-w / 2.0 + 12, 6), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


# 剣の軌跡：向いている方へ三日月の弧
func _draw_swing(ci: CanvasItem) -> void:
	var k: float = 1.0 - swing_t / SWING_TIME
	var base: float = [PI / 2, PI, 0.0, -PI / 2][pdir]
	var c: Vector2 = ppos + Vector2(0, -36)
	var a0: float = base - 1.2
	var a1: float = a0 + 2.4 * minf(1.0, k * 1.6)
	var col := Color(1.0, 0.97, 0.85, 1.0 - k * 0.8)
	for i in range(3):
		ci.draw_arc(c, 74.0 - i * 9.0, a0, a1, 20, Color(col.r, col.g, col.b, col.a * (1.0 - i * 0.3)), 11.0 - i * 3.0)


func _near_label(o: Dictionary) -> String:
	if o["props"].has("label") and not (o["ch"] == "C"):
		return str(o["props"]["label"])
	match o["ch"]:
		"C":
			return "開ける"
		"M":
			return "買い物"
		"F":
			return "休む" if not o["done"] else "調べる"
		"N":
			return "話す"
		"?":
			return "調べる"
	return "調べる"


func _draw_obj(ci: CanvasItem, o: Dictionary) -> void:
	var p: Vector2 = o["pos"]
	match o["ch"]:
		"E", "L":
			var g: Array = o["props"].get("g", ["slime"])
			var mod := Color(1, 1, 1, 0.5) if o["stun"] > 0.0 and fmod(t, 0.25) < 0.12 else Color.WHITE
			# 追ってくる敵は「！」が残り、気づいていない敵は「…」。背後を取れるかが見て分かる
			var al: float = o["alert"]
			if o["stun"] > 0.0:
				al = 0.0
			elif o["state"] == "chase":
				al = maxf(al, 0.6)
			elif al <= 0.0:
				al = -1.0
			FieldArt.draw_symbol(ci, g[0], p, o["walk"], o["face"], o["ch"] == "L", al, mod)
			if g.size() > 1 and o["ch"] == "E":
				# 群れの数（小さな点）
				for i in range(g.size()):
					ci.draw_circle(p + Vector2(-8 * (g.size() - 1) + i * 16, 14), 4.0, Color(1.0, 0.85, 0.3, 0.85))
		"C":
			FieldArt.draw_chest(ci, p, o["done"], t)
		"F":
			FieldArt.draw_campfire(ci, p, o["done"], t)
		"?":
			FieldArt.draw_event_spot(ci, p, t)
		"M":
			FieldArt.draw_walker(ci, "npc_merchant", "towner", p, 0, t, false)
			ci.draw_rect(Rect2(p + Vector2(-34, -8), Vector2(68, 14)), Color(0.5, 0.3, 0.15))
			ci.draw_string(UI.FONT_BOLD, p + Vector2(-14, -96), "店", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.C_GOLD)
		"N":
			var cid: String = o["props"].get("cid", "towner")
			FieldArt.draw_walker(ci, "npc_" + o["props"].get("sprite", cid), cid, p, 0, t, false)
		"B":
			FieldArt.draw_boss(ci, DB.floor_data(Game.floor_num)["boss"][0], p, t)
		"S":
			_draw_spot(ci, o)


# 見どころの印：まだ見ていない所は色つきで揺れる。見たあとは小さく残す
func _draw_spot(ci: CanvasItem, o: Dictionary) -> void:
	var p: Vector2 = o["pos"]
	var kind := str(o["props"].get("spot", ""))
	var seen := _spot_seen(o)
	var col := Color(1.0, 0.6, 0.85)
	var glyph := "♪"
	if kind == "hangout":
		col = Color(1.0, 0.82, 0.45)
		glyph = "…"
	elif kind == "lore":
		col = Color(0.6, 0.85, 1.0)
		glyph = "？"
	var a := 0.45 if seen else 1.0
	var bob := sin(t * 3.0 + p.x * 0.01) * 4.0
	ci.draw_circle(p + Vector2(0, -4), 24.0 + sin(t * 3.0) * 3.0, Color(col, 0.18 * a))
	ci.draw_arc(p + Vector2(0, -4), 26.0 + sin(t * 3.0) * 3.0, 0, TAU, 24, Color(col, 0.5 * a), 2.0)
	var top := p + Vector2(0, -46 + bob)
	ci.draw_circle(top, 17.0, Color(0.06, 0.05, 0.12, 0.85 * a))
	ci.draw_arc(top, 17.0, 0, TAU, 24, Color(col, a), 2.5)
	var fs := 22
	var gw: float = UI.font_head().get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(UI.font_head(), top + Vector2(-gw / 2.0, 8), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))


func _spot_seen(o: Dictionary) -> bool:
	var p: Dictionary = o["props"]
	match str(p.get("spot", "")):
		"concert":
			return Game.flags.get("concert_%d" % Game.floor_num, false)
		"hangout":
			return Game.flags.get("hang_" + str(p.get("id", "")), false)
		"lore":
			return Game.flags.get("lore_" + str(p.get("id", "")), false)
	return false


# ------------------------------------------------------------ 描画（情報表示）
func _draw_hud(ci: Control) -> void:
	var fd: Dictionary = DB.floor_data(Game.floor_num)
	if _hud_small == null:
		_hud_small = UI.frame("panel_small.png", 12, Vector4.ZERO)
		_hud_bar = UI.frame("bar_frame.png", 6, Vector4.ZERO)
	# 層の名前（藍の帯に明朝の題字）
	var nm: String = fd["name"] if room == "" else str(fm.get("name", fd["name"]))
	var nw: float = UI.font_head().get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	ci.draw_texture_rect(UI.tex("ribbon.png"), Rect2(0, 10, max(380.0, nw + 160.0), 50), false)
	ci.draw_string_outline(UI.font_head(), Vector2(30, 45), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0.02, 0.02, 0.06, 0.9))
	ci.draw_string(UI.font_head(), Vector2(30, 45), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.95, 0.82))
	var info := "%d ガルド" % Game.gald
	if not Game.floor_buffs.is_empty():
		info += "　加護 %d" % Game.floor_buffs.size()
	if not Game.meal.is_empty():
		info += "　料理 あと%d戦" % Game.meal["left"]
	ci.draw_texture_rect(UI.tex("icons/gald.png"), Rect2(26, 64, 24, 24), false)
	ci.draw_string_outline(UI.FONT_BOLD, Vector2(56, 82), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.7))
	ci.draw_string(UI.FONT_BOLD, Vector2(56, 82), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_GOLD)
	var lw: Dictionary = Game.floor_law_info()
	if not lw.is_empty():
		var lc: Color = DB.FloorLaws.DATA[int(Game.floor_law["floor"])]["color"]
		var lt := "理：%s Lv%d" % [lw["name"], int(Game.floor_law["lv"])]
		ci.draw_string_outline(UI.FONT_BOLD, Vector2(30, 108), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.7))
		ci.draw_string(UI.FONT_BOLD, Vector2(30, 108), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, lc)
	# パーティ
	var mem: Array = Game.present_party()
	var y := 720.0 - 18 - mem.size() * 28
	_hud_small.draw(ci.get_canvas_item(), Rect2(10, y - 14, 270, mem.size() * 28 + 22))
	for i in range(mem.size()):
		var m: Dictionary = mem[i]
		var yy := y + i * 28
		ci.draw_string(UI.font_head(), Vector2(24, yy + 16), "%s" % DB.cname(m["id"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DB.ccolor(m["id"]).lightened(0.45))
		ci.draw_string(UI.FONT, Vector2(96, yy + 15), "Lv%d" % m["level"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.C_DIM)
		var r: float = float(m["hp"]) / max(1, Game.max_hp(m["id"]))
		var br := Rect2(140, yy + 3, 126, 14)
		_hud_bar.draw(ci.get_canvas_item(), br)
		var hc: Color = Color(0.35, 0.85, 0.45) if r > 0.5 else (Color(1.0, 0.78, 0.3) if r > 0.25 else Color(1.0, 0.32, 0.3))
		ci.draw_rect(Rect2(br.position + Vector2(4, 4), Vector2((br.size.x - 8) * r, br.size.y - 8)), hc)
	# 小さな地図（通った所だけ見える）
	var mk := 4.0
	var mw := W * mk
	var mh := H * mk
	var mo := Vector2(1280 - mw - 16, 14)
	_hud_small.draw(ci.get_canvas_item(), Rect2(mo - Vector2(10, 10), Vector2(mw + 20, mh + 20)))
	var P: Dictionary = FieldArt.THEMES[ftheme]
	for yy2 in range(H):
		for xx in range(W):
			if fog[yy2 * W + xx] == 0:
				continue
			var c := ch(xx, yy2)
			var col: Color
			if c in "#T ":
				continue
			elif c == "~":
				col = P["water"]
			elif c == "+" and not gate_open():
				col = Color(0.8, 0.5, 0.3)
			else:
				col = Color(0.85, 0.85, 0.8, 0.85)
			ci.draw_rect(Rect2(mo + Vector2(xx, yy2) * mk, Vector2(mk, mk)), col)
	for o in objs:
		var tp: Vector2i = o["tile"]
		if fog[tp.y * W + tp.x] == 0:
			continue
		var oc := Color.TRANSPARENT
		match o["ch"]:
			"C":
				oc = Color(1.0, 0.8, 0.3) if not o["done"] else Color.TRANSPARENT
			"M":
				oc = Color(0.5, 0.9, 1.0)
			"F":
				oc = Color(1.0, 0.5, 0.2) if not o["done"] else Color.TRANSPARENT
			"B":
				oc = Color(1.0, 0.2, 0.2)
			"?":
				oc = Color(0.7, 0.8, 1.0) if not o["done"] else Color.TRANSPARENT
			"N":
				oc = Color(0.6, 1.0, 0.6)
			"S":
				oc = Color(1.0, 0.6, 0.85) if not _spot_seen(o) else Color(0.7, 0.6, 0.7, 0.6)
		if oc.a > 0.0:
			ci.draw_rect(Rect2(mo + Vector2(tp.x, tp.y) * mk - Vector2(1, 1), Vector2(mk + 2, mk + 2)), oc)
	var pp := mo + ppos / TS * mk
	ci.draw_circle(pp, 3.5 + sin(t * 6.0), Color(1.0, 0.3, 0.3))
	# 操作
	if not Game.touch_mode:
		var help := "%s 移動　%s 斬る（先制）　%s 調べる　%s ダッシュ　%s メニュー" % [Game.key("dir") if not Game.pad_mode else Game.key("move"), Game.key("attack"), Game.key("accept"), Game.key("guard"), Game.key("menu")]
		ci.draw_string(UI.FONT, Vector2(1280 - 16 - UI.FONT.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 708), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.75))
	if flash > 0.0:
		ci.draw_rect(Rect2(0, 0, 1280, 720), Color(1, 1, 1, flash * 0.8))
# スキットが見られるときは、右パネルの空いた所に目立つ呼び出しを出す
func _update_skit_btn() -> void:
	if is_instance_valid(skit_btn):
		skit_btn.queue_free()
	skit_btn = null
	var n = Game.pending_skits.size()
	if n == 0:
		return
	var sd: Dictionary = DB.Skits.DATA.get(Game.pending_skits[0], {})
	var b = Button.new()
	var normal = UI.frame("panel_card.png", 20, Vector4.ZERO)
	var hover = UI.frame("panel_card_on.png", 20, Vector4.ZERO)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", hover)
	# タッチ操作のときは右下にボタンが並ぶので、ミニマップの下へ
	b.position = Vector2(916, 176) if Game.touch_mode else Vector2(916, 576)
	b.custom_minimum_size = Vector2(350, 112)
	b.pressed.connect(func() -> void:
		Sfx.play("confirm")
		_play_next_skit())
	add_child(b)
	skit_btn = b
	var hb = HBoxContainer.new()
	hb.position = Vector2(14, 8)
	hb.add_theme_constant_override("separation", 0)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	# 登場する仲間の顔
	var who: Array = []
	for ln in sd.get("lines", []):
		if ln[0] != "" and DB.Characters.DATA.has(ln[0]) and not ln[0] in who:
			who.append(ln[0])
		if who.size() >= 3:
			break
	for cid in who:
		var por = Portrait.new()
		por.custom_minimum_size = Vector2(50, 92)
		por.mouse_filter = Control.MOUSE_FILTER_IGNORE
		por.setup(cid, "smile")
		hb.add_child(por)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(v)
	var head = UI.heading("スキット発生！", 25)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var ttl = UI.label("「%s」" % sd.get("title", "") + ("" if n == 1 else " ほか%d件" % (n - 1)), 16, Color(1.0, 0.85, 0.95))
	ttl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ttl)
	var how = UI.label("", 18, Color.WHITE, true)
	how.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.live_text(how, func() -> String: return Game.btn("skit") + " で見る")
	v.add_child(how)
	# 脈打つように光らせて目を引く
	b.pivot_offset = Vector2(175, 56)
	b.scale = Vector2(0.6, 0.6)
	var pop = b.create_tween()
	pop.tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var glow = b.create_tween().set_loops()
	glow.tween_property(b, "modulate", Color(1.25, 1.15, 1.25), 0.6).set_trans(Tween.TRANS_SINE)
	glow.tween_property(b, "modulate", Color.WHITE, 0.6).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------ 建物の中（絵が無いときの描き方）
const ROOM_WOOD := Color(0.50, 0.33, 0.20)
const ROOM_WOOD_D := Color(0.38, 0.24, 0.14)
const ROOM_WOOD_L := Color(0.62, 0.43, 0.27)
const ROOM_PLASTER := Color(0.86, 0.78, 0.62)
const ROOM_PLASTER_D := Color(0.70, 0.60, 0.45)
const ROOM_TOP := Color(0.14, 0.10, 0.08)


func _room_wall(c: String) -> bool:
	return c in "#WH"


func _draw_room_base(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(-2000, -2000, W * TS + 4000, H * TS + 4000), Color(0.02, 0.02, 0.04))
	for y in range(H):
		for x in range(W):
			var c := ch(x, y)
			var r := Rect2(x * TS, y * TS, TS, TS)
			if _room_wall(c):
				var below := ch(x, y + 1)
				if not _room_wall(below) and y + 1 < H:
					_draw_wall_face(ci, r, c)
				else:
					ci.draw_rect(r, ROOM_TOP)
					if y + 1 < H and _room_wall(below) and not _room_wall(ch(x, y + 2)) and y + 2 < H:
						# 壁の上端の縁
						ci.draw_rect(Rect2(r.position + Vector2(0, TS - 8), Vector2(TS, 8)), Color(0.32, 0.22, 0.15))
				continue
			# 床板（横に長い板を、段ごとに継ぎ目をずらして）
			for k in range(4):
				var py := r.position.y + k * 16
				var shade := ROOM_WOOD if (y * 4 + k) % 2 == 0 else ROOM_WOOD_L.lerp(ROOM_WOOD, 0.5)
				ci.draw_rect(Rect2(r.position.x, py, TS, 16), shade)
				ci.draw_rect(Rect2(r.position.x, py + 14, TS, 2), ROOM_WOOD_D)
				var sx := fmod(float(x * 64 + ((y * 4 + k) * 40) % 64), 64.0)
				ci.draw_rect(Rect2(r.position.x + sx, py, 2, 14), ROOM_WOOD_D)
			if c == "^":
				_draw_rug(ci, x, y)
			elif c == "D":
				# 出口：外の光が差しこむ
				ci.draw_rect(Rect2(r.position + Vector2(8, 0), Vector2(TS - 16, TS)), Color(0.95, 0.85, 0.6, 0.35))
			# 壁ぎわの影
			if _room_wall(ch(x, y - 1)):
				ci.draw_rect(Rect2(r.position, Vector2(TS, 12)), Color(0, 0, 0, 0.28))
			if _room_wall(ch(x - 1, y)):
				ci.draw_rect(Rect2(r.position, Vector2(8, TS)), Color(0, 0, 0, 0.2))
			if _room_wall(ch(x + 1, y)):
				ci.draw_rect(Rect2(r.position + Vector2(TS - 8, 0), Vector2(8, TS)), Color(0, 0, 0, 0.2))
	# 窓から差しこむ光
	for y in range(H):
		for x in range(W):
			if ch(x, y) == "W" and not _room_wall(ch(x, y + 1)):
				var base := Vector2(x * TS, (y + 1) * TS)
				UI.poly(ci, PackedVector2Array([base + Vector2(12, 0), base + Vector2(52, 0), base + Vector2(84, TS * 2.2), base + Vector2(-4, TS * 2.2)]), Color(1.0, 0.92, 0.7, 0.08 + sin(t * 0.8 + x) * 0.015))


func _draw_wall_face(ci: CanvasItem, r: Rect2, c: String) -> void:
	ci.draw_rect(r, ROOM_PLASTER)
	# 梁と腰板
	ci.draw_rect(Rect2(r.position, Vector2(TS, 10)), ROOM_WOOD_D)
	ci.draw_rect(Rect2(r.position + Vector2(0, TS - 22), Vector2(TS, 22)), ROOM_WOOD)
	ci.draw_rect(Rect2(r.position + Vector2(0, TS - 22), Vector2(TS, 3)), ROOM_WOOD_L)
	ci.draw_rect(Rect2(r.position + Vector2(0, TS - 4), Vector2(TS, 4)), ROOM_WOOD_D)
	ci.draw_rect(Rect2(r.position + Vector2(0, 10), Vector2(TS, 3)), ROOM_PLASTER_D)
	if c == "W":
		var wr := Rect2(r.position + Vector2(14, 16), Vector2(36, 24))
		ci.draw_rect(wr.grow(3), ROOM_WOOD_D)
		ci.draw_rect(wr, Color(0.55, 0.75, 0.95))
		ci.draw_rect(Rect2(wr.position, Vector2(wr.size.x, 8)), Color(0.75, 0.88, 1.0))
		ci.draw_rect(Rect2(wr.position + Vector2(wr.size.x / 2 - 1, 0), Vector2(3, wr.size.y)), ROOM_WOOD_D)
		ci.draw_rect(Rect2(wr.position + Vector2(0, wr.size.y / 2 - 1), Vector2(wr.size.x, 3)), ROOM_WOOD_D)
	elif c == "H":
		# 暖炉（石の口と火）
		var hr := Rect2(r.position + Vector2(6, 14), Vector2(52, 46))
		ci.draw_rect(hr, Color(0.45, 0.42, 0.40))
		ci.draw_rect(hr.grow(-6), Color(0.08, 0.05, 0.04))
		for i in range(3):
			var fh := 14.0 + sin(t * 9.0 + i * 2.0) * 5.0
			ci.draw_rect(Rect2(hr.position + Vector2(12 + i * 10, hr.size.y - 8 - fh), Vector2(8, fh)), Color(1.0, 0.55 + i * 0.12, 0.2))
		ci.draw_circle(r.position + Vector2(32, 70), 70.0, Color(1.0, 0.6, 0.25, 0.08 + sin(t * 7.0) * 0.02))


func _draw_rug(ci: CanvasItem, x: int, y: int) -> void:
	var r := Rect2(x * TS, y * TS, TS, TS)
	ci.draw_rect(r, Color(0.55, 0.16, 0.16))
	# 縁取り（敷物の外側の辺だけ）
	var gold := Color(0.95, 0.75, 0.35)
	if ch(x, y - 1) != "^":
		ci.draw_rect(Rect2(r.position + Vector2(0, 4), Vector2(TS, 4)), gold)
	if ch(x, y + 1) != "^":
		ci.draw_rect(Rect2(r.position + Vector2(0, TS - 8), Vector2(TS, 4)), gold)
	if ch(x - 1, y) != "^":
		ci.draw_rect(Rect2(r.position + Vector2(4, 0), Vector2(4, TS)), gold)
	if ch(x + 1, y) != "^":
		ci.draw_rect(Rect2(r.position + Vector2(TS - 8, 0), Vector2(4, TS)), gold)
	if (x + y) % 2 == 0:
		var c := r.get_center()
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, 0), c + Vector2(0, 10), c + Vector2(-10, 0)]), Color(0.85, 0.55, 0.3, 0.8))


func _draw_furniture(ci: CanvasItem, c: String, x: int, y: int) -> void:
	var p := Vector2(x * TS, y * TS)
	match c:
		"T":
			# 本棚（壁ぎわでは壁の前に立つ）
			var h := 96.0
			var top := p + Vector2(4, TS - h)
			ci.draw_rect(Rect2(top, Vector2(TS - 8, h)), ROOM_WOOD_D)
			ci.draw_rect(Rect2(top + Vector2(4, 4), Vector2(TS - 16, h - 8)), Color(0.22, 0.14, 0.09))
			var cols := [Color(0.7, 0.2, 0.2), Color(0.2, 0.4, 0.7), Color(0.3, 0.6, 0.3), Color(0.8, 0.65, 0.3), Color(0.5, 0.3, 0.6)]
			for sh in range(3):
				var sy := top.y + 8 + sh * 28
				var bx := top.x + 6
				var i := (x * 3 + sh * 5 + y) % 5
				while bx < top.x + TS - 16:
					var bw := 5.0 + float((i * 7) % 4)
					ci.draw_rect(Rect2(bx, sy + float(i % 3) * 2, bw, 20 - float(i % 3) * 2), cols[i % 5])
					bx += bw + 1
					i += 1
				ci.draw_rect(Rect2(top.x + 4, sy + 20, TS - 16, 4), ROOM_WOOD)
		"o":
			# 机（隣り合う机はつなげて一つに見せる）
			var l := ch(x - 1, y) == "o"
			var rr := ch(x + 1, y) == "o"
			var u := ch(x, y - 1) == "o"
			var dn := ch(x, y + 1) == "o"
			var tr := Rect2(p + Vector2(0 if l else 6, 10 if not u else 0), Vector2(TS - (0 if l else 6) - (0 if rr else 6), TS - (10 if not u else 0) - (18 if not dn else 0)))
			ci.draw_rect(tr, ROOM_WOOD_L)
			if not dn:
				ci.draw_rect(Rect2(tr.position + Vector2(0, tr.size.y), Vector2(tr.size.x, 8)), ROOM_WOOD_D)
				if not l:
					ci.draw_rect(Rect2(p + Vector2(10, TS - 10), Vector2(6, 10)), ROOM_WOOD_D)
				if not rr:
					ci.draw_rect(Rect2(p + Vector2(TS - 16, TS - 10), Vector2(6, 10)), ROOM_WOOD_D)
			if (x + y) % 3 == 0:
				ci.draw_rect(Rect2(p + Vector2(22, 20), Vector2(14, 10)), Color(0.9, 0.9, 0.85))
				ci.draw_rect(Rect2(p + Vector2(24, 16), Vector2(10, 6)), Color(0.85, 0.5, 0.25))
			elif (x + y) % 3 == 1:
				ci.draw_rect(Rect2(p + Vector2(30, 18), Vector2(8, 12)), Color(0.4, 0.7, 0.9, 0.9))
		"K":
			# カウンター
			ci.draw_rect(Rect2(p + Vector2(0, 8), Vector2(TS, TS - 16)), ROOM_WOOD)
			ci.draw_rect(Rect2(p + Vector2(0, 8), Vector2(TS, 12)), ROOM_WOOD_L)
			ci.draw_rect(Rect2(p + Vector2(0, TS - 10), Vector2(TS, 6)), ROOM_WOOD_D)
			if x % 3 == 0:
				ci.draw_rect(Rect2(p + Vector2(18, 0), Vector2(12, 14)), Color(0.75, 0.55, 0.35))
				ci.draw_rect(Rect2(p + Vector2(20, -4), Vector2(8, 6)), Color(0.6, 0.85, 0.5))
		"Z":
			# ベッド（2×2マス。上の段は頭板と枕、下の段は掛け布と足板）
			var upper := ch(x, y + 1) == "Z"
			var left := ch(x + 1, y) == "Z"
			var bx0 := p.x + (8.0 if left else 0.0)
			var bw2 := TS - 8.0
			if upper:
				ci.draw_rect(Rect2(bx0, p.y + 2, bw2, 14), ROOM_WOOD_D)
				ci.draw_rect(Rect2(bx0 + 4, p.y + 16, bw2 - 8, TS - 16), Color(0.93, 0.92, 0.88))
				ci.draw_rect(Rect2(bx0 + (10.0 if left else 2.0), p.y + 20, bw2 - 12, 16), Color(1, 1, 1))
				ci.draw_rect(Rect2(bx0 + (10.0 if left else 2.0), p.y + 34, bw2 - 12, 2), Color(0.8, 0.8, 0.78))
				ci.draw_rect(Rect2(bx0 + 4, p.y + 46, bw2 - 8, TS - 46), Color(0.36, 0.48, 0.78))
				ci.draw_rect(Rect2(bx0 + 4, p.y + 44, bw2 - 8, 6), Color(0.92, 0.92, 0.96))
			else:
				ci.draw_rect(Rect2(bx0 + 4, p.y, bw2 - 8, TS - 18), Color(0.36, 0.48, 0.78))
				ci.draw_rect(Rect2(bx0 + 4, p.y + 18, bw2 - 8, 3), Color(0.28, 0.38, 0.65))
				ci.draw_rect(Rect2(bx0, p.y + TS - 18, bw2, 12), ROOM_WOOD_D)
				ci.draw_rect(Rect2(bx0, p.y + TS - 18, bw2, 3), ROOM_WOOD_L)
			# 外側の枠
			ci.draw_rect(Rect2(bx0, p.y + (2.0 if upper else 0.0), 4, TS - (2.0 if upper else 6.0)), ROOM_WOOD_D)
			ci.draw_rect(Rect2(bx0 + bw2 - 4, p.y + (2.0 if upper else 0.0), 4, TS - (2.0 if upper else 6.0)), ROOM_WOOD_D)
		"H":
			pass


func _draw_door_mark(ci: CanvasItem, x: int, y: int) -> void:
	var c := _tile_center(x, y)
	var d := ppos.distance_to(c)
	if room == "" or room == "town":
		# 街：扉の上に、入れる印（縁取りした金の菱形）。近づくと「入る」と出る
		var a: float = clamp(1.0 - (d - 160.0) / 360.0, 0.35, 1.0)
		var bob := sin(t * 3.0) * 4.0
		var top := c + Vector2(0, -60 + bob)
		ci.draw_circle(c + Vector2(0, 6), 28.0 + sin(t * 3.0) * 3.0, Color(1.0, 0.85, 0.45, 0.22 * a))
		var dia := func(r: float) -> PackedVector2Array:
			return PackedVector2Array([top + Vector2(0, -r), top + Vector2(r * 0.8, 0), top + Vector2(0, r), top + Vector2(-r * 0.8, 0)])
		ci.draw_colored_polygon(dia.call(17.0), Color(0.1, 0.06, 0.15, 0.85 * a))
		ci.draw_colored_polygon(dia.call(13.0), Color(1.0, 0.82, 0.35, a))
		ci.draw_colored_polygon(dia.call(6.0), Color(1, 1, 0.92, a))
		if d < 150.0:
			var lb := "入る"
			if room == "town":
				lb = "入る" if fm["objects"].get("%d,%d" % [x, y], {}).has("door") else "外へ"
			elif str(fm["objects"].get("%d,%d" % [x, y], {}).get("door", "")) == "town":
				lb = "町へ"
			ci.draw_string_outline(UI.font_head(), top + Vector2(-20, -24), lb, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.8))
			ci.draw_string(UI.font_head(), top + Vector2(-20, -24), lb, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_GOLD_HI)
	else:
		# 部屋：出口の矢印
		var a2: float = clamp(1.0 - (d - 80.0) / 260.0, 0.3, 1.0)
		var tip := c + Vector2(0, 22 + sin(t * 4.0) * 4.0)
		ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-14, -14), tip + Vector2(-6, -14), tip + Vector2(-6, -28), tip + Vector2(6, -28), tip + Vector2(6, -14), tip + Vector2(14, -14)]), Color(1.0, 0.9, 0.55, 0.85 * a2))
