# 戦闘の紹介動画用（--battlemovie、--write-movie と一緒に）：通常の連携 → ジャスト → OVL → 3人の秘奥義 → ボスのOVLと秘奥義
extends Node

var b
var fighting := false
var next_fire := 0.0
var t := 0.0


func _ready() -> void:
	var main: Main = get_parent()
	await get_tree().create_timer(0.3).timeout
	Game.debug_setup(7, false)
	Game.flags["ovl_unlocked"] = true
	for k in ["tut_ovl", "tut_mystic", "tut_boss_stop", "tut_battle", "tut_depth_attack", "tut_finisher"]:
		Game.flags[k] = true
	main.busy = false
	main.goto("battle", {"enemies": DB.floor_data(6)["boss"], "kind": "boss"})
	await get_tree().create_timer(2.2).timeout
	b = main.screen
	var boss: Fighter = b.enemies[0]
	b.player.is_player = false
	fighting = true
	await get_tree().create_timer(4.0).timeout
	# ジャストガード → フルチャージの連携
	b.player.is_player = true
	b.just_feedback(b.player)
	b.grant_full_charge(b.player)
	await get_tree().create_timer(0.3).timeout
	b.player.fire_charge(b.player.charge_max())
	await get_tree().create_timer(4.5).timeout
	b.player.is_player = false
	# オーバーリミッツ
	b.ovl_gauge = 100.0
	b._press_overlimit()
	await get_tree().create_timer(6.0).timeout
	# 秘奥義（3人連続）
	fighting = false
	b.myst = 300.0
	b._press_overlimit()
	await get_tree().create_timer(10.5).timeout
	# ボスのOVLと秘奥義
	fighting = true
	boss.hp = boss.max_hp * 0.55
	await get_tree().create_timer(4.5).timeout
	fighting = false
	b.player.set_state("guard")
	await get_tree().create_timer(5.5).timeout
	get_tree().quit()


func _process(delta: float) -> void:
	t += delta
	if not fighting or b == null or not is_instance_valid(b) or b.player == null:
		return
	if t >= next_fire and b.player.alive() and b.player.state in ["idle", "move"] and not b.frozen:
		next_fire = t + 2.2
		b.player.fire_charge(b.player.charge_max())
