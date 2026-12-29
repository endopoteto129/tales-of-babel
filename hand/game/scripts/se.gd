# 効果音。Se.play("hit") のように呼ぶ。同じ音が重なりすぎないようにする
class_name Se
extends Node

static var _pool: Array = []
static var _next := 0
static var _last := {}
static var _bed: AudioStreamPlayer

static func _host() -> Node: return (Engine.get_main_loop() as SceneTree).root

static func play(id: String, db := 0.0, pitch := 1.0, vary := 0.04) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -1000)) < 45: return   # 多段ヒットで音が割れないように間を空ける
	_last[id] = now
	var path := "res://assets/se/%s.ogg" % id
	if not ResourceLoader.exists(path): return
	if _pool.is_empty():
		for i in 14:
			var a := AudioStreamPlayer.new(); a.process_mode = Node.PROCESS_MODE_ALWAYS; a.bus = "se"; _host().add_child.call_deferred(a); _pool.append(a)
	var p: AudioStreamPlayer = _pool[_next]; _next = (_next + 1) % _pool.size()
	p.stream = load(path); p.volume_db = db - 7.0; p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary); p.play.call_deferred()   # 起動直後は木に入るのが1拍遅れる

# 流しっぱなしの低い音。"" で消える
static func loop(id: String, db := -10.0) -> void:
	if _bed == null:
		_bed = AudioStreamPlayer.new(); _bed.process_mode = Node.PROCESS_MODE_ALWAYS; _bed.bus = "se"; _host().add_child.call_deferred(_bed)
	var tw := (Engine.get_main_loop() as SceneTree).create_tween()
	if id == "":
		tw.tween_property(_bed, "volume_db", -60.0, 0.8); tw.tween_callback(_bed.stop); return
	var s: AudioStreamOggVorbis = load("res://assets/se/%s.ogg" % id); s.loop = true
	_bed.stream = s; _bed.volume_db = -50.0; _bed.play.call_deferred(); tw.tween_property(_bed, "volume_db", db, 1.5)
