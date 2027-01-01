# 戦う時の魔導書。ふだんは閉じて左手に持ち、魔法の動き(@cast…)の間だけ手のひらの上で開く
class_name BookProp
extends Node3D

var body: Body
var shut: MeshInstance3D
var page: SpellBook
var _k := 0.0

func setup(b: Body) -> BookProp:
	body = b; name = "BookProp"
	shut = Humanoid.book_mesh("lilica_book_shut"); add_child(shut)
	shut.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0.0, 0.15, 0.0))
	page = SpellBook.new(); page.letters = 1.0; page.hand = b.hand_l; page.face = b; add_child(page); page.visible = false
	return self

func _process(d: float) -> void:
	if not is_visible_in_tree(): return
	var on: bool = body.clip.begins_with("@cast")
	_k = move_toward(_k, 1.0 if on else 0.0, d * 7.0)
	page.visible = _k > 0.02; shut.visible = not page.visible
	if page.visible and body.hum: page.look = body.hum.head_at(); page.grow = lerpf(0.35, 1.0, smoothstep(0.0, 1.0, _k))
