# 村の生き物: 庭先のにわとり、日なたの猫、花の上のちょう
class_name Critters
extends Node3D

const Kit := preload("res://scripts/village_kit.gd")
var who: Node3D
var obst: Array = []
var _hens: Array = []      # {n, head, at, to, wait, t, run}
var _cat: Dictionary = {}
var _fly: Array = []
var _t := 0.0
var rng := RandomNumberGenerator.new()

func setup(w: Node3D, o: Array, hens: Array, cat: Vector3, flies: Array) -> Critters:
	who = w; obst = o; rng.seed = 8
	for i in hens.size():
		var n := Node3D.new(); add_child(n); n.position = hens[i]; n.rotation.y = i * 1.9
		var c := Color(0.95, 0.92, 0.85) if i % 3 != 1 else Color(0.62, 0.36, 0.22)
		var k := Kit.new(); k.at(Vector3.ZERO)
		k.blob(Vector3(0, 0.25, 0.02), Vector3(0.12, 0.125, 0.17), c.darkened(0.25), c, 8, 0.04)
		for j in 3: k.beam(Vector3((j - 1) * 0.03, 0.29, 0.13), Vector3((j - 1) * 0.07, 0.45 - absf(j - 1.0) * 0.04, 0.25), 0.05, c.darkened(0.1 + 0.1 * (j % 2)))
		for s in [-1.0, 1.0]:
			k.blob(Vector3(s * 0.11, 0.26, 0.04), Vector3(0.03, 0.075, 0.11), c.darkened(0.3), c.darkened(0.12), 6, 0.02)
			k.beam(Vector3(s * 0.045, 0.15, 0.02), Vector3(s * 0.05, 0.0, 0.02), 0.018, Color(0.92, 0.62, 0.22)); k.box(Vector3(s * 0.05, 0.008, -0.02), Vector3(0.05, 0.015, 0.08), Color(0.92, 0.62, 0.22))
		k.done(n)
		var hd := Node3D.new(); n.add_child(hd); hd.position = Vector3(0, 0.31, -0.10)
		k = Kit.new(); k.at(Vector3.ZERO)
		k.blob(Vector3(0, 0.05, -0.02), Vector3(0.05, 0.10, 0.055), c.darkened(0.2), c, 7, 0.02); k.blob(Vector3(0, 0.14, -0.035), Vector3(0.052, 0.05, 0.056), c.darkened(0.15), c, 7, 0.0)
		k.box(Vector3(0, 0.135, -0.10), Vector3(0.025, 0.022, 0.05), Color(0.96, 0.68, 0.20))
		for j in 3: k.blob(Vector3(0, 0.19 - absf(j - 1.0) * 0.008, -0.065 + j * 0.03), Vector3(0.014, 0.026, 0.018), Color(0.75, 0.14, 0.14), Color(0.92, 0.24, 0.20), 5, 0.0)
		k.blob(Vector3(0, 0.10, -0.085), Vector3(0.013, 0.025, 0.013), Color(0.75, 0.14, 0.14), Color(0.92, 0.24, 0.20), 5, 0.0)
		for s in [-1.0, 1.0]: k.box(Vector3(s * 0.047, 0.15, -0.055), Vector3(0.012, 0.016, 0.016), Color(0.08, 0.06, 0.10))
		k.done(hd)
		_hens.append({"n": n, "head": hd, "at": hens[i], "to": hens[i], "wait": rng.randf_range(0.5, 3.0), "t": rng.randf() * 9.0, "run": 0.0})
	_make_cat(cat)
	for p in flies:
		var n := Node3D.new(); add_child(n); n.position = p; var wings := []
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = [Color(1.0, 0.93, 0.55), Color(0.98, 0.98, 1.0), Color(0.62, 0.76, 1.0)][_fly.size() % 3]; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		for s in [-1.0, 1.0]:
			var w2 := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.11, 0.085, 0.002); w2.mesh = pm; w2.material_override = m; w2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var piv := Node3D.new(); n.add_child(piv); piv.add_child(w2); w2.position = Vector3(s * 0.045, 0, 0); w2.rotation = Vector3(PI * 0.5, 0, s * PI * 0.5); wings.append(piv)
		_fly.append([n, wings, p, rng.randf() * 20.0])
	return self

func _make_cat(p: Vector3) -> void:   # 丸くすわって、しっぽだけ動く三毛猫
	var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = PI + 0.5
	var c := Color(0.97, 0.93, 0.86); var o := Color(0.88, 0.54, 0.24); var b := Color(0.22, 0.18, 0.22)
	var k := Kit.new(); k.at(Vector3.ZERO)
	k.blob(Vector3(0, 0.13, 0.08), Vector3(0.14, 0.14, 0.16), c.darkened(0.2), o, 9, 0.02); k.blob(Vector3(0, 0.21, -0.03), Vector3(0.095, 0.17, 0.10), c.darkened(0.2), c, 9, 0.02)
	for s in [-1.0, 1.0]: k.beam(Vector3(s * 0.045, 0.17, -0.09), Vector3(s * 0.045, 0.01, -0.12), 0.05, c); k.blob(Vector3(s * 0.045, 0.02, -0.14), Vector3(0.032, 0.022, 0.045), c, c, 6, 0.0)
	k.done(n)
	var hd := Node3D.new(); n.add_child(hd); hd.position = Vector3(0, 0.36, -0.07)
	k = Kit.new(); k.at(Vector3.ZERO)
	k.blob(Vector3(0, 0.05, 0), Vector3(0.10, 0.085, 0.09), c.darkened(0.15), c, 10, 0.0); k.blob(Vector3(0.045, 0.085, 0.015), Vector3(0.062, 0.055, 0.075), o.darkened(0.1), o, 8, 0.0); k.blob(Vector3(-0.05, 0.085, 0.015), Vector3(0.056, 0.053, 0.072), b, b.lightened(0.08), 8, 0.0)
	for s in [-1.0, 1.0]:
		var q := o if s > 0 else b
		k._tri(Vector3(s * 0.02, 0.115, -0.01), Vector3(s * 0.095, 0.095, -0.01), Vector3(s * 0.075, 0.195, 0.0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, q); k._tri(Vector3(s * 0.02, 0.115, 0.02), Vector3(s * 0.095, 0.095, 0.02), Vector3(s * 0.075, 0.195, 0.0), Vector3.BACK, Vector3.BACK, Vector3.BACK, q)
		k.box(Vector3(s * 0.04, 0.055, -0.088), Vector3(0.034, 0.007, 0.01), Color(0.10, 0.07, 0.12), Vector3(0, 0, s * 0.25))   # 閉じた目
	k.box(Vector3(0, 0.03, -0.092), Vector3(0.016, 0.01, 0.012), Color(0.90, 0.48, 0.50))
	k.done(hd)
	var tl := []; var par: Node3D = n
	for i in 5:   # しっぽの節
		var j := Node3D.new(); par.add_child(j); j.position = Vector3(0.05, 0.05, 0.2) if i == 0 else Vector3(0, 0, 0.075)
		k = Kit.new(); k.at(Vector3.ZERO); k.blob(Vector3(0, 0, 0.035), Vector3(0.024, 0.024, 0.05), b if i % 2 else o, b if i % 2 else o, 6, 0.0); k.done(j); tl.append(j); par = j
	_cat = {"n": n, "head": hd, "tail": tl}

func _process(d: float) -> void:
	_t += d
	for h in _hens: _hen(h, d)
	if not _cat.is_empty():
		var hd: Node3D = _cat.head; hd.rotation.x = sin(_t * 0.7) * 0.05; hd.rotation.z = sin(_t * 0.43) * 0.06
		for i in 5: _cat.tail[i].rotation = Vector3(-0.12, sin(_t * 1.5 - i * 0.6) * 0.34 + 0.15, 0)
		(_cat.n as Node3D).scale.y = 1.0 + sin(_t * 1.8) * 0.012
	for f in _fly:
		var k: float = _t * 0.5 + f[3]; var n: Node3D = f[0]; var was := n.position
		n.position = f[2] + Vector3(sin(k * 1.3) * 1.1 + sin(k * 3.1) * 0.25, sin(k * 2.3) * 0.25 + sin(k * 7.0) * 0.06, cos(k) * 1.0)
		var v := n.position - was
		if v.length() > 0.001: n.rotation.y = atan2(-v.x, -v.z)
		var fl := absf(sin(_t * 13.0 + f[3])) * 1.25
		f[1][0].rotation.z = -fl; f[1][1].rotation.z = fl

func _hen(h: Dictionary, d: float) -> void:
	var n: Node3D = h.n; h.t += d
	var away := n.position - who.global_position; away.y = 0
	if away.length() < 1.7 and h.run <= 0.0:   # 近づくと、ばたばた逃げる
		h.run = 1.1; h.to = n.position + away.normalized().rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)) * 3.0; Se.play("birds", -16.0, 1.5)
	h.run = maxf(0.0, h.run - d)
	var to: Vector3 = h.to - n.position; to.y = 0
	if to.length() < 0.08 or h.wait > 0.0 and h.run <= 0.0:
		h.wait -= d
		var pk: float = maxf(0.0, sin(h.t * 5.0)) if fmod(h.t, 3.6) > 1.9 else 0.0   # つつく、見回す
		h.head.rotation = Vector3(-pk * 1.5, sin(floorf(h.t * 1.6) * 2.1) * 0.6 * (1.0 - pk), 0); h.head.position = Vector3(0, 0.31 - pk * 0.13, -0.10 - pk * 0.05); n.rotation.x = -pk * 0.25
		if h.wait <= 0.0:
			var a := rng.randf() * TAU; h.to = h.at + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.3, 1.5); h.wait = 0.0
		return
	var sp := 2.7 if h.run > 0.0 else 0.55; var nx: Vector3 = n.position + to.normalized() * minf(sp * d, to.length())
	for o in obst:
		var off: Vector3 = nx - o[0]; off.y = 0
		if off.length() < o[1]: nx = o[0] + off.normalized() * o[1]; if h.run <= 0.0: h.to = n.position
	nx.y = absf(sin(h.t * 16.0)) * 0.10 if h.run > 0.0 else 0.0
	n.position = nx; n.rotation = Vector3(0, lerp_angle(n.rotation.y, atan2(-to.x, -to.z), minf(1.0, d * 9.0)), sin(h.t * (26.0 if h.run > 0.0 else 11.0)) * 0.10)
	h.head.position = Vector3(0, 0.31, -0.10 + sin(h.t * 11.0) * 0.022); h.head.rotation = Vector3.ZERO
	if (h.to - n.position).length() < 0.1: h.wait = rng.randf_range(1.5, 4.5)
	if h.run > 0.0 and h.run < d * 2.0: h.wait = 1.0
