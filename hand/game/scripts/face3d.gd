class_name Face3D
extends BoneAttachment3D
# 土台のある顔。まぶた・眉・口を本当に動かす。humanoid.gd から表情の番号と口の番号を受け取る
const E := {   # 表情の番号（Humanoid.EXPR）-> 目と眉
	0: {}, 1: {"blink": 1.0}, 2: {"eangry": 1.0, "bangry": 1.0, "wide": 0.25}, 3: {"esad": 0.40, "bsad": 1.0, "bup": 0.25},
	4: {"blink": 0.16, "bfun": 0.3, "bsad": 0.38, "bup": 0.35}, 5: {}, 6: {"wide": 1.0, "bup": 1.0}, 7: {"blink": 0.20, "bfun": 0.7, "bangry": 0.25},
}
const M := {   # 口の番号 -> 口の形
	0: {"smile": 0.45}, 1: {"smile": 0.45}, 2: {"a": 0.75, "mangry": 0.3}, 3: {"i": 0.8, "msad": 0.4}, 4: {"smile": 1.0, "a": 0.38},
	5: {"a": 0.45, "smile": 0.2}, 6: {"o": 0.6}, 7: {"smile": 1.0, "grin": 0.12},
}
const REST := {   # 人物ごとの、ふだんの顔つき（表情 0 と 5 に足す）と眉の濃さ・髪越しの見え方
	"ren": {"face": {}, "mouth": {}, "brow": 0.95, "lift": 0.012, "gain": 0.69,
		"E": {2: {"xangry": 1.0}, 3: {"esad": 0.75, "xcry": 0.12, "bsad": 0.85, "bup": 0.2}, 4: {"xsmile": 1.0}, 6: {"wide": 1.0, "bup": 1.0}, 7: {"blink": 0.12, "xsmile": 0.6},
			8: {"xangry": 1.0}, 9: {"xcry": 1.0, "f_blush": 1.0, "f_tear": 1.0}, 10: {"xangry": 1.0}, 11: {"xangry": 1.0}},
		"T": {   # 口：表情 -> 黙っている時(shut)、話す時の大小(a,b)、声を張る時の大小(A,B)。形は設定画からなぞったもの
			0: {"shut": {}, "a": {"a": 0.8}, "b": {"e": 0.8}, "A": {"a": 1.0}, "B": {"e": 1.0}},
			2: {"shut": {"msad": 0.6}, "a": {"mangry": 0.85}, "b": {"mangry": 0.5}, "A": {"roar": 0.7}, "B": {"mangry": 1.0}},
			3: {"shut": {"msad": 0.85}, "a": {"mangry": 0.7}, "b": {"msad": 0.5, "e": 0.4}, "A": {"cry": 0.9}, "B": {"mangry": 0.8}},
			4: {"shut": {"smile": 1.0}, "a": {"grin": 0.9}, "b": {"smile": 0.5, "e": 0.5}, "A": {"grin": 1.0}, "B": {"grin": 0.6}},
			6: {"shut": {"o": 0.7}, "a": {"a": 0.8}, "b": {"o": 0.8}, "A": {"a": 1.0}, "B": {"o": 1.0}},
			7: {"shut": {"smile": 0.8}, "a": {"grin": 0.7}, "b": {"smile": 0.5, "e": 0.4}, "A": {"grin": 1.0}, "B": {"grin": 0.5}},
			8: {"shut": {"roar": 1.0}, "a": {"roar": 0.8}, "b": {"mangry": 1.0}, "A": {"roar": 1.0}, "B": {"roar": 0.8}},
			9: {"shut": {"cry": 1.0}, "a": {"cry": 1.0}, "b": {"cry": 0.6}, "A": {"cry": 1.0}, "B": {"cry": 0.75}},
			10: {"shut": {"shout": 1.0}, "a": {"shout": 1.0}, "b": {"shout": 0.85}, "A": {"shout": 1.0}, "B": {"shout": 0.9}},
			11: {"shut": {"shoutl": 1.0}, "a": {"shoutl": 1.0}, "b": {"shoutl": 0.85}, "A": {"shoutl": 1.0}, "B": {"shoutl": 0.9}}}},
	"lilica": {"face": {}, "mouth": {}, "brow": 1.0, "lift": 0.012, "gain": 0.69, "iris_at": Vector4(43.5, 94.2, 12.8, 17.0),
		"E": {2: {"eangry": 1.0, "bangry": 1.0}, 3: {"esad": 0.6, "bsad": 1.0, "bup": 0.25}, 4: {"blink": 0.14, "bup": 0.25}, 6: {"xshock": 1.0, "f_blush": 1.0, "f_tear": 1.0}, 7: {"xsmug": 1.0},
			8: {"eangry": 1.0, "bangry": 1.0}, 9: {"esad": 1.0, "bsad": 1.0}, 12: {"blink": 1.0, "xchant": 1.0}},
		"IK": {6: Vector2(0.70, 0.88), 7: Vector2(0.82, 0.90)},
		"T": {
			0: {"shut": {"smile": 0.35}, "a": {"a": 0.8}, "b": {"e": 0.8}, "A": {"a": 1.0}, "B": {"e": 1.0}},
			2: {"shut": {"msad": 0.7}, "a": {"mangry": 0.85}, "b": {"mangry": 0.5}, "A": {"mangry": 1.0}, "B": {"a": 1.0}},
			3: {"shut": {"msad": 0.85}, "a": {"mangry": 0.6}, "b": {"msad": 0.5, "e": 0.4}, "A": {"mangry": 0.9}, "B": {"msad": 0.5, "e": 0.5}},
			4: {"shut": {"smile": 1.0}, "a": {"grin": 0.9}, "b": {"smile": 0.5, "e": 0.5}, "A": {"grin": 1.0}, "B": {"grin": 0.6}},
			6: {"shut": {"shock": 1.0}, "a": {"shock": 1.0}, "b": {"shock": 0.75}, "A": {"shock": 1.0}, "B": {"shock": 0.85}},
			7: {"shut": {"smug": 1.0}, "a": {"grin": 0.7}, "b": {"smile": 0.5, "e": 0.4}, "A": {"grin": 1.0}, "B": {"grin": 0.5}},
			12: {"shut": {"chant": 0.35}, "a": {"chant": 1.0}, "b": {"chant": 0.6}, "A": {"chant": 1.0}, "B": {"chant": 0.7}}}},
	"raiga": {"face": {"eangry": 0.25, "bangry": 0.45}, "mouth": {"msad": 0.10}, "brow": 0.95, "lift": 0.012},
	"john": {"face": {"eangry": 0.15, "bangry": 0.3}, "mouth": {"smile": 0.7}, "brow": 0.95, "lift": 0.006},
	"angie": {"face": {"eangry": 0.2, "bangry": 0.25}, "mouth": {}, "brow": 0.85, "lift": 0.03},
	"sona": {"face": {}, "mouth": {"smile": 0.4}, "brow": 0.8, "lift": 0.04},
	"bram": {"face": {"bsad": 0.3}, "mouth": {"smile": 0.9}, "brow": 0.95, "lift": 0.006},
	"sierra": {"face": {"bup": 0.2}, "mouth": {"smile": 0.6}, "brow": 0.85, "lift": 0.04},
	"oldo": {"face": {"eangry": 0.2, "bangry": 0.3}, "mouth": {}, "brow": 1.0, "lift": 0.006},
	"elder": {"face": {"bsad": 0.35, "blink": 0.25}, "mouth": {}, "brow": 1.0, "lift": 0.02},
	"mina": {"face": {"bup": 0.35, "wide": 0.25}, "mouth": {"smile": 0.9}, "brow": 0.85, "lift": 0.04,
		"joy": {"wide": 0.45, "bup": 0.75, "bsad": 0.45}, "grin": {"smile": 1.0, "a": 0.62}},   # 子どもは目を大きく開けて笑う
}
const ALIAS := {"raiga": "ren", "lilica": "angie", "bram": "bram", "sierra": "sierra"}
# 村人は顔の形を仲間と共用し、絵だけ替える（配信の容量を抑える）。[形の持ち主, 頭の大きさ]
const SHARE := {"oldo": ["bram", 1.0], "elder": ["bram", 1.0], "mina": ["sierra", 1.42]}
const PARTS := {"skin": 0, "mouth": 1, "white": 2, "iris": 3, "line": 4, "lash": 4, "high": 5, "brow": 6, "eyeL": 7, "eyeR": 7, "fx": 8}
var mi: MeshInstance3D
var rest := {}
var _w := {}
var _blend := {}
var _fx: ShaderMaterial
var _eyes: Array = []
var _ik := Vector2.ONE

static func has_shape(path: String) -> bool:
	return FileAccess.file_exists(path + "_face.bin")

# 顔の形(_face.bin)を組み立てる。表情は「動く頂点だけ」を持つので、元の glb の約1/10の大きさ
# 作り方: hand/art_src/models/pack_faces.py
static var _shapes := {}
# 子どもの顔: 大人の顔の形を、目を大きく、鼻と口を小さく近く、あごを短く丸くゆがめる。まぶたや口の動きにも同じ形をかける
static func _child(p: Vector3) -> Vector3:
	var o := p
	for s in [-1.0, 1.0]:
		var c := Vector2(0.038 * s, 0.093)
		var d := Vector2(p.x, p.y) - c
		var w := 1.0 - smoothstep(0.020, 0.058, Vector2(d.x * 0.85, d.y).length())
		w *= smoothstep(0.0, 0.022, p.x * s)   # 鼻すじで左右がつながるように
		o.x += d.x * 0.14 * w; o.y += d.y * 0.46 * w
	if p.y < 0.082:
		o.y += (0.082 - p.y) * 0.15
		o.x *= 1.0 + 0.10 * smoothstep(0.075, 0.02, p.y) * smoothstep(0.012, 0.045, absf(p.x))
	o.z -= 0.005 * exp(-(p.x * p.x + (p.y - 0.062) * (p.y - 0.062)) / 0.00022)
	return o

# 老人の顔: まぶたが下がって目が細く、頬がこけ、鼻が長い
static func _old(p: Vector3) -> Vector3:
	var o := p
	for s in [-1.0, 1.0]:
		var d := Vector2(p.x - 0.038 * s, p.y - 0.090)
		var w := (1.0 - smoothstep(0.018, 0.050, Vector2(d.x * 0.85, d.y).length())) * smoothstep(0.0, 0.022, p.x * s)
		o.y += (-d.y * 0.34 - maxf(d.x * s, 0.0) * 0.16) * w
		o.x -= d.x * 0.08 * w
	o.x *= 1.0 - 0.07 * smoothstep(0.030, 0.050, absf(p.x)) * exp(-pow((p.y - 0.052) / 0.020, 2.0))
	o.y -= 0.005 * exp(-(p.x * p.x + (p.y - 0.066) * (p.y - 0.066)) / 0.00020)
	return o

static func shape(path: String, warp := "") -> ArrayMesh:
	var key := path + warp; var f_ := _child if warp == "mina" else _old
	if _shapes.has(key): return _shapes[key]
	var f := FileAccess.open(path, FileAccess.READ)
	var raw_len := f.get_32()
	var d: Dictionary = bytes_to_var(f.get_buffer(f.get_length() - 4).decompress(raw_len, FileAccess.COMPRESSION_DEFLATE))
	var am := ArrayMesh.new()
	am.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for n: String in d.names: am.add_blend_shape(n)
	for s: Dictionary in d.surfs:
		var a := []; a.resize(Mesh.ARRAY_MAX)
		var pos: PackedVector3Array = s.pos
		a[Mesh.ARRAY_VERTEX] = pos; a[Mesh.ARRAY_NORMAL] = s.nrm; a[Mesh.ARRAY_TEX_UV] = s.uv; a[Mesh.ARRAY_INDEX] = s.idx
		var bs: Array[Array] = []
		for q: Array in s.moves:
			var p := pos.duplicate(); var ix: PackedInt32Array = q[0]; var mv: PackedVector3Array = q[1]
			for k in ix.size(): p[ix[k]] += mv[k]
			if warp != "": for k in ix: p[k] = f_.call(p[k])
			var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = p; b[Mesh.ARRAY_NORMAL] = s.nrm
			bs.append(b)
		if warp != "":
			var pc := pos.duplicate()
			for k in pc.size(): pc[k] = f_.call(pc[k])
			a[Mesh.ARRAY_VERTEX] = pc
			for b: Array in bs:   # 動かない点も、同じ形にそろえる
				var q: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
				for k in q.size():
					if q[k] == pos[k]: q[k] = pc[k]
				b[Mesh.ARRAY_VERTEX] = q
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, bs)
		am.surface_set_name(am.get_surface_count() - 1, s.name)
	if d.has("map"):   # 骨の座標から頭の単位への変換（瞳と輪郭線のシェーダー用）
		var q: PackedVector3Array = d.map; am.set_meta("to_head", Transform3D(Basis(q[0], q[1], q[2]).transposed(), q[3]))
	_shapes[key] = am
	return am

func setup(path: String, overlay: Material) -> Face3D:
	bone_name = "Head"
	var who := path.get_file().trim_suffix("56")
	rest = REST.get(who, REST.get(ALIAS.get(who, who), {}))
	var shp := path
	if SHARE.has(who):
		shp = path.get_base_dir() + "/%s56" % SHARE[who][0]
	mi = MeshInstance3D.new()
	mi.mesh = shape(shp + "_face.bin", who if who in ["mina", "elder"] else "")
	add_child(mi)
	mi.transform = Transform3D.IDENTITY.scaled(Vector3.ONE * float(SHARE[who][1])) if SHARE.has(who) else Transform3D.IDENTITY
	mi.extra_cull_margin = 0.3
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # 影は髪と体の形で足りる
	mi.material_overlay = overlay
	var th: Variant = mi.mesh.get_meta("to_head") if mi.mesh.has_meta("to_head") else null
	for i in mi.mesh.get_surface_count():
		var k: String = (mi.mesh as ArrayMesh).surface_get_name(i)
		var m := ShaderMaterial.new()
		var p: int = PARTS[k]
		m.shader = preload("res://shaders/char_face_line.gdshader") if p >= 4 else preload("res://shaders/char_face.gdshader")
		m.set_shader_parameter("part", p)
		if p != 7: m.set_shader_parameter("tex", load(path + "_f" + k + ".png"))
		if p == 7:
			m.shader = preload("res://shaders/char_eye.gdshader"); m.set_shader_parameter("tex", load(path + "_feye.png")); m.set_shader_parameter("iris", load(path + "_firis.png")); m.set_shader_parameter("to_head", Projection(th)); _eyes.append(m)
			if rest.has("iris_at"): m.set_shader_parameter("iris_at", rest.iris_at)
		if p == 8: m.shader = preload("res://shaders/char_face_fx.gdshader"); _fx = m
		if k == "skin" and th != null:
			var o := ShaderMaterial.new(); o.shader = preload("res://shaders/char_face_ink.gdshader"); o.set_shader_parameter("to_head", Projection(th)); m.next_pass = o
		m.render_priority = {"eyeL": 1, "eyeR": 1, "line": 2, "lash": 3, "high": 1, "brow": 4, "fx": 5}.get(k, 0)
		if rest.has("gain") and p < 4: m.set_shader_parameter("gain", rest.gain)
		if k == "high":
			m.set_shader_parameter("glow", 0.5)
		if k == "brow":
			m.set_shader_parameter("alpha", rest.get("brow", 0.6))
			m.set_shader_parameter("lift", rest.get("lift", 0.05))
		mi.set_surface_override_material(i, m)
	for i in mi.mesh.get_blend_shape_count():
		_blend[String(mi.mesh.get_blend_shape_name(i))] = i
	return self

func tick(delta: float, f: int, mouth: int, gaze: Vector2) -> void:
	var want := {}
	var m := mouth if mouth >= 0 else f
	var eyes: Dictionary = rest.get("face", {}) if f in [0, 5] else E.get(f, {})
	var lips: Dictionary = rest["mouth"] if m <= 1 and rest.has("mouth") else M.get(m, {})
	if f == 4 and rest.has("joy"):
		eyes = rest.joy
		if m == 4 or m <= 1: lips = rest.grin
	if f == 2 and m <= 1: lips = {"mangry": 0.55, "msad": 0.45}   # 怒って黙っている時は口を結ぶ
	var f0 := f
	if f == 12 and not rest.has("T"): f = 0; f0 = 0
	if f in [8, 10, 11]: f = 2   # 専用の形を持たない顔は、怒りと悲しみで代える
	elif f == 9: f = 3
	if f0 >= 8 and not rest.has("T"): eyes = E[f]; lips = M[2 if f == 2 else 3]
	f = f0
	if rest.has("E") and rest.E.has(f): eyes = rest.E[f]   # 笑みがもとの形に入っている顔は、怒りと悲しみを別に決める
	if rest.has("T"): lips = rest.T.get(f, rest.T[0])[_say(f, mouth)]
	for d: Dictionary in [eyes, lips]:
		for k in d:
			want[k] = d[k]
	if rest.has("IK"):
		_ik = _ik.lerp(rest.IK.get(f, Vector2.ONE), 1.0 if delta <= 0.0 else 1.0 - exp(-14.0 * delta))
		for m_: ShaderMaterial in _eyes: m_.set_shader_parameter("iris_k", _ik)
	if _fx:
		for k: String in ["blush", "tear"]:
			_w[k] = lerpf(_w.get(k, 0.0), want.get("f_" + k, 0.0), 1.0 if delta <= 0.0 else 1.0 - exp(-6.0 * delta)); _fx.set_shader_parameter(k, _w[k])
	for k: String in _blend:
		var t: float = want.get(k, 0.0)
		var fast := 26.0 if k in ["blink", "a", "i", "u", "e", "o", "roar", "shout", "shoutl", "cry", "grin", "mangry", "chant", "shock"] else 12.0
		_w[k] = t if delta <= 0.0 else lerpf(_w.get(k, 0.0), t, 1.0 - exp(-fast * delta))
		mi.set_blend_shape_value(_blend[k], _w[k])
	mi.set_instance_shader_parameter("gaze", gaze)

# humanoid.gd の口の番号 -> T の欄。2=大きく 3=中くらい(声を張る)、5=ふつうに開く 6=小さく開く、それ以外は閉じた口
func _say(f: int, mouth: int) -> String:
	if mouth == 3 and f == 3: return "shut"
	return {2: "A", 3: "B", 5: "a", 6: "b"}.get(mouth, "shut")
