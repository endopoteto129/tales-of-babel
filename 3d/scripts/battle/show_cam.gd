extends Node
# 戦いの締めのカメラ：最後の一撃をゆっくり見せ、勝ったら全員を並べて正面から撮る
# 操作を受け付ける間は使わない（最後の敵を倒した後だけ）
const POSE := {   # 勝利の立ち姿 [表情, 首かしげ, うつむき, 手, クリップ]
	"ren": ["", 0.0, 0.0, "", "idle"],
	"john": ["smirk", 0.0, 0.0, "", "arms"],
	"angie": ["smirk", 0.12, 0.0, "", "idle"],
	"sona": ["smile", -0.1, 0.0, "back", "idle"],
}
var battle: Node3D
var mode := ""      # "" / finish / win
var t := 0.0
var at := Vector3.ZERO
var yaw := 0.0
var size := 1.0
var fresh := false

func finish(e: Enemy) -> void:
	var c: Fighter = battle.ctrl
	mode = "finish"
	print("FINISH t=%.1f" % battle.elapsed)
	t = 0.0
	fresh = true
	size = e.radius
	get_tree().call_group("projectile", "queue_free")   # 飛んでいた弾が、止まった玉のように写らないように
	var d := c.global_position - e.global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	# 操作キャラを敵の前へ寄せて、最後の一振りをゆっくり見せる
	c.global_position = Vector3(e.global_position.x, 0.0, e.global_position.z) + d * (e.radius + 1.7)
	c.face_dir(-d, 1.0)
	c.state = "free"
	c.move_in = Vector3.ZERO
	c.set_physics_process(false)
	c.body.visible = true
	c.body.run = 0.0
	c.body.play("atk4" if c.data.role in ["melee", "brawler"] else "release", 0.55, 0.12)
	for f: Fighter in battle._alive_party():   # 倒れる敵の体に仲間を重ねない
		var q := f.global_position - e.global_position
		q.y = 0.0
		if f != c and q.length() < e.radius + 1.2:
			var side := q.normalized() if q.length() > 0.1 else d.rotated(Vector3.UP, 1.6)
			if side.dot(d) > 0.8:   # 操作キャラと同じ所にも立たせない
				side = d.rotated(Vector3.UP, 1.1)
			f.global_position = Vector3(e.global_position.x, f.global_position.y, e.global_position.z) + side * (e.radius + 1.6)
	at = e.global_position.lerp(c.global_position, 0.62)
	HitFeel.base_fov = 44.0
	# とどめを刺した人の斜め後ろの低い所から、倒れる敵を見る。いまのカメラに近い側を選ぶ
	var a := atan2(d.x, d.z)
	var now: float = battle.cam_yaw
	yaw = a + 0.75 if absf(wrapf(a + 0.75 - now, -PI, PI)) < absf(wrapf(a - 0.75 - now, -PI, PI)) else a - 0.75
	HitFeel.slow_mo(0.16, 1.15)
	HitFeel.add_trauma(0.9)
	battle.hud.root.visible = false
	Game.sfx("impact_big", -2, 0.8)

func win(list: Array) -> void:
	mode = "win"
	t = 0.0
	fresh = true
	var c: Fighter = battle.ctrl
	battle.hud.root.visible = true
	HitFeel.base_fov = 36.0
	at = c.global_position
	at.y = 0.0
	at = at.limit_length(4.0)   # 岩や木のない、戦闘場の中ほどで並ぶ
	yaw = _open_yaw(battle.cam_yaw)
	var front := Vector3(sin(yaw), 0, cos(yaw))
	var right := front.cross(Vector3.UP) * -1.0
	size = float(list.size())
	var slots := [[0.95, 0.45], [-0.95, 0.4], [1.85, 0.95], [-1.8, 0.9]]
	var k := 0
	for f: Fighter in list:
		var o: Array = [0.0, 0.0]
		if f != c:
			o = slots[k]
			k += 1
		f.global_position = at + right * float(o[0]) - front * float(o[1])
		f.rotation = Vector3.ZERO
		f.face_dir((front + right * -0.16 * float(o[0])).normalized(), 1.0)
		f.body.visible = true
		f.body.run = 0.0
		var p: Array = POSE.get(f.cid, POSE.ren)
		f.body.play(p[4])
		f.body.act(p[0], null, p[1], p[2])
		f.body.gest(p[3])

# カメラと並んだ人の間に、岩や丸太のない向き
func _open_yaw(from: float) -> float:
	for o in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, 3.1]:
		var d := Vector2(sin(from + o), cos(from + o))
		var ok := true
		for ob in Arena.obstacles:
			var q: Vector2 = ob[0] - Vector2(at.x, at.z)
			var al := q.dot(d)
			if al > -1.5 and al < 7.0 and absf(q.dot(d.orthogonal())) < float(ob[1]) + 1.6:
				ok = false
				break
		if ok:
			return from + o
	return from

# カメラを動かしたら true
func step(dt: float, cam: Camera3D) -> bool:
	if mode == "":
		return false
	t += dt
	var pos: Vector3
	var look: Vector3
	if mode == "finish":
		var y := yaw + t * 0.10
		var r := 3.4 + size * 1.25 + t * 0.2
		look = at + Vector3(0, 0.9 + size * 0.25, 0)
		pos = at + Vector3(sin(y), 0, cos(y)) * r + Vector3(0, 0.75, 0)
	else:
		var front := Vector3(sin(yaw), 0, cos(yaw))
		var right := front.cross(Vector3.UP) * -1.0
		var r := (4.0 if size < 1.5 else 6.0) - 0.5 * (1.0 - exp(-t * 0.9))
		var side := 0.7 if size < 1.5 else 1.55    # 右に出る VICTORY の文字をよけて、左へ寄せる
		look = at + Vector3(0, 1.02, 0) + right * side
		pos = at + front * r + Vector3(0, 0.95, 0) + right * (side - 0.5)
	pos.y = maxf(pos.y, Arena.h(pos.x, pos.z) + 0.4)
	cam.global_position = pos if fresh else cam.global_position.lerp(pos, 1.0 - exp(-dt * 10.0))
	fresh = false
	cam.look_at(look, Vector3.UP)
	cam.rotation.z += HitFeel.roll
	if battle.post:
		(cam.attributes as CameraAttributesPractical).dof_blur_far_distance = pos.distance_to(look) + (7.0 if mode == "win" else 16.0)
	for f: Fighter in battle.party:
		if mode == "finish" and f != battle.ctrl and not f.dead:
			# 手前に立つ仲間は、とどめの画をふさがないように隠す
			var a := f.global_position - pos
			var b := look - pos
			a.y = 0.0
			b.y = 0.0
			f.body.visible = not (a.length() < b.length() + 0.5 and a.normalized().dot(b.normalized()) > 0.7)
		else:
			f.body.visible = true
	return true
