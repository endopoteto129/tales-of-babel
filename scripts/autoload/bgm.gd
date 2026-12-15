# BGM。assets/bgm/<id>.ogg（または .mp3）を探してループ再生し、曲の切り替えはクロスフェードする。
# 曲ファイルが無い id は黙って無音にする（素材が揃う前でも動く）。
extends Node

const DIR := "res://assets/bgm/"
const FADE := 0.8

# 会話（ストーリー）ごとの曲。ここに無い会話は、いま流れている曲を続ける。
# *_camp は焚火、*_boss_pre は緊迫（story_bgm() を参照）。
const STORY_BGM := {
	"p3_tragedy": "sad", "p4_prince": "tense",
	"f3_boss_post": "sad", "f5_ovl": "tense", "f6_boss_post": "sad", "f7_boss_post": "sad",
}

# 一度だけ鳴らす曲（ループしない）
const NO_LOOP := ["victory"]

# スタッフロールに出す音楽クレジット（assets/bgm/CREDITS.txt と同じ内容）
const MUSIC_CREDITS := [
	"Winds Of Stories — HorrorPen (CC-BY 3.0)",
	"Green Plains — tcarisland (CC-BY 4.0)",
	"Ireland's Coast / Pleasant Creek / Stepping Stones — Matthew Pablo (CC-BY 3.0)",
	"Rise of Spirit / Heroes Theme — Alexandr Zhelanov (CC-BY 3.0)",
	"Shinrin-Yoku — Varon Kein (CC-BY 4.0)",
	"Prepare your swords — bojidar-bg (CC0)",
	"Mirror Lake — Joth (CC0)",
	"Strange Factory — MintoDog (CC0)",
	"Soliloquy / The Fall of Arcana / Leap into Eternity — Matthew Pablo (CC-BY 3.0)",
	"Battle Theme A / Victory Fanfare Short / Town Theme RPG — cynicmusic (CC0)",
	"The Old Tower Inn / Lament for a Warrior's Soul / The Bard's Tale — RandomMind (CC0)",
	"Tense Situations — JSKNYC (CC-BY 3.0)",
	"Spinning Tavern — Jonathan Shaw (InspectorJ) (CC-BY 3.0)",
	"Unsolved Investigation / Village Ruins — isaiah658 (CC0)",
	"Bluebonnet / Hot Springs Town — Kistol (CC0)",
	"Dark Ambience Loop — Iwan Gabovitch (CC-BY 3.0)",
	"Memories of Am Town — Bobjt (CC-BY 3.0)",
	"Fantasy Music - Night Town — Amacnaughton (CC-BY 4.0)",
	"SE: Juhani Junkala, rubberduck, JaggedStone, StarNinjas, Kenney (CC0)",
	"(OpenGameArt.org)",
]

var volume_db := -10.0
var current := ""
var _players: Array = []
var _active := 0
var _stack: Array = []
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)


func has_track(id: String) -> bool:
	return _stream(id) != null


func _stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var s: AudioStream = null
	for ext in ["ogg", "mp3"]:
		var path: String = DIR + id + "." + str(ext)
		if ResourceLoader.exists(path):
			s = load(path)
			break
	var lp := not NO_LOOP.has(id)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = lp
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = lp
	_cache[id] = s
	return s


# id の曲に切り替える。同じ曲なら何もしない。"" で止める。
func play(id: String, fade := FADE) -> void:
	if id == current:
		return
	current = id
	var old: AudioStreamPlayer = _players[_active]
	_fade(old, -80.0, fade, true)
	var s: AudioStream = _stream(id) if id != "" else null
	if s == null:
		return
	_active = 1 - _active
	var p: AudioStreamPlayer = _players[_active]
	p.stream = s
	p.volume_db = -40.0
	p.play()
	_fade(p, volume_db, fade, false)


func stop(fade := FADE) -> void:
	play("", fade)


# 一時的に別の曲へ（会話など）。pop で元の曲に戻す。
func push(id: String) -> void:
	_stack.append(current)
	play(id)


func pop() -> void:
	if _stack.is_empty():
		return
	play(_stack.pop_back())


# 決めの瞬間（ジャスト・ブレイク・秘奥義）に、曲を一瞬下げて効果音を立てる
var _duck_tw: Tween


func duck(amount_db: float = -12.0, hold: float = 0.35, back: float = 0.5) -> void:
	var p: AudioStreamPlayer = _players[_active]
	if not p.playing:
		return
	var old_tw: Tween = _tweens.get(p)
	if old_tw and old_tw.is_valid():
		return   # 曲の切り替え中は触らない
	if _duck_tw and _duck_tw.is_valid():
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.tween_property(p, "volume_db", volume_db + amount_db, 0.04)
	_duck_tw.tween_interval(hold)
	_duck_tw.tween_property(p, "volume_db", volume_db, back)


func set_volume(db: float) -> void:
	volume_db = db
	var p: AudioStreamPlayer = _players[_active]
	if p.playing:
		p.volume_db = db


var _tweens: Dictionary = {}


# 曲を素早く切り替えると、前の「消して止める」予約が、新しく鳴らした同じプレイヤーを止めてしまう。
# プレイヤーごとに進行中のフェードを1つだけにして、新しいフェードが来たら前のは取り消す
func _fade(p: AudioStreamPlayer, to_db: float, t: float, stop_after: bool) -> void:
	var old_tw: Tween = _tweens.get(p)
	if old_tw and old_tw.is_valid():
		old_tw.kill()
	if not p.playing:
		return
	var tw := create_tween()
	_tweens[p] = tw
	tw.tween_property(p, "volume_db", to_db, max(t, 0.01))
	if stop_after:
		tw.tween_callback(p.stop)


func story_bgm(id: String) -> String:
	# 演出台本で曲が決まっていて、その曲があるならそれ（ev_* が無ければ下の決まりに落ちる）
	var sd: Dictionary = DB.StageDirection.DATA.get(id, {})
	for m in sd.get("bgm", "").split(",", false):
		if has_track(m):
			return m
	if STORY_BGM.has(id):
		return STORY_BGM[id]
	if id.ends_with("_camp"):
		return "camp"
	if id.ends_with("_boss_pre"):
		return "tense"
	return ""


# 画面ごとの曲
func for_screen(name: String, params: Dictionary) -> String:
	match name:
		"title", "demo":
			return "title"
		"map", "shop", "event":
			# 第二層は南が魔物のいない街。中盤の話で北の門が開くまでは街の曲
			if Game.floor_num == 2 and str(Game.map.get("room", "")) == "" and not Game.flags.get("story_f2_mid", false) and has_track("town2"):
				return "town2"
			if str(Game.map.get("room", "")) == "town" and has_track("town%d" % Game.floor_num):
				return "town%d" % Game.floor_num
			if str(Game.map.get("room", "")) != "" and has_track("town_inside"):
				return "town_inside"
			return "field%d" % Game.floor_num
		"camp":
			return "camp"
		"battle":
			var kind: String = params.get("kind", "battle")
			if kind == "boss":
				return "final_boss" if Game.floor_num >= 7 and has_track("final_boss") else "boss"
			return "battle"
		"gameover":
			return "sad"
		"ending":
			return "ending"
	return current
