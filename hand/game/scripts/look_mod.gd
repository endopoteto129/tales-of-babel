extends SkeletonModifier3D
# 会話や場面の演技：目線の先へ首と胸を向け、うなずき・首かしげ・前かがみを足す
# 骨格の座標：前=+Z、上=+Y、本人の左=+X
const SHARE := {"Chest": 0.12, "UpperChest": 0.16, "Neck": 0.27, "Head": 0.45}
var want := Vector3.INF      # 見る先（世界座標）。INF なら前を向く
var speed := 5.0
var tilt := 0.0              # 首をかしげる（ラジアン。＋で本人の左へ）
var nod := 0.0               # うつむく（＋で下）
var lean := 0.0              # 背中を前へ倒す
var yaw := 0.0
var pitch := 0.0
var _tilt := 0.0
var _nod := 0.0
var _lean := 0.0
var rest := Vector2.ZERO     # 首で向ききれなかった分（瞳を動かす量。左右・上下のラジアン）
var act_w := 0.0
# 立ち姿：脚の開きを狭める割合（0=モーションのまま、1=足をそろえる）。立っている時だけ
var legs_in := 0.0
var stand_w := 0.0           # humanoid.gd が、立ち止まっている間だけ 1 にする
# 手の置き場所：左右それぞれ {c=体の中心からの横（m、外が＋）, y, z（腕の長さの割合）, el=ひじの向き} か {at=世界座標, reach}
var hands := {"Left": null, "Right": null}
var _hw := {"Left": 0.0, "Right": 0.0}
var _hd := {"Left": null, "Right": null}
var _legs := 0.0
var arms_out := 0.0          # 下ろした腕を体から離す角度（ラジアン）。袖とすそが広い人物だけ
var sway := Vector2.ZERO     # 走りの体の傾き（x=前へ＋、y=右へ＋。ラジアン）。humanoid.gd が毎フレーム入れる

func _pos(sk: Skeleton3D, bn: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bn)).origin

func _aim(sk: Skeleton3D, bn: String, cur: Vector3, to: Vector3) -> void:
	if cur.length() > 0.001 and to.length() > 0.001:
		_turn(sk, bn, Quaternion(cur.normalized(), to.normalized()))

func _narrow(sk: Skeleton3D, k: float) -> void:
	var hips := sk.find_bone("Hips")
	var low := 0.0
	for s: String in ["Left", "Right"]:
		var foot := sk.find_bone(s + "Foot")
		var g := sk.get_bone_global_pose(foot).basis.orthonormalized()
		var a := _pos(sk, s + "UpperLeg")
		var f := _pos(sk, s + "Foot")
		var y0 := f.y
		var to := f - a
		to.x *= 1.0 - k
		to.z *= 1.0 - k * 0.55
		_aim(sk, s + "UpperLeg", f - a, to)
		# 足の裏は地面のまま。つま先の開きだけ少し戻す
		var toe := g * sk.get_bone_global_rest(foot).basis.orthonormalized().inverse() * Vector3.BACK
		var yw := atan2(toe.x, toe.z)
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(foot)).basis.orthonormalized()
		sk.set_bone_pose_rotation(foot, (pb.inverse() * Basis(Vector3.UP, -yw * k * 0.6) * g).get_rotation_quaternion())
		low = minf(low, _pos(sk, s + "Foot").y - y0)
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0, -low, 0))

func _hand(sk: Skeleton3D, s: String, h: Dictionary, w: float) -> void:
	var a := _pos(sk, s + "UpperArm")
	var e := _pos(sk, s + "LowerArm")
	var c := _pos(sk, s + "Hand")
	var l1 := a.distance_to(e)
	var l2 := e.distance_to(c)
	var ln := l1 + l2
	var out := 1.0 if s == "Left" else -1.0
	var t: Vector3
	if h.has("at"):
		var wp: Vector3 = h.at
		t = a + (sk.global_transform.affine_inverse() * wp - a).limit_length(ln * float(h.get("reach", 0.97)))
	elif h.has("rel"):   # 上胸からの位置（本人の左、上、前。m）
		var ub := sk.find_bone("UpperChest"); var ug := sk.get_bone_global_pose(ub)
		t = ug.origin + ug.basis.orthonormalized() * sk.get_bone_global_rest(ub).basis.orthonormalized().inverse() * (h.rel as Vector3)
	else:
		t = Vector3(out * float(h.c), a.y + ln * float(h.y), a.z + ln * float(h.z))
	t = c.lerp(t, w)
	var d := clampf(a.distance_to(t), absf(l1 - l2) + 0.02, ln * 0.995)
	var dir := (t - a).normalized()
	var el: Vector3 = h.get("el", Vector3(0.7, -1.0, -0.3))
	var pole := (e - a).lerp(Vector3(el.x * out, el.y, el.z).normalized() * l1, w)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var elbow := a + dir * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x))
	_aim(sk, s + "UpperArm", e - a, elbow - a)
	e = _pos(sk, s + "LowerArm")
	_aim(sk, s + "LowerArm", _pos(sk, s + "Hand") - e, a + dir * d - e)
	if h.has("fd"):   # 指の向き fd と、手の甲の向き bk（骨格の座標）。curl=指の曲げ
		var hb := sk.find_bone(s + "Hand"); var fd0: Vector3 = (h.fd as Vector3).normalized(); var bk: Vector3 = h.bk; bk = (bk - fd0 * bk.dot(fd0)).normalized()
		var rest_f := Vector3(out, 0, 0); var want_b := Basis(fd0, bk, fd0.cross(bk)) * Basis(rest_f, Vector3.UP, rest_f.cross(Vector3.UP)).inverse()
		var gb := sk.get_bone_global_pose(hb).basis.orthonormalized(); var to_b := want_b * sk.get_bone_global_rest(hb).basis.orthonormalized()
		var pb0 := sk.get_bone_global_pose(sk.get_bone_parent(hb)).basis.orthonormalized()
		sk.set_bone_pose_rotation(hb, pb0.inverse().get_rotation_quaternion() * gb.get_rotation_quaternion().slerp(to_b.get_rotation_quaternion(), w))
		for fg: String in ["Index", "Middle", "Ring", "Little"]:
			for j: String in ["Proximal", "Intermediate", "Distal"]:
				var b := sk.find_bone(s + fg + j)
				if b >= 0: sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, float(h.curl)), w))
	if h.has("palm"):   # 頭に置く手：手のひらを寝かせ、指を先へ伸ばす
		var pd := Vector3(dir.x, 0.0, dir.z).normalized() + Vector3(0, float(h.palm), 0)
		var fd := _pos(sk, s + "MiddleProximal") - _pos(sk, s + "Hand")
		_aim(sk, s + "Hand", fd, fd.lerp(pd.normalized() * fd.length(), w))
	if h.has("shake"):   # 握手：親指を上へ向ける
		var hp := _pos(sk, s + "Hand")
		var ax := (_pos(sk, s + "MiddleProximal") - hp).normalized()
		var th := _pos(sk, s + "IndexProximal") - _pos(sk, s + "LittleProximal"); th = th - ax * th.dot(ax)
		var up := Vector3.UP - ax * ax.y
		_turn(sk, s + "Hand", Quaternion.IDENTITY.slerp(Quaternion(ax, th.signed_angle_to(up, ax)), w))
	if h.has("at"):   # 差し出す手は、握りこぶしを開く
		for fg: String in ["Thumb", "Index", "Middle", "Ring", "Little"]:
			for j: String in ["Metacarpal", "Proximal", "Intermediate", "Distal"]:
				var b := sk.find_bone(s + fg + j)
				if b >= 0:
					var grip: float = h.get("shake", 0.0)   # 相手の手を包む曲げ
					var bend: float = grip * 0.35 if fg == "Thumb" else {"Middle": 0.12, "Ring": 0.18, "Little": 0.24}.get(fg, 0.05) + (0.0 if fg == "Thumb" else grip)
					sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, bend), w))

func _turn(sk: Skeleton3D, bn: String, q: Quaternion) -> void:
	var b := sk.find_bone(bn)
	if b < 0:
		return
	var g := sk.get_bone_global_pose(b).basis.orthonormalized()
	var pb := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * Basis(q) * g).get_rotation_quaternion())

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or not sk.is_inside_tree():   # 場面の切り替え中
		return
	var dt := get_process_delta_time()
	var k := 1.0 - exp(-dt * speed)
	_legs = lerpf(_legs, legs_in * stand_w, 1.0 - exp(-dt * 9.0))
	if _legs > 0.01:
		_narrow(sk, _legs)
	if arms_out > 0.0:
		for s: String in ["Left", "Right"]:
			var d := (_pos(sk, s + "Hand") - _pos(sk, s + "UpperArm")).normalized(); var o := 1.0 if s == "Left" else -1.0
			var w := smoothstep(0.35, 0.85, -d.y) * (1.0 - smoothstep(0.15, 0.6, d.x * o)) * (1.0 - smoothstep(0.35, 0.8, absf(d.z)))
			_turn(sk, s + "UpperArm", Quaternion(Vector3.BACK, o * arms_out * w))
			for fg: String in ["Index", "Middle", "Ring", "Little"]:   # 下ろした手は、軽く握る
				for j: String in ["Proximal", "Intermediate"]:
					var fb := sk.find_bone(s + fg + j)
					if fb >= 0: sk.set_bone_pose_rotation(fb, sk.get_bone_pose_rotation(fb).slerp(sk.get_bone_rest(fb).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, 0.75 if fg != "Index" else 0.55), w))
	if sway.length() > 0.003:
		# 腰から傾け、頭は起こして前を見たままにする
		_turn(sk, "Hips", Quaternion(Vector3.RIGHT, sway.x * 0.55) * Quaternion(Vector3.BACK, sway.y * 0.6))
		_turn(sk, "Chest", Quaternion(Vector3.RIGHT, sway.x * 0.45) * Quaternion(Vector3.BACK, sway.y * 0.4))
		_turn(sk, "Neck", Quaternion(Vector3.RIGHT, -sway.x * 0.6) * Quaternion(Vector3.BACK, -sway.y * 0.7))
	var on := want != Vector3.INF or absf(tilt) + absf(nod) + absf(lean) > 0.001
	act_w = lerpf(act_w, 1.0 if on else 0.0, 1.0 - exp(-dt * 6.0))
	if act_w < 0.004:
		yaw = 0.0; pitch = 0.0; rest = Vector2.ZERO
		_hands(sk, dt)
		return
	var ty := 0.0
	var tp := 0.0
	rest = Vector2.ZERO
	if want != Vector3.INF:
		var hb := sk.find_bone("Head")
		var hp := sk.get_bone_global_pose(hb)
		# 今のモーションで顔が向いている方向からの差を求める
		var fwd := (hp.basis.orthonormalized() * sk.get_bone_global_rest(hb).basis.orthonormalized().inverse() * Vector3.BACK).normalized()
		var d := (sk.global_transform.affine_inverse() * want - (hp.origin + Vector3(0, 0.07, 0))).normalized()
		var ay := wrapf(atan2(d.x, d.z) - atan2(fwd.x, fwd.z), -PI, PI)
		var ap := asin(clampf(fwd.y, -1, 1)) - asin(clampf(d.y, -1, 1))   # ＋で下
		ty = clampf(ay * 0.86, -1.15, 1.15)
		tp = clampf(ap * 0.8, -0.55, 0.5)
		rest = Vector2(clampf(ay - yaw, -0.6, 0.6), clampf(yaw * 0.0 + ap - pitch, -0.5, 0.5))
	yaw = lerpf(yaw, ty, k)
	pitch = lerpf(pitch, tp, k)
	_tilt = lerpf(_tilt, tilt, k)
	_nod = lerpf(_nod, nod, k)
	_lean = lerpf(_lean, lean, k)
	if absf(_lean) > 0.001:
		_turn(sk, "Spine", Quaternion(Vector3.RIGHT, _lean * 0.6 * act_w))
	for bn: String in SHARE:
		var s: float = SHARE[bn] * act_w
		var q := Quaternion(Vector3.UP, yaw * s) 
		var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
		q = Quaternion(right, (pitch + _nod) * (s if bn != "Chest" else 0.0)) * q
		if bn == "Head" or bn == "Neck":
			q = Quaternion(Vector3.BACK.rotated(Vector3.UP, yaw), -_tilt * 0.5 * act_w) * q
		_turn(sk, bn, q)
	if absf(_lean) > 0.001:
		_turn(sk, "Neck", Quaternion(Vector3.RIGHT, -_lean * 0.35 * act_w))
	_hands(sk, dt)

# 広い袖口：腕を水平に近づけるほど、袖口の下側が重さで垂れる
func _sleeves(sk: Skeleton3D) -> void:
	for s: String in ["Left", "Right"]:
		var b := sk.find_bone("Sleeve" + s.left(1) + "_0")
		if b < 0: return
		sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion())
		var d := (_pos(sk, s + "Hand") - _pos(sk, s + "LowerArm")).normalized(); var ax := d.cross(Vector3.DOWN)
		var lv := smoothstep(0.1, 1.0, ax.length())
		sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin + sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized().inverse() * ((d * -0.035 + Vector3.UP * 0.022) * lv))   # 水平に上げると、袖が少しひじへずり落ちて手が出る
		if ax.length() > 0.05: _turn(sk, sk.get_bone_name(b), Quaternion(ax.normalized(), 0.30 * lv))

func _hands(sk: Skeleton3D, dt: float) -> void:
	for s: String in ["Left", "Right"]:
		var h = hands[s]
		if h != null:
			_hd[s] = h
		_hw[s] = move_toward(_hw[s], 1.0 if h != null else 0.0, dt * 3.2)
		if _hw[s] > 0.0:
			_hand(sk, s, _hd[s], smoothstep(0.0, 1.0, _hw[s]))
	_sleeves(sk)
