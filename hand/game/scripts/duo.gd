class_name Duo
extends RefCounted
# ダブルスタイルの締め技。二人の仲間が左右で同時に力を出し、レンが束ねて放つ（組み合わせごとに1つ）
const GOLD := Color(1.0, 0.84, 0.42)
const ICE := Color(0.62, 0.90, 1.0)
const LIGHT := Color(0.72, 1.0, 0.94)
const FIRE := Color(1.0, 0.50, 0.18)
# 仲間それぞれの動き
const MATE_MO := {"sword": "breaker", "magic": "cast_bolt", "shield": "shishi", "gun": "snipe"}

static func _spot(r: Ren, tg: Foe) -> Vector3:
	var p: Vector3 = tg.global_position if tg and tg.global_position.distance_to(r.global_position) < 13.0 else r.global_position + r.face_dir * 4.0
	return Vector3(p.x, 0, p.z)

static func _wait(s: float, f: Callable) -> void:
	if Fx.root and is_instance_valid(Fx.root): Fx.root.get_tree().create_timer(s, false).timeout.connect(f)

# 構え: 二人の色の光がレンへ集まり、足元に陣が開く
static func begin(r: Ren, s: Dictionary) -> void:
	var t: float = s.hits[0]; var g := r.global_position + Vector3(0, 0.06, 0)
	r.battle.zoom(0.85, t + 0.05)
	r.battle._log("[duoB] %s at %.1f" % [s.n, r.battle._t])
	Se.play("charge", -8.0, 1.25)
	for i in mini(2, r.mates.size()):
		var c: Color = Styles.MATE[r.mates[i]].col.lightened(0.2)
		Spell._circle(g + Vector3(0, 0.02 * i, 0), Vector3.UP, c, 3.6 - i * 1.0, t, 3.0 if i else -3.0)
		var a: Vector3 = r._spirits[i].global_position + Vector3(0, 1.1, 0)
		Fx.rise_sparks(Vector3(a.x, 0, a.z), c, 7); _wait(t * 0.5, func() -> void: if is_instance_valid(r): Fx.rise_sparks(r.global_position, c, 6))
	if s.n == "ジャッジメント": Spell._circle(_spot(r, r.target() as Foe) + Vector3(0, 0.08, 0), Vector3.UP, GOLD, 7.5, float(s.hits[-1]) + 0.1, 2.0)

static func hit(b: Node, r: Ren, s: Dictionary, idx: int, fwd: Vector3) -> void:
	var tg := r.target() as Foe; var at := _spot(r, tg); var me := Vector3(r.global_position.x, 0, r.global_position.z)
	var sz: float = tg.size if tg else 1.0; var mid := at + Vector3(0, 0.9 + sz * 0.3, 0); var last: bool = idx == (s.hits as Array).size() - 1
	var hurt_at := at   # 当たりは敵の中心、見た目は大きな体に隠れないよう手前に出す
	if tg and tg.body_r() > 1.2: var o := me - at; at += o.normalized() * minf(tg.body_r() * 0.85, o.length() * 0.55); mid = at + Vector3(0, 1.3, 0)
	var rt := fwd.cross(Vector3.UP); var from := me + Vector3(0, 1.15, 0) + fwd * 0.6
	match s.n:
		"魔王炎撃波":   # 炎をまとった剣が地を割り、火柱が敵まで走る
			if not last:
				Blade._vertical(me + fwd * 0.7 + Vector3(0, 1.3, 0), fwd, -1.0, 2.6); Se.play("fire", -5.0)
				var n := 5
				for i in n: _wait(i * 0.028, func() -> void: Fx.fire_pillar(me.lerp(at, (i + 1.0) / (n + 1.0)) + rt * (0.35 if i % 2 else -0.35), 0.55 + i * 0.1, 1.6 + i * 0.35, 0.45))
			else:
				Fx.fire_pillar(at, 0.9 + sz * 0.22, 3.2 + sz * 0.4, 0.5); Fx.fire_hit(mid, fwd); Fx.ring(at, FIRE, 8.0 + sz, 0.45); Se.play("explode", -3.0, 0.9)
		"獅吼滅龍閃":   # 獅子の気で押さえこみ、金の刃が二度走る
			if idx == 0:
				Se.play("impact_big", -5.0, 1.2)
				for i in 3: _wait(i * 0.05, func() -> void: Fx.ring(at + Vector3(0, 0.1, 0), GOLD, 5.0 + i * 2.2, 0.35))
				Fx.pillar(at, GOLD, 1.2 + sz * 0.4, 3.6, 0.4); Fx.dust(at, 1.0)
			else:
				Blade.cross(mid, fwd, GOLD if idx == 1 else Blade.RED, 2.2 + sz * 0.5, idx); Se.play("slash", -4.0, 0.9)
				if last: StopFx._star(mid, minf(1.2 + sz * 0.2, 1.8)); Fx.ring(at, GOLD, 8.0, 0.4)
		"翔破裂光閃":   # 斬り上げのたびに光の弾が扇に散り、最後は光の柱
			if not last:
				Blade._sweep(me + fwd * 0.4 + Vector3(0, 1.0 + idx * 0.28, 0), fwd, 1.0 if idx % 2 else -1.0, 1.9, Blade.RED); Se.play("shot", -7.0, 1.0 + idx * 0.08)
				for i in 3: Blade.dash(from + Vector3(0, idx * 0.25, 0), mid + rt * randf_range(-0.8, 0.8) * sz + Vector3(0, randf_range(-0.4, 0.7), 0), LIGHT if i else Color(1.0, 0.95, 0.80))
			else:
				Fx.pillar(at, LIGHT, 1.3 + sz * 0.5, 6.5, 0.55); Blade._vertical(me + fwd * 0.8 + Vector3(0, 1.4, 0), fwd, 1.0, 2.8); Fx.rise_sparks(at, LIGHT, 12); Se.play("impact_big", -4.0, 1.2)
		"守護氷槍陣":   # 盾の陣が開き、レンのまわりと敵の足元から氷の槍が突き上がる
			if idx == 0:
				Fx.ring(me, Color(0.75, 0.95, 0.6), 7.0, 0.4); Fx.pillar(me, Color(0.75, 0.95, 0.6), 1.5, 2.6, 0.45); Spell._circle(at + Vector3(0, 0.08, 0), Vector3.UP, ICE, 5.5 + sz, 0.28, 3.0); Se.play("guard", -4.0, 0.8)
			else:
				for f in b.alive_foes(): if _near(f, me, hurt_at, 4.2): Spell.hit(f, "ice", f.center(), fwd, ICE)
				for i in 9:
					var a := i * TAU / 9.0; var d := Vector3(cos(a), 0, sin(a)); var h := Spell.shard(Vector3(2.0, 2.0, 0.1)); Fx._add(h)
					var up := (Vector3.UP + d * 0.55).normalized(); var p := me + d * 2.3; h.look_at_from_position(p - up * 1.2, p + up * 5.0, d); h.scale = Vector3(2.0, 2.0, 2.2)
					var tw := h.create_tween(); tw.tween_property(h, "global_position", p + up * 0.55, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.008)
					tw.tween_interval(0.35); tw.tween_property(h, "scale", Vector3.ONE * 0.05, 0.14); tw.tween_callback(h.queue_free)
				Fx.ring(at, ICE, 9.0, 0.45); Se.play("shatter", -3.0, 1.1)
		"ジャッジメント":   # 空へ撃ちこんだ弾が、光の柱になって降りそそぐ
			if idx == 0: for i in 3: Blade.dash(from + Vector3(0, 0.6, 0), from + Vector3(0, 9.0, 0) + rt * (i - 1) * 1.6, LIGHT)
			var n := 2 if not last else 1
			for i in n:
				var q := at + (Vector3.ZERO if last else Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU) * randf_range(1.2, 2.6))
				Fx.bolt(q, GOLD if last else LIGHT, 14.0, 0.75 if last else 0.34); Fx.pillar(q, GOLD if last else LIGHT, (1.7 + sz * 0.4) if last else 0.7, 8.0, 0.6 if last else 0.35); Fx.ring(q, GOLD, 8.0 if last else 2.8, 0.4)
			Se.play("magic", -4.0, 1.1 if last else 1.4)
		"獅子咆弾":   # 盾で受けた力を一発にこめ、獅子の咆哮とともに撃ち抜く
			if not last:
				for i in 3: _wait(i * 0.03, func() -> void: Fx.ring(from + fwd * (0.5 + i * 1.3), GOLD if i % 2 else LIGHT, 2.0 + i * 0.7, 0.3, false))
				for i in 5: Blade.dash(from, mid + rt * (i - 2) * 0.16 + Vector3(0, (i % 2) * 0.2, 0), GOLD if i % 2 else LIGHT)
				Fx.burst(from + fwd * 0.6, GOLD, 2.2, 0.2); Fx.streak(mid, GOLD, fwd); StopFx._star(from + fwd * 0.8, 0.7); Se.play("shot", -2.0, 0.7)
			else:
				Fx.pillar(at, GOLD, 1.4 + sz * 0.4, 4.5, 0.5); Fx.ring(at, GOLD, 9.0, 0.45); Fx.dust(at, 1.4); Fx.burst(mid, GOLD, 3.4, 0.28); StopFx._star(mid, 1.5); Se.play("explode", -3.0, 0.85)
				for i in 3: _wait(i * 0.05, func() -> void: Fx.ring(mid, GOLD if i % 2 == 0 else LIGHT, 3.0 + i * 1.8, 0.34, false))
	b._log("[duo%d] %s at %.1f" % [idx, s.n, b._t])
	HitFeel.add_trauma(0.45 if last else 0.18)
	if last: HitFeel.slow_mo(0.35, 0.16); HitFeel.fov_kick(-3.0)
	for f in b.alive_foes():
		if _near(f, me, hurt_at, s.r): b._deal(r, f, s, false, fwd)

static func _near(f: Foe, me: Vector3, at: Vector3, rad: float) -> bool:   # 狙った敵のまわりと、レンのすぐ前
	var p := Vector3(f.global_position.x, 0, f.global_position.z); var ex := maxf(f.size * 0.6, f.body_r() - 0.6)
	return p.distance_to(at) < rad + ex or p.distance_to(me) < 2.0 + ex
