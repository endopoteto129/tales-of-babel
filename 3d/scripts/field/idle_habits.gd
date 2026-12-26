extends Node
# 歩いている間と、立ち止まっている間のしぐさ
# 歩き中：近くの宝箱や魔物へ目を向ける。ナインはときどきレンを見上げる
# 停止中：しばらくすると、一人ひとり違うしぐさをする
const SEE := 8.0
const WAIT := {"ren": 3.5, "nine": 1.6, "john": 3.0, "angie": 2.4, "sona": 2.0}
# [表情, 見る先, 首かしげ, うつむき, 前かがみ, 手, 秒数]。見る先："" 前 / hero レン / nine ナイン / left / right / sky / hand / tower
const ACTS := {
	"ren": [["", "left", 0.0, 0.0, 0.0, "", 1.8], ["", "right", 0.0, 0.0, 0.0, "", 1.6], ["smile", "nine", 0.05, 0.0, 0.0, "", 2.4],
		["", "tower", 0.0, 0.0, 0.0, "", 2.6], ["", "hand", 0.0, 0.12, 0.05, "chest", 2.2]],
	"nine": [["smile", "hero", 0.12, 0.0, 0.0, "back", 2.8], ["", "sky", 0.08, 0.0, 0.0, "", 2.2], ["surprise", "left", 0.0, 0.0, 0.1, "", 1.3],
		["smile", "hero", -0.1, 0.0, 0.08, "cheer", 1.8], ["", "right", 0.1, 0.0, 0.0, "front", 2.2]],
	"john": [["", "left", 0.0, 0.0, 0.0, "", 2.0], ["", "hero", 0.0, 0.05, 0.0, "", 2.0], ["", "tower", 0.0, 0.0, 0.0, "", 2.4]],
	"angie": [["smirk", "hero", 0.12, 0.0, 0.0, "", 2.2], ["", "right", 0.06, 0.0, 0.0, "front", 2.2], ["", "sky", 0.0, 0.0, 0.0, "", 1.8]],
	"sona": [["smile", "hero", 0.1, 0.0, 0.05, "", 2.0], ["", "left", 0.0, 0.0, 0.1, "", 1.6], ["", "tower", -0.08, 0.0, 0.0, "back", 2.4]],
}
var f: Node3D          # field.gd
var _m := {}           # Humanoid -> {still, i, left, glance}

func tick(delta: float) -> void:
	var hero: Humanoid = f.party[0]
	for h: Humanoid in f.party + [f.nine]:
		if not is_instance_valid(h):
			continue
		if not _m.has(h):
			_m[h] = {"still": 0.0, "i": -1, "left": 0.0, "glance": randf_range(2.0, 5.0)}
		var s: Dictionary = _m[h]
		if h.run > 0.1 or h.anim != "idle":
			s.still = 0.0
			s.left = 0.0
			_moving(h, hero, s, delta)
			continue
		s.still += delta
		var near = _interest(h) if h == hero else null
		if near != null:
			_do(h, "", near, 0.0, 0.0, 0.0, "")
			s.left = 0.0
			s.still = minf(s.still, 1.0)
			continue
		if s.still < float(WAIT.get(h.id, 3.0)):
			if h.habit:
				_off(h)
			continue
		s.left -= delta
		if s.left <= 0.0:
			var list: Array = ACTS.get(h.id, ACTS.ren)
			if s.i >= 0 and not s.get("rest", false):   # しぐさの間に、ひと呼吸おく
				s.rest = true
				s.left = randf_range(1.2, 2.6)
				_off(h)
				continue
			s.rest = false
			s.i = (int(s.i) + 1 + (randi() % 2 if s.i >= 0 else 0)) % list.size()
			var a: Array = list[s.i]
			s.left = float(a[6])
			_do(h, a[0], _where(h, a[1]), a[2], a[3], a[4], a[5])

func _moving(h: Humanoid, hero: Humanoid, s: Dictionary, delta: float) -> void:
	var at = null
	var e := ""
	if h == hero:
		at = _interest(h)
	else:
		s.glance -= delta
		if s.glance < 0.0:
			if s.glance < -1.6:
				s.glance = randf_range(3.5, 7.0)
			elif _front(h, hero.global_position, 1.9):
				at = hero
				e = "smile" if h.id == "nine" else ""
	if at != null:
		_do(h, e, at, 0.0, 0.0, 0.0, "")
	elif h.habit:
		_off(h)

# 主人公が目を向けるもの：開けていない宝箱と、見えている魔物。近い方
func _interest(h: Humanoid):
	var best = null
	var bd := SEE
	for id: String in f.CHESTS:
		if not Game.defeated.get(id, false):
			var p: Vector3 = f.CHESTS[id].pos
			p.y = h.global_position.y + 0.4
			var d := h.global_position.distance_to(p)
			if d < bd and _front(h, p, 1.5):
				bd = d; best = p
	for id: String in f.symbols:
		var n: Node3D = f.symbols[id].node
		var d := h.global_position.distance_to(n.global_position)
		if n.visible and d < bd + 2.0 and _front(h, n.global_position, 1.5):
			bd = d; best = n.global_position + Vector3(0, 0.6, 0)
	return best

func _front(h: Humanoid, p: Vector3, lim: float) -> bool:
	var d := p - h.global_position
	return absf(wrapf(atan2(-d.x, -d.z) - h.rotation.y, -PI, PI)) < lim

func _where(h: Humanoid, k: String):
	var fw := -h.global_transform.basis.z
	var lf := -h.global_transform.basis.x
	var eye := h.head_at()
	match k:
		"hero": return f.party[0] if _front(h, f.party[0].global_position, 1.9) else null
		"nine": return f.nine if is_instance_valid(f.nine) and _front(h, f.nine.global_position, 1.9) else null
		"left": return eye + fw * 3.0 + lf * 3.4
		"right": return eye + fw * 3.0 - lf * 3.4
		"sky": return eye + fw * 3.0 + lf + Vector3(0, 2.4, 0)
		"hand": return eye + fw * 0.6 + Vector3(0, -0.45, 0)
		"tower":
			var p := Vector3(0, 30, -90)
			return p if _front(h, p, 1.3) else eye + fw * 4.0 + Vector3(0, 1.4, 0)
	return null

func _do(h: Humanoid, e: String, at, tilt: float, nod: float, lean: float, g: String) -> void:
	h.act(e, at, tilt, nod, lean, 3.6)
	var armed: bool = h.weapon != null and is_instance_valid(h.weapon) and (h.weapon as Node3D).visible
	h.gest(g, Vector3.INF, "Left" if armed and g != "" else "")   # 剣を持っている間は左手だけ
	h.habit = true

func _off(h: Humanoid) -> void:
	h.act_off()

# 芝居に入る前に、しぐさを消す
func stop() -> void:
	for h in _m:
		if is_instance_valid(h) and h.habit:
			h.act_off()
	_m.clear()
