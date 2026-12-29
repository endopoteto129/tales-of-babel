# 音楽。Bgm.play("battle") で前の曲から滑らかに切り替わる。"" で消える。同じ曲なら流し続ける
class_name Bgm
extends Node

static var _pair: Array = []
static var _on := 0
static var _id := ""

static func play(id: String, db := -6.0, fade := 1.0, once := false) -> void:
	if id == _id: return
	_id = id
	if _pair.is_empty():
		for i in 2:
			var a := AudioStreamPlayer.new(); a.process_mode = Node.PROCESS_MODE_ALWAYS; a.bus = "bgm"
			(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(a); _pair.append(a)
	var old: AudioStreamPlayer = _pair[_on]; _on = 1 - _on
	var p: AudioStreamPlayer = _pair[_on]
	_fade(old, -60.0, fade, true)
	if id == "": return
	var s: AudioStreamOggVorbis = load("res://assets/bgm/%s.ogg" % id); s.loop = not once
	p.stream = s; p.volume_db = -40.0
	p.play.call_deferred()
	_fade(p, db, fade * 0.6, false)

static func _fade(p: AudioStreamPlayer, to: float, sec: float, stop: bool) -> void:
	if p.has_meta("tw") and p.get_meta("tw") is Tween: (p.get_meta("tw") as Tween).kill()
	var tw := (Engine.get_main_loop() as SceneTree).create_tween()   # 画面を止めている間も進める
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	p.set_meta("tw", tw)
	tw.tween_property(p, "volume_db", to, sec)
	if stop: tw.tween_callback(p.stop)
