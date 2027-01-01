# 憑依していない仲間。戦場に立って自動で戦い、敵のねらいを引き受ける。レンより弱く、看破はできない
class_name Ally
extends Node3D

# reach=立つ間合い(敵の体の外から) side=レンから見て敵のどちら側に立つか wt=敵に狙われやすさ end=続けて耐えられる回数
const D := {
	"raiga": {"reach": 1.2, "side": 1.45, "wt": 1.2, "end": 3, "cd": [1.3, 2.1], "clips": ["sw_a", "sw_b"], "dmg": 11, "hit": 0.16, "dur": 0.42},
	"lilica": {"reach": 6.0, "side": 2.0, "wt": 0.8, "end": 2, "cd": [1.7, 2.7], "clips": ["cast_book"], "dmg": 30, "hit": 0.90, "dur": 1.3, "mag": true},
	"bram": {"reach": 1.0, "side": -1.45, "wt": 2.2, "end": 5, "cd": [1.6, 2.6], "clips": ["shield"], "dmg": 13, "hit": 0.20, "dur": 0.55},
	"sierra": {"reach": 6.6, "side": -2.0, "wt": 0.8, "end": 2, "cd": [1.6, 2.4], "clips": ["shoot", "shoot"], "dmg": 8, "hit": 0.08, "dur": 0.3},
}
const SPEED := 5.4
const LOD := 0.30
var battle: Node
var who := ""
var d: Dictionary
var body: Body
var col: Color
var state := "off"     # off / out / move / attack / hurt / rest / in
var st_t := 0.0
var cd := 1.0
var end := 3
var invuln := 0.0
var foe: Foe = null
var _pick_t := 0.0
var _hits := 0
var _heal_t := 8.0
var _orb: MeshInstance3D
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _tr := 0.0

func setup(b: Node, w: String) -> Ally:
	battle = b; who = w; d = D[w]; col = Styles.MATE[w].col; end = d.end
	body = Body.new().setup_model(w); add_child(body)
	var st: String = Styles.MATE[w].style
	var src: Node3D = b.ren._weapons[st]
	var h: Node3D = BookProp.new().setup(body) if st == "magic" else src.duplicate() as Node3D; h.visible = true
	(body.hand_l if st in ["magic", "shield"] else body.hand_r).add_child(h)
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):   # 何人も立つので軽くする：細かさを落とし、影は足もとの丸だけ
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.lod_bias = LOD; mi.material_overlay = null
	var sh := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.1, 1.1); qm.orientation = PlaneMesh.FACE_Y; sh.mesh = qm
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.width = 64; g.height = 64
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.55, 1.0]); gr.colors = PackedColorArray([Color(0.08, 0.05, 0.16, 0.62), Color(0.08, 0.05, 0.16, 0.45), Color(0.08, 0.05, 0.16, 0.0)]); g.gradient = gr
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.albedo_texture = g; sh.material_override = bm
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sh.position.y = 0.03; body.add_child(sh)
	_orb = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.24; sm.height = 0.48; sm.radial_segments = 16; sm.rings = 8; _orb.mesh = sm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col.lightened(0.55); _orb.material_override = m
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _orb.top_level = true; add_child(_orb)
	_orb.visible = false; body.visible = false; visible = false
	return self

func out() -> bool: return state in ["move", "attack", "hurt"]   # 敵に狙われる状態か

# 憑依が外れた：レンの体から光になって飛び出し、敵のそばで実体になる
func go_out() -> void:
	if state in ["out", "move", "attack", "hurt", "rest"]: return
	_pick()
	_a = battle.ren.global_position + Vector3(0, 1.1, 0)
	var p := _spot(); var v: Vector3 = p - battle.ren.global_position; v.y = 0
	p = battle.ren.global_position + v.limit_length(6.0)
	_b = _safe(p) + Vector3(0, 1.0, 0)
	state = "out"; st_t = 0.0; visible = true; body.visible = false; _orb.visible = true; _orb.global_position = _a; end = d.end
	Se.play("link", -13.0, 1.35)

# 憑依した：光になってレンの体へ飛び込む
func go_in(quick := false) -> void:
	if state == "off" or state == "in" and not quick: return
	if quick: state = "off"; visible = false; body.visible = false; _orb.visible = false; return
	_a = _orb.global_position if state == "out" else global_position + Vector3(0, 1.0, 0)
	if body.visible: Fx.burst(_a, col.lightened(0.3), 0.9)
	state = "in"; st_t = 0.0; body.visible = false; _orb.visible = true; _orb.global_position = _a

func _safe(p: Vector3) -> Vector3:
	p.y = 0
	return p.limit_length(15.5)

func _pick() -> void:
	var best: Foe = null; var bs := INF
	for f: Foe in battle.alive_foes():
		var s := f.global_position.distance_to(global_position if state != "off" else battle.ren.global_position)
		for o: Ally in battle.allies.values():
			if o != self and o.out() and o.foe == f: s += 5.0   # 仲間どうしで相手を分ける
		if f == battle.target_for(battle.ren): s += 3.0 if who == "bram" else -1.0
		if s < bs: bs = s; best = f
	foe = best; _pick_t = 3.0

func _spot() -> Vector3:
	if foe == null or not is_instance_valid(foe): return battle.ren.global_position + Vector3(d.side, 0, 1.5)
	var to: Vector3 = battle.ren.global_position - foe.global_position; to.y = 0
	to = to.normalized() if to.length() > 0.1 else Vector3.BACK
	return _safe(foe.global_position + to.rotated(Vector3.UP, d.side) * (foe.body_r() + d.reach))

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)   # 画面の更新ごとに動かす(60回/秒の固定だと、144Hzなどの画面でがたついて見える)
	if state in ["off"] or battle.frozen: return
	st_t += delta; invuln = maxf(0.0, invuln - delta); _heal_t -= delta
	match state:
		"out", "in":
			var dur := 0.30 if state == "out" else 0.20
			var k := clampf(st_t / dur, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
			var e: Vector3 = _b if state == "out" else battle.ren.global_position + Vector3(0, 1.1, 0)
			var p := _a.lerp(e, k) + Vector3(0, sin(k * PI) * 0.7, 0)
			var v := p - _orb.global_position
			if v.length() > 0.05: Fx.streak(p, col.lightened(0.25), v.normalized())
			_orb.global_position = p; _orb.scale = Vector3.ONE * (1.0 + 0.25 * sin(st_t * 40.0))
			if st_t >= dur:
				_orb.visible = false
				if state == "in": state = "off"; visible = false; Fx.burst(p, col.lightened(0.3), 0.8); return
				_appear()
			return
	if foe == null or not is_instance_valid(foe) or not foe.alive() or _pick_t <= 0.0: _pick()
	_pick_t -= delta; cd -= delta
	if who == "lilica" and body.hum and body.hum.expr == "chant" and (state != "attack" or _hits > 0): body.hum.expr = ""
	match state:
		"move": _move(delta)
		"attack":
			if foe and foe.alive(): _face(foe.global_position - global_position, delta * 10.0)
			while _hits < d.clips.size() and st_t >= _hits * d.dur + d.hit:
				_strike(); _hits += 1
				if _hits < d.clips.size(): body.motion(Moves.BY_CLIP[d.clips[_hits]], d.dur)
			if st_t > d.dur * d.clips.size() + 0.1: state = "move"; st_t = 0.0; cd = randf_range(d.cd[0], d.cd[1])
		"hurt":
			if st_t > 0.55: state = "move"; st_t = 0.0
		"rest":   # 膝をついて休む。敵からは狙われない
			if st_t > 6.0: end = d.end; state = "move"; st_t = 0.0; cd = 0.6; Fx.rise_sparks(global_position, col.lightened(0.3), 8)
	for f: Foe in battle.alive_foes():   # 敵やレンにめり込まない
		_push(f.global_position, f.body_r())
	_push(battle.ren.global_position, 0.8)
	for o: Ally in battle.allies.values(): if o != self and o.state != "off": _push(o.global_position, 0.8)
	global_position = _safe(global_position)

func _push(c: Vector3, r: float) -> void:
	var o := global_position - c; o.y = 0
	if o.length() < r and o.length() > 0.01: global_position += o.normalized() * (r - o.length()) * 0.4

func _appear() -> void:
	state = "move"; st_t = 0.0; cd = randf_range(0.3, 0.8); invuln = 0.6
	global_position = _safe(_b); body.visible = true; body.play("idle", 1.0, 0.0)
	if foe and is_instance_valid(foe): _face(foe.global_position - global_position, 1.0)
	body.flash(col.lightened(0.4)); body.scale = Vector3(0.7, 0.25, 0.7)
	body.create_tween().tween_property(body, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	Fx.burst(_b, col.lightened(0.3), 1.2); Fx.ring(global_position + Vector3(0, 0.05, 0), col.lightened(0.2), 2.6, 0.3)

func _face(v: Vector3, k: float) -> void:
	if Vector2(v.x, v.z).length() > 0.05: rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), clampf(k, 0.0, 1.0))

func _move(delta: float) -> void:
	if foe == null: body.play("idle"); return
	var p := _spot(); var v := p - global_position; v.y = 0
	var far: bool = d.reach > 3.0
	var gap := global_position.distance_to(foe.global_position) - foe.body_r()
	var ok: bool = gap < d.reach + (4.0 if far else 0.8) and gap > (3.0 if far else -1.0)
	if cd <= 0.0 and ok:
		state = "attack"; st_t = 0.0; _hits = 0
		body.motion(Moves.BY_CLIP[d.clips[0]], d.dur)
		if who == "lilica":
			Se.play("cast", -18.0, 1.2)
			if body.hum: body.hum.expr = "chant"   # 設定画の「詠唱中」
		return
	if v.length() > (1.6 if ok else 0.4):
		global_position += v.normalized() * minf(SPEED * delta, v.length())
		_face(v, delta * 12.0); body.play("run", 1.05)
	else:
		_face(foe.global_position - global_position, delta * 8.0); body.play("idle")
	if who == "sierra" and _heal_t <= 0.0 and battle.ren.hp < Ren.MAX_HP * 0.6 and battle.ren.state != "down":   # 時々、レンの傷をみる
		_heal_t = 12.0; body.play("cast", 1.0); battle.ren.heal(36.0)
		Fx.streak(battle.ren.global_position + Vector3(0, 1.1, 0), Color(0.55, 1.0, 0.75), (battle.ren.global_position - global_position).normalized())
		Fx.rise_sparks(battle.ren.global_position, Color(0.55, 1.0, 0.75), 8); Fx.number(battle.ren.global_position + Vector3(0, 2.0, 0), "+36", Color(0.55, 1.0, 0.65), 44)

func _strike() -> void:
	if foe == null or not is_instance_valid(foe) or not foe.alive(): return
	var dir := foe.global_position - global_position; dir.y = 0; dir = dir.normalized()
	var fid := foe.get_instance_id()
	match who:
		"raiga":
			Se.play("swing1", -15.0, 1.05)
			Fx.slash(Transform3D(Basis(dir.cross(Vector3.UP), Vector3.UP, -dir), global_position + Vector3(0, 0.95, 0) + dir * 0.6).rotated_local(Vector3.RIGHT, 0.5).rotated_local(Vector3.FORWARD, 0.8 if _hits == 0 else -0.8), Color(1.0, 0.55, 0.55), 1.5, 2.2, 0.0, 0.5, 0.18)
			_deal(foe, dir)
		"bram":
			Se.play("guard", -16.0, 0.9); Fx.burst(global_position + Vector3(0, 1.1, 0) + dir * 0.9, Color(0.75, 0.95, 0.6), 0.7); _deal(foe, dir)
			foe.taunt(self)   # 盾で殴って、ねらいを自分へ向けさせる
		"lilica": _shot(fid, "fire" if randf() < 0.5 else "ice", 17.0)
		"sierra": Se.play("shot", -17.0, 1.1); _shot(fid, "", 46.0)

func _shot(fid: int, e: String, spd: float) -> void:
	var f := instance_from_id(fid) as Foe
	var p := MeshInstance3D.new(); battle.add_child(p)
	var c: Color = {"fire": Color(1.0, 0.55, 0.2), "ice": Color(0.55, 0.85, 1.0), "": Color(0.5, 1.0, 0.92)}[e]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.global_position = global_position + Vector3(0, 1.25, 0) - global_basis.z * 0.6
	var dir := (f.center() - p.global_position).normalized()
	p.look_at(p.global_position + dir)
	if e != "": Se.play("fire", -16.0, 1.15); Spell.dress(p, e, c); p.scale = Vector3.ONE * 0.8
	else:
		var cy := CylinderMesh.new(); cy.top_radius = 0.045; cy.bottom_radius = 0.045; cy.height = 0.9; p.mesh = cy; p.rotate_object_local(Vector3.RIGHT, PI / 2)
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; p.material_override = m
	var t := [0.0]
	battle._moving.append([p, func(dt: float) -> bool:
		t[0] += dt
		var g := instance_from_id(fid) as Foe
		if g == null or not g.alive() or t[0] > 1.5: return false
		var to: Vector3 = g.center() - p.global_position
		p.global_position += to.normalized() * spd * dt
		if to.length() > spd * dt + g.size * 0.6: return true
		if e != "": Spell.hit(g, e, p.global_position, dir, c)
		_deal(g, dir)
		return false])

func _deal(f: Foe, dir: Vector3) -> void:
	var got := f.hurt(d.dmg * randf_range(0.9, 1.1), dir)
	if got <= 0.0: Fx.sparks(f.center(), Foe.GCOL.barrier, 3); return
	Fx.number(f.center() + Vector3(randf_range(-0.4, 0.4), 0.2, 0), str(int(got)), col.lightened(0.62), 36)
	Fx.sparks(f.center(), col.lightened(0.4), 4)

# 敵の攻撃を受けた。続けて受けると膝をつく
func take_hit(f: Node3D, big := false) -> void:
	if not out() or invuln > 0.0: return
	invuln = 0.9
	var away := global_position - f.global_position; away.y = 0; away = away.normalized() if away.length() > 0.1 else Vector3.BACK
	if who == "bram" and not big and randf() < 0.6:   # 盾で受け止める
		body.play("block"); state = "hurt"; st_t = 0.1; _face(-away, 1.0)
		GuardPlate.show(battle, global_position - away * 0.6 + Vector3(0, 1.05, 0), -away, col, 0.4); Se.play("guard", -9.0, 1.0)
		return
	end -= 2 if big else 1
	Fx.burst(global_position + Vector3(0, 1.1, 0), Color(1, 0.6, 0.55), 0.7); Se.play("hit", -9.0, 0.9)
	body.flash()
	create_tween().tween_property(self, "global_position", _safe(global_position + away * (1.6 if big else 0.8)), 0.18).set_ease(Tween.EASE_OUT)
	if end <= 0: state = "rest"; st_t = 0.0; body.play("ual1/Crouch_Idle", 0.8, 0.2); battle._log("[ally_rest] %s at %.1f" % [who, battle._t])
	else: state = "hurt"; st_t = 0.0; body.play("hurt", 1.2)
