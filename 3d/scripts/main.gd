# 起動：タイトル → バトルサンプル。テスト用の引数があれば直接バトルへ
extends Node

func _ready() -> void:
	if Game.test_mode != "":
		get_tree().change_scene_to_file.call_deferred("res://scenes/battle.tscn")
		return
	var t := preload("res://scripts/title.gd").new()
	add_child(t)
