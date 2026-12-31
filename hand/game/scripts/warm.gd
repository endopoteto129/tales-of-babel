# 絵の部品(シェーダー)の先読み。ブラウザでは、初めて使う瞬間に0.1〜0.4秒止まるので、読み込み中の幕の下で全部を一度描いておく。
# 使い終わった材質が消えると、次に使う時にまた作り直して止まるため、ここで1つずつ持ち続ける。
# 効果の材質を増やした時は S か M に足す(足りない物は、初めて出た時に一瞬止まる)
class_name Warm
extends RefCounted

const S := ["additive", "aura", "char_eye", "char_face", "char_face_fx", "char_face_ink", "char_face_line", "char_ink", "char_toon", "dome", "fireball", "flame", "flash_overlay", "foe_ink", "foe_toon", "fx_graphic",
	"ghost_rim", "hand_body", "hand_ink", "ovl_back", "shard", "telegraph"]
const UI := ["cutin", "ui_slant", "ui_circle", "wipe"]
const M := [
	{"billboard_mode": 3, "disable_fog": true, "distance_fade_mode": 2, "shading_mode": 0},
	{"billboard_mode": 3, "shading_mode": 0},
	{"blend_mode": 1, "cull_mode": 2, "disable_fog": true, "shading_mode": 0, "transparency": 1, "vertex_color_use_as_albedo": true},
	{"blend_mode": 1, "shading_mode": 0, "transparency": 1},
	{"cull_mode": 1, "grow": true, "shading_mode": 0},
	{"cull_mode": 2, "disable_fog": true, "no_depth_test": true, "shading_mode": 0},
	{"cull_mode": 2, "disable_fog": true, "shading_mode": 0, "transparency": 1, "vertex_color_is_srgb": true, "vertex_color_use_as_albedo": true},
	{"cull_mode": 2, "disable_fog": true, "shading_mode": 0, "vertex_color_is_srgb": true, "vertex_color_use_as_albedo": true},
	{"cull_mode": 2, "disable_fog": true, "shading_mode": 0, "vertex_color_use_as_albedo": true},
	{"cull_mode": 2, "disable_fog": true, "shading_mode": 0},
	{"cull_mode": 2, "distance_fade_mode": 2, "shading_mode": 0, "vertex_color_use_as_albedo": true},
	{"cull_mode": 2, "shading_mode": 0, "transparency": 1},
	{"cull_mode": 2, "shading_mode": 0, "vertex_color_is_srgb": true, "vertex_color_use_as_albedo": true},
	{"cull_mode": 2, "shading_mode": 0},
	{"cull_mode": 2},
	{"diffuse_mode": 3, "specular_mode": 2, "vertex_color_is_srgb": true, "vertex_color_use_as_albedo": true},
	{"diffuse_mode": 3, "specular_mode": 2},
	{"diffuse_mode": 3, "vertex_color_is_srgb": true, "vertex_color_use_as_albedo": true},
	{"disable_fog": true, "shading_mode": 0, "transparency": 1},
	{"disable_fog": true, "shading_mode": 0},
	{"emission_enabled": true},
	{"shading_mode": 0, "transparency": 1, "vertex_color_use_as_albedo": true},
	{"shading_mode": 0, "transparency": 1},
	{"shading_mode": 0},
	{"vertex_color_use_as_albedo": true},
]
static var _keep: Array = []

# 幕が閉じている間に呼ぶ。cam の前に小さな板を並べ、数コマに分けて描く
static func run(host: Node, cam: Camera3D) -> void:
	var first := _keep.is_empty()
	if first:
		for n in S: var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); _keep.append(m)
		for o: Dictionary in M:
			var m := StandardMaterial3D.new()
			for k in o: m.set(k, o[k])
			_keep.append(m)
	var tree := host.get_tree(); var root := Node3D.new(); cam.add_child(root); root.position = Vector3(0, 0, -2.0)
	var lamp := OmniLight3D.new(); lamp.light_energy = 0.01; lamp.omni_range = 40.0; lamp.visible = false; root.add_child(lamp)   # 灯りが加わった時の描き方も用意する
	var ui := CanvasLayer.new(); ui.layer = -1; host.add_child(ui)
	if first:
		for n in UI:
			var c := TextureRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n); _keep.append(m)
			c.texture = preload("res://assets/ui/boot.png"); c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.material = m; c.size = Vector2(4, 4); ui.add_child(c)
		for z in [50, 60, 64, 72]:   # ダメージの数字と札の文字
			var l := Label3D.new(); l.text = "0123456789"; l.font_size = z; l.outline_size = 16; l.font = UiKit.num_font(); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.pixel_size = 0.0001; root.add_child(l)
		var q := QuadMesh.new(); q.size = Vector2.ONE * 0.02
		for i in _keep.size() - UI.size():
			var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = _keep[i]; root.add_child(mi)
			mi.position = Vector3((i % 10 - 5) * 0.03, (i / 10 - 2) * 0.03, 0)
			if i % 3 == 2: await tree.process_frame   # 一度に作ると長く固まるので、少しずつ
	for on in [false, true, false]:
		lamp.visible = on
		for i in 2: await tree.process_frame
	root.queue_free(); ui.queue_free()
