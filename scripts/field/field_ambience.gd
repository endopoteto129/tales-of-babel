# フィールドの空気感：灯りの光のにじみ（加算）、層ごとに舞う粒子、画面のふちの暗がり。
# 一枚絵の層だけで使う。map.gd が view の上・HUD の下に置き、毎フレーム cam を渡す。
class_name FieldAmbience
extends Node2D

# 層ごとの設定: 粒子の色・数・動き、光の強さ、ふちの暗さ
const THEMES := {
	1: {"kind": "pollen", "col": Color(1.0, 0.98, 0.7), "n": 26, "glow": 0.55, "vig": 0.28},
	2: {"kind": "wisp", "col": Color(0.85, 0.6, 1.0), "n": 30, "glow": 0.75, "vig": 0.42},
	3: {"kind": "firefly", "col": Color(0.85, 1.0, 0.45), "n": 42, "glow": 0.95, "vig": 0.5},
	4: {"kind": "dust", "col": Color(1.0, 0.88, 0.6), "n": 34, "glow": 0.6, "vig": 0.3},
	5: {"kind": "mote", "col": Color(0.6, 0.85, 1.0), "n": 36, "glow": 0.85, "vig": 0.45},
	6: {"kind": "ember", "col": Color(1.0, 0.6, 0.2), "n": 40, "glow": 0.9, "vig": 0.45},
	7: {"kind": "snow", "col": Color(1.0, 1.0, 1.0), "n": 46, "glow": 0.7, "vig": 0.35},
}
const PX := 2.0  # 粒子もドットの大きさ（2px）にそろえる

var glow_tex: Texture2D
var world_size := Vector2.ZERO
var view_size := Vector2(1280, 720)
var cam := Vector2.ZERO
var cfg: Dictionary
var t := 0.0
var parts: Array = []
var glow_layer: Node2D
var vignette: TextureRect


func setup(floor_num: int, world: Vector2, view: Vector2) -> void:
	cfg = THEMES.get(floor_num, THEMES[1])
	world_size = world
	view_size = view
	var p := "res://assets/field_paint/f%d_glow.png" % floor_num
	if ResourceLoader.exists(p):
		glow_tex = load(p)
	for i in range(int(cfg["n"])):
		parts.append(_spawn(true))


func _ready() -> void:
	# 光のにじみ（加算合成）
	glow_layer = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = mat
	glow_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow_layer.draw.connect(_draw_glow)
	add_child(glow_layer)
	# 画面のふち（毎フレーム cam の位置に置いて、画面に固定して見せる）
	vignette = TextureRect.new()
	vignette.texture = _vignette_tex()
	vignette.size = view_size
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate = Color(1, 1, 1, float(cfg.get("vig", 0.35)))
	add_child(vignette)


func _vignette_tex() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.02, 0.0, 0.06, 1))
	g.add_point(0.55, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.08, 1.08)
	gt.width = 256
	gt.height = 144
	return gt


func _spawn(anywhere: bool) -> Dictionary:
	var p := cam + Vector2(randf() * view_size.x, randf() * view_size.y)
	var kind: String = cfg["kind"]
	if not anywhere:
		match kind:
			"ember":
				p.y = cam.y + view_size.y + 8
			"snow":
				p.y = cam.y - 8
	return {"p": p, "ph": randf() * TAU, "sp": randf_range(0.6, 1.4), "life": randf_range(4.0, 9.0), "age": 0.0 if not anywhere else randf() * 4.0,
		"big": randf() < 0.25}


func step(delta: float, new_cam: Vector2) -> void:
	t += delta
	cam = new_cam
	vignette.position = cam
	var kind: String = cfg["kind"]
	for i in range(parts.size()):
		var q: Dictionary = parts[i]
		q["age"] += delta
		var sp: float = q["sp"]
		var ph: float = q["ph"]
		var v := Vector2.ZERO
		match kind:
			"firefly", "wisp", "mote":
				v = Vector2(sin(t * 0.9 * sp + ph) * 18.0, cos(t * 0.7 * sp + ph * 1.3) * 12.0 - 4.0)
			"pollen", "dust":
				v = Vector2(14.0 * sp + sin(t + ph) * 8.0, sin(t * 1.3 + ph) * 6.0)
			"ember":
				v = Vector2(sin(t * 2.0 + ph) * 14.0, -38.0 * sp)
			"snow":
				v = Vector2(sin(t * 0.8 + ph) * 16.0 - 6.0, 30.0 * sp)
		q["p"] += v * delta
		var p: Vector2 = q["p"]
		var out := p.x < cam.x - 40 or p.x > cam.x + view_size.x + 40 or p.y < cam.y - 40 or p.y > cam.y + view_size.y + 40
		if out or q["age"] > q["life"]:
			parts[i] = _spawn(not (out and kind in ["ember", "snow"]))
			parts[i]["age"] = 0.0
	queue_redraw()
	glow_layer.queue_redraw()


func _draw() -> void:
	var kind: String = cfg["kind"]
	var base: Color = cfg["col"]
	for q in parts:
		var life: float = q["life"]
		var age: float = q["age"]
		var fade: float = clamp(min(age, life - age) / 1.0, 0.0, 1.0)
		var a := fade
		if kind == "firefly":
			a *= 0.35 + 0.65 * max(0.0, sin(t * 2.6 * float(q["sp"]) + float(q["ph"])))
		elif kind in ["dust", "pollen"]:
			a *= 0.55
		var s := PX * (2.0 if q["big"] else 1.0)
		var p: Vector2 = (q["p"] as Vector2 / PX).floor() * PX
		if kind in ["firefly", "wisp", "ember", "mote"]:
			draw_rect(Rect2(p - Vector2(s, s) * 1.5, Vector2(s, s) * 4.0), Color(base, a * 0.18))
		draw_rect(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), Color(base, a * 0.9))


func _draw_glow() -> void:
	if glow_tex == null:
		return
	var flick := 0.92 + sin(t * 3.1) * 0.04 + sin(t * 7.3) * 0.03
	var k: float = float(cfg.get("glow", 0.7)) * flick
	glow_layer.draw_texture_rect(glow_tex, Rect2(Vector2.ZERO, world_size), false, Color(k, k, k, 1.0))
