# 音楽と効果音の大きさ(0〜10)。ブラウザでも残る
class_name Vol
extends RefCounted

const FILE := "user://hand_sound.cfg"
const NAMES := {"bgm": "音楽", "se": "効果音"}
static var v := {"bgm": 8, "se": 8}   # 8 が作った時の大きさ

static func setup() -> void:
	var c := ConfigFile.new(); c.load(FILE)
	for k in v:
		if AudioServer.get_bus_index(k) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, k); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
		v[k] = clampi(int(c.get_value("vol", k, 8)), 0, 10); _apply(k)

static func _apply(k: String) -> void:
	var i := AudioServer.get_bus_index(k)
	AudioServer.set_bus_mute(i, v[k] == 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(pow(maxf(v[k], 1) / 8.0, 1.6)))

static func add(k: String, d: int) -> void:
	v[k] = clampi(v[k] + d, 0, 10); _apply(k)
	var c := ConfigFile.new(); c.load(FILE); c.set_value("vol", k, v[k]); c.save(FILE)
