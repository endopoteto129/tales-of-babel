# 2.5D の床予告技を一つずつボスに撃たせ、予告の見た目と、味方AIがよけられるかを確かめる（画面ありで実行）
# 出力：技ごとの予告スクリーンショットと、当たった味方の数
extends Node

const NAMES := ["地走り", "天穿ち", "爆砕", "十字烈波", "地脈崩し", "連柱", "追尾流星", "外輪爆"]


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := "user://depthtest"
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir + "/" + name + ".png")


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(7, true)
	Game._debug_apply_story("f7_boss_pre")
	for k in DB.Tutorials.DATA:
		Game.flags["tut_" + k] = true
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(7)["boss"], "kind": "boss"})
	await get_tree().create_timer(2.5).timeout
	var b: Node = main.screen
	b.player.is_player = false
	var boss: Fighter = null
	for e in b.enemies:
		if e.data.get("boss", false):
			boss = e
	boss.hp = boss.max_hp * 0.4  # 全部の段階の技を使える状態に
	for p in b.party:
		p.atk *= 0.0001  # 味方の攻撃でボスがのけぞって技が止まらないように
		p.matk *= 0.0001
	var total_hit := 0
	for n in range(NAMES.size()):
		var idx := -1
		var atks: Array = boss.data["attacks"]
		for i in range(atks.size()):
			if atks[i]["name"] == NAMES[n]:
				idx = i
		if idx < 0:
			print("[depth] %s: not found" % NAMES[n])
			continue
		for p in b.party:
			if not p.alive():
				p.revive(1.0)
			p.hp = p.max_hp
		boss.hp = boss.max_hp * 0.4
		boss.ai_t = 99.0
		boss.x = 900.0
		boss.z = 65.0
		boss.hitstun = 0.0
		boss.set_state("idle")
		await get_tree().create_timer(0.3).timeout
		var before := {}
		for p in b.party:
			before[p.cid] = p.hp
		boss.invul = 3.0
		boss._enemy_attack(idx)
		boss.ai_t = 99.0
		await get_tree().create_timer(1.2).timeout
		var shapes: Array = []
		for a in b.aoes:
			if is_instance_valid(a):
				shapes.append("%s(t%.1f/%.1f x%d z%d)" % [a.shape, a.t, a.delay, a.cx, a.z])
		print("[depth]   boss state=%s act=%s aoes=%s" % [boss.state, boss.act.get("name", ""), str(shapes)])
		await _shot("%d_%s" % [n, NAMES[n]])
		await get_tree().create_timer(3.5).timeout
		var hit: Array = []
		for p in b.party:
			if p.hp < before[p.cid] - 1.0:
				hit.append(p.cid)
		total_hit += hit.size()
		print("[depth] %s: hit %d/%d %s" % [NAMES[n], hit.size(), b.party.size(), str(hit)])
		boss.ai_t = 99.0
	print("[depth] total hits=%d" % total_hit)
	print("[depth] done")
	get_tree().quit()
