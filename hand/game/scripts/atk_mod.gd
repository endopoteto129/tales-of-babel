class_name AtkMod
extends SkeletonModifier3D
# 攻撃の動きの上のせ：胴のひねり、前後の倒し、腕の構えを骨に足す（値は moves.gd から body.gd が毎フレーム入れる）
# 骨格の座標：前=+Z、右手側=-X、上=+Y
var yaw := 0.0
var lean := 0.0
var side := 0.0
var low := 0.0               # 腰を落とす(m)
var wide := 0.0              # 足を前後に開く(m)
var arms := {"Right": [0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], "Left": [0.0, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]}   # 重み、上腕、前腕、刃の向き
var blade: Node3D            # 剣の持ち手。切っ先の向きは形から求める
var _tip := Vector3.ZERO
func _tip_dir() -> Vector3:
	if _tip == Vector3.ZERO:
		for mi: MeshInstance3D in blade.find_children("*", "MeshInstance3D", true, false):
			var t := mi.transform; var n: Node = mi.get_parent()
			while n != blade: t = (n as Node3D).transform * t; n = n.get_parent()
			_tip += t * mi.get_aabb().get_center()
		_tip = (blade.transform.basis * _tip).normalized()
	return _tip

# 足の位置を決めて、ひざを曲げる
func _legs(sk: Skeleton3D) -> void:
	var hips := sk.find_bone("Hips"); var ft := {}
	for s: String in ["Left", "Right"]:
		var f := sk.get_bone_global_pose(sk.find_bone(s + "Foot")); ft[s] = f
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + sk.get_bone_global_pose(sk.get_bone_parent(hips)).basis.inverse() * Vector3(0, -low, 0))
	for s: String in ["Left", "Right"]:
		var o := func(bn: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(s + bn)).origin
		var a: Vector3 = o.call("UpperLeg"); var k: Vector3 = o.call("LowerLeg"); var c: Vector3 = o.call("Foot")
		var l1 := a.distance_to(k); var l2 := k.distance_to(c)
		var to: Vector3 = (ft[s] as Transform3D).origin + Vector3(0.07 if s == "Left" else -0.07, 0, 0) * minf(1.0, wide * 4.0) + Vector3(0, 0, wide if s == "Left" else -wide)
		var d := clampf(a.distance_to(to), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995); var dir := (to - a).normalized()
		var pole := (Vector3(0.18 if s == "Left" else -0.18, 0, 1) - dir * dir.dot(Vector3(0.18 if s == "Left" else -0.18, 0, 1))).normalized()
		var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		_aim(sk, s + "UpperLeg", k - a, dir * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x)), 1.0)
		k = o.call("LowerLeg"); _aim(sk, s + "LowerLeg", o.call("Foot") - k, a + dir * d - k, 1.0)
		var fb := sk.find_bone(s + "Foot"); var pb := sk.get_bone_global_pose(sk.get_bone_parent(fb)).basis.orthonormalized()
		sk.set_bone_pose_rotation(fb, (pb.inverse() * (ft[s] as Transform3D).basis.orthonormalized()).get_rotation_quaternion())

func _turn(sk: Skeleton3D, bn: String, q: Quaternion) -> void:
	var b := sk.find_bone(bn)
	if b < 0: return
	var g := sk.get_bone_global_pose(b).basis.orthonormalized()
	var pb := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * Basis(q) * g).get_rotation_quaternion())

func _aim(sk: Skeleton3D, bn: String, cur: Vector3, to: Vector3, w: float) -> void:
	if cur.length() < 0.001 or to.length() < 0.001: return
	_turn(sk, bn, Quaternion.IDENTITY.slerp(Quaternion(cur.normalized(), to.normalized()), w))

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or not sk.is_inside_tree(): return
	if low + wide > 0.01: _legs(sk)
	if absf(yaw) + absf(lean) + absf(side) > 0.002:
		var rt := Vector3.RIGHT.rotated(Vector3.UP, yaw * 0.5)
		for p in [["Spine", 0.45], ["Chest", 0.55]]:
			_turn(sk, p[0], Quaternion(rt, lean * p[1]) * Quaternion(Vector3.BACK, side * p[1]) * Quaternion(Vector3.UP, yaw * p[1]))
		_turn(sk, "Neck", Quaternion(Vector3.UP, -yaw * 0.7) * Quaternion(rt, -lean * 0.6) * Quaternion(Vector3.BACK, -side * 0.6))   # 顔は敵を見たまま
	for s: String in arms:
		var a: Array = arms[s]; var w: float = a[0]
		if w < 0.01: continue
		var o := func(bn: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(s + bn)).origin
		_aim(sk, s + "UpperArm", o.call("LowerArm") - o.call("UpperArm"), a[1], w)
		_aim(sk, s + "LowerArm", o.call("Hand") - o.call("LowerArm"), a[2], w)
		if s == "Right" and blade and (a[3] as Vector3).length() > 0.01:
			var hb := sk.get_bone_global_pose(sk.find_bone("RightHand")).basis.orthonormalized()
			_aim(sk, "RightHand", hb * _tip_dir(), a[3], w)
