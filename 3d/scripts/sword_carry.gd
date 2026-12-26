extends SkeletonModifier3D
# 走りと立ちの時、剣の持ち方を直す：モーション集の走りは素手用で、刃が顔の前に立ってしまうため、
# 走りは腕を後ろへ下ろして剣を引き、立ちは切っ先を下げて体の横に持つ
# 骨格の座標：前=+Z、右手側=-X、上=+Y
var blade: Node3D          # 剣（切っ先が -Y）
var run_dir := Vector3(-0.42, -0.3, -0.85)   # 走りの時の切っ先の向き
var run_w := 0.0
var idle_w := 0.0
var phase := 0.0

func _aim(sk: Skeleton3D, b: int, cur: Vector3, to: Vector3, w: float) -> void:
	var g := sk.get_bone_global_pose(b)
	var q := Quaternion.IDENTITY.slerp(Quaternion(cur.normalized(), to.normalized()), w)
	var pb := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (pb.inverse() * Basis(q) * g.basis.orthonormalized()).get_rotation_quaternion())

func _process_modification() -> void:
	if blade == null or (run_w < 0.01 and idle_w < 0.01):
		return
	var sk := get_skeleton()
	var ua := sk.find_bone("RightUpperArm")
	var la := sk.find_bone("RightLowerArm")
	var ha := sk.find_bone("RightHand")
	var sw := sin(phase) * 0.12
	if run_w > 0.01:
		var p := func(b: int) -> Vector3: return sk.get_bone_global_pose(b).origin
		_aim(sk, ua, p.call(la) - p.call(ua), Vector3(-0.5, -0.8, -0.42 + sw), run_w)
		_aim(sk, la, p.call(ha) - p.call(la), Vector3(-0.28, -0.86, -0.3 + sw), run_w)
	var hb := sk.get_bone_global_pose(ha).basis.orthonormalized()
	var cur := (hb * (blade.transform.basis * Vector3(0, -1, 0))).normalized()
	var to := (run_dir + Vector3(0, sw * 0.5, 0)).normalized().slerp(Vector3(-0.3, -0.8, 0.52).normalized(), idle_w / maxf(0.01, idle_w + run_w))
	_aim(sk, ha, cur, to, clampf(idle_w + run_w, 0.0, 1.0))
