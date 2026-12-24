# 座りモーションの腰・膝・足の位置を測る（丸太の高さ合わせ用）
extends Node3D

var h: Humanoid
var t := 0.0

func _ready() -> void:
	h = Humanoid.new().setup(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "ren")
	add_child(h)
	h.play("sit")

func _process(delta: float) -> void:
	t += delta
	if t > 1.5:
		var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
		for b in ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightFoot"]:
			var i := sk.find_bone(b)
			if i < 0:
				continue
			var p := sk.global_transform * sk.get_bone_global_pose(i).origin
			var loc := h.global_transform.affine_inverse() * p
			print("%s %.2f %.2f %.2f" % [b, loc.x, loc.y, loc.z])
		get_tree().quit()
