# 本番モデルの確認用シーン（アート班レビュー用）
# 使い方: godot --path . res://scenes/model_preview.tscn -- --view=lineup|party|face|pose|seq --char=ren --shots=1.5 --out=/tmp/x
extends Node3D

func _ready() -> void:
	Arena.build(self)
	var view := "lineup"
	var cid := "ren"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="): view = a.substr(7)
		if a.begins_with("--char="): cid = a.substr(7)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 35
	# 本番と同じ見え方：PC版ではポストプロセス（輪郭・色調・周辺減光）も掛ける
	if Look.is_pc():
		cam.attributes = Look.camera_attrs()
		Look.attach_post(cam)
	match view:
		"lineup":
			var yaws := [0.0, 35.0, 90.0, 180.0]
			for i in yaws.size():
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.position = Vector3(-1.8 + i * 1.2, 0, 0)
				h.rotation_degrees.y = 180.0 + yaws[i]
			cam.position = Vector3(0, 1.05, 6.4)
			cam.look_at(Vector3(0, 0.95, 0))
		"party":
			var ids := ["john", "angie", "ren", "sona", "nine"]
			for i in ids.size():
				var h := Humanoid.new().setup(ids[i])
				add_child(h)
				h.position = Vector3(-2.4 + i * 1.2, 0, 0)
				h.rotation_degrees.y = 180.0 + 15.0
				h.stance = false
			cam.position = Vector3(0, 1.1, 7.6)
			cam.look_at(Vector3(0, 0.95, 0))
		"legs":
			var h := Humanoid.new().setup(cid)
			add_child(h)
			h.rotation_degrees.y = 180.0 + 20.0
			if OS.get_cmdline_user_args().has("--noskin"):
				var b := h.vrm.find_child("Body", true, false) as MeshInstance3D
				var inv := StandardMaterial3D.new(); inv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; inv.albedo_color = Color(0,0,0,0)
				b.set_surface_override_material(0, inv)
			cam.fov = 30
			cam.position = Vector3(0, 0.7, 2.4)
			cam.look_at(Vector3(0, 0.6, 0))
		"enemies":
			var ids := ["wolf", "bat", "golem", "beast"]
			for i in ids.size():
				var c := Creature.new().setup(ids[i])
				add_child(c)
				c.position = Vector3(-4.5 + i * 3.0, 0, 0)
				c.rotation_degrees.y = 180.0
			var h := Humanoid.new().setup("ren")
			add_child(h)
			h.position = Vector3(-6.2, 0, 0.5)
			h.rotation_degrees.y = 180.0
			cam.position = Vector3(0, 2.4, 12.0)
			cam.look_at(Vector3(0, 1.2, 0))
		"clip":
			# 1つの動きを6コマ並べる（当たりの瞬間を探す用）: --clip=ual1/Punch_Cross
			var clip := "ual1/Idle"
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--clip="): clip = a2.substr(7)
			for i in 6:
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.position = Vector3(-3.75 + i * 1.5, 0, 0)
				h.rotation_degrees.y = 180.0 + 90.0
				if h.ap and h.ap.has_animation(clip):
					h.ap.play(clip)
					h.ap.seek(h.ap.get_animation(clip).length * i / 5.0, true)
					h.ap.pause()
					h.set_process(false)
			cam.position = Vector3(0, 1.2, 8.5)
			cam.look_at(Vector3(0, 1.0, 0))
		"vs", "vsface", "vsatk", "vsback":
			# 左=VRoid版、右=設定画から直接作った版
			for i in 2:
				Humanoid.force_vroid = i == 0
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.position = Vector3(-0.55 + i * 1.1, 0, 0) if view != "vsface" else Vector3(-0.24 + i * 0.48, 0, 0)
				h.rotation_degrees.y = 180.0 + 20.0
				if view == "vsback":
					h.rotation_degrees.y = 60.0
					h.run = 1.0
				if view == "vsatk":
					h.position.x *= 1.7
					h.play("atk2", 1.0)
					h.anim_t = 0.05
					h._vrm_anim()
					h.ap.seek(h.ap.current_animation_length * 0.35, true)
					h.ap.pause()
					h.set_process(false)
			Humanoid.force_vroid = false
			cam.fov = 22 if view == "vsface" else 30
			cam.position = Vector3(0, 1.62, 1.7) if view == "vsface" else Vector3(0, 1.15, 4.2)
			cam.look_at(Vector3(0, 1.58, 0) if view == "vsface" else Vector3(0, 0.95, 0))
		"faces":
			var ex := ["normal", "blink", "angry", "hurt", "smile", "talk", "surprise", "smirk"]
			for i in 8:
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.expr = ex[i]
				h.position = Vector3(-0.68 + (i % 4) * 0.45, 0.42 if i < 4 else 0.0, 0.0 if i < 4 else 0.35)
				h.rotation_degrees.y = 180.0
			cam.fov = 26
			cam.position = Vector3(0, 1.95, 2.2)
			cam.look_at(Vector3(0, 1.82, 0))
		"face":
			var h := Humanoid.new().setup(cid)
			add_child(h)
			h.rotation_degrees.y = 180.0 + 20.0
			cam.fov = 22
			cam.position = Vector3(0, 1.72, 1.15)
			cam.look_at(Vector3(0, 1.66, 0))
		"pose", "seq":
			var anims := [["run", 0.0], ["atk2", 0.5], ["cast", 0.8], ["dodge", 0.5]]
			if view == "seq":
				anims = [["atk1", 0.15], ["atk1", 0.35], ["atk1", 0.55], ["atk1", 0.8]]
			for i in anims.size():
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.position = Vector3(-1.9 + i * 1.3, 0, 0)
				h.rotation_degrees.y = 180.0 + 35.0
				h.stance = true
				if anims[i][0] == "run":
					h.run = 1.0
				else:
					h.play(anims[i][0], 1.0)
					h.anim_t = 0.05
					if h.ap:
						h._vrm_anim()
						h.ap.seek(h.ap.current_animation_length * anims[i][1], true)
						h.ap.pause()
						h.set_process(false)
					else:
						h.anim_t = anims[i][1]
			cam.position = Vector3(0, 1.3, 6.8)
			cam.look_at(Vector3(0, 0.9, 0))
