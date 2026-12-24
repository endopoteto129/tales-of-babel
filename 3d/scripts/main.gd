# 起動：タイトル → バトルサンプル。テスト用の引数があれば直接バトルへ
extends Node

func _ready() -> void:
	if Game.test_mode != "":
		var to := "res://scenes/field.tscn" if "--field" in OS.get_cmdline_user_args() else "res://scenes/battle.tscn"
		get_tree().change_scene_to_file.call_deferred(to)
		return
	var t := preload("res://scripts/title.gd").new()
	add_child(t)
