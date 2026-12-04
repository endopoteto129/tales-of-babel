# UIの画面だけを手早く撮る：ショップ・焚火・スキルツリー・称号・アイテム
# 使い方: -- --uishots
extends Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("/home/claude/shots")
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/ui_%s.png" % name)
	print("[ui] shot ", name)


func _go(main: Main, name: String, p: Dictionary = {}) -> void:
	main.busy = false
	main.goto(name, p)
	await get_tree().create_timer(1.2).timeout


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Game.debug_setup(4, false)
	for k in DB.Tutorials.ORDER:
		Game.flags["tut_" + k] = true
	for fl in DB.Story.FLOORS:
		if DB.Story.FLOORS[fl].has("camp"):
			Game.flags["story_" + DB.Story.FLOORS[fl]["camp"]] = true
	Game.gald = 260
	await _go(main, "shop")
	await get_tree().create_timer(2.0).timeout
	await _shot("1_shop")
	main.screen._buy(main.screen.stock[0])
	await get_tree().create_timer(0.15).timeout
	await _shot("2_shop_buy")
	# 武器を買うと、いちばん得をする仲間がその場で装備する
	Game.gald = 5000
	var wid := ""
	for sid in main.screen.stock:
		if str(sid).begins_with("equip:w_ren"):
			wid = sid
			break
	var before := Game.stat("ren", "atk")
	main.screen._refresh()
	main.screen._show_detail(wid)
	await get_tree().create_timer(0.2).timeout
	await _shot("2b_shop_equip")
	main.screen._buy(wid)
	print("[ui] bought ", wid, " ren weapon=", Game.member("ren").get("weapon"), " atk ", before, " -> ", Game.stat("ren", "atk"), " bag=", Game.equip_bag)
	await get_tree().create_timer(0.2).timeout
	# 図つきチュートリアル（ページをめくる）
	main.show_tutorial("battle")
	await get_tree().create_timer(0.8).timeout
	await _shot("t1_battle_p1")
	var tv: TutorialView = main.overlay.find_children("*", "TutorialView", true, false)[0]
	tv._go(1)
	await get_tree().create_timer(1.0).timeout
	await _shot("t2_battle_p2")
	tv._go(1)
	tv._go(1)
	await get_tree().create_timer(0.3).timeout
	main.show_tutorial("teamwork")
	await get_tree().create_timer(0.8).timeout
	await _shot("t3_teamwork")
	main.overlay.find_children("*", "TutorialView", true, false)[0].finished.emit()
	await get_tree().create_timer(0.3).timeout
	await _go(main, "camp")
	await _shot("3_camp")
	main.screen._cook_menu()
	await get_tree().create_timer(0.3).timeout
	await _shot("3b_cook")
	Game.party[0]["sp"] = 4
	await _go(main, "menu")
	main.screen.tab = 3
	main.screen._rebuild()
	await get_tree().create_timer(0.6).timeout
	await _shot("4_tree")
	for tb in [1, 2, 4, 5, 6, 7, 8]:
		main.screen.tab = tb
		main.screen._rebuild()
		await get_tree().create_timer(0.5).timeout
		await _shot("5_tab%d" % tb)
	Game.floor_snapshot = {"x": 1}
	await _go(main, "gameover")
	await get_tree().create_timer(1.6).timeout
	await _shot("6_gameover")
	print("[ui] done")
	get_tree().quit()
