# 戦闘画面。LMBS（リニアモーションバトル）風のリアルタイム横一列バトル。
extends Node2D

const MysticStage = preload("res://scripts/battle/mystic_stage.gd")

# 12-23：フィールドを画面約2枚分の横幅と深い奥行きに広げ、カメラが追う（奥行きも横と同じ尺度）
const LEFT := -560.0
const RIGHT := 1840.0
const GROUND_Y := 600.0
# 2.5D：奥行き z を持たせる。z が大きいほど奥（画面の上・小さく描く）
const Z_MAX := 420.0
const Z_TO_Y := 0.48       # 奥行き1あたり、画面上で何ピクセル上にずらすか
const DEPTH_HIT := 58.0    # この奥行き差までなら攻撃が当たる
const ZS := 3.2            # 旧データ（奥行き130の頃）の奥行きの数値を今の尺度に直す倍率
var cam_x := 0.0           # カメラ：画面の中央に映るワールドの x は cam_x + 640
const CAM_BASE := 0.86     # ふだんは少し引いて、広い範囲を映す
var depth := false

const HudScript := preload("res://scripts/battle/battle_hud.gd")
const BgScript := preload("res://scripts/battle/battle_bg.gd")
const CompanionScript := preload("res://scripts/battle/companions.gd")
const LawScript := preload("res://scripts/battle/floor_law.gd")
var law: RefCounted
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")
var player_group: CanvasGroup

var params: Dictionary = {}
var kind := "battle"
var world: Node2D
var layer_fighters: Node2D
var layer_fx: Node2D
var hud: Control
var bg: Node2D
var ovl_field: Node2D
var companions: Node2D

var fighters: Array = []
var party: Array = []
var enemies: Array = []
var projectiles: Array = []
var aoes: Array = []
var fxs: Array = []
var pending: Array = []        # 遅延発射 [time, fighter, spec, power]
var player: Fighter
var player_target: Fighter

var time := 0.0
var started := false
var frozen := false
var paused := false
var ended := false
var hitstop := 0.0
var slowmo := 1.0
var slowmo_t := 0.0
var shake_amt := 0.0
var shake_off := Vector2.ZERO  # 揺れの分。吹き出しはこれを引いて、揺らさない
var flash_col := Color(1, 1, 1, 0)
var first_strike_t := 0.0
var ambush_t := 0.0      # 奇襲された：味方がしばらく動けない
# 援護：仲間が操作キャラを助けに割り込む（data/assists.gd）
var assist_ready: Dictionary = {}   # 仲間 -> 次に援護できる時刻
var covers_left := 2                # ピンチでかばえる回数（1戦）
var ambush_covered := false
var evade_t := -10.0
var just_t := -10.0   # 最後にジャストガード／ジャスト回避が決まった時刻
var last_helper := ""               # 最後に助けてくれた仲間（共鳴秘技の相手になる）
var assist_count := 0
const ASSIST_CD := 5.0

var combo_hits := 0
var combo_dmg := 0
var combo_t := 0.0
var max_combo := 0
var link := 0.0          # 絆ゲージ（0〜300、100で1本）。戦闘をまたいで持ち越す
const LINK_MAX := 300.0
const LINK_TO_OVL := 0.0   # 仲間の連携ではOVLはたまらない（12-14：勝手にたまるのがわかりにくい）
const OVL_PER_PLAYER_HIT := 0.6   # 操作キャラの攻撃が当たるたび
const LINK_STOCK := 100.0
const OVL_COST := 100.0  # オーバーリミッツは絆1本
var ovl_t := 0.0         # オーバーリミッツの残り時間
const OVL_TIME := 10.0
# 初戦の術技コンボ練習（-1=なし、0〜=成功回数）。敵は動かず、HPも減らない
const COMBO_TUT_GOAL := 2
var combo_tut := -1
var combo_tut_hit := false
var combo_tut_just := false
var combo_tut_attacker: Fighter = null   # ジャストの練習で、ゆっくり攻撃してくる敵
const COMBO_TUT_JUST_STAGE := 2          # 普通のコンボ2回のあと、ジャストからのフルチャージを1回
# 秘奥義ゲージ（OVL中だけ画面中央に出る。1段=操作キャラ単独、2段=＋仲間1人、3段=＋仲間2人）
const MYST_SEG := 100.0
const MYST_MAX := 300.0
const MYST_PER_HIT := 7.0
const MYST_PER_SEC := 9.0
var myst := 0.0
# ゲージのたまりやすさ（1ヒットあたり）。OVLはボス戦で1回、絆はそれより少し多く満タンになる目安
const LINK_PER_HIT := 0.36
const LINK_PER_CHAIN := 0.9
const LINK_PER_CHEER := 10.0
const LINK_PER_DAMAGE := 2.0  # 操作キャラが被弾したとき
const LINK_PER_OVL_HIT := 2.5  # オーバーリミッツ中は一撃ごとに大きくたまる
var finish_target: Fighter     # とどめ待ちのボス
var finishing := false
var finish_auto_t := 0.0
var gauge_probe := false      # バランス確認用：満タンになった回数を数えて0に戻す
var link_fills := 0
var ovl_fills := 0
var last_hitter: Dictionary = {}  # enemy -> [fighter, time]
var phoenix_used := false
var analyzed: Dictionary = {}

var chat_queue: Array = []
var chat_bubble: Control
var chat_speaker := ""
var chat_t := 0.0
var chat_cd := 0.0
var chat_used: Dictionary = {}
var cheer_t := 14.0
var banter_t := 9.0
var events_fired: Dictionary = {}
# 仲間の声（ボスの大技の予告など）
var callout_bubble: Control
var callout_t := 0.0
var callout_speaker := ""
# ボスの大技の予告。HUD が対処方法のアイコンと、当たるまでの残り時間を出す
const WARN_TIME := 2.8
var warn_f: Fighter
var warn_kind := ""
var warn_spec: Dictionary = {}
var rewards: Dictionary = {}


func setup(p: Dictionary) -> void:
	params = p
	kind = p.get("kind", "battle")


func _ready() -> void:
	bg = BgScript.new()
	bg.deco = DB.floor_data(Game.floor_num)["deco"]
	bg.boss = kind == "boss"
	bg.modulate = BG_DIM
	add_child(bg)
	ovl_field = load("res://scripts/battle/ovl_field.gd").new()
	ovl_field.battle = self
	add_child(ovl_field)
	world = Node2D.new()
	add_child(world)
	companions = CompanionScript.new()
	companions.battle = self
	world.add_child(companions)
	companions.modulate = Color(0.6, 0.6, 0.7)
	layer_fighters = Node2D.new()
	world.add_child(layer_fighters)
	layer_fx = Node2D.new()
	world.add_child(layer_fx)
	depth = Game.battle_25d
	bg.depth = depth
	if depth:
		layer_fx.z_index = 300   # 奥行き順に並べたキャラより手前に、技の演出を描く
	var hl = CanvasLayer.new()
	hl.layer = 10
	add_child(hl)
	hud = HudScript.new()
	hud.battle = self
	hl.add_child(hud)

	# 味方
	var members: Array = Game.active_party()
	var px = 330.0
	for i in range(members.size()):
		var m: Dictionary = members[i]
		var f = Fighter.new()
		f.setup_party(self, m, i == 0)
		f.x = px - i * 80.0
		f.facing = 1
		if depth:
			f.z = [200.0, 110.0, 300.0, 150.0][i % 4]
		_add_fighter(f)
		party.append(f)
		if i == 0:
			player = f
	# 敵
	var ids: Array = params.get("enemies", ["slime"])
	var scale: float = DB.floor_data(Game.floor_num)["scale"]
	if kind == "elite":
		scale *= 1.15
	# 町で武器・防具を買い替えていく前提で、第三層から少しずつ敵を強くする
	scale *= 1.0 + 0.05 * maxi(0, Game.floor_num - 2)
	scale *= params.get("scale", 1.0)
	for i in range(ids.size()):
		var e = Fighter.new()
		e.setup_enemy(self, ids[i], scale)
		e.x = 900.0 + i * 110.0 if not e.data.get("boss", false) else 960.0
		if ids.size() > 1 and e.data.get("boss", false):
			e.x = 1000.0
		if depth:
			e.z = 210.0 if e.data.get("boss", false) else [200.0, 90.0, 330.0, 140.0][i % 4]
		_add_fighter(e)
		enemies.append(e)
	player_target = enemies[0]
	_tick_camera(10.0)
	cam_focus = Vector2(cam_x + 640.0, GROUND_Y - 10.0)
	law = LawScript.new()
	law.setup(self)
	first_strike_t = Game.bmod("first_strike")
	link = clampf(float(Game.flags.get("bond_gauge", 0.0)) + Game.bmod("link_start"), 0.0, LINK_MAX)
	ovl_gauge = clampf(float(Game.flags.get("ovl_gauge", 0.0)) + Game.bmod("link_start"), 0.0, OVL_MAX)
	_apply_advantage(str(params.get("adv", "")))
	hud.build()
	_intro()


# ------------------------------------------------------------ 援護
# 操作キャラが敵の攻撃を回避でかわした（無敵中に当たり判定が重なった）
func on_evade(f: Fighter, att: Fighter) -> void:
	if f != player or att == null or not is_instance_valid(att) or att.team != 1:
		return
	if time - f.dodge_at > 0.3 or time - evade_t < 0.8:
		return
	evade_t = time
	popup_text(f.head() + Vector2(0, -20), "ジャスト回避！", Color(0.6, 1.0, 1.0), 24)
	just_feedback(f)   # スローは just_feedback の大きなスロー（ジャストガードと同じ）
	law.on_just_guard(f)
	Sfx.play("guard", 1.6, -4)
	assist(att, "evade")


# ガードため：段階が上がった
func on_charge_stage(f: Fighter, n: int) -> void:
	spawn_fx("ring", f.center(), Color(0.55, 0.9, 1.0) if n < f.charge_max() else Color(1.0, 0.85, 0.35), 0.6 + n * 0.15)
	Sfx.play_charge(0.9 + n * 0.15)


# ため撃ち：術技を続けて放つ。続けた数だけ絆ゲージが伸びる
func on_charge_fire(f: Fighter, n: int) -> void:
	combo_tut_hit = false
	popup_text(f.head() + Vector2(0, -48), "%d連術技！" % n, Color(0.7, 0.95, 1.0), 22, true)
	Game.count("charge_chains")
	law.on_big_play("chain", n)
	if link_unlocked():
		add_link(2.0 * n * Game.bmod("link_gain_mult"))


# ジャストガード・ジャスト回避が決まった瞬間の手応え：止め（ヒットストップ）と光。画面は揺らさない
# （揺らすとショートチャットまで揺れて読みにくい）
const JUST_SLOW := 0.2
const JUST_SLOW_TIME := 1.2
var just_slow := false


# ジャスト後のスローの中でコンボを放ったら、スローを解いて一気に
func end_just_slow() -> void:
	if just_slow:
		just_slow = false
		slowmo_t = minf(slowmo_t, 0.06)
		hud.just_release()


# 無敵で攻撃をすり抜けたか。止める技・秘奥義（no_just）は、回避の無敵では抜けられない
func can_evade(f: Fighter, spec: Dictionary) -> bool:
	if f.invul <= 0.0:
		return false
	if spec.get("no_just", false) and time - f.dodge_at < 0.6:
		return false
	return true


# 入れ替えで敵の技を止めた：その場でフルチャージ（スローの間に攻撃で最大コンボ）
func grant_full_charge(f: Fighter) -> void:
	just_t = time
	hitstop = maxf(hitstop, 0.1)
	slowmo = JUST_SLOW
	slowmo_t = JUST_SLOW_TIME
	just_slow = true
	f.flash_t = 0.2
	Settings.rumble(0.6, 0.9, 0.22)
	Bgm.duck(-12.0, 0.3, 0.6)
	popup_text(f.head() + Vector2(0, -70), "フルチャージ！", Color(1.0, 0.88, 0.4), 28, true)
	spawn_fx("ring", f.center(), Color(1.0, 0.85, 0.4), 1.4)
	Sfx.play("chain_finish", 1.2, -4)


func just_feedback(f: Fighter) -> void:
	add_ovl_charge(12.0)
	Sfx.play("just")
	law.on_big_play("just")
	just_t = time
	hitstop = maxf(hitstop, 0.08)
	Settings.rumble(0.5, 0.8, 0.18)
	Bgm.duck(-12.0, 0.3, 0.6)
	# 大きなスロー：この間に攻撃でフルチャージコンボ
	slowmo = JUST_SLOW
	slowmo_t = JUST_SLOW_TIME
	just_slow = true
	f.flash_t = 0.2
	spawn_fx("just", f.center(), Color(0.75, 1.0, 1.0), 1.0)
	spawn_fx("ring", f.center(), Color(0.7, 1.0, 1.0), 1.3)
	spawn_fx("crit", f.center(), Color(0.85, 1.0, 1.0), 1.2)
	Sfx.play("hit_heavy", 1.5, -8)


func _helpers(ready_only: bool) -> Array:
	var out: Array = []
	for p in party:
		if p == player or not p.alive() or not DB.Assists.DATA.has(p.cid):
			continue
		if p.state in ["link", "win"] or p.held:
			continue
		if ready_only and time < assist_ready.get(p, 0.0):
			continue
		out.append(p)
	return out


# 仲間が敵のそばへ飛び込んで（または遠くから撃って）一撃。敵はのけぞる
func assist(enemy: Fighter, why: String) -> bool:
	if ended or enemy == null or not enemy.alive():
		return false
	var cands := _helpers(true)
	if cands.is_empty():
		return false
	var h: Fighter = cands[randi() % cands.size()]
	var a: Dictionary = DB.Assists.DATA[h.cid]
	assist_ready[h] = time + ASSIST_CD
	var side: int = int(signf(enemy.x - player.x))
	if side == 0:
		side = player.facing
	if not a.get("ranged", false):
		spawn_fx("dust", Vector2(h.x, h.ground_y()), Color(1, 1, 1, 0.7), 0.8)
		h.x = clampf(enemy.x + side * (enemy.body.x / 2.0 + 40.0), LEFT + 30, RIGHT - 30)
		h.z = enemy.z
		h.h = 0.0
		h.vx = 0.0
		h.vy = 0.0
		spawn_fx("dust", Vector2(h.x, h.ground_y()), a["color"], 1.0)
	h.facing = 1 if enemy.x > h.x else -1
	h.cast_id = ""
	h.act = {"startup": 0.0, "active": 0.0, "recovery": 0.4}
	h.act_t = 0.0
	h.act_level = 1
	h.set_state("act")
	h.invul = maxf(h.invul, 0.5)
	var spec := {"power": a["power"], "knock": a["knock"], "launch": a["launch"], "color": a["color"],
		"stun": 2.2, "assist": true, "magic": a.get("magic", false), "element": a.get("element", "")}
	var dir: int = 1 if enemy.x > h.x else -1
	apply_hit(h, enemy, spec, a["power"], a.get("ranged", false), dir)
	if enemy.alive() and enemy.data.get("boss", false) and enemy.armor_max > 0.0 and enemy.break_t <= 0.0:
		enemy.armor = maxf(1.0, enemy.armor - enemy.armor_max * 0.12)
	spawn_hit(enemy.center(), a["color"], dir, "magic" if a.get("ranged", false) else "melee", true, false)
	popup_text(enemy.head() + Vector2(0, -24), "援護！", a["color"], 26, true)
	hitstop = maxf(hitstop, 0.1)
	shake(0.35)
	_assist_voice(h.cid, "assist")
	_helped_by(h, 9.0)
	return true


# ピンチ（HP3割未満で大きな一撃）・奇襲のとき、仲間が前に立ってかばう
func _try_cover(att: Fighter, tgt: Fighter, idmg: int) -> bool:
	if tgt != player or att.team != 1 or idmg <= 0 or ended:
		return false
	var ambush: bool = ambush_t > 0.0 and not ambush_covered
	var pinch: bool = covers_left > 0 and tgt.hp_ratio() < 0.3 and idmg >= tgt.max_hp * 0.08
	if not ambush and not pinch:
		return false
	var cands := _helpers(false)
	if cands.is_empty():
		return false
	var h: Fighter = cands[0]
	for c in cands:
		if c.cid == "john":
			h = c
	if ambush:
		ambush_covered = true
	else:
		covers_left -= 1
	var side: int = int(signf(att.x - tgt.x))
	if side == 0:
		side = tgt.facing
	spawn_fx("dust", Vector2(h.x, h.ground_y()), Color(1, 1, 1, 0.7), 0.8)
	h.x = clampf(tgt.x + side * 46.0, LEFT + 30, RIGHT - 30)
	h.z = tgt.z
	h.h = 0.0
	h.facing = side
	h.act = {}
	h.cast_id = ""
	h.set_state("guard")
	h.state_t = 0.0
	h.hp = maxf(1.0, h.hp - idmg * 0.3)
	h.invul = maxf(h.invul, 0.6)
	tgt.invul = maxf(tgt.invul, 0.6)
	spawn_fx("guard", h.center() + Vector2(side * 20, 0), Color(0.7, 0.9, 1.0), 1.4)
	popup_text(h.head() + Vector2(0, -34), "かばう！", Color(0.7, 0.9, 1.0), 24, true)
	_dmg_number(h, int(idmg * 0.3), false, "", true)
	Sfx.play("guard", 0.9)
	hitstop = maxf(hitstop, 0.1)
	_assist_voice(h.cid, "cover")
	_helped_by(h, 6.0)
	return true


# リザルトで見せる「仲間の活躍」：助けてくれた回数と与えたダメージ
var helps: Dictionary = {}
var dealt: Dictionary = {}


func _helped_by(h: Fighter, bond: float) -> void:
	helps[h.cid] = int(helps.get(h.cid, 0)) + 1
	last_helper = h.cid
	assist_count += 1
	if link_unlocked():
		add_link(bond * Game.bmod("link_gain_mult"))
	Game.count("assists")


func _assist_voice(cid: String, key: String) -> void:
	var lines: Dictionary = DB.Assists.LINES.get(key, {})
	if not lines.has(cid) or not _speaker_present(cid):
		return
	if is_instance_valid(callout_bubble):
		callout_bubble.queue_free()
	callout_speaker = cid
	var opts: Array = lines[cid]
	callout_bubble = hud.make_bubble(cid, opts[randi() % opts.size()], false)
	callout_t = 1.0
	Sfx.play("chat", 1.2, -4)


# 能動エンカウントの結果：先制（マップで先に斬った）／奇襲（背中を取られた）
var adv_text := ""


func _apply_advantage(adv: String) -> void:
	match adv:
		"strike", "strike_back":
			var hard: bool = kind != "battle"
			first_strike_t = maxf(first_strike_t, 1.5 if hard else (5.0 if adv == "strike_back" else 3.0))
			if not hard:
				var e0: Fighter = enemies[0]
				e0.hp = maxf(1.0, e0.hp - e0.max_hp * 0.15)
			if link_unlocked():
				add_link(20.0)
			adv_text = "背後から先制！" if adv == "strike_back" else "先制！"
		"ambush":
			ambush_t = 2.0
			adv_text = "奇襲された！"


# 操作キャラは輪郭線で目立たせる（CanvasGroup に入れて縁取りのシェーダーをかける）
func _wrap_player(f: Fighter, move: bool) -> void:
	var g := CanvasGroup.new()
	g.fit_margin = 8.0
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE_SHADER
	g.material = mat
	layer_fighters.add_child(g)
	if move:
		f.get_parent().remove_child(f)
	g.add_child(f)
	f.z_index = 0
	player_group = g


func _add_fighter(f: Fighter) -> void:
	fighters.append(f)
	if f.is_player:
		_wrap_player(f, false)
	else:
		layer_fighters.add_child(f)
	f.position = Vector2(f.x, f.ground_y() - f.h)


func _intro() -> void:
	var title = "BOSS BATTLE" if kind == "boss" else ("STRONG ENEMY" if kind == "elite" else ("DUEL" if kind == "story" else "ENCOUNTER"))
	var tcol := Color(1, 0.4, 0.3) if kind != "battle" else Color(1, 0.9, 0.6)
	if adv_text != "":
		title = "AMBUSH" if ambush_t > 0.0 else "FIRST STRIKE"
		tcol = Color(1.0, 0.45, 0.4) if ambush_t > 0.0 else Color(0.6, 0.9, 1.0)
	hud.show_banner(title, tcol)
	Sfx.play("warn" if kind == "boss" else "confirm")
	# 入りは短く（ボスだけ少し溜める）
	await get_tree().create_timer(0.9 if kind == "boss" else 0.5).timeout
	if not is_inside_tree():
		return
	started = true
	if adv_text != "":
		popup_text(Vector2(640 + cam_x, 380), adv_text, Color(1.0, 0.5, 0.45) if ambush_t > 0.0 else Color(0.6, 0.9, 1.0), 30, true)
		if ambush_t > 0.0:
			Sfx.play("warn", 0.9)
			for p in party:
				if p != player and p.alive() and DB.Assists.LINES["ambush"].has(p.cid):
					_assist_voice(p.cid, "ambush")
					break
			for e in enemies:
				e.ai_t = 0.0
	elif first_strike_t > 0.0:
		popup_text(Vector2(900, 380), "先制！", Color(0.6, 0.9, 1.0), 34)
	chat("start_boss" if kind == "boss" else "start", {})
	if Game.flags.get("debug_full_gauges", false):
		link = LINK_MAX
	_check_analysis()
	if _combo_tut_wanted():
		await _tutorial("battle")
		if is_inside_tree() and not ended:
			_start_combo_tut()
	else:
		_tutorial("battle")


func _combo_tut_wanted() -> bool:
	if "--combotut" in OS.get_cmdline_user_args():
		return true
	return kind == "battle" and Game.floor_num == 1 and not Game.flags.get("combo_tut_done", false) \
		and (OS.get_cmdline_user_args().is_empty() or Game.demo)


func _start_combo_tut() -> void:
	combo_tut = 0
	for p in party:
		p.vx = 0.0
	hud.show_banner("術技コンボを練習しよう", Color(0.7, 0.95, 1.0))
	Sfx.play("confirm", 1.2)


# 練習の後半：敵がひとり、ゆっくり攻撃してくる。ジャストで一瞬フルチャージ
func _start_just_tut() -> void:
	combo_tut_attacker = enemies[0] if not enemies.is_empty() else null
	for e in enemies:
		if e.alive():
			combo_tut_attacker = e
			break
	if combo_tut_attacker:
		combo_tut_attacker.ai_t = 1.2
	hud.show_banner("次は、ジャストからのフルチャージ", Color(0.7, 0.95, 1.0))
	Sfx.play("confirm", 1.3)


func _combo_tut_done() -> void:
	combo_tut_attacker = null
	combo_tut = -1
	Game.flags["combo_tut_done"] = true
	hud.show_banner("CLEAR!", Color(1.0, 0.85, 0.35))
	Sfx.play("chain_finish", 1.0)
	Sfx.play("link", 1.2, -4)
	flash(Color(1.0, 0.9, 0.5, 0.45))
	for e in enemies:
		e.ai_t = 0.8


# 新しい要素のチュートリアル。表示中は戦闘を止める
# 一度の戦闘で出すのはひとつまで（ボスの大技・OVL・とどめは、その場で要るので別）
var tut_shown := false


func _tutorial(id: String) -> void:
	if ended:
		return
	if tut_shown and id not in ["ovl", "boss_jump", "boss_guard", "boss_stop", "finisher", "mystic"]:
		return
	if not Game.should_tutorial(id):
		return
	tut_shown = true
	paused = true
	await Main.inst.show_tutorial(id)
	if is_inside_tree():
		paused = false


func _check_tutorials() -> void:
	if party.size() >= 2 and player.is_player and time > 2.0 and not Game.flags.get("tut_teamwork", false):
		_tutorial("teamwork")
	elif link >= LINK_STOCK and link_unlocked() and not Game.flags.get("tut_link", false):
		_tutorial("link")
	elif ovl_t > 0.0 and myst >= MYST_SEG and not Game.flags.get("tut_mystic", false):
		_tutorial("mystic")


# ------------------------------------------------------------ メインループ
func _process(delta: float) -> void:
	if paused:
		return
	_poll_commands()
	var dt = delta
	if hitstop > 0.0:
		hitstop -= delta
		dt = delta * 0.04
	if slowmo_t > 0.0:
		slowmo_t -= delta
		dt *= slowmo
	elif just_slow:
		just_slow = false
	if frozen:
		dt = 0.0
	time += dt
	first_strike_t = max(0.0, first_strike_t - dt)
	if started:
		ambush_t = maxf(0.0, ambush_t - dt)
	guard_up_t = maxf(0.0, guard_up_t - dt)
	if ovl_t > 0.0:
		ovl_t -= dt
		add_myst(MYST_PER_SEC * dt)
		if ovl_t <= 0.0:
			ovl_t = 0.0
			popup_text(player.head() + Vector2(0, -30), "オーバーリミッツ終了", Color(1.0, 0.85, 0.5), 18)
			_ovl_bgm_end()
	if started and not ended:
		law.tick(dt)
	for f in fighters.duplicate():
		f.tick(dt)
	_separate_allies(dt)
	_check_ovl_event()
	_tick_boss_ovl(dt)
	for p in projectiles.duplicate():
		if is_instance_valid(p):
			p.tick(dt)
	projectiles = projectiles.filter(func(p) -> bool: return is_instance_valid(p) and not p.done)
	for a in aoes.duplicate():
		if is_instance_valid(a):
			a.tick(dt)
	aoes = aoes.filter(func(a) -> bool: return is_instance_valid(a) and not a.done)
	for fx in fxs.duplicate():
		if is_instance_valid(fx):
			fx.tick(delta if fx.realtime else dt)
	fxs = fxs.filter(func(fx) -> bool: return is_instance_valid(fx))
	for i in range(pending.size() - 1, -1, -1):
		var pd: Array = pending[i]
		pd[0] -= dt
		if pd[0] <= 0.0:
			pending.remove_at(i)
			if is_instance_valid(pd[1]) and pd[1].alive():
				spawn_projectile(pd[1], pd[2], pd[3])
	companions.tick(dt)
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			_end_combo()
	shake_amt = max(0.0, shake_amt - delta * 3.0)
	_tick_focus(delta)
	world.scale = Vector2(cam_zoom, cam_zoom)
	shake_off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt * 10.0
	_tick_camera(delta)
	world.position = shake_off + cam_focus * (1.0 - cam_zoom) - Vector2(cam_x, 0)
	bg.cam_x = cam_x
	bg.cam_zoom = cam_zoom
	flash_col.a = max(0.0, flash_col.a - delta * 2.0)
	if player_target == null or not player_target.alive():
		player_target = nearest_enemy(player) if player else null
	_tick_chat(delta)
	if finish_target and not frozen and player and not player.is_player:
		# AI任せ（バランス確認・自動テスト）のときは自動でとどめ
		finish_auto_t += delta
		if finish_auto_t > 1.5:
			fire_finisher()
	_tick_callout(delta)
	if started and not ended:
		_check_tutorials()
		_tick_cheer(dt)
		_tick_banter(dt)
		_check_events()
		_check_end()
	hud.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not started or ended:
		return
	if event.is_action_pressed("pause"):
		if not frozen:
			hud.toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		debug_enemies_to_10()
		get_viewport().set_input_as_handled()


# デバッグ：生きている敵全員のHPを一気に残り10にする（F9、またはメニューから）
func debug_enemies_to_10() -> void:
	for e in enemies:
		if e.alive() and not e.held:
			e.hp = min(e.hp, 10.0)
			popup_text(e.head() + Vector2(0, -30), "DEBUG HP→10", Color(1.0, 0.5, 1.0), 18)
	Sfx.play("confirm")


# ターゲット切替・共鳴秘技・仲間への指示。スティックやトリガーも1回押しとして扱うため毎フレーム確認する
func _poll_commands() -> void:
	if not started or ended or paused or frozen:
		return
	if finish_target and is_instance_valid(finish_target) and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("overlimit")):
		fire_finisher()
	elif Input.is_action_just_pressed("target"):
		_cycle_target()
	elif _poll_ally_skill():
		pass
	elif Input.is_action_just_pressed("link"):
		try_link()
	elif Input.is_action_just_pressed("overlimit"):
		if finish_target and is_instance_valid(finish_target):
			fire_finisher()
		else:
			_press_overlimit()


# ------------------------------------------------------------ 仲間スキル（十字キー）
# 上でレンへ戻り、左・右・下で出撃中の仲間のスキル。押した仲間がすぐ技を出し、操作がその仲間へ移る。
# 敵の「その仲間でしか返せない技」の溜め中に当てると見切りになり、敵が大きく崩れる。
const SKILL_DIRS := ["up", "left", "right", "down"]
var skill_cd: Dictionary = {}      # cid → 使えるようになる時刻
var skill_uses := 0
var counter_count := 0
var focus_f: Fighter = null       # 操作が移った瞬間に目立たせる仲間
var focus_t := 0.0
var cam_zoom := CAM_BASE
var cam_focus := Vector2.ZERO


func skill_slots() -> Dictionary:
	var out := {}
	var others: Array = []
	for p in party:
		if p.cid == "ren":
			out["up"] = p
		else:
			others.append(p)
	for i in range(mini(3, others.size())):
		out[SKILL_DIRS[i + 1]] = others[i]
	return out


func skill_dir_of(cid: String) -> String:
	var sl := skill_slots()
	for d in sl:
		if sl[d].cid == cid:
			return d
	return ""


func skill_ready_in(cid: String) -> float:
	return maxf(0.0, float(skill_cd.get(cid, 0.0)) - time)


func _poll_ally_skill() -> bool:
	for d in SKILL_DIRS:
		if Input.is_action_just_pressed("skill_" + d):
			use_skill_slot(d)
			return true
	if Input.is_action_just_pressed("skill_cycle"):
		# タッチ操作：まだ使える仲間を順に
		for d in ["left", "right", "down"]:
			var f: Fighter = skill_slots().get(d)
			if f and f.alive() and skill_ready_in(f.cid) <= 0.0:
				use_skill_slot(d)
				return true
		use_skill_slot("up")
		return true
	return false


func use_skill_slot(d: String) -> void:
	if player == null or frozen or ended:
		return
	var f: Fighter = skill_slots().get(d)
	if f == null:
		return
	if not f.alive():
		popup_text(f.head() + Vector2(0, -30), "戦闘不能", Color(1, 0.5, 0.5), 16)
		Sfx.play("cancel")
		return
	if d == "up":
		# レンへ戻る（戻りざまに一太刀）
		if f == player:
			return
		_focus_on(f)
		var se: Fighter = stop_pending()
		switch_to(f, true)
		if se:
			_counter_break(se, f, "any")
		return
	if skill_ready_in(f.cid) > 0.0 and stop_pending() == null:
		popup_text(f.head() + Vector2(0, -30), "準備中 %d" % ceili(skill_ready_in(f.cid)), Color(0.8, 0.8, 0.9), 16)
		Sfx.play("cancel")
		return
	if f.held or f.state == "dead":
		popup_text(f.head() + Vector2(0, -30), "手が離せない", Color(0.8, 0.8, 0.9), 16)
		return
	skill_cd[f.cid] = time + DB.AllySkills.CD * Game.bmod("skill_cd_mult")
	skill_uses += 1
	Game.count("ally_skills")
	law.on_big_play("skill")
	_focus_on(f)
	if f != player:
		switch_to(f, false)
	_ally_skill(f)


# 操作が移った仲間を見失わないように：一瞬止めて、その仲間に寄り、ほかを暗くする
func _focus_on(f: Fighter) -> void:
	focus_f = f
	focus_t = 0.45
	cam_focus = f.position + Vector2(0, -f.body.y * 0.5)
	cam_zoom = CAM_BASE + 0.12
	hitstop = maxf(hitstop, 0.15)
	f.flash_t = 0.1
	spawn_fx("ring", Vector2(f.x, f.ground_y()), DB.ccolor(f.cid).lightened(0.4), 1.2)
	Sfx.play("cutin", 1.0, -4)


func _tick_focus(delta: float) -> void:
	if focus_t > 0.0:
		focus_t -= delta
	var dim: float = clampf(focus_t / 0.2, 0.0, 1.0) * 0.55
	world.modulate = Color(1.0 - dim, 1.0 - dim, 1.0 - dim * 0.8)
	# 技名や「見切り！」は暗くしない
	layer_fx.modulate = Color(1.0 / (1.0 - dim), 1.0 / (1.0 - dim), 1.0 / (1.0 - dim * 0.8))
	for p in party + enemies:
		if not is_instance_valid(p):
			continue
		if p == focus_f and dim > 0.0:
			p.modulate = Color(1.0 / (1.0 - dim), 1.0 / (1.0 - dim), 1.0 / (1.0 - dim * 0.8))
		elif p.modulate != Color.WHITE and (p != focus_f or dim <= 0.0):
			p.modulate = Color.WHITE
	cam_zoom = lerpf(cam_zoom, CAM_BASE, clampf(delta * 6.0, 0.0, 1.0)) if focus_t < 0.25 else cam_zoom


# 入れ替えで止めるべき技（stop）を溜めている敵
func stop_pending() -> Fighter:
	for e in enemies:
		if e.alive() and e.state == "act" and e.act.get("stop", false) and e.act_t < e.act.get("startup", 0.0):
			return e
	return null


func _counter_target(kind: String) -> Fighter:
	if kind == "":
		return null
	var best: Fighter = null
	for e in enemies:
		if not e.alive() or e.state != "act":
			continue
		var ck: String = DB.AllySkills.counter_of(e.act)
		if ck != kind and ck != "any":
			continue
		# 溜め中か、連打の途中
		if e.act_t < e.act.get("startup", 0.0) or (kind == "heavy" and e.act.has("chain") and not e.act.get("stop", false)):
			if best == null or absf(e.x - player.x) < absf(best.x - player.x):
				best = e
	return best


func _ally_skill(f: Fighter) -> void:
	var sk: Dictionary = DB.AllySkills.DATA.get(f.cid, {})
	if sk.is_empty():
		return
	popup_text(f.head() + Vector2(0, -40), sk["name"], sk["color"].lightened(0.3), 24, true)
	if sk.has("heal"):
		for p in party:
			if p.alive():
				p.hp = minf(p.max_hp, p.hp + p.max_hp * float(sk["heal"]))
				spawn_fx("heal", p.center(), sk["color"])
		Sfx.play("heal")
		return
	var kind: String = sk["counter"]
	var ce: Fighter = _counter_target(kind)
	var tgt: Fighter = ce if ce else (player_target if player_target and player_target.alive() else nearest_enemy(f))
	if tgt == null:
		return
	f.target = tgt
	if not sk.get("ranged", false) and not sk.get("magic", false):
		# 前衛は敵の前へ踏み込む
		var side: float = -1.0 if f.x < tgt.x else 1.0
		spawn_fx("dust", Vector2(f.x, f.ground_y()), Color(1, 1, 1, 0.7), 0.8)
		f.x = clampf(tgt.x + side * (tgt.body.x / 2.0 + 40.0), LEFT + 30, RIGHT - 30)
		f.z = tgt.z
		f.h = 0.0
		f.vy = 0.0
	f.facing = 1 if tgt.x > f.x else -1
	f.cast_id = ""
	f.act = {"startup": 0.0, "active": 0.0, "recovery": 0.3}
	f.act_t = 0.0
	f.act_level = 1
	f.set_state("act")
	f.invul = maxf(f.invul, 0.5)
	if f.cid == "john":
		guard_up_t = 3.0   # しばらく全員の被ダメージを減らす
	if f.cid == "angie":
		_clear_enemy_shots(tgt)
	var spec := {"power": sk["power"], "knock": 160.0, "launch": 0.0, "color": sk["color"], "stun": 1.6,
		"magic": sk.get("magic", false), "element": sk.get("element", "")}
	apply_hit(f, tgt, spec, sk["power"], sk.get("ranged", false) or sk.get("magic", false), f.facing)
	spawn_hit(tgt.center(), sk["color"], f.facing, "magic" if sk.get("magic", false) else "melee", true, ce != null)
	if ce:
		_counter_break(ce, f, kind)


# 見切り：その仲間でしか返せない技を返した。技は止まり、大きく崩れる
func _counter_break(e: Fighter, f: Fighter, kind: String) -> void:
	var was_stop: bool = e.act.get("stop", false)
	counter_count += 1
	Game.count("counters")
	if warn_f == e:
		warn_f = null
	var dir: int = 1 if e.x > f.x else -1
	if e.armor_max > 0.0 and e.break_t <= 0.0:
		e.armor = 0.0
		e.break_t = e.BREAK_TIME
		on_break(e)
	e._stagger(2.2, dir, 240)
	popup_text(e.head() + Vector2(0, -50), "止めた！" if was_stop else "見切り！", Color(1.0, 0.9, 0.5), 34, true)
	law.on_big_play("counter")
	spawn_fx("break", e.center(), DB.AllySkills.DATA[f.cid]["color"], 1.3)
	hitstop = maxf(hitstop, 0.22)
	shake(0.6)
	Sfx.play("crit", 0.9)
	_helped_by(f, 12.0)
	if link_unlocked():
		add_link(15.0 * Game.bmod("link_gain_mult"))
	add_ovl_charge(15.0)
	if f == player:
		grant_full_charge(f)


func _clear_enemy_shots(_t: Fighter) -> void:
	for pr in projectiles.duplicate():
		if is_instance_valid(pr) and pr.get("team") == 1:
			spawn_fx("spark", pr.position, Color(0.85, 0.6, 1.0))
			pr.queue_free()
			projectiles.erase(pr)


# ------------------------------------------------------------ 交代
# 操作キャラを次の仲間へ。入ってきた仲間は狙っている敵へ飛び込んで「交代攻撃」。
# 前のキャラの術技が当たっている最中なら「交代連携」でダメージと絆が増える
var switch_cd := 0.0
var switch_count := 0
var chain_switch_count := 0
const SWITCH_CD := 0.9


func switch_to(nxt: Fighter, entry_attack: bool = true) -> void:
	var old: Fighter = player
	if nxt == old or not nxt.alive():
		return
	switch_cd = time + SWITCH_CD
	old.is_player = false
	Sfx.stop_charge()
	old.ai_t = 0.4
	old.tp = minf(old.max_tp, old.tp + old.max_tp * 0.06)
	nxt.is_player = true
	player = nxt
	# 輪郭線の入れ物を付け替える
	if is_instance_valid(player_group):
		var og: CanvasGroup = player_group
		og.remove_child(old)
		layer_fighters.add_child(old)
		og.queue_free()
		_wrap_player(nxt, true)
	Sfx.play("link", 1.6, -8)
	switch_count += 1
	var tgt: Fighter = player_target if player_target and player_target.alive() else nearest_enemy(nxt)
	if tgt == null or not entry_attack:
		hud.on_switch(nxt)
		return
	# 前のキャラの攻撃がこの敵に当たったばかりなら、交代連携
	var lh: Array = last_hitter.get(tgt, [])
	var chained: bool = not lh.is_empty() and lh[0] == old and time - lh[1] < 0.6
	var a: Dictionary = DB.Assists.DATA.get(nxt.cid, DB.Assists.DATA["ren"])
	var side: int = int(signf(nxt.x - tgt.x))
	if side == 0:
		side = -1
	if not a.get("ranged", false):
		spawn_fx("dust", Vector2(nxt.x, nxt.ground_y()), Color(1, 1, 1, 0.7), 0.8)
		nxt.x = clampf(tgt.x + side * (tgt.body.x / 2.0 + 36.0), LEFT + 30, RIGHT - 30)
		nxt.z = tgt.z
		nxt.h = 0.0
		nxt.vy = 0.0
	nxt.facing = 1 if tgt.x > nxt.x else -1
	nxt.cast_id = ""
	nxt.act = {"startup": 0.0, "active": 0.0, "recovery": 0.25}
	nxt.act_t = 0.0
	nxt.act_level = 1
	nxt.set_state("act")
	nxt.invul = maxf(nxt.invul, 0.4)
	hud.on_switch(nxt)
	hud.switch_cutin(nxt.cid, chained)
	hitstop = maxf(hitstop, 0.1)
	var pw: float = a["power"] * (1.0 if chained else 0.55)
	var spec := {"power": pw, "knock": a["knock"] * 0.6, "launch": a["launch"] * 0.6, "color": a["color"], "stun": 1.4,
		"magic": a.get("magic", false), "element": a.get("element", "")}
	apply_hit(nxt, tgt, spec, pw, a.get("ranged", false), nxt.facing)
	spawn_hit(tgt.center(), a["color"], nxt.facing, "magic" if a.get("ranged", false) else "melee", chained, false)
	if chained:
		chain_switch_count += 1
		popup_text(tgt.head() + Vector2(0, -24), "交代連携！", Color(1.0, 0.8, 0.5), 26, true)
		hitstop = maxf(hitstop, 0.08)
		shake(0.3)
		if link_unlocked():
			add_link(7.0 * Game.bmod("link_gain_mult"))


func _cycle_target() -> void:
	var alive = enemies.filter(func(e) -> bool: return e.alive())
	if alive.is_empty():
		return
	var idx = alive.find(player_target)
	player_target = alive[(idx + 1) % alive.size()]
	Sfx.play("select")


func _shortcut(i: int) -> void:
	if i >= party.size():
		return
	var f: Fighter = party[i]
	if not f.alive():
		return
	for aid in f.arte_slots:
		if aid != "":
			f.shortcut_req = aid
			pass
			return


# ------------------------------------------------------------ 検索
func opponents(f: Fighter) -> Array:
	return opponents_of_team(f.team)


func opponents_of_team(team: int) -> Array:
	return enemies if team == 0 else party


func allies_of(f: Fighter) -> Array:
	return party if f.team == 0 else enemies


func nearest_enemy(f: Fighter) -> Fighter:
	if f == null:
		return null
	var best: Fighter = null
	var bd = 1e9
	for e in opponents(f):
		if not e.alive():
			continue
		var d: float = abs(e.x - f.x)
		if d < bd:
			bd = d
			best = e
	return best


func nearest_enemy_dist(f: Fighter) -> float:
	var e = nearest_enemy(f)
	return abs(e.x - f.x) if e else 1e9


func weakest_ally(f: Fighter, dead_only: bool) -> Fighter:
	var best: Fighter = null
	var br = 2.0
	for a in allies_of(f):
		if dead_only:
			if not a.alive():
				return a
			continue
		if a.alive() and a.hp_ratio() < br:
			br = a.hp_ratio()
			best = a
	if dead_only:
		return null
	return best


func party_avg_hp() -> float:
	var s = 0.0
	var n = 0
	for p in party:
		if p.alive():
			s += p.hp_ratio()
			n += 1
	return s / n if n > 0 else 0.0


func enemy_pick_target(e: Fighter) -> Fighter:
	var alive = party.filter(func(p) -> bool: return p.alive())
	if alive.is_empty():
		return null
	if player.alive() and randf() < 0.45:
		return player
	alive.sort_custom(func(a, b) -> bool: return abs(a.x - e.x) < abs(b.x - e.x))
	return alive[0] if randf() < 0.7 else alive[randi() % alive.size()]


# ------------------------------------------------------------ 攻撃の解決
func apply_hit(att: Fighter, tgt: Fighter, spec: Dictionary, power: float, ranged: bool, dir_override: int = 0) -> void:
	if ended and tgt.team == 0:
		return
	if tgt.held:
		return
	var magic: bool = spec.get("kind", "") == "spell" or spec.get("magic_attack", false) or spec.get("magic", false)
	var A: float = (att.matk if magic else att.atk) * att.stat_mult("matk" if magic else "atk")
	var D: float = (tgt.mdef if magic else tgt.def) * tgt.stat_mult("mdef" if magic else "def")
	var dmg: float = max(A * 2.0 - D, A * 0.35) * power
	var dir = dir_override if dir_override != 0 else int(sign(tgt.x - att.x))
	if dir == 0:
		dir = att.facing
	var label_extra = ""
	var crit = false
	if att.team == 0:
		dmg *= Game.bmod("damage_mult")
		if att.h > 20.0:
			dmg *= Game.bmod("air_power_mult")
		if att.hp_ratio() < 0.3:
			dmg *= 1.0 + Game.bmod("low_hp_power")
		var dead_n = party.filter(func(p) -> bool: return not p.alive()).size()
		if dead_n > 0:
			dmg *= 1.0 + Game.bmod("vengeance")
		var lm: Array = law.hit_mods(att, tgt, magic, dir)
		dmg *= lm[0]
		var cr = 0.05 + att.agi * 0.002 + Game.bmod("crit") + (0.1 if att.skills.has("crit_up") else 0.0) + lm[2]
		if lm[1] or randf() < cr:
			crit = true
			dmg *= 1.5
		if spec.get("link", false):
			dmg = max(dmg, A * power * 1.2)
		if spec.has("pct"):
			# 秘奥義は最大HPの一定割合を保証する（雑魚には3倍）
			dmg = max(dmg, tgt.max_hp * spec["pct"] * (1.0 if tgt.data.get("boss", false) else 3.0))
	else:
		dmg *= Game.bmod("taken_mult") * law.taken_mult()
		if Game.flags.get("red_cape", false) and tgt.cid == "ren":
			dmg *= 0.45
	var el: String = spec.get("element", "")
	if el != "":
		if el in tgt.weak:
			dmg *= 1.5 + Game.bmod("weak_bonus")
			label_extra = "WEAK"
			if not events_fired.has("weak") and att.team == 0:
				events_fired["weak"] = true
				chat("weak", {"who": att.cid})
		elif el in tgt.resist:
			dmg *= 0.5
			label_extra = "RESIST"
	dmg *= randf_range(0.92, 1.08)
	var idmg = int(max(1.0, round(dmg)))

	# ガード判定
	var no_just: bool = spec.get("no_just", false)
	var just_timing: bool = tgt == player and tgt.state == "guard" and time - tgt.guard_pressed_at < 0.2 and not no_just
	# ジャストガードは向きを問わない（12-14：敵のあらゆる攻撃をジャストで返せる）
	var guarding = tgt.state == "guard" and (tgt.facing == -dir or spec.get("guardable", false) or just_timing or no_just)
	if tgt.team == 1 and tgt.guard_rate > 0.0 and tgt.state in ["idle", "move"] and tgt.facing == -dir and randf() < tgt.guard_rate * 0.5:
		guarding = true
	if guarding and not spec.get("link", false):
		var just = not no_just and (tgt == player or tgt.skills.has("perfect_guard") or (tgt.team == 0 and law.just_guard_ok())) and time - tgt.guard_pressed_at < (0.26 if tgt.skills.has("perfect_guard") else 0.2)
		if just:
			idmg = 0
			law.on_just_guard(tgt)
			if tgt == player and att.team == 1:
				assist(att, "guard")
			tgt.tp = min(tgt.max_tp, tgt.tp + 6)
			popup_text(tgt.head(), "JUST GUARD!", Color(0.6, 1.0, 1.0), 24)
			if tgt == player and randf() < 0.35:
				callout("parry", att)
			Sfx.play("guard", 1.4)
			if tgt == player:
				just_feedback(tgt)
			else:
				# 仲間（AI）のジャストガード：手応えだけ。スローや操作キャラのフルチャージは出さない
				tgt.flash_t = 0.2
				spawn_fx("just", tgt.center(), Color(0.75, 1.0, 1.0), 0.7)
		else:
			var gm = 0.2 * Game.bmod("guard_mult") if tgt.team == 0 else 0.3
			if spec.get("guardable", false) and tgt.team == 0:
				gm = 0.15 * Game.bmod("guard_mult")
			if no_just and tgt.team == 0:
				gm = 0.5 * Game.bmod("guard_mult")   # 止める技・秘奥義は、構えても半分しか防げない
			idmg = int(max(1, idmg * gm))
			if tgt.team == 0:
				tgt.tp = min(tgt.max_tp, tgt.tp + Game.bmod("guard_tp"))
			Sfx.play("guard")
			if tgt == player:
				popup_text(tgt.head(), "GUARD", Color(0.6, 0.85, 1.0), 18)
		spawn_fx("guard", tgt.center() + Vector2(-dir * 20, 0), Color(0.6, 0.85, 1.0))
		tgt.vx = dir * 120.0
		if idmg > 0 and _try_cover(att, tgt, idmg):
			return
		if idmg > 0:
			if tgt.holds_at_one() and tgt.hp - idmg < 1.0:
				tgt.hp = 1.0
				on_boss_held(tgt)
				return
			tgt.hp = max(1.0 if tgt.team == 0 and tgt.hp > 1 else 0.0, tgt.hp - idmg)
			_dmg_number(tgt, idmg, false, "", tgt.team == 0)
			if tgt.hp <= 0.0:
				tgt.die(dir)
		return

	var knock: float = spec.get("knock", 60.0)
	var launch: float = spec.get("launch", 0.0)
	var heavy: bool = power >= 2.0 or knock >= 250.0 or crit
	if att.team == 0 and launch > 0.0:
		launch *= law.launch_mult()
	if tgt.team == 1 and tgt.data.get("boss", false):
		launch *= 0.4
		knock *= 0.5
	if att.team == 1 and _try_cover(att, tgt, idmg):
		return
	if tgt.team == 0 and law.try_hero(tgt, idmg):
		idmg = 0
	if att.team == 0 and tgt.team == 1:
		dealt[att.cid] = int(dealt.get(att.cid, 0)) + idmg
	if tgt.team == 0 and guard_up_t > 0.0:
		idmg = int(maxf(1.0, idmg * 0.6))   # ジョンの剛体受けの間は全員の被ダメージが減る
	if tgt.team == 0 and idmg > 0:
		# OVL は守りでたまる：操作キャラが痛手を負うほど（1回で大きく跳ねないよう上限つき）
		if tgt == player:
			add_ovl_charge(minf(10.0, 40.0 * idmg / maxf(1.0, tgt.max_hp)))
			var hk: float = clampf(idmg / maxf(1.0, tgt.max_hp) * 6.0, 0.15, 0.8)
			Settings.rumble(hk * 0.6, hk, 0.14)
	tgt.take_hit(idmg, knock, launch, dir, spec.get("stun", 1.0), heavy)
	fx_quiet = ALLY_FX_ALPHA if _is_ally_npc(att) else 1.0
	_dmg_number(tgt, idmg, crit, label_extra, tgt.team == 0)
	var sc = Color(1, 0.95, 0.7) if att.team == 0 else Color(1, 0.5, 0.4)
	var style := "magic" if magic else ("shot" if ranged else "melee")
	spawn_hit(tgt.center() + Vector2(-dir * 10, randf_range(-12, 12)), spec.get("color", sc), dir, style, heavy, crit)
	fx_quiet = 1.0
	Sfx.play("hit_heavy" if heavy else "hit", 1.0 + randf() * 0.15, -2 if heavy else -5)
	if crit:
		Sfx.play("crit", 1.0, -3)
	# 止め（12-15）：操作キャラの攻撃は長め（約5フレーム〜、コンボが進むほど少し長く、締めは約13フレーム）。
	# 仲間（AI）の攻撃は全体を止めすぎないよう短く
	if att == player:
		var hs: float = 0.085 + minf(0.03, combo_hits * 0.0015)
		var finisher: bool = att.in_chain() and att.chain_pos >= att.chain_total and att.chain_total >= 2 and time - finisher_hit_t > 0.6
		if finisher:
			finisher_hit_t = time
			hs = 0.21
			punch(tgt.center(), 0.08)
			Settings.rumble(0.5, 1.0, 0.25)
		elif heavy:
			hs = 0.13
			punch(tgt.center(), 0.04)
			Settings.rumble(0.2, 0.5, 0.1)
		hitstop = maxf(hitstop, hs)
	elif att.team == 0:
		hitstop = maxf(hitstop, 0.04 if heavy else 0.02)
	else:
		hitstop = maxf(hitstop, 0.09 if heavy else 0.05)
	if heavy:
		shake(0.45)
	elif att.team == 0:
		shake(0.12)

	if att.team == 0:
		combo_hits += 1
		combo_dmg += idmg
		combo_t = 1.6
		max_combo = max(max_combo, combo_hits)
		var gain = LINK_PER_HIT * Game.bmod("link_gain_mult")
		var lh: Array = last_hitter.get(tgt, [])
		if not lh.is_empty() and lh[0] != att and time - lh[1] < 1.2:
			gain += LINK_PER_CHAIN * Game.bmod("link_gain_mult")
			if randf() < 0.12:
				pass
		last_hitter[tgt] = [att, time]
		if att == player and att.in_chain():
			combo_tut_hit = true
		add_link(gain)
		if att == player:
			add_ovl_charge(OVL_PER_PLAYER_HIT)
		if ovl_t > 0.0:
			add_myst(MYST_PER_HIT)
		if spec.get("normal", false):
			att.tp = min(att.max_tp, att.tp + 1.0 + Game.bmod("tp_on_hit"))
		if combo_hits == 20:
			Game.award_title("combo20", "")
		if combo_hits == 50:
			Game.award_title("combo50", "")
		if combo_hits in [15, 30]:
			chat("big_combo", {"who": att.cid})
		law.after_hit(att, tgt, spec, power, magic)
	else:
		if tgt == player:
			add_link(LINK_PER_DAMAGE * Game.bmod("link_gain_mult"))
		if tgt.alive() and tgt.hp_ratio() < 0.3 and not events_fired.has("low_" + tgt.cid):
			events_fired["low_" + tgt.cid] = true
			chat("low_hp", {"who": tgt.cid})


var _extra_shown: Dictionary = {}


func _dmg_number(tgt: Fighter, n: int, crit: bool, extra: String, ally: bool) -> void:
	var col = Color(1.0, 1.0, 1.0)
	if ally:
		col = Color(1.0, 0.45, 0.4)
	elif crit:
		col = Color(1.0, 0.85, 0.3)
	# 大きい敵（ボス）は体の幅いっぱいに散らして、数字が一か所に積み上がらないようにする
	var sx: float = clamp(tgt.body.x * 0.45, 20.0, 90.0)
	var p = tgt.head() + Vector2(randf_range(-sx, sx), randf_range(-10, 4 + sx * 0.3))
	if fx_quiet < 1.0:
		# 12-18：仲間（AI）の与ダメージの数字は出さない（画面が数字で埋まって何が起きているか分からなくなる）
		return
	popup_text(p, str(n), col, 30 if crit else 24, true)
	# 同じ敵の「WEAK」などは、短い間に何度も出さない（文字が重なって読めなくなるため）
	var now := Time.get_ticks_msec()
	if extra != "" and now - int(_extra_shown.get(tgt, 0)) < 900:
		extra = ""
	if extra != "":
		_extra_shown[tgt] = now
		popup_text(p + Vector2(0, -28), extra, Color(0.6, 1.0, 0.6) if extra == "WEAK" else Color(0.7, 0.7, 0.8), 18)


func resolve_spell(caster: Fighter, aid: String, tgt: Fighter) -> void:
	var a: Dictionary = DB.arte(aid).duplicate()
	a["arte_id"] = aid
	match a["kind"]:
		"spell":
			if a.has("aoe"):
				var tx: float = tgt.x if tgt else caster.x + caster.facing * 300
				spawn_aoe(caster, a, tx, a.get("power", 1.0), tgt.z if tgt else -1.0)
			elif a.has("projectile"):
				var p: Dictionary = a["projectile"]
				for i in range(p.get("count", 1)):
					pending.append([i * p.get("interval", 0.1), caster, a, a.get("power", 1.0)])
			Sfx.play("magic")
		"heal":
			var amt: float = caster.matk * a["heal"] * 2.6 * Game.bmod("heal_mult")
			var targets: Array = []
			if a.get("all", false):
				targets = party.filter(func(p) -> bool: return p.alive())
			else:
				targets = [tgt]
			for t in targets:
				if t == null:
					continue
				if a.get("revive", false) and not t.alive():
					t.revive(a["heal"])
					popup_text(t.head(), "復活！", Color(1.0, 1.0, 0.6), 26)
					chat("revive", {"who": t.cid, "by": caster.cid})
				else:
					t.heal(amt)
					popup_text(t.head(), "+%d" % int(amt), Color(0.5, 1.0, 0.6), 24, true)
					if t != caster and randf() < 0.35:
						chat("healed", {"who": t.cid, "by": caster.cid})
				spawn_fx("heal", t.center() + Vector2(0, 20), a.get("color", Color(0.5, 1, 0.6)))
			Sfx.play("heal")
			if caster.cid == "sona":
				Game.count("heals_sona")
		"support":
			var b: Dictionary = a["buff"]
			for t2 in party:
				if t2.alive():
					t2.add_buff(b["stat"], b["mult"], b["time"])
					spawn_fx("buff", t2.center(), a.get("color", Color(0.6, 0.8, 1)))
			Sfx.play("heal", 0.8)


# 演出の見やすさ：敵の行動・予兆 ＞ 操作キャラの技 ＞ 仲間の技。仲間の演出は薄く小さく
const ALLY_FX_ALPHA := 0.4
const ALLY_DIM := Color(0.5, 0.5, 0.6, 0.75)   # 仲間の技・弾・範囲の色（暗く、少し透かす）
const BG_DIM := Color(0.58, 0.58, 0.66)        # 背景はふだんから暗めにして、キャラと攻撃を浮かせる
var fx_quiet := 1.0


func _is_ally_npc(f: Fighter) -> bool:
	return f != null and is_instance_valid(f) and f.team == 0 and f != player


func spawn_projectile(f: Fighter, spec: Dictionary, power: float) -> void:
	var p = Projectile.new()
	p.setup(self, f, spec, power)
	if _is_ally_npc(f):
		p.modulate = ALLY_DIM
	layer_fx.add_child(p)
	projectiles.append(p)


func spawn_aoe(f: Fighter, spec: Dictionary, x: float, power: float, z: float = -1.0) -> void:
	var a = AoE.new()
	a.z = z if z >= 0.0 else f.z
	a.setup(self, f, spec, x, power)
	if _is_ally_npc(f) and not spec.get("link", false):
		a.modulate = ALLY_DIM
	layer_fx.add_child(a)
	aoes.append(a)


# 2.5D の組み合わせ技（data/depth_attacks.gd の pattern）を、横一列・縦一列・円・輪の範囲に分けて出す
func spawn_depth_pattern(f: Fighter, act: Dictionary, tx: float, tz: float, tgt: Fighter) -> void:
	var asp: Dictionary = act["aoe"]
	var pw: float = act.get("power", 1.0)
	var piece := func(over: Dictionary) -> Dictionary:
		var sp: Dictionary = act.duplicate()
		var a2: Dictionary = {"h": asp.get("h", 200), "delay": asp.get("delay", 1.3), "hits": 1, "interval": 0.1}
		a2.merge(over, true)
		sp["aoe"] = a2
		return sp
	match asp["pattern"]:
		"cross":
			spawn_aoe(f, piece.call({"w": RIGHT - LEFT + 200.0, "dz": 22.0, "shape": "lane", "h": 90}), (LEFT + RIGHT) / 2.0, pw, tz)
			spawn_aoe(f, piece.call({"w": 130, "dz": 999.0, "shape": "column", "h": 420}), tx, pw, tz)
		"gap":
			# 奥・中・手前の三本のうち、狙った相手がいない一本を安全地帯に残す
			var band: float = Z_MAX / 3.0
			var mine: int = clampi(int(tz / band), 0, 2)
			var safe: int = (mine + 1 + randi() % 2) % 3
			for i in range(3):
				var sh: String = "safe" if i == safe else "lane"
				spawn_aoe(f, piece.call({"w": RIGHT - LEFT + 200.0, "dz": (band / 2.0 - 2.0) / ZS, "shape": sh, "hits": 0 if i == safe else 1}), (LEFT + RIGHT) / 2.0, pw, band * (i + 0.5))
		"columns":
			# 床を五つに割り、一つおきに二回に分けて柱が落ちる
			var n := 5
			# 画面に見えている範囲を五つに割る（フィールド全体だと一本が広すぎる）
			var vw: float = 1280.0 / CAM_BASE
			var vl: float = clampf(cam_x + 640.0 - vw / 2.0, LEFT, RIGHT - vw)
			var cw: float = vw / n
			var odd: int = randi() % 2
			for i in range(n):
				var first: bool = i % 2 == odd
				spawn_aoe(f, piece.call({"w": cw * 0.96, "dz": 999.0, "shape": "column",
					"delay": asp.get("delay", 1.4) if first else asp.get("delay2", 2.4)}), vl + cw * (i + 0.5), pw, 0.0)
		"ring":
			spawn_aoe(f, piece.call({"w": asp.get("w", 1000), "dz": Z_MAX * 0.95, "shape": "ring", "inner": asp.get("inner", 0.3)}), f.x, pw, f.z)
		"chase":
			# 狙った相手の足元へ、少しずつ間をあけて円が落ち続ける
			var cnt: int = asp.get("count", 5)
			for i in range(cnt):
				if i > 0:
					await get_tree().create_timer(asp.get("step", 0.45)).timeout
				if not is_inside_tree() or ended or not is_instance_valid(f) or not f.alive():
					return
				var px: float = tx
				var pz: float = tz
				if tgt != null and is_instance_valid(tgt) and tgt.alive():
					px = tgt.x
					pz = tgt.z
				spawn_aoe(f, piece.call({"w": asp.get("w", 200), "dz": asp.get("dz", 34.0), "shape": "circle"}), px, pw, pz)


func spawn_hit(pos: Vector2, c: Color, d: int, style: String, heavy: bool, crit: bool) -> void:
	var fx = Fx.new()
	fx.setup_hit(pos, c, d, style, heavy, crit)
	_quiet_fx(fx)
	layer_fx.add_child(fx)
	fxs.append(fx)


func spawn_fx(k: String, pos: Vector2, c: Color, s: float = 1.0) -> void:
	var fx = Fx.new()
	fx.setup(k, pos, c, s * (0.75 if fx_quiet < 1.0 else 1.0))
	_quiet_fx(fx)
	layer_fx.add_child(fx)
	fxs.append(fx)


# 仲間（AI）の技のエフェクトは控えめに。ドットを半透明にすると煙のように見えるので、
# 不透明のまま短く切り上げ、飾り（輪・集中線・破片）を省く
func _quiet_fx(fx: Fx) -> void:
	if fx_quiet >= 1.0:
		return
	fx.quiet = true
	fx.life *= 0.6
	# 12-23：仲間の演出は暗く沈め、敵の攻撃と自分の攻撃より目立たないように
	fx.modulate = ALLY_DIM
	if PixelArt.fx("hit_star") == null:
		fx.modulate.a = fx_quiet


func popup_text(pos: Vector2, text: String, col: Color, size: int = 22, bounce: bool = false) -> void:
	var l = UI.outlined(UI.label(text, size, col, true), 5)
	l.position = pos - Vector2(text.length() * size * 0.3, size)
	_avoid_overlap(l, size)
	l.z_index = 20
	layer_fx.add_child(l)
	var tw = l.create_tween()
	if bounce:
		tw.tween_property(l, "position:y", l.position.y - 26, 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "position:y", l.position.y - 16, 0.12).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.35)
	else:
		tw.tween_property(l, "position:y", l.position.y - 30, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


# 味方どうしが同じ場所に重なって見づらくならないよう、手が空いている味方を少しずつ離す
func _separate_allies(dt: float) -> void:
	if dt <= 0.0:
		return
	var ps: Array = party.filter(func(f) -> bool: return f.alive() and f.state in ["idle", "move", "guard", "cast", "act"])
	# 12-23：床の上（x と奥行き z）の距離で押し離す。広いフィールドでは仲間が上下にも散らばる
	var gap: float = 120.0
	for i in range(ps.size()):
		for j in range(i + 1, ps.size()):
			var a: Fighter = ps[i]
			var b: Fighter = ps[j]
			var d := Vector2(b.x - a.x, (b.z - a.z) * 1.4 if depth else 0.0)
			var len: float = d.length()
			if len >= gap:
				continue
			if len < 1.0:
				d = Vector2(0.3, 1.0 if b.z <= a.z else -1.0)
				len = 1.0
			var n: Vector2 = d / len
			var push: float = (gap - len) * 3.0 * dt
			if a != player:
				a.x -= n.x * push
				if depth:
					a.z = clampf(a.z - n.y * push, 0.0, Z_MAX)
			if b != player:
				b.x += n.x * push
				if depth:
					b.z = clampf(b.z + n.y * push, 0.0, Z_MAX)


# カメラ：操作キャラを中心に、狙っている敵の方へ少し寄せて横に追う
func _tick_camera(delta: float) -> void:
	if ended or player == null or not is_instance_valid(player):
		cam_focus = cam_focus.lerp(Vector2(cam_x + 640.0, GROUND_Y - 10.0), clampf(delta * 3.0, 0.0, 1.0))
		return
	var tx: float = player.x
	if player_target != null and is_instance_valid(player_target) and player_target.alive() and absf(player_target.x - player.x) < 900.0:
		tx = lerpf(player.x, player_target.x, 0.35)
	var half: float = 640.0 / CAM_BASE
	var want: float = clampf(tx, LEFT - 40.0 + half, RIGHT + 40.0 - half) - 640.0
	cam_x = lerpf(cam_x, want, clampf(delta * 4.0, 0.0, 1.0))
	# 寄り（技の瞬間など）が終わったら、ズームの中心を画面の中央下に戻す
	var home := Vector2(cam_x + 640.0, GROUND_Y - 10.0)
	cam_focus = cam_focus.lerp(home, clampf(delta * 3.0, 0.0, 1.0))


func shake(a: float) -> void:
	if not Settings.shake:
		return
	shake_amt = max(shake_amt, a * 0.7)


func flash(c: Color) -> void:
	# 画面全体の光はごく控えめに（12-15：重さはズームと敵の光で出す）
	flash_col = Color(c.r, c.g, c.b, minf(0.3, c.a * 0.3))


var finisher_hit_t := -10.0


# 一瞬のズーム（当たった所へ寄って戻る）
func punch(at: Vector2, amt: float) -> void:
	if focus_t > 0.0:
		return
	cam_focus = at
	cam_zoom = maxf(cam_zoom, CAM_BASE + amt)


# ------------------------------------------------------------ 通知
# 近くにまだ出ている文字があれば、重ならないよう上へずらす
func _avoid_overlap(l: Control, size: int) -> void:
	# 実際の文字の幅どうしで重なりを調べ、重なれば上へ、上が詰まっていれば左右へ逃がす
	var w: float = l.get_minimum_size().x
	var base := l.position
	var tries := [Vector2.ZERO]
	for k in range(1, 6):
		tries.append(Vector2(0, -(size + 6) * k))
	for k in range(1, 4):
		tries.append(Vector2(-(w * 0.6 + 20) * k, 0))
		tries.append(Vector2((w * 0.6 + 20) * k, 0))
	for off in tries:
		l.position = base + off
		var hit := false
		for c in layer_fx.get_children():
			if c is Label and c != l and c.modulate.a > 0.3:
				var cw: float = c.size.x if c.size.x > 0.0 else c.get_minimum_size().x
				var ch: float = c.size.y if c.size.y > 0.0 else c.get_minimum_size().y
				if Rect2(c.position, Vector2(cw, ch * 0.8)).intersects(Rect2(l.position, Vector2(w, size * 1.05))):
					hit = true
					break
		if not hit:
			return
	l.position = base + Vector2(0, -(size + 6) * 2)


func on_arte_used(f: Fighter, name: String, level: int, aid: String = "") -> void:
	law.on_arte(f, aid if aid != "" else name)
	if f == player:
		hud.show_arte_name(name, level)
	elif f.team == 0:
		# 12-18：仲間の技名は頭上に出さない（操作キャラと、敵の技名だけ）
		pass
	else:
		var col = Color(0.8, 0.9, 1.0) if f.team == 0 else Color(1.0, 0.6, 0.55)
		var lbl = UI.outlined(UI.label(name, 18, col, true), 5)
		lbl.position = f.head() + Vector2(-name.length() * 9, -60)
		_avoid_overlap(lbl, 18)
		lbl.z_index = 15
		layer_fx.add_child(lbl)
		var tw = lbl.create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.3)
		tw.tween_callback(lbl.queue_free)


func on_break(f: Fighter) -> void:
	_tutorial("break")
	spawn_fx("break", f.center(), Color(1.0, 0.85, 0.4), 1.0)
	popup_text(f.head() + Vector2(0, -40), "BREAK!", Color(1.0, 0.85, 0.3), 34, true)
	Sfx.play("explode", 1.4)
	Settings.rumble(0.5, 0.9, 0.25)
	Bgm.duck(-10.0, 0.4, 0.6)
	hitstop = 0.15
	shake(0.6)
	if f.data.get("boss", false):
		chat("break", {})


# ------------------------------------------------------------ 術技コンボの演出（12-08）
# コンボの次の技が始まった
func on_chain_step(f: Fighter) -> void:
	if f.chain_total >= 2:
		Sfx.play("chain_step", 1.0 + f.chain_pos * 0.05, -2)
	hud.on_chain_step(f)


# コンボが終わった（done = 最後まで出し切った / false = ガード・回避・被弾で止まった）
func on_chain_end(f: Fighter, done: bool) -> void:
	hud.on_chain_end(f, done)
	if combo_tut >= COMBO_TUT_JUST_STAGE and f == player:
		# ジャストの練習：ジャストガード／ジャスト回避のあと、スローの中で攻撃してフルチャージ
		if done and combo_tut_just and combo_tut_hit:
			combo_tut += 1
			_combo_tut_done.call_deferred()
		elif not combo_tut_just:
			popup_text(f.head() + Vector2(0, -90), "敵の攻撃に合わせて、ジャストから！", Color(1.0, 0.8, 0.6), 22, true)
		combo_tut_just = false
	elif combo_tut >= 0 and f == player:
		if done and f.chain_total >= f.charge_max() and combo_tut_hit:
			combo_tut += 1
			if combo_tut >= COMBO_TUT_JUST_STAGE:
				_start_just_tut.call_deferred()
			else:
				popup_text(f.head() + Vector2(0, -90), "いいぞ！　あと%d回" % (COMBO_TUT_JUST_STAGE - combo_tut), Color(0.7, 1.0, 0.8), 26, true)
		elif f.chain_total < f.charge_max():
			popup_text(f.head() + Vector2(0, -90), "玉を%dつ、ためきってから！" % f.charge_max(), Color(1.0, 0.8, 0.6), 22, true)
		elif not combo_tut_hit:
			popup_text(f.head() + Vector2(0, -90), "敵に近づいて当てよう", Color(1.0, 0.8, 0.6), 22, true)
	if done and f.chain_total >= 2:
		popup_text(f.head() + Vector2(0, -60), "FINISH!", Color(1.0, 0.85, 0.35), 30, true)
		spawn_fx("ring", f.center(), Color(1.0, 0.85, 0.4), 1.6)
		Sfx.play("chain_finish", 1.0, -2)
		Sfx.play("link", 1.4, -8)


# 残像：いまの姿を術技の色で残して、すぐ消す
func spawn_ghost(f: Fighter) -> void:
	if _is_ally_npc(f):
		return
	var g := Fx.new()
	g.setup("ghost", f.position, f.act.get("color", Color(0.7, 0.9, 1.0)), f.scale.x)
	g.ghost_of(f)
	layer_fx.add_child(g)
	fxs.append(g)


# 術技の一撃目が出た瞬間：技の型に合わせた斬撃・衝撃の演出
func on_arte_strike(f: Fighter) -> void:
	fx_quiet = ALLY_FX_ALPHA if _is_ally_npc(f) else 1.0
	_arte_strike_fx(f)
	fx_quiet = 1.0


func _arte_strike_fx(f: Fighter) -> void:
	var a: Dictionary = f.act
	var col: Color = a.get("color", Color(1, 1, 1))
	var fx: String = a.get("fx", "slash")
	var lvl: int = f.act_level
	var big: float = 1.0 if lvl <= 1 else 1.3
	var c: Vector2 = f.center()
	var reach: float = a.get("reach", 80.0)
	if a.has("projectile") or a.has("aoe"):
		spawn_fx_dir("muzzle", c + Vector2(f.facing * f.body.x * 0.6, -4), col, big, f.facing)
	elif fx in ["thrust", "punch"]:
		spawn_fx_dir("thrust", c + Vector2(f.facing * (f.body.x * 0.5 + reach * 0.5), 0), col, big, f.facing)
	elif fx == "rise":
		spawn_fx_dir("rise", c + Vector2(f.facing * (f.body.x * 0.3 + reach * 0.3), -10), col, big, f.facing)
	elif fx == "iai":
		spawn_fx_dir("iai", c + Vector2(f.facing * (a.get("dash", 300.0) * 0.18 + reach * 0.5), 0), col, big, f.facing)
	elif fx in ["burst", "lion"]:
		spawn_fx_dir("burst", c + Vector2(f.facing * (f.body.x * 0.5 + reach * 0.4), 0), col, big * 1.1, f.facing)
		spawn_fx_dir("shock", Vector2(f.x + f.facing * reach * 0.5, f.ground_y()), col, big, f.facing)
	elif fx == "quake":
		spawn_fx_dir("shock", Vector2(f.x, f.ground_y()), col, big * 1.4, f.facing)
		spawn_fx_dir("burst", Vector2(f.x, f.ground_y() - 20), col, big, f.facing)
	else:
		spawn_fx_dir("sweep", c + Vector2(f.facing * (f.body.x * 0.3 + reach * 0.35), -6), col, big, f.facing)
	Sfx.play("arte_whoosh", 1.0 + randf() * 0.1, -4)
	var el: String = a.get("element", "")
	if el != "":
		spawn_fx_dir("el_" + el, c + Vector2(f.facing * reach * 0.6, -10), col, big, f.facing)
	# 奥義は一瞬止めて、画面をその色で光らせる
	if lvl >= 2 and f == player:
		hitstop = maxf(hitstop, 0.07)
		flash(Color(col.r, col.g, col.b, 0.12))
		spawn_fx("ring", c, col.lightened(0.3), 1.4)


func spawn_fx_dir(k: String, pos: Vector2, c: Color, s: float, d: int) -> void:
	var fx = Fx.new()
	fx.dir = d
	fx.setup(k, pos, c, s * (0.75 if fx_quiet < 1.0 else 1.0))
	_quiet_fx(fx)
	layer_fx.add_child(fx)
	fxs.append(fx)


# ------------------------------------------------------------ 層ごとの敵の仕掛け
# 詠唱（interrupt つきの技）を溜め中に止めた
func on_interrupt(f: Fighter) -> void:
	if warn_f == f:
		warn_f = null
	popup_text(f.head() + Vector2(0, -40), "詠唱阻止！", Color(0.8, 0.65, 1.0), 28, true)
	spawn_fx("break", f.center(), Color(0.75, 0.6, 1.0), 0.8)
	Sfx.play("guard", 0.8)
	hitstop = 0.1
	# 止めたのが仲間なら、その仲間の手柄として声と絆
	var lh: Array = last_hitter.get(f, [])
	if not lh.is_empty() and is_instance_valid(lh[0]) and lh[0] != player and lh[0].team == 0:
		popup_text(lh[0].head() + Vector2(0, -30), "%sが止めた！" % DB.cname(lh[0].cid), Color(1.0, 0.8, 0.9), 18)
		_helped_by(lh[0], 10.0)
	else:
		add_link(8.0 * Game.bmod("link_gain_mult"))
	Game.count("interrupts")


# 補助技（鼓舞・修理・分身）を今使ってよいか
func support_ok(f: Fighter, at: Dictionary) -> bool:
	if at.has("rally"):
		var st: String = at["rally"]["stat"]
		return enemies.any(func(e) -> bool: return e != f and e.alive() and not e.buffs.has(st))
	if at.has("repair"):
		return enemies.any(func(e) -> bool: return e != f and e.alive() and e.armor_max > 0.0 and (e.break_t > 0.0 or e.armor < e.armor_max * 0.6))
	if at.has("clones"):
		return not enemies.any(func(e) -> bool: return e.alive() and e.data.get("clone", false))
	return true


func enemy_special(f: Fighter, at: Dictionary) -> void:
	if at.has("rally"):
		var r: Dictionary = at["rally"]
		for e in enemies:
			if e != f and e.alive():
				e.add_buff(r["stat"], r["mult"], r["time"])
				spawn_fx("heal", e.center(), Color(1.0, 0.5, 0.3), 0.7)
		popup_text(f.head() + Vector2(0, -30), "鼓舞！ 先に倒せ", Color(1.0, 0.6, 0.35), 20, true)
		Sfx.play("magic", 0.7, -4)
	elif at.has("repair"):
		var best: Fighter = null
		for e in enemies:
			if e != f and e.alive() and e.armor_max > 0.0:
				if best == null or e.data.get("boss", false):
					best = e
		if best:
			if best.break_t > 0.0:
				best.break_t *= 0.4
				popup_text(best.head() + Vector2(0, -40), "応急修理！", Color(1.0, 0.85, 0.4), 22, true)
			else:
				best.armor = min(best.armor_max, best.armor + best.armor_max * float(at["repair"]))
				popup_text(best.head() + Vector2(0, -40), "装甲修理", Color(1.0, 0.85, 0.4), 20)
			spawn_fx("heal", best.center(), Color(1.0, 0.85, 0.4), 0.9)
			Sfx.play("guard", 0.6, -4)
	elif at.has("clones"):
		var n: int = at["clones"]
		for i in range(n):
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var cx: float = clampf(f.x + side * (160.0 + i * 60.0), LEFT + 60.0, RIGHT - 60.0)
			var c: Fighter = spawn_enemy(str(at.get("clone_id", f.cid + "_clone")), cx, clampf(f.z + side * 30.0, 0.0, Z_MAX))
			c.facing = f.facing
			spawn_fx("break", c.center(), Color(0.85, 0.4, 0.55), 0.8)
		popup_text(f.head() + Vector2(0, -40), "分身！ 本体を叩け", Color(1.0, 0.5, 0.7), 22, true)
		Sfx.play("magic", 1.2, -4)


func spawn_enemy(eid: String, px: float, pz: float) -> Fighter:
	var e = Fighter.new()
	var sc: float = DB.floor_data(Game.floor_num)["scale"]
	e.setup_enemy(self, eid, sc)
	e.x = px
	e.z = pz if depth else 0.0
	_add_fighter(e)
	enemies.append(e)
	return e


func on_boss_phase(f: Fighter) -> void:
	popup_text(f.head() + Vector2(0, -60), "本気モード", Color(1.0, 0.3, 0.3), 30, true)
	flash(Color(1, 0.2, 0.2, 0.35))
	Sfx.play("warn")
	chat("boss_phase", {"boss": f.cid})


func boss_warning(f: Fighter, text: String, spec: Dictionary) -> void:
	# 予告は画面の文字ではなく、仲間の声と、対処方法のアイコンで伝える
	Sfx.play("warn")
	warn_f = f
	warn_kind = "stop" if spec.get("stop", false) else ("jump" if ("跳" in text or "飛" in text) else "guard")
	warn_spec = spec
	callout(warn_kind, f)
	if warn_kind == "stop":
		_tutorial("boss_stop")
	elif warn_kind == "jump":
		_tutorial("boss_jump")
	else:
		_tutorial("boss_guard")


# 2.5D の床に予告が出る技。仲間が声をかける
func on_depth_attack(f: Fighter, at: Dictionary) -> void:
	_tutorial("depth_attack")
	if f.data.get("boss", false) or randf() < 0.5:
		callout(at["depth_kind"], f)


# 2.5D：f が敵の技の予告範囲に入っていれば、逃げる向き（x, z）を返す。
# 次に当たる範囲（同時に来るもの）を避けられる一番近い場所を探して、そちらへ向かう
func danger_escape(f: Fighter) -> Vector2:
	var pend: Array = []
	var soon := INF
	for a in aoes:
		if not is_instance_valid(a) or a.team == f.team or a.t >= a.delay or a.dz < 0.0 or a.shape == "safe":
			continue
		pend.append(a)
		soon = min(soon, a.delay - a.t)
	if pend.is_empty():
		return Vector2.ZERO
	var bw: float = f.body.x
	var imminent: Array = pend.filter(func(a) -> bool: return a.delay - a.t <= soon + 0.35)
	if not imminent.any(func(a) -> bool: return a.covers(f.x, f.z, bw)):
		return Vector2.ZERO
	var best := Vector2.INF
	var best_d := INF
	for dx in range(-400, 401, 40):
		var x2: float = clampf(f.x + dx, LEFT + 30.0, RIGHT - 30.0)
		for zi in range(0, int(Z_MAX) + 1, 20):
			var z2 := float(zi)
			if imminent.any(func(a) -> bool: return a.covers(x2, z2, bw)):
				continue
			# 後から来る範囲にも入らない場所を少し優先する
			var later: bool = pend.any(func(a) -> bool: return a.covers(x2, z2, bw))
			var d: float = Vector2(x2 - f.x, z2 - f.z).length() + (80.0 if later else 0.0)
			if d < best_d:
				best_d = d
				best = Vector2(x2, z2)
	if best == Vector2.INF:
		return Vector2(1.0 if f.x < (LEFT + RIGHT) / 2.0 else -1.0, 0)
	var v := Vector2(best.x - f.x, best.y - f.z)
	return v.normalized() if v.length() > 1.0 else Vector2.ZERO


# 大技の予告中なら [種類, 当たるまでの残り秒, 予告の長さ] を返す
func warning_state() -> Array:
	if warn_kind == "mystic" and boss_myst_t >= 0.0 and warn_f != null:
		return ["mystic", boss_myst_t, BOSS_MYST_WINDUP]
	if warn_f == null or not is_instance_valid(warn_f) or not warn_f.alive() or warn_f.state != "act" or warn_f.act != warn_spec:
		return []
	var su: float = warn_spec.get("startup", WARN_TIME)
	if warn_f.act_t >= su:
		return []
	return [warn_kind, su - warn_f.act_t, su]


func on_death(f: Fighter) -> void:
	if f.team == 1:
		Sfx.play("down", 0.8)
		spawn_fx("ring", f.center(), Color(1, 1, 1), 1.5)
		var lh2: Array = last_hitter.get(f, [])
		law.on_kill(f, lh2[0] if not lh2.is_empty() else null)
		var kh = Game.bmod("kill_heal")
		if kh > 0.0:
			for p in party:
				if p.alive():
					p.heal(p.max_hp * kh)
					spawn_fx("heal", p.center(), Color(1.0, 0.6, 0.6))
		if enemies.filter(func(e) -> bool: return e.alive()).size() > 0 and randf() < 0.3:
			chat("kill", {})
		if player_target == f:
			player_target = nearest_enemy(player)
		hitstop = 0.12
	else:
		Sfx.play("down")
		popup_text(f.head(), "戦闘不能", Color(1, 0.4, 0.4), 22)
		chat("ally_ko", {"who": f.cid})
		if Game.bmod("phoenix") > 0.0 and not phoenix_used:
			phoenix_used = true
			await get_tree().create_timer(1.2).timeout
			if is_instance_valid(f) and not f.alive() and not ended:
				f.revive(0.5)
				spawn_fx("heal", f.center(), Color(1.0, 0.6, 0.2))
				popup_text(f.head(), "不死鳥の加護！", Color(1.0, 0.7, 0.3), 24, true)
				Sfx.play("heal")


func _end_combo() -> void:
	if combo_hits >= 10:
		hud.show_combo_end(combo_hits, combo_dmg)
	combo_hits = 0
	combo_dmg = 0


# ------------------------------------------------------------ 共鳴秘技
# 共鳴秘技の相手は、戦える仲間からランダムに選ぶ
func link_partner() -> String:
	# 共鳴秘技はレンと仲間の技。最後に助けてくれた仲間と、そのまま大技へ
	for p in party:
		if p.cid == last_helper and p.cid != "ren" and p.alive():
			return last_helper
	var cands: Array = []
	for p in party:
		if p.cid != "ren" and p.alive():
			cands.append(p.cid)
	if cands.is_empty():
		return "nine" if companions.nine_visible else ""
	return cands[randi() % cands.size()]


# 共鳴秘技は、第三層のボス戦のあと（アンジーの「まだ子供じゃない」の場面）で解放される
# 12-10：共鳴秘技（絆技）は外した。仲間との交代技にカットインが入る形に置き換え（フラグは物語・贈り物の解放に残す）
func link_unlocked() -> bool:
	return false


# オーバーリミッツは、第五層のボス戦の途中でポッツがOVLシステムを起動して解放される
func ovl_unlocked() -> bool:
	return bool(Game.flags.get("ovl_unlocked", false))


func try_link() -> void:
	if not link_unlocked() or link < LINK_STOCK or frozen or not player.alive() or ended:
		return
	var partner = link_partner()
	if partner == "":
		return
	var key = DB.pair_key("ren", partner)
	var ld: Dictionary = DB.Links.DATA.get(key, {})
	if ld.is_empty():
		return
	frozen = true
	link -= LINK_STOCK
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	chat_t = 0.0
	for p in party:
		p.invul = max(p.invul, 3.0)
	Sfx.play("link")
	await hud.play_link_cutin("ren", partner, ld)
	if not is_inside_tree():
		return
	frozen = false
	var spec = {"aoe": {"w": 1400, "h": 700, "delay": 0.05, "hits": ld.get("hits", 8), "interval": 0.08, "shape": ld.get("shape", "burst"), "at_self": true},
		"power": ld.get("power", 6.0) * 0.5 / ld.get("hits", 8), "color": ld.get("color", Color(1, 0.8, 0.4)), "link": true, "knock": 40, "launch": 200,
		"element": ld.get("element", "")}
	spawn_aoe(player, spec, 640, spec["power"])
	flash(Color(1, 1, 1, 0.8))
	shake(1.0)
	Game.award_title("link_first", "")
	if partner != "nine":
		Game.add_bond("ren", partner, 2)
	Game.count("links")
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree() and not ended:
		chat("link_used", {"who": partner})


# ------------------------------------------------------------ オーバーリミッツと秘奥義
# 絆ゲージ。1本で共鳴秘技、1本でオーバーリミッツ、オーバーリミッツ中は残りの本数ぶんの秘奥義
func add_link(v: float) -> void:
	# 絆ゲージは無くなったので、連携で得ていた分はOVLゲージへ回す
	if v > 0.0 and not ended:
		add_ovl_charge(v * LINK_TO_OVL)
	if not link_unlocked() or ended or v <= 0.0:
		return
	var before = link
	link = minf(LINK_MAX, link + v)
	if int(before / LINK_STOCK) < int(link / LINK_STOCK):
		Sfx.play("link", 1.4 + int(link / LINK_STOCK) * 0.15, -6)
		if player:
			popup_text(player.head() + Vector2(0, -50), "絆 %d本" % int(link / LINK_STOCK), Color(1.0, 0.6, 0.8), 20, true)
		if int(before / LINK_STOCK) == 0:
			chat("link_ready", {})
		if gauge_probe:
			link_fills += 1
			if ovl_unlocked() and ovl_t <= 0.0:
				ovl_fills += 1
			link = 0.0


func link_stocks() -> int:
	return int(link / LINK_STOCK)


# 戦闘の終わりに絆ゲージを持ち越す
func _save_link() -> void:
	if not gauge_probe:
		Game.flags["bond_gauge"] = link
		Game.flags["ovl_gauge"] = ovl_gauge


# ------------------------------------------------------------ OVLゲージ（守りでたまる。絆とは別）
const OVL_MAX := 100.0
var ovl_gauge := 0.0
var guard_up_t := 0.0


func add_ovl_charge(v: float) -> void:
	if not ovl_unlocked() or ended or ovl_t > 0.0 or v <= 0.0:
		return
	if law:
		v *= law.ovl_gain()
	if Game.demo:
		v *= 2.5   # 体験版の後半戦は、OVLを何度も味わえるように
	var before := ovl_gauge
	ovl_gauge = minf(OVL_MAX, ovl_gauge + v)
	if before < OVL_MAX and ovl_gauge >= OVL_MAX:
		Sfx.play("link", 0.9, -4)
		if player:
			popup_text(player.head() + Vector2(0, -50), "OVL 発動可能", Color(1.0, 0.85, 0.4), 22, true)


func _press_overlimit() -> void:
	if player == null or not player.alive() or not ovl_unlocked():
		return
	if ovl_t > 0.0:
		# 秘奥義：OVL中にたまる秘奥義ゲージが燃料
		if myst >= MYST_SEG:
			fire_mystic()
		else:
			popup_text(player.head() + Vector2(0, -30), "秘奥義ゲージがたまっていない", Color(1.0, 0.6, 0.6), 18)
	elif ovl_gauge >= OVL_MAX:
		ovl_gauge = 0.0
		start_ovl()
	else:
		popup_text(player.head() + Vector2(0, -30), "OVLゲージがたまっていない", Color(0.8, 0.8, 0.9), 16)


# OVLの曲から、戦闘の曲へ戻す
func _ovl_bgm_end() -> void:
	if Bgm.current == "ovl" and not ended:
		Bgm.play(Bgm.for_screen("battle", params))


func add_myst(v: float) -> void:
	if ovl_t <= 0.0 or ended:
		return
	var before := myst
	myst = minf(MYST_MAX, myst + v)
	if int(before / MYST_SEG) < int(myst / MYST_SEG):
		Sfx.play("link", 1.2 + int(myst / MYST_SEG) * 0.2, -4)
		if hud:
			hud.myst_flash_t = 0.5


func start_ovl() -> void:
	ovl_t = OVL_TIME
	myst = 0.0
	if player.state == "hit":
		player.hitstun = 0.0
		player.set_state("idle" if player.on_ground() else "jump")
	player.invul = max(player.invul, 0.4)
	hitstop = 0.25
	flash(Color(1.0, 0.85, 0.4, 0.7))
	shake(0.5)
	Sfx.play("link", 0.8)
	Sfx.play("shatter")
	hud.start_shatter()
	if Bgm.has_track("ovl"):
		Bgm.play("ovl", 0.2)
	spawn_fx("break", player.center(), Color(1.0, 0.85, 0.4), 1.4)
	hud.show_banner("OVER LIMIT!", Color(1.0, 0.85, 0.35))
	chat("ovl", {})


# 第五層のボス戦。ボスのHPが減ったところで、ポッツが禁じられていたOVLシステムを起動する（強制イベント）
const OVL_EVENT_FLOOR := 5
const OVL_EVENT_HP := 0.6
var ovl_event_done := false


# ------------------------------------------------------------ 人間のボスのOVLと秘奥義（12-14）
# HPが6割・2.5割を切ると OVL（速く・のけぞらない）。OVLに入って少しすると秘奥義を構え、
# 構えのあいだにガードすれば半分で耐えられる（ジャストガード・ジャスト回避はできない）
const BOSS_OVL_TIME := 10.0
const BOSS_MYST_WINDUP := 1.8
var boss_ovl_f: Fighter = null
var boss_ovl_t := 0.0
var boss_ovl_n := 0
var boss_myst_t := -1.0        # 秘奥義の構えの残り（-1 = 構えていない）
var boss_myst_wait := 0.0      # OVLに入ってから構えるまで
var boss_myst_guard := {}


func _tick_boss_ovl(dt: float) -> void:
	if ended or frozen or not started:
		return
	for e in enemies:
		if not e.alive() or not DB.Mystics.BOSS.has(e.cid):
			continue
		var th: float = [0.6, 0.25, -1.0][mini(boss_ovl_n, 2)]
		if boss_ovl_f == null and e.hp_ratio() < th:
			_start_boss_ovl(e)
	if boss_ovl_f == null:
		return
	var b: Fighter = boss_ovl_f
	if not is_instance_valid(b) or not b.alive():
		_end_boss_ovl()
		return
	boss_ovl_t -= dt
	b.armor = b.armor_max
	b.break_t = 0.0
	if boss_myst_t < 0.0 and boss_myst_wait > 0.0:
		boss_myst_wait -= dt
		if boss_myst_wait <= 0.0 and b.state in ["idle", "move"]:
			_boss_myst_windup(b)
		elif boss_myst_wait <= 0.0:
			boss_myst_wait = 0.1
	elif boss_myst_t >= 0.0:
		boss_myst_t -= dt
		b.vx = 0.0
		if b.state != "act":
			b.set_state("act")
		b.act_t = 0.0
		if boss_myst_t <= 0.0:
			boss_myst_t = -1.0
			_boss_mystic(b)
			return
	if boss_ovl_t <= 0.0 and boss_myst_t < 0.0 and boss_myst_wait <= 0.0:
		_end_boss_ovl()


func _start_boss_ovl(e: Fighter) -> void:
	boss_ovl_f = e
	boss_ovl_n += 1
	boss_ovl_t = BOSS_OVL_TIME
	boss_myst_wait = 2.5
	boss_myst_t = -1.0
	e.enemy_speed_mult *= 1.3
	e.hitstun = 0.0
	if e.state == "hit":
		e.set_state("idle")
	popup_text(e.head() + Vector2(0, -70), "OVER LIMIT", Color(1.0, 0.35, 0.35), 40, true)
	flash(Color(1.0, 0.3, 0.3, 0.45))
	shake(0.8)
	Sfx.play("shatter", 0.8)
	Sfx.play("warn")
	spawn_fx("break", e.center(), Color(1.0, 0.35, 0.3), 1.6)
	callout("boss_ovl", e)


func _end_boss_ovl() -> void:
	if is_instance_valid(boss_ovl_f):
		boss_ovl_f.enemy_speed_mult /= 1.3
		if boss_ovl_f.alive() and boss_ovl_f.state == "act" and boss_ovl_f.act.get("boss_myst", false):
			boss_ovl_f.set_state("idle")
	boss_ovl_f = null
	boss_myst_t = -1.0
	boss_myst_wait = 0.0


func _boss_myst_windup(b: Fighter) -> void:
	boss_myst_t = BOSS_MYST_WINDUP
	b.act = {"startup": 99.0, "active": 0.0, "recovery": 0.5, "boss_myst": true, "name": DB.Mystics.BOSS[b.cid]["name"]}
	b.act_t = 0.0
	b.set_state("act")
	b.vx = 0.0
	warn_f = b
	warn_kind = "mystic"
	warn_spec = b.act
	popup_text(b.head() + Vector2(0, -90), "秘奥義", Color(1.0, 0.3, 0.3), 44, true)
	Sfx.play("warn", 0.8)
	callout("boss_mystic", b)


# 構えが終わった：誰がガードしていたかを覚えてから演出へ
func _boss_mystic(b: Fighter) -> void:
	warn_f = null
	boss_myst_guard.clear()
	for p in party:
		boss_myst_guard[p] = p.alive() and p.state == "guard"
	b.act = {}
	b.set_state("idle")
	frozen = true
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	var md: Dictionary = DB.Mystics.BOSS[b.cid].duplicate()
	var stage := _mystic_stage(b, player, md, 0.5, true)
	await get_tree().create_timer(MysticStage.DUR).timeout
	if not is_inside_tree():
		return
	frozen = false
	boss_ovl_t = minf(boss_ovl_t, 0.0)


# 敵の秘奥義の一撃：最大HPの割合で削る（構えていれば半分）。倒れはしない（HP1で残る）
func _boss_mystic_hit(_u: Fighter, e: Fighter, share: float) -> void:
	var guarded: bool = boss_myst_guard.get(e, false)
	var dmg: int = int(maxf(1.0, e.max_hp * share * (0.5 if guarded else 1.0) * Game.bmod("taken_mult")))
	if e.hp - dmg < 1.0:
		dmg = int(e.hp - 1.0)
	if dmg <= 0:
		return
	e.hp -= dmg
	e.hurt_this_battle = true
	e.flash_t = 0.1
	_dmg_number(e, dmg, false, "GUARD" if guarded else "", true)


func _check_ovl_event() -> void:
	if ovl_event_done or kind != "boss" or ended or frozen or ovl_unlocked() or Game.floor_num != OVL_EVENT_FLOOR:
		return
	for e in enemies:
		if e.data.get("boss", false) and e.alive() and e.hp <= e.max_hp * OVL_EVENT_HP:
			_ovl_event()
			return


func _ovl_event() -> void:
	ovl_event_done = true
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	chat_queue.clear()
	chat_t = 0.0
	# ボスが大技をため、一行をまとめて叩き伏せる（ここから逆転が始まる）
	var boss: Fighter = null
	for e in enemies:
		if e.data.get("boss", false) and e.alive():
			boss = e
	if boss != null and not Game.is_test_run():
		frozen = true
		for p in party:
			p.invul = max(p.invul, 4.0)
		hud.show_banner("ヴァルが魔力をためている……！", Color(1.0, 0.4, 0.5))
		Sfx.play("warn")
		for i in range(8):
			spawn_fx("break", boss.center(), Color(0.7, 0.4, 1.0), 0.6 + i * 0.15)
			shake(0.15 + i * 0.04)
			await get_tree().create_timer(0.25).timeout
			if not is_inside_tree():
				return
		flash(Color(1.0, 0.25, 0.3, 0.85))
		shake(1.2)
		Sfx.play("explode", 0.6)
		for p in party:
			if p.alive():
				p.hp = maxf(1.0, p.max_hp * 0.12)
				p.down_t = 1.6
				p.set_state("down")
				spawn_fx("hit", p.center(), Color(1.0, 0.5, 0.5), 1.2)
		hud.show_banner("大義の裁き", Color(1.0, 0.3, 0.35))
		await get_tree().create_timer(1.6).timeout
		if not is_inside_tree():
			return
		frozen = false
	paused = true
	if not Game.is_test_run() and DB.Story.DATA.has("f5_ovl"):
		var data: Dictionary = DB.Story.DATA["f5_ovl"].duplicate()
		data["mode"] = "story"
		data["bg"] = "none"
		var d: Node = Main.inst.play_dialogue(data)
		await d.finished
		if not is_inside_tree():
			return
	Game.flags["ovl_unlocked"] = true
	paused = false
	for p in party:
		if p.alive():
			p.hp = min(p.max_hp, p.hp + p.max_hp * 0.3)
	await _tutorial("ovl")
	if not is_inside_tree() or ended:
		return
	start_ovl()
	myst = MYST_MAX   # 解放の場面では、そのまま3人の秘奥義まで撃てるように


func fire_mystic() -> void:
	if frozen or ended:
		return
	var level: int = clampi(int(myst / MYST_SEG), 1, 3)
	# 12-14：合体技ではなく、操作キャラから順に、ひとりずつの秘奥義が最大3人つながる
	var cands: Array = []
	for p in party:
		if p != player and p.alive():
			cands.append(p)
	cands.shuffle()
	var chain: Array = [player] + cands.slice(0, level - 1)
	level = chain.size()
	myst = 0.0
	ovl_t = 0.0
	_ovl_bgm_end()
	var total_pct: float = [0.0, 0.14, 0.26, 0.40][level]
	frozen = true
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	chat_t = 0.0
	for p in party:
		p.invul = max(p.invul, 8.0)
	Sfx.play("link", 0.6)
	var tgt: Fighter = player_target if player_target and player_target.alive() else nearest_enemy(player)
	var hp_before := {}
	for e in enemies:
		hp_before[e] = e.hp
	for i in range(chain.size()):
		var u: Fighter = chain[i]
		var md: Dictionary = DB.Mystics.SOLO.get(u.cid, DB.Mystics.SOLO["ren"]).duplicate()
		var pct: float = total_pct / level
		var stage := _mystic_stage(u, tgt, md, pct, i == chain.size() - 1)
		# 技名が出ているあいだに、次の人のカットインが重なる
		await get_tree().create_timer(MysticStage.NEXT_AT if i < chain.size() - 1 else MysticStage.DUR).timeout
		if not is_inside_tree():
			return
	# 12-23 メリハリ：秘奥義のあとは、ヒットストップ → 少し静止（結果を見せる）→ 再開
	var dealt: int = 0
	for e in enemies:
		if is_instance_valid(e):
			dealt += maxi(0, int(hp_before.get(e, e.hp)) - e.hp)
	shake(1.2)
	flash(Color(1, 1, 1, 0.35))
	Sfx.play("hit_heavy", 0.6)
	Settings.rumble(0.8, 1.0, 0.3)
	hud.mystic_result(chain.map(func(c) -> String: return DB.Mystics.SOLO.get(c.cid, DB.Mystics.SOLO["ren"]).get("name", "")), dealt)
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	frozen = false
	slowmo = 0.35
	slowmo_t = 0.35
	Game.award_title("mystic_first", "")
	Game.count("mystics")
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree() and not ended:
		chat("mystic_used", {"who": chain[1].cid if chain.size() > 1 else player.cid})


# ひとり分の秘奥義の演出を出し、一撃ごとに敵へ（敵の秘奥義なら味方へ）ダメージ
func _mystic_stage(u: Fighter, tgt: Fighter, md: Dictionary, pct: float, is_last: bool) -> Control:
	var stage: Control = MysticStage.new()
	var foes: Array = enemies if u.team == 0 else party
	var strikes := 9.0
	var strike := func(n: int) -> void:
		if not is_instance_valid(u):
			return
		var share: float = pct * (3.0 if n < 0 else 1.0) / (strikes + 3.0)
		for e in foes.duplicate():
			if not is_instance_valid(e) or not e.alive():
				continue
			if u.team == 0:
				var spec := {"power": md.get("power", 9.0) / (strikes + 3.0) * (3.0 if n < 0 else 1.0), "color": md.get("color", Color.WHITE), "link": true,
					"knock": 20, "launch": 0.0 if n >= 0 else 220.0, "element": md.get("element", ""), "pct": share}
				apply_hit(u, e, spec, spec["power"], true, 1)
			else:
				_boss_mystic_hit(u, e, share)
	stage.setup(self, u, tgt, md, strike, is_last)
	hud.add_child(stage)
	return stage


# インディグネイションなど、技ごとの追加演出（敵ひとりずつに雷を落とす）
func _mystic_fx(md: Dictionary, s: float) -> void:
	var k: String = md.get("fx", "")
	if k == "":
		return
	for e in enemies:
		if e.alive():
			spawn_fx(k, e.center() + Vector2(0, -20), md.get("color", Color.WHITE), s)
	if k == "el_thunder":
		Sfx.play("explode", 1.5, -2)


# ------------------------------------------------------------ ボスのとどめ
func on_boss_held(f: Fighter) -> void:
	_tutorial("finisher")
	if f.held:
		return
	f.held = true
	f.act = {}
	f.cast_id = ""
	f.break_t = 0.0
	f.vx = 0.0
	f.set_state("down")
	f.down_t = 9999.0
	f.invul = 9999.0
	finish_target = f
	finish_auto_t = 0.0
	hitstop = 0.3
	slowmo = 0.4
	slowmo_t = 0.8
	flash(Color(1, 1, 1, 0.6))
	shake(0.8)
	Sfx.play("explode", 0.9)
	popup_text(f.head() + Vector2(0, -50), "FINISH CHANCE!", Color(1.0, 0.85, 0.3), 30, true)


func fire_finisher() -> void:
	var f: Fighter = finish_target
	if f == null or not is_instance_valid(f) or frozen or ended:
		return
	finish_target = null
	finishing = true
	var fd: Dictionary = DB.Finishers.DATA[f.cid].duplicate()
	fd["header"] = "FINISH"
	frozen = true
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	chat_t = 0.0
	chat_queue.clear()
	for p in party:
		p.invul = max(p.invul, 4.0)
	Sfx.play("link", 0.6)
	await hud.play_mystic_cutin(fd)
	if not is_inside_tree():
		return
	frozen = false
	# 大きな斬撃でとどめ：画面を横切る斬撃のあと、連続の会心ヒット
	var col: Color = fd.get("color", Color(1, 0.4, 0.3))
	hud.screen_slash(col)
	Sfx.play("slash", 0.7)
	await get_tree().create_timer(0.14).timeout
	for i in range(6):
		if not is_inside_tree():
			return
		var off := Vector2(randf_range(-50, 50), randf_range(-60, 30))
		spawn_hit(f.center() + off, col, -1 if i % 2 else 1, "melee", true, true)
		if i % 2 == 0:
			spawn_fx("break", f.center(), col.lightened(0.3), 1.2 + i * 0.15)
		flash(Color(col.r, col.g, col.b, 0.35))
		shake(0.7 + i * 0.08)
		hitstop = 0.05
		Sfx.play("hit_heavy", 0.8 + i * 0.08)
		await get_tree().create_timer(0.1).timeout
	if not is_inside_tree():
		return
	# 最後の一撃：一瞬止めてから白く弾ける
	hitstop = 0.28
	hud.screen_slash(Color(1, 1, 1))
	spawn_hit(f.center(), col, player.facing if player else 1, "melee", true, true)
	spawn_fx("ring", f.center(), Color(1, 1, 1), 3.0)
	Sfx.play("crit", 0.7)
	flash(Color(1, 1, 1, 0.95))
	slowmo = 0.3
	slowmo_t = 1.0
	Sfx.play("explode", 0.6)
	f.held = false
	f.invul = 0.0
	f.hp = 0.0
	_dmg_number(f, int(f.max_hp * 0.1) + 999, true, "FINISH", false)
	f.die(-player.facing if player else 1)
	finishing = false


# ------------------------------------------------------------ ショートチャット
func chat(event: String, ctx: Dictionary) -> void:
	if not DB.Chats.DATA.has(event):
		return
	if chat_cd > 0.0 and event not in ["start", "start_boss", "victory", "boss_phase", "ally_ko", "analysis", "link_used", "ovl", "mystic_used"]:
		return
	# 12-18：OVL中・秘奥義中は、きっかけの一言以外のおしゃべりを止める
	if (ovl_t > 0.0 or frozen) and event not in ["ovl", "mystic_used", "victory"]:
		return
	var cands: Array = []
	var list: Array = DB.Chats.DATA[event]
	for i in range(list.size()):
		var c: Dictionary = list[i]
		var cid_key = "%s_%d" % [event, i]
		if chat_used.has(cid_key):
			continue
		if not _chat_ok(c, ctx):
			continue
		cands.append([cid_key, c])
	if cands.is_empty():
		return
	# 最近使った会話は避ける
	var recent: Array = Game.flags.get("_chat_recent", [])
	var fresh = cands.filter(func(x) -> bool: return not x[0] in recent)
	if not fresh.is_empty():
		cands = fresh
	# 層やフラグ条件つきの会話（物語に沿ったもの）を優先
	var special = cands.filter(func(x) -> bool: return x[1].has("floor") or x[1].has("flags") or x[1].has("who"))
	if not special.is_empty() and randf() < 0.75:
		cands = special
	var pick: Array = cands[randi() % cands.size()]
	chat_used[pick[0]] = true
	recent.append(pick[0])
	if recent.size() > 40:
		recent.pop_front()
	Game.flags["_chat_recent"] = recent
	for line in pick[1]["lines"]:
		chat_queue.append(line)
	chat_cd = 9.0


func _chat_ok(c: Dictionary, ctx: Dictionary) -> bool:
	for sp in c.get("req", []):
		if not _speaker_present(sp):
			return false
	for line in c["lines"]:
		if not _speaker_present(line[0]):
			return false
	if c.has("who") and c["who"] != ctx.get("who", ""):
		return false
	if c.has("by") and c["by"] != ctx.get("by", ""):
		return false
	if c.has("boss") and c["boss"] != ctx.get("boss", ""):
		return false
	if c.has("floor") and c["floor"] != Game.floor_num:
		return false
	if c.has("floor_min") and Game.floor_num < c["floor_min"]:
		return false
	if c.has("floor_max") and Game.floor_num > c["floor_max"]:
		return false
	for f in c.get("flags", []):
		if not Game.flags.get(f, false):
			return false
	for f in c.get("not_flags", []):
		if Game.flags.get(f, false):
			return false
	return true


func _speaker_present(sp: String) -> bool:
	if sp == "nine":
		return companions.nine_visible
	if sp == "pots":
		return companions.pots_visible
	for p in party:
		if p.cid == sp:
			return p.alive() or ended
	for e in enemies:
		if DB.Characters.DATA.has(sp) and HudScript.officer_of(e.cid) == sp:
			return true
	return false


func _tick_chat(delta: float) -> void:
	if frozen:
		return
	chat_cd = max(0.0, chat_cd - delta)
	if chat_t > 0.0:
		chat_t -= delta
		if is_instance_valid(chat_bubble) and chat_speaker == "pots":
			# ポッツの解説は戦いの上に重ねず、左上に固定
			chat_bubble.position = Vector2(12, 100)
		elif is_instance_valid(chat_bubble):
			var anchor = speaker_pos(chat_speaker)
			chat_bubble.position = anchor - Vector2(chat_bubble.size.x / 2.0, chat_bubble.size.y + 8) + world.position - shake_off
			chat_bubble.position.x = clamp(chat_bubble.position.x, 8, 1272 - chat_bubble.size.x)
			# 吹き出しの下端は、キャラの頭より上（y=320）に収めて、姿を隠さない
			chat_bubble.position.y = clamp(chat_bubble.position.y, 110, 320 - chat_bubble.size.y)
		if chat_t <= 0.0 and is_instance_valid(chat_bubble):
			chat_bubble.queue_free()
		return
	if chat_queue.is_empty():
		return
	var line: Array = chat_queue.pop_front()
	chat_speaker = line[0]
	var text: String = line[1]
	if not _speaker_present(chat_speaker) and not ended:
		return
	chat_bubble = hud.make_bubble(chat_speaker, text)
	chat_t = clamp(1.3 + text.length() * 0.07, 1.8, 4.0)
	Sfx.play("chat", 1.0 if chat_speaker != "nine" else 1.3, -6)


# 戦場の座標を画面の座標に（カメラの寄り・揺れ込み）
func to_screen(p: Vector2) -> Vector2:
	return world.position + p * world.scale


func speaker_pos(sp: String) -> Vector2:
	if sp == "nine":
		return companions.nine_pos() + Vector2(0, -70)
	if sp == "pots":
		return companions.pots_pos() + Vector2(0, -30)
	for p in party:
		if p.cid == sp:
			return p.head() + Vector2(0, -16)
	for e in enemies:
		if HudScript.officer_of(e.cid) == sp:
			return e.head() + Vector2(0, -16)
	return Vector2(640 + cam_x, 200)


# 戦闘中、手が空いたときの仲間どうしのかけあい
func _tick_banter(dt: float) -> void:
	banter_t -= dt
	if banter_t <= 0.0:
		banter_t = randf_range(11.0, 17.0)
		if chat_t <= 0.0 and chat_queue.is_empty():
			chat("banter", {})


func _tick_cheer(dt: float) -> void:
	if not companions.nine_visible:
		return
	cheer_t -= dt
	if cheer_t <= 0.0:
		cheer_t = randf_range(13.0, 20.0)
		companions.cheer()
		if link_unlocked():
			add_link(LINK_PER_CHEER * Game.bmod("link_gain_mult"))
			popup_text(companions.nine_pos() + Vector2(0, -100), "応援！ 絆+", Color(1.0, 0.7, 0.4), 16)
		else:
			popup_text(companions.nine_pos() + Vector2(0, -100), "応援！", Color(1.0, 0.7, 0.4), 16)
		if chat_t <= 0.0 and chat_queue.is_empty():
			chat("cheer", {})


func _check_analysis() -> void:
	# ポッツの敵解析：初めて見る敵の弱点を教えてくれる
	if not companions.pots_visible:
		return
	for e in enemies:
		var key = "analyzed_" + e.cid
		if Game.flags.get(key, false):
			continue
		Game.flags[key] = true
		var w: Array = e.weak
		var txt = "解析完了。%s" % e.display_name
		if w.size() > 0:
			var names: Array = []
			for el in w:
				names.append(DB.ELEMENT_NAME.get(el, el))
			txt += "の弱点は「%s」属性です。" % "・".join(names)
		else:
			txt += "に明確な弱点はありません。"
		chat_queue.append(["pots", txt])
		return


func _check_events() -> void:
	if not events_fired.has("pinch") and player.alive() and player.hp_ratio() < 0.25:
		events_fired["pinch"] = true
		chat("pinch", {})


# ------------------------------------------------------------ 決着
func _check_end() -> void:
	# 本体が倒れたら分身は消える
	if enemies.any(func(e) -> bool: return e.data.get("clone", false) and e.alive()) and not enemies.any(func(e) -> bool: return e.alive() and not e.data.get("clone", false)):
		for e in enemies:
			if e.alive() and e.data.get("clone", false):
				e.hp = 0.0
				e.die(1)
	var foes_alive = enemies.filter(func(e) -> bool: return e.alive()).size()
	var allies_alive = party.filter(func(p) -> bool: return p.alive()).size()
	# 物語の戦闘：相手のHPが決まった所まで減るか、こちらが倒れたら、そこで話に戻る
	if kind == "story" and not ended:
		var stop: float = params.get("stop_hp", 0.45)
		if allies_alive == 0 or enemies.any(func(e) -> bool: return e.alive() and e.hp <= e.max_hp * stop) or foes_alive == 0:
			_story_stop()
			return
	if foes_alive == 0:
		_victory()
	elif allies_alive == 0:
		_defeat()


func _victory() -> void:
	_save_link()
	ended = true
	slowmo = 0.25
	slowmo_t = 0.9 if kind == "boss" else 0.45
	Sfx.play("explode", 0.7)
	Bgm.play("victory", 0.4)
	await get_tree().create_timer(0.9 if kind == "boss" else 0.45).timeout
	if not is_inside_tree():
		return
	for p in party:
		if p.alive():
			p.set_state("win")
			p.act = {}
	projectiles.map(func(p) -> void: p.queue_free())
	projectiles.clear()
	# 報酬
	var exp = 0
	var gald = 0
	var drops: Array = []
	for e in enemies:
		exp += int(e.data.get("exp", 10) * DB.floor_data(Game.floor_num)["scale"])
		gald += int(e.data.get("gald", 10) * DB.floor_data(Game.floor_num)["scale"])
		if not e.data.get("clone", false) and randf() < (0.35 if not e.data.get("boss", false) else 1.0):
			drops.append(["apple_gel", "orange_gel", "apple_gel", "lemon_gel", "mixed_gel", "life_bottle"][randi() % (4 if Game.floor_num < 3 else 6)])
	exp = int(exp * DB.Floors.EXP_MULT)
	if kind == "elite":
		exp = int(exp * 1.4)
		gald = int(gald * 1.5)
	gald = int(gald * Game.bmod("gald_mult"))
	# HP/TP を書き戻す
	var meal_heal = Game.bmod("meal_heal")
	var no_damage = true
	for p in party:
		if p.hurt_this_battle:
			no_damage = false
		var m = Game.member(p.cid)
		if not p.alive():
			m["hp"] = 1
		else:
			m["hp"] = int(min(p.max_hp, p.hp + p.max_hp * meal_heal))
		m["tp"] = int(p.tp)
	Game.add_gald(gald)
	for d in drops:
		Game.add_item(d)
	var before: Dictionary = {}
	for p in party:
		var bm = Game.member(p.cid)
		before[p.cid] = [int(bm["level"]), int(bm["exp"])]
	var ups = Game.gain_exp(exp)
	Game.consume_meal()
	Game.count("battles")
	Game.award_title("first_victory", "")
	if no_damage and enemies.size() >= 2:
		Game.award_title("no_damage", "")
	rewards = {"exp": exp, "gald": gald, "drops": drops, "ups": ups, "combo": max_combo, "time": time,
		"before": before, "helps": helps.duplicate(), "dealt": dealt.duplicate(), "party": party.map(func(p) -> String: return p.cid)}
	chat_queue.clear()
	chat_t = 0.0
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	_victory_lineup()
	hud.show_results(rewards)
	_victory_banter()
	if ups.size() > 0:
		Sfx.play("levelup")


# 勝利：仲間は画面の左半分（リザルトの窓の外）に並んで決めポーズ
func _victory_lineup() -> void:
	var alive: Array = party.filter(func(p) -> bool: return p.alive())
	var n: int = alive.size()
	for i in range(n):
		var p: Fighter = alive[i]
		var tx: float = cam_x + (150.0 + (440.0 / maxf(1.0, n - 1)) * i if n > 1 else 360.0)
		p.facing = 1
		p.vx = 0.0
		p.vz = 0.0
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "x", tx, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "h", 0.0, 0.25)
		if depth:
			tw.tween_property(p, "z", 40.0, 0.35)


# 勝利の掛け合い：おなじみの決め台詞か、その場に合った会話を、しゃべる人の頭の上に順に出す
func _victory_banter() -> void:
	var ctx := {"boss": enemies[0].cid if kind == "boss" and not enemies.is_empty() else ""}
	var pools: Array = []
	if kind == "boss":
		pools = [["victory_boss", 0.6], ["victory_classic_boss", 0.7], ["victory_classic", 1.0], ["victory", 1.0]]
	else:
		pools = [["victory_classic", 0.55], ["victory", 1.0], ["victory_classic", 1.0]]
	var lines: Array = []
	for pl in pools:
		if randf() > pl[1]:
			continue
		lines = _pick_exchange(pl[0], ctx)
		if not lines.is_empty():
			break
	if lines.is_empty():
		return
	await get_tree().create_timer(0.55).timeout
	for line in lines:
		if not is_inside_tree():
			return
		var t: float = clampf(0.9 + String(line[1]).length() * 0.07, 1.3, 3.0)
		hud.victory_bubble(line[0], line[1], speaker_pos(line[0]) + world.position, t)
		Sfx.play("chat", 1.0 if line[0] != "nine" else 1.3, -6)
		await get_tree().create_timer(t * 0.8).timeout


# 掛け合い（2人以上がしゃべるもの）をひとつ選ぶ
func _pick_exchange(event: String, ctx: Dictionary) -> Array:
	if not DB.Chats.DATA.has(event):
		return []
	var cands: Array = []
	var list: Array = DB.Chats.DATA[event]
	var recent: Array = Game.flags.get("_chat_recent", [])
	for i in range(list.size()):
		var c: Dictionary = list[i]
		var speakers := {}
		for l in c["lines"]:
			speakers[l[0]] = true
		if speakers.size() < 2 and event != "victory_boss":
			continue
		if not _chat_ok(c, ctx):
			continue
		if event == "victory_boss" and not c.has("boss"):
			continue
		cands.append(["%s_%d" % [event, i], c])
	if cands.is_empty():
		return []
	var fresh = cands.filter(func(x) -> bool: return not x[0] in recent)
	if not fresh.is_empty():
		cands = fresh
	var pick: Array = cands[randi() % cands.size()]
	recent.append(pick[0])
	if recent.size() > 40:
		recent.pop_front()
	Game.flags["_chat_recent"] = recent
	return pick[1]["lines"]


func _story_stop() -> void:
	_save_link()
	ended = true
	slowmo = 0.25
	slowmo_t = 0.8
	Sfx.play("hit_heavy" if Sfx.has("hit_heavy") else "explode", 0.8)
	hud.show_banner("――！", Color(1.0, 0.85, 0.5))
	for p in party:
		var m = Game.member(p.cid)
		m["hp"] = max(1, int(p.hp))
		m["tp"] = int(p.tp)
	Game.count("battles")
	await get_tree().create_timer(1.4).timeout
	if is_inside_tree():
		Main.inst.goto("map", {"after_battle": "story", "won": true})


func finish_victory() -> void:
	if Game.demo:
		Main.inst.goto("demo", {"step": int(Game.flags.get("demo_stage", 1)) + 1})
		return
	Main.inst.goto("map", {"after_battle": kind, "won": true})


func _defeat() -> void:
	_save_link()
	ended = true
	slowmo = 0.3
	slowmo_t = 1.2
	hud.show_banner("全滅……", Color(0.8, 0.3, 0.3))
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		if Game.demo:
			Main.inst.goto("demo", {"step": int(Game.flags.get("demo_stage", 1)), "lost": true})
			return
		Main.inst.goto("gameover", {})


func escape() -> void:
	_save_link()
	ended = true
	for p in party:
		var m = Game.member(p.cid)
		m["hp"] = int(p.hp) if p.alive() else 1
		m["tp"] = int(p.tp)
	Main.inst.goto("map", {"after_battle": kind, "won": false, "escaped": true})


func use_item(item_id: String, tgt: Fighter) -> bool:
	var it: Dictionary = DB.item(item_id)
	if Game.use_item_count(item_id) <= 0:
		return false
	if it.has("revive"):
		if tgt.alive():
			return false
		tgt.revive(it["revive"])
	else:
		if not tgt.alive():
			return false
		if it.has("hp"):
			tgt.heal(tgt.max_hp * it["hp"])
		if it.has("tp"):
			tgt.tp = min(tgt.max_tp, tgt.tp + tgt.max_tp * it["tp"])
	Game.remove_item(item_id)
	spawn_fx("heal", tgt.center(), Color(0.9, 0.6, 0.6))
	popup_text(tgt.head(), it["name"], Color(1.0, 0.9, 0.7), 20)
	Sfx.play("heal")
	if chat_t <= 0.0 and chat_queue.is_empty():
		chat("item", {"who": tgt.cid})
	return true


# ------------------------------------------------------------ 仲間の声（予告・反応）
func callout(kind_key: String, attacker: Fighter) -> void:
	var lines: Dictionary = DB.Callouts.LINES.get(kind_key, {})
	var cands: Array = []
	for p in party:
		if p != player and p.alive() and lines.has(p.cid) and (attacker == null or attacker.target != p):
			cands.append(p.cid)
	if cands.is_empty():
		for p in party:
			if p != player and p.alive() and lines.has(p.cid):
				cands.append(p.cid)
	if cands.is_empty():
		if companions.pots_visible and lines.has("pots"):
			cands.append("pots")
		elif companions.nine_visible and lines.has("nine"):
			cands.append("nine")
	if cands.is_empty():
		return
	callout_from(cands[randi() % cands.size()], kind_key)


func callout_from(sp: String, kind_key: String) -> void:
	var lines: Dictionary = DB.Callouts.LINES.get(kind_key, {})
	if not lines.has(sp) or not _speaker_present(sp):
		return
	var opts: Array = lines[sp]
	var text: String = opts[randi() % opts.size()]
	if is_instance_valid(callout_bubble):
		callout_bubble.queue_free()
	callout_speaker = sp
	# 急ぎの声が出るときは、雑談の吹き出しを消して重ならないように
	if is_instance_valid(chat_bubble):
		chat_bubble.queue_free()
	chat_t = 0.0
	callout_bubble = hud.make_bubble(sp, text, true)
	callout_t = 1.6
	Sfx.play("chat", 1.15, -3)


func _tick_callout(delta: float) -> void:
	if callout_t <= 0.0:
		return
	callout_t -= delta
	if is_instance_valid(callout_bubble):
		var anchor = speaker_pos(callout_speaker)
		callout_bubble.position = anchor - Vector2(callout_bubble.size.x / 2.0, callout_bubble.size.y + 8) + world.position - shake_off
		callout_bubble.position.x = clamp(callout_bubble.position.x, 8, 1272 - callout_bubble.size.x)
		callout_bubble.position.y = max(callout_bubble.position.y, 110)
		if callout_t <= 0.0:
			callout_bubble.queue_free()


# ------------------------------------------------------------ 2.5D
# 奥行きの差が小さければ当たる（2D のときは常に当たる）
func depth_ok(za: float, zb: float, tol: float = DEPTH_HIT) -> bool:
	return not depth or abs(za - zb) <= tol


func _exit_tree() -> void:
	Sfx.stop_charge(0.05)
