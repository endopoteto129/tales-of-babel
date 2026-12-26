# 全体の状態・入力・音（autoload "Game"）
extends Node

const CHARS := {
	"ren": {"name": "レン", "color": Color(0.82, 0.22, 0.24)},
	"nine": {"name": "ナイン", "color": Color(1.0, 0.62, 0.3)},
	"pots": {"name": "ポッツ", "color": Color(0.45, 0.75, 0.9)},
}

var flags := {}
var hp := 520
var max_hp := 520
var level := 1
var exp := 0
var gald := 0
var buffs: Array = []          # 加護（この階だけ有効）
var opened_chests := {}
var defeated := {}             # フィールドのシンボルid -> true
var field_pos := Vector3.ZERO
var has_field_pos := false
var encounter := {}            # フィールドで触れた群れ {id, waves}。空なら単体のバトルサンプル
var field_yaw := 0.0
var camped := false
# 仲間の加入（2D版の物語の順）：レンは最初から。アンジー・ソナは第2層、ジョンはさらに後
func party() -> Array:
	var p := ["ren"]
	for c in ["angie", "sona", "john"]:
		if flags.get("join_" + c, false):
			p.append(c)
	return p

var floor_no := 1             # いまいる層（戦闘から戻るフィールドを選ぶ）

func field_scene() -> String:
	return "res://scenes/field.tscn" if floor_no <= 1 else "res://scenes/field%d.tscn" % floor_no
var test_mode := ""            # コマンドライン引数で自動テスト

var _bgm: AudioStreamPlayer
var _bgm_id := ""
var _sfx_pool: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_inputs()
	_bgm = AudioStreamPlayer.new(); _bgm.bus = "Master"; add_child(_bgm)
	for i in 10:
		var p := AudioStreamPlayer.new(); add_child(p); _sfx_pool.append(p)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			test_mode = "shots"
			for x in a.substr(8).split(","):
				_shots.append(float(x))
		elif a.begins_with("--out="):
			_out = a.substr(6)
		elif a == "--autoplay":
			test_mode = "autoplay"
		elif a == "--play":
			test_mode = "play"
		elif a.begins_with("--quit="):
			_quit_at = float(a.substr(7))

# ---------------- 自動撮影（godot-capture-test の Boot 方式）
var _shots: Array = []
var _out := "/tmp/shots"
var _quit_at := -1.0
var _clock := 0.0
var _shot_i := 0
var _lean_shots := "--leanshots" in OS.get_cmdline_user_args()

func _process(delta: float) -> void:
	_clock += delta / max(Engine.time_scale, 0.0001)
	if _lean_shots:   # 撮る直前の数コマだけ描く（確認を速くする）
		RenderingServer.render_loop_enabled = _shot_i < _shots.size() and _clock > _shots[_shot_i] - delta * 3.0
	if _shot_i < _shots.size() and _clock >= _shots[_shot_i]:
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(_out)
		var path := "%s/shot_%02d_%05.1f.png" % [_out, _shot_i, _shots[_shot_i]]
		img.save_png(path)
		print("SHOT ", path)
		_shot_i += 1
		if _shot_i >= _shots.size() and _quit_at < 0.0:
			get_tree().quit()
	if _quit_at > 0.0 and _clock >= _quit_at:
		get_tree().quit()

func _key(action: String, keys: Array, pads: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for k in keys:
		var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(action, e)
	for b in pads:
		var j := InputEventJoypadButton.new(); j.button_index = b; InputMap.action_add_event(action, j)

func _setup_inputs() -> void:
	# PS4コントローラー（Godot のボタン名：X=□ A=× B=○ Y=△）
	_key("attack", [KEY_J], [JOY_BUTTON_X])                 # □ 通常攻撃（当てると AG がたまる）
	_key("arte", [KEY_K, KEY_I], [JOY_BUTTON_Y])            # △ 術技（AG 1段で1つ。連打でつなぐ）
	_key("dodge", [KEY_SPACE], [JOY_BUTTON_A])              # × 回避（ジャスト回避で AG 最大）
	_key("switch", [KEY_C, KEY_L], [JOY_BUTTON_RIGHT_SHOULDER])     # R1 仲間と交代（交代攻撃）
	_key("strike", [KEY_F, KEY_U], [JOY_BUTTON_LEFT_SHOULDER])      # L1 連携フィニッシュ
	_key("lock", [KEY_TAB], [JOY_BUTTON_RIGHT_STICK])       # R3 ロックオン
	# 以前の操作（AI の内部用。プレイヤーには割り当てない）
	for a in ["arte1", "arte2", "arte3", "boost1", "boost2", "boost3", "boost4"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.25)
	_key("cam_left", [KEY_Q], [])
	_key("cam_right", [KEY_E], [])
	_key("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_key("confirm", [KEY_ENTER, KEY_J, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_B])
	_key("restart", [KEY_R], [JOY_BUTTON_BACK])

func move_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")

# ---------------- 音
func bgm(id: String, vol := -8.0) -> void:
	if id == _bgm_id:
		return
	_bgm_id = id
	if id == "":
		_bgm.stop(); return
	var path := "res://assets/bgm/%s.ogg" % id
	if not ResourceLoader.exists(path):
		return
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = id != "victory"
	_bgm.stream = s; _bgm.volume_db = vol; _bgm.play()

func sfx(id: String, vol := -4.0, pitch := 1.0) -> void:
	var path := "res://assets/se/%s.ogg" % id
	if not ResourceLoader.exists(path):
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = load(path); p.volume_db = vol; p.pitch_scale = pitch; p.play(); return

func portrait(id: String, face: String) -> Texture2D:
	# 設定画から描いた顔（トンマナ統一）。表情差分ができるまでは1枚を使う
	var cp := "res://assets/ui/portraits/%s.png" % id
	if ResourceLoader.exists(cp):
		return load(cp)
	for f in [face, "normal"]:
		var path := "res://assets/portraits/%s/%s.png" % [id, f]
		if f != "" and ResourceLoader.exists(path):
			return load(path)
	return null

func has_buff(id: String) -> bool:
	return buffs.has(id)
