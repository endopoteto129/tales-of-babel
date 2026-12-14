# OVLゲージのたまり方の確認（--ovlprobe）：操作キャラは何もしない、仲間だけ戦う
extends Node

func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(1.0).timeout
	for demo in [false, true]:
		Game.demo = demo
		Game.debug_setup(7, false)
		Game.flags["ovl_unlocked"] = true
		Game.flags["ovl_gauge"] = 0.0
		main.busy = false
		main.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss", "scale": 0.65 if demo else 1.0})
		await get_tree().create_timer(1.0).timeout
		var b = main.screen
		b.ovl_gauge = 0.0
		for i in 20:
			await get_tree().create_timer(1.0).timeout
			if is_instance_valid(b.player):
				b.player.invul = 10.0
			print("[ovl] demo=%s t=%d gauge=%.1f ovl_t=%.1f" % [demo, i + 1, b.ovl_gauge, b.ovl_t])
	get_tree().quit()
