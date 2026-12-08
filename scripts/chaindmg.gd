# 術技コンボの火力の確認（12-08）：各層で最大段のコンボ1回が、雑魚・ボスのHPの何割を削るか
# 使い方: -- --chaindmg
extends Node


func _act(a: String, on: bool) -> void:
	var e = InputEventAction.new()
	e.action = a
	e.pressed = on
	Input.parse_input_event(e)


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.5).timeout
	Engine.time_scale = 2.0
	for fl in range(1, 8):
		for boss in [false, true]:
			Game.debug_setup(fl, boss)
			for k in DB.Tutorials.DATA:
				Game.flags["tut_" + k] = true
			Game.flags["bond_gauge"] = 0.0
			main.busy = false
			var fd: Dictionary = DB.floor_data(fl)
			main.goto("battle", {"enemies": [fd["boss"][0]] if boss else [fd["groups"][0][0]], "kind": "boss" if boss else "battle"})
			await get_tree().create_timer(2.5).timeout
			var b = main.screen
			var p = b.player
			for q in b.party:
				if q != p:
					q.visible = false
					q.x = -3000
					q.ai_t = 9999.0
					q.state = "win"
			var e = b.enemies[0]
			var base: float = e.max_hp
			e.max_hp *= 40.0
			e.hp = e.max_hp
			e.ai_t = 9999.0
			e.x = p.x + 180
			var h0: float = e.hp
			p.charge_t = 99.0
			_act("guard", true)
			await get_tree().create_timer(0.15).timeout
			_act("attack", true)
			await get_tree().process_frame
			_act("attack", false)
			_act("guard", false)
			for i in range(120):
				await get_tree().create_timer(0.1).timeout
				if p.chain_total == 0 and i > 3:
					break
			var dmg: float = h0 - e.hp
			print("[dmg] F%d %s %s chain=%d dmg=%d hp=%d ratio=%.2f" % [fl, "boss" if boss else "mob ", e.cid, p.charge_max(), int(dmg), int(base), dmg / base])
	print("[dmg] done")
	get_tree().quit()
