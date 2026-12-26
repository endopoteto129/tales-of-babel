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
	if view == "gait":
		await _gait(cid, cam)
		return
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
		"beastreel":
			var c := Creature.new().setup(cid)
			add_child(c)
			c.rotation_degrees.y = 180.0
			_beast_reel(c, cam)
		"beast":
			# 敵1体の動きを並べる： --char=wolf
			var big := {"golem": 2.0, "beast": 2.8}.get(cid, 1.0) as float
			var ks := [["idle", 0.0, 0.0], ["idle", 0.2, 1.0], ["windup", 0.4, 0.0], ["attack", 0.12, 0.0], ["attack", 0.3, 0.0], ["hurt", 0.1, 0.0]]
			if cid == "beast":
				ks = [["idle", 0.0, 0.0], ["idle", 0.4, 1.0], ["windup", 0.4, 0.0], ["roar", 0.5, 0.0], ["swipe_windup", 0.45, 0.0], ["swipe", 0.2, 0.0]]
			for a3 in OS.get_cmdline_user_args():   # 1つの動きを6つの時刻で見る： --only=swipe
				if a3.begins_with("--only="):
					ks = []
					for j in 6: ks.append([a3.substr(7), 0.06 + j * 0.09, 0.0])
			for i in ks.size():
				var c := Creature.new().setup(cid)
				add_child(c)
				c.position = Vector3(-2.6 + (i % 3) * 2.6, 0, 0.6 if i < 3 else -2.2) * big
				c.rotation_degrees.y = 180.0 + 50.0
				c.moving = ks[i][2]
				var key: String = "walk" if ks[i][2] > 0.0 else ks[i][0]
				c.set_process(false)
				if c.ap:
					c.ap.play(key)
					c.ap.seek(ks[i][1], true)
					c.ap.pause()
			cam.position = Vector3(0, 2.2, 7.4) * big
			cam.look_at(Vector3(0, 0.7, -0.4) * big)
		"beastorbit":
			# 敵1体を4方向から並べる： --char=wolf（env CLIP=attack T=0.2 で動きの途中）
			var bg := {"golem": 2.0, "beast": 2.9, "bat": 1.25, "pots": 0.42}.get(cid, 1.0) as float
			var clip := OS.get_environment("CLIP") if OS.has_environment("CLIP") else "idle"
			for i in 4:
				var c := Creature.new().setup(cid)
				add_child(c)
				c.position = Vector3((-2.85 + i * 1.9) * bg, 0.0, 0)
				c.rotation_degrees.y = 180.0 + [25.0, 90.0, 180.0, -50.0][i]
				c.set_process(false)
				if c.ap:
					c.ap.play(clip)
					c.ap.seek(OS.get_environment("T").to_float(), true)
					c.ap.pause()
			cam.fov = 17
			cam.position = Vector3(0, 1.1 * bg if cid != "pots" else 1.45, 7.0 * bg)
			cam.look_at(Vector3(0, (1.0 if cid == "bat" else 0.62) * bg if cid != "pots" else 1.32, 0))
		"reel":
			# 動画用：並べて一通り動かす  --cast=ren,sona （--fixed-fps 30 --write-movie と併用）
			var cast := "ren,sona"
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--cast="): cast = a2.substr(7)
			var hs: Array[Humanoid] = []
			for c in cast.split(","):
				var h := Humanoid.new().setup(c)
				add_child(h)
				h.position = Vector3((hs.size() - (cast.split(",").size() - 1) * 0.5) * 1.5, 0, 0)
				h.rotation_degrees.y = 180.0
				hs.append(h)
			cam.fov = 32
			_reel(hs, cam)
		"orbit":
			# 1人の頭を、下・水平・上から8方向ずつ撮る（--char=, 3行8列を1枚に）。DIST で距離、ROWS=-25,0,25
			var h := Humanoid.new().setup(cid)
			add_child(h)
			h.rotation_degrees.y = 180.0
			_orbit(h, cam)
		"headreel":
			# 動画用：1人ずつ、頭のまわりを高さを変えながら一周する（1人4秒）  --cast=ren,sona
			var hc := "ren,nine,angie,sona,john"
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--cast="): hc = a2.substr(7)
			cam.fov = 22
			_head_reel(hc.split(","), cam)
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
		"fx":
			# 技の演出を種類ごとに並べ、同じものを時間差で2段に出す
			Fx.root = self
			for r in 2:
				var tm := get_tree().create_timer(0.36 if r == 0 else 0.48)
				tm.timeout.connect(func():
					var z := -r * 3.2
					var at := func(i: int) -> Vector3: return Vector3((i - 3.5) * 2.1, 0.0, z)
					Fx.slash(Transform3D(Basis.looking_at(Vector3(0, -0.8, -1)), at.call(0) + Vector3(0, 1, 0)), Color(1.0, 0.45, 0.35), 1.2, 2.4, 0.4)
					Fx.burst(at.call(1) + Vector3(0, 1, 0), Color(1.0, 0.75, 0.3), 1.2)
					Fx.sparks(at.call(1) + Vector3(0, 1, 0), Color(1.0, 0.75, 0.3), 8)
					Fx.ring(at.call(2), Color(0.5, 0.8, 1.0), 2.0)
					Fx.pillar(at.call(3), Color(0.4, 0.9, 0.6), 1.0, 3.0)
					Fx.fire_pillar(at.call(4), 1.0, 3.0)
					Fx.circle(at.call(5), Color(1.0, 0.5, 0.9), 2.2)
					Fx.dust(at.call(6), 0.6)
					Fx.bolt(at.call(7), Color(0.6, 0.6, 1.0), 4.0))
			cam.fov = 40
			cam.position = Vector3(0, 4.6, 11.0)
			cam.look_at(Vector3(0, 0.9, -1.0))
		"clips":
			# 1人の動きを6つの場面で並べる（--anim=<clip> --yaw=度）。揺れものも動かしたまま撮る
			var an := OS.get_environment("ANIM") if OS.get_environment("ANIM") != "" else "atk1"
			var yw := float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else 180.0
			for i in 6:
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.position = Vector3(((i % 6) - 2.5) * 1.5, 0, 0)
				h.rotation_degrees.y = 180.0 + yw
				if an == "run":
					h.run = 1.0
				else:
					get_tree().create_timer(0.75 - i * 0.12).timeout.connect(func(): h.play(an, 1.0))
			cam.fov = 13
			cam.position = Vector3(0, 1.3, 9.6)
			cam.look_at(Vector3(0, 1.0, 0))
		"combo":
			# 通常攻撃を実戦の長さで並べる：横=1発ごとに5つの時刻、縦=何発目か（--char=<id> env YAW）。撮る時刻は0.55秒
			Fx.root = self
			var steps: Array = load("res://data/battle_data.gd").CHARS[cid].combo
			var yw2 := OS.get_environment("YAW").to_float()
			for r in steps.size():
				for i in 5:
					var h := Humanoid.new().setup(cid)
					add_child(h)
					h.stance = true
					h.position = Vector3((i - 2) * 2.1, 30.0 - r * 2.3, 0)
					h.rotation_degrees.y = 180.0 + yw2
					var ln: float = steps[r].len
					var ht: float = steps[r].hit[0]
					var at: float = [ht * 0.45, ht * 0.8, ht, ht + (ln - ht) * 0.2, ln * 0.92][i]
					get_tree().create_timer(0.55 - at).timeout.connect(func(): h.play(steps[r].anim, ln, steps[r].hit[0]))
					if i >= 2 and steps[r].get("fx", "") == "slash":
						get_tree().create_timer(0.55 - at + ht).timeout.connect(func():
							if h.trail_mesh(): Fx.blade(h.global_transform, h.trail_mesh(), load("res://data/battle_data.gd").CHARS[cid].color))
			cam.fov = 12
			cam.position = Vector3(0, 31.0 - (steps.size() - 1) * 1.15, 11.0 * steps.size())
			cam.look_at(Vector3(0, 31.0 - (steps.size() - 1) * 1.15, 0))
		"heads":
			# 5人の顔を正面・斜め・横で並べる（--char=<id> なら1人を6方向）
			var ids := ["ren", "sona", "angie", "john", "nine"]
			var one: bool = ("--char=" in " ".join(OS.get_cmdline_user_args()))
			var yaws := [0.0, 35.0, 80.0] if not one else [0.0, 25.0, 45.0, 80.0, -30.0, -60.0]
			for i in (6 if one else 15):
				var h := Humanoid.new().setup(cid if one else ids[i % 5])
				add_child(h)
				var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
				var hy := sk.get_bone_global_rest(sk.find_bone("Head")).origin.y * sk.global_transform.basis.get_scale().y
				h.position = Vector3(((i % 3) - 1) * 0.62, 6.0 + (i / 3) * 3.0 - hy, 0) if one else Vector3(((i % 5) - 2) * 0.52, 6.0 + (i / 5) * 3.0 - hy, 0)
				h.rotation_degrees.y = 180.0 + yaws[i if one else i / 5]
			cam.fov = 20 if one else 26
			cam.position = Vector3(0, 0.12, 1.75 if one else 2.0)
			var pit := deg_to_rad(OS.get_environment("PITCH").to_float())   # カメラの高さ（+で上から）
			if pit != 0.0:
				cam.position = Vector3(0, 0.1 + sin(pit) * 1.9, cos(pit) * 1.9)
			cam.look_at(Vector3(0, 0.1, 0))
			cam.position.y += 6.0 + 3.0 * float(OS.get_environment("ROW").to_int())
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
		"gest":
			var gs := ["idle", "clasp", "cheer", "back", "front", "chest", "point", "reach"]
			for i in 8:
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.rotation_degrees.y = 180.0 + 25.0
				h.position = Vector3((i - 3.5) * 1.15, 10.0, 0)
				if h.weapon: h.weapon.visible = false
				if i > 0:
					h.gest(gs[i], h.position + Vector3(-1.0, 1.6, 3.0) if i == 6 else h.position + Vector3(0.0, 1.0, 1.0))
			cam.fov = 26
			cam.position = Vector3(0, 11.2, 11.5)
			cam.look_at(Vector3(0, 11.0, 0))
		"act":
			# 演技の確認：同じ人を、見る先・表情・口を変えて並べる
			var tests := [["", Vector3(0, 0, 9), 0.0, 0.0, 0.0], ["", Vector3(3, 0.6, 1.5), 0.0, 0.0, 0.0], ["smile", Vector3(-3, 0, 1.5), 0.15, 0.0, 0.0],
				["surprise", Vector3(0.5, 3, 2), 0.0, 0.0, 0.0], ["angry", Vector3(0, -0.4, 3), 0.0, 0.1, 0.35], ["", Vector3(5, 0, -0.5), 0.0, 0.0, 0.0]]
			var hh: float = {"nine": 1.18, "ren": 1.62}.get(cid, 1.55)
			for i in 6:
				var h := Humanoid.new().setup(cid)
				add_child(h)
				h.rotation_degrees.y = 180.0
				h.position = Vector3(((i % 6) - 2.5) * 0.52, 11.28 - hh, 0)
				var c: Array = tests[i % 6]
				h.act(c[0], h.position + Vector3(0, hh, 0) + c[1], c[2], c[3], c[4])
				h.speaking = 2.0 if i % 6 == 4 else (1.0 if i % 6 == 1 else 0.0)
			cam.fov = 9
			cam.position = Vector3(0, 11.28, 11.0)
			cam.look_at(Vector3(0, 11.28, 0))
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

func _orbit(h: Humanoid, cam: Camera3D) -> void:
	var out := OS.get_environment("ORB")
	cam.fov = 20
	for i in 12: await get_tree().process_frame
	h.process_mode = Node.PROCESS_MODE_DISABLED   # 揺れとまばたきを止めて、同じ瞬間を撮る
	var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
	var y := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin + Vector3(0, 0.1, 0)
	if OS.has_environment("LOOKY"): y.y = float(OS.get_environment("LOOKY"))   # 全身を撮るとき、見る高さ（m）
	if OS.has_environment("HEADONLY"): _head_only(h, sk)   # 首から上だけを残す（下からの角度で体が隠さない）
	if OS.has_environment("FOV"): cam.fov = float(OS.get_environment("FOV"))
	var yaws := [0.0, 25.0, 45.0, 65.0, 90.0, 135.0, 180.0, -45.0]
	if OS.has_environment("YAWS"):
		yaws = Array(OS.get_environment("YAWS").split_floats(","))
	var rows := [25.0, 0.0, -25.0]
	if OS.has_environment("ROWS"):
		rows = Array(OS.get_environment("ROWS").split_floats(","))
	var dist := float(OS.get_environment("DIST")) if OS.has_environment("DIST") else 1.5
	var fid := OS.get_environment("FID").split(",", false)   # 列ごとの表情の番号
	for r in rows.size():
		for c in yaws.size():
			if fid.size() > c:
				h._face_mi.set_instance_shader_parameter("face_id", int(fid[c]))
				if h.face3d: h.face3d.tick(0.0, int(fid[c]), -1, Vector2.ZERO)
			var a := deg_to_rad(yaws[c]); var p := deg_to_rad(rows[r])
			cam.position = y + Vector3(sin(a) * cos(p), sin(p), cos(a) * cos(p)) * dist
			cam.look_at(y)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/o_%d_%d.jpg" % [out, r, c], 0.95)
	get_tree().quit()
func _head_only(h: Humanoid, sk: Skeleton3D) -> void:
	var mi := h._face_mi
	var keep := {}
	for b in mi.skin.get_bind_count():
		var i := sk.find_bone(mi.skin.get_bind_name(b)) if mi.skin.get_bind_name(b) != &"" else mi.skin.get_bind_bone(b)
		while i >= 0 and not sk.get_bone_name(i) in ["Head", "Neck"]: i = sk.get_bone_parent(i)
		keep[b] = i >= 0
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var bn: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var wt: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var st := bn.size() / nv
		var ok := PackedByteArray(); ok.resize(nv)
		for v in nv:
			var w := 0.0
			for k in st: if keep[bn[v * st + k]]: w += wt[v * st + k]
			ok[v] = 1 if w > 0.5 else 0
		var ix := PackedInt32Array()
		var src: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, src.size(), 3):
			if ok[src[t]] + ok[src[t + 1]] + ok[src[t + 2]] == 3: ix.append_array([src[t], src[t + 1], src[t + 2]])
		a[Mesh.ARRAY_INDEX] = ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if st == 8 else 0)
		out.surface_set_material(s, mi.mesh.surface_get_material(s))
	mi.mesh = out
func _head_reel(ids: PackedStringArray, cam: Camera3D) -> void:
	var hs := {}
	for id in ids:   # 先に全員を立たせ、構えと揺れものが落ち着いてから1人ずつ映す
		var n := Humanoid.new().setup(id)
		add_child(n)
		n.rotation_degrees.y = 180.0
		n.visible = false
		if n.weapon: n.weapon.visible = false
		hs[id] = n
	for id in ids:
		var h: Humanoid = hs[id]
		h.visible = true
		var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
		var t := 0.0
		while t < 4.0:
			var y := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin + Vector3(0, 0.1, 0)
			var a := TAU * smoothstep(0.0, 1.0, t / 4.0)
			var p := deg_to_rad(28.0) * sin(TAU * t / 4.0)   # 前半は上から、後半は下から
			cam.position = y + Vector3(sin(a) * cos(p), sin(p), cos(a) * cos(p)) * (2.1 if id == "angie" else 1.5)
			cam.look_at(y)
			await get_tree().process_frame
			t += get_process_delta_time()
		h.queue_free()
	get_tree().quit()
func _reel(hs: Array[Humanoid], cam: Camera3D) -> void:
	# [開始秒, 動き, 長さ, カメラの角度, 距離, 高さ]
	var plan := [[0.0, "", 0.0, 0.0, 4.6, 1.0], [2.0, "run", 0.0, 60.0, 4.6, 1.0], [4.2, "stance", 0.0, 150.0, 4.6, 1.0], [4.5, "atk1", 0.55, 170.0, 4.6, 1.0], [5.1, "atk2", 0.55, 190.0, 4.6, 1.0], [5.7, "atk3", 0.7, 210.0, 4.6, 1.0],
		[6.6, "cast", 1.2, 260.0, 4.4, 1.0], [8.0, "dodge", 0.9, 300.0, 4.6, 0.8], [9.2, "smile", 0.0, 350.0, 2.6, 1.35], [11.0, "end", 0.0, 372.0, 2.2, 1.4]]
	var t := 0.0
	var k := -1
	while t < 11.0:
		if k + 1 < plan.size() and t >= plan[k + 1][0]:
			k += 1
			var a: String = plan[k][1]
			for h in hs:
				h.run = 1.0 if a == "run" else 0.0
				h.stance = t >= 4.2 and t < 9.0
				h.expr = "smile" if a == "smile" else ""
				if plan[k][2] > 0.0: h.play(a, plan[k][2])
		var p: Array = plan[k]
		var q: Array = plan[mini(k + 1, plan.size() - 1)]
		var f: float = clampf((t - p[0]) / maxf(q[0] - p[0], 0.01), 0.0, 1.0)
		var ang := deg_to_rad(lerpf(p[3], q[3], f))
		var d: float = lerpf(p[4], q[4], f) * (1.0 + maxf(0.0, hs.size() - 2) * 0.24)
		var y: float = lerpf(p[5], q[5], f)
		cam.position = Vector3(sin(ang) * d, y + 0.25, cos(ang) * d)
		cam.look_at(Vector3(0, y, 0))
		await get_tree().process_frame
		t += get_process_delta_time()
	get_tree().quit()


func _beast_reel(c: Creature, cam: Camera3D) -> void:
	# [開始秒, 動き, 歩くか]
	var plan := [[0.0, "idle", 0.0], [0.9, "idle", 1.0], [2.6, "idle", 0.0], [2.8, "windup", 0.0], [3.6, "attack", 0.0], [4.3, "idle", 0.0], [4.7, "hurt", 0.0], [5.0, "idle", 0.0], [5.4, "end", 0.0]]
	var d := 4.6
	var y := 0.75
	if c.kind == "bat":
		y = 1.4
	elif c.kind == "golem":
		d = 7.6; y = 1.6
	elif c.kind == "beast":
		d = 11.0; y = 1.7
		plan = [[0.0, "idle", 0.0], [0.8, "idle", 1.0], [3.2, "roar", 0.0], [4.7, "swipe_windup", 0.0], [5.4, "swipe", 0.0], [6.1, "windup", 0.0], [6.9, "attack", 0.0], [7.6, "hold", 0.0], [9.2, "end", 0.0]]
	var t := 0.0
	var k := -1
	while t < plan[-1][0]:
		if t >= plan[k + 1][0]:
			k += 1
			c.play(plan[k][1])
			c.moving = plan[k][2]
		var ang := deg_to_rad(-20.0 + t * 26.0)
		cam.position = Vector3(sin(ang) * d, y * 1.25, cos(ang) * d)
		cam.look_at(Vector3(0, y, 0))
		await get_tree().process_frame
		t += get_process_delta_time()
	get_tree().quit()

# 動きのつなぎの確認：走り出し→止まる→引き返す→歩く を横から追い、決めた時刻だけ描いて保存する
func _gait(cid: String, cam: Camera3D) -> void:
	var h := Humanoid.new().setup(cid)
	add_child(h)
	h.position = Vector3(-3, 0, 0)
	h.rotation.y = -PI / 2
	cam.fov = 22
	var out := "/tmp/gait"
	var top := 6.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--top="): top = float(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	var shots := [0.98, 1.05, 1.1, 1.15, 1.2, 1.3, 1.45, 1.6, 1.98, 2.05, 2.1, 2.15, 2.2, 2.25, 2.35, 2.6, 3.05, 3.1, 3.15, 3.2, 3.25, 3.3, 3.4, 3.6, 4.4, 4.55, 4.7, 4.85, 5.0, 5.15, 5.3, 5.5]
	var v := 0.0
	var i := 0
	RenderingServer.render_loop_enabled = false
	for n in int(5.6 * 60):
		var t := n / 60.0
		var want := 0.0 if t < 1.0 else top if t < 2.0 else 0.0 if t < 2.7 else top if t < 3.0 else -top if t < 4.0 else -1.9
		v = move_toward(v, want, (48.0 if want != 0.0 else 38.0) / 60.0)
		h.position.x += v / 60.0
		h.run = 0.6 if want != 0.0 else 0.0
		if want != 0.0:
			h.rotation.y = lerp_angle(h.rotation.y, atan2(-want, 0.0), 1.0 - exp(-12.0 / 60.0))
		cam.position = h.position + Vector3(0, 0.95, 6.2)
		cam.look_at(h.position + Vector3(0, 0.9, 0))
		var hit: bool = i < shots.size() and t >= shots[i]
		RenderingServer.render_loop_enabled = hit
		await get_tree().process_frame
		if hit:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/g_%02d_%04d.png" % [out, i, int(shots[i] * 100)])
			i += 1
	get_tree().quit()
