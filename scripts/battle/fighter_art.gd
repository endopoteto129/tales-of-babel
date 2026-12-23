# 戦闘キャラの描画（素材を使わず図形で描く）
extends RefCounted


static func draw_fighter(f: Fighter) -> void:
	var a = f.fade
	if a <= 0.0:
		return
	# 影
	var sh_w: float = f.body.x * (0.9 if f.team == 0 else 1.1)
	var sh_scale: float = clamp(1.0 - f.h / 400.0, 0.4, 1.0)
	_ellipse(f, Vector2(0, f.h), sh_w * sh_scale, 9 * sh_scale, Color(0, 0, 0, 0.35 * a))
	# 詠唱陣
	if f.state == "cast":
		_magic_circle(f, f.cast_t, f.cast_time)
	# オーバーリミッツ中の金色のオーラ
	var boss_ovl: bool = f.team == 1 and f.battle.boss_ovl_f == f and not f.dead
	if (f.is_player and f.battle.ovl_t > 0.0 and not f.dead) or boss_ovl:
		var ac: Color = Color(1.0, 0.3, 0.3) if boss_ovl else Color(1.0, 0.8, 0.3)
		var B0: float = f.body.y
		for i in range(3):
			var rr = B0 * (0.55 + i * 0.12) + sin(f.anim_t * 10.0 + i) * 4.0
			f.draw_circle(Vector2(0, -B0 * 0.5), rr, Color(ac.r, ac.g, ac.b, 0.12 * a))
		for i in range(5):
			var px = sin(f.anim_t * 3.0 + i * 1.7) * f.body.x * 0.6
			var py = -fmod(f.anim_t * 120.0 + i * 37.0, B0 * 1.2)
			f.draw_circle(Vector2(px, py), 3.0, Color(ac.r, ac.g + 0.1, ac.b + 0.2, 0.8 * a))
	var sheet: Texture2D = null
	if f.team == 0 and Game.flags.get("costume_swim", false):
		sheet = PixelArt.tex("battle/%s_swim.png" % f.cid)
	if sheet == null and f.cid == "ren" and Game.flags.get("red_cape", false):
		sheet = PixelArt.tex("battle/ren_cape.png")
	if sheet == null:
		# 分身や工兵のように、別の敵の絵を借りるものは data の sprite で指す
		sheet = PixelArt.tex("battle/%s.png" % (f.data.get("sprite", f.cid) if f.team == 1 else f.cid))
	if sheet:
		_draw_sheet(f, sheet, a)
	else:
		f.draw_set_transform(Vector2.ZERO, 0.0, Vector2(f.facing, 1))
		if f.team == 0:
			_draw_hero(f, a)
		else:
			_draw_enemy(f, a)
		f.draw_set_transform(Vector2.ZERO)
	# ガード
	if f.state == "guard":
		var gtex: Texture2D = PixelArt.fx("guard")
		if gtex:
			f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var gx: float = f.facing * (f.body.x / 2.0 + 20.0)
			PixelArt.draw_strip(f, gtex, int(f.anim_t * 10.0) % PixelArt.strip_frames(gtex), PixelArt._snap(Vector2(gx, -f.body.y / 2.0)), Color(0.55, 0.85, 1.0, a), PixelArt.SCALE, f.facing < 0)
		var gc = Color(0.5, 0.8, 1.0, 0.45 + sin(f.anim_t * 20.0) * 0.1)
		if gtex == null: f.draw_arc(Vector2(f.facing * 10, -f.body.y / 2.0), f.body.y * 0.62, -PI / 2.6 if f.facing > 0 else PI - PI / 2.6, (PI / 2.6) if f.facing > 0 else PI + PI / 2.6, 16, gc, 5.0)
	# ガードため：頭上に段階の玉。ジャストの直後は全部が金色に光る（攻撃で最大段階）
	if f.is_player and not f.dead and f.in_chain():
		_draw_chain(f, a)
	elif f.is_player and not f.dead and (f.state == "guard" or f.charge_keep_t > 0.0 or f.in_just_window()) and (f.charge_t > 0.05 or f.in_just_window()):
		_draw_charge(f, a)
	# 予備動作（敵の攻撃予告）
	if f.team == 1 and f.state == "act" and f.act_t < f.act.get("startup", 0.0):
		var k: float = f.act_t / max(0.01, f.act.get("startup", 0.3))
		var top = -f.top_h() - 56
		_draw_windup(f, k, top, a)
		_draw_counter_hint(f, top)
	elif f.team == 1 and f.state == "act" and f.act.has("chain"):
		_draw_counter_hint(f, -f.top_h() - 56)


static func _draw_charge(f: Fighter, a: float) -> void:
	var mx: int = f.charge_max()
	var just: bool = f.in_just_window()
	var st: int = mx if just else f.charge_stage()
	var gap := 22.0
	var y0: float = -f.top_h() - 78.0
	var x0: float = -gap * (mx - 1) / 2.0
	var tt: float = f.charge_t * f.charge_speed()
	var orb: Texture2D = PixelArt.fx("charge_orb")
	if orb:
		# ドット版：コマ0=空、1=ためている途中、2=満ちた、3=光った（ジャスト中は2と3を点滅）
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var og: float = maxf(gap, orb.get_height() * PixelArt.SCALE)
		var ox: float = -og * (mx - 1) / 2.0
		var ocol: Color = Color(1.0, 0.85, 0.35) if just else Color(0.55, 0.9, 1.0)
		for i in range(mx):
			var fr := 0
			if i < st:
				fr = (3 if int(f.anim_t * 12.0) % 2 == 0 else 2) if just else 2
			elif i == st and not just:
				fr = 1
			PixelArt.draw_strip(f, orb, fr, PixelArt._snap(Vector2(ox + og * i, y0)), Color(ocol.r, ocol.g, ocol.b, a))
		return
	for i in range(mx):
		var c := Vector2(x0 + gap * i, y0)
		var on: bool = i < st
		var col: Color = Color(1.0, 0.85, 0.35) if just else Color(0.55, 0.9, 1.0)
		f.draw_circle(c, 9.0, Color(0, 0, 0, 0.55 * a))
		if on:
			var pulse: float = 1.0 + (sin(f.anim_t * 18.0) * 0.12 if just else 0.0)
			f.draw_circle(c, 7.0 * pulse, Color(col.r, col.g, col.b, a))
			f.draw_circle(c, 11.0 * pulse, Color(col.r, col.g, col.b, 0.25 * a))
		elif i == st and not just:
			# ためている途中の玉は、輪が満ちていく
			var lo: float = 0.0 if i == 0 else Fighter.CHARGE_STEPS[i - 1]
			var k: float = clampf((tt - lo) / (Fighter.CHARGE_STEPS[i] - lo), 0.0, 1.0)
			f.draw_arc(c, 7.0, -PI / 2, -PI / 2 + TAU * k, 20, Color(col.r, col.g, col.b, 0.9 * a), 3.0)
		f.draw_string(UI.FONT_BOLD, c + Vector2(-4, 5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.1, 0.1, 0.15, a) if on else Color(1, 1, 1, 0.6 * a))


# 敵の攻撃の溜め：頭上の「！」が赤い丸の中で大きくなり、満ちる直前に白く光る。
# 近接の技は、当たる範囲を足元に赤い帯で出す（満ちていく）
static func _draw_windup(f: Fighter, k: float, top: float, a: float) -> void:
	var red := Color(1.0, 0.2, 0.12)
	var late: bool = k > 0.75
	var blink: float = 0.5 + 0.5 * sin(f.anim_t * (20.0 + 30.0 * k))
	var act: Dictionary = f.act
	if not act.has("projectile") and not act.has("aoe") and not act.get("support", false):
		var reach: float = act.get("reach", 70.0)
		var off: float = act.get("offset", 0.0)
		var x0: float = f.body.x / 2.0 + off
		var x1: float = x0 + reach
		var lo: float = minf(x0, x1) * f.facing
		var hi: float = maxf(x0, x1) * f.facing
		var r := Rect2(minf(lo, hi), f.h - 8.0, absf(hi - lo), 16.0)
		var tlf: Texture2D = PixelArt.fx("tl_floor")
		if tlf:
			f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			PixelArt.pattern_rect(f, tlf, int(f.anim_t * (8.0 + 10.0 * k)) % PixelArt.strip_frames(tlf), r)
			var tfill: Texture2D = PixelArt.fx("tl_fill")
			if tfill:
				var fl := Rect2(r.position, Vector2(r.size.x * k, r.size.y))
				if f.facing < 0:
					fl.position.x = r.end.x - r.size.x * k
				PixelArt.pattern_rect(f, tfill, 0, fl)
		else:
			f.draw_rect(r, Color(0.1, 0.0, 0.0, 0.5 * a))
		if tlf == null:
			var fill := Rect2(r.position, Vector2(r.size.x * k, r.size.y))
			if f.facing < 0:
				fill.position.x = r.end.x - r.size.x * k
			f.draw_rect(fill, Color(red.r, red.g, red.b, (0.45 + 0.35 * blink) * a))
			f.draw_rect(r, Color(1, 1, 1, (0.9 if late else 0.4) * a), false, 2.0)
	var mark: Texture2D = PixelArt.fx("tl_mark")
	if mark:
		# ドット版の「！」：コマ0=赤、1=白く光る（満ちる直前に点滅）
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		PixelArt.draw_strip(f, mark, 1 if (late and blink > 0.5) else 0, PixelArt._snap(Vector2(0, top - 6)), Color(1, 1, 1, a))
		return
	var sc: float = 0.8 + 0.4 * k + (0.15 * blink if late else 0.0)
	var c := Vector2(0, top - 6)
	f.draw_set_transform(c, 0.0, Vector2(sc, sc))
	f.draw_circle(Vector2.ZERO, 19.0, Color(0, 0, 0, 0.75 * a))
	f.draw_arc(Vector2.ZERO, 17.0, -PI / 2, -PI / 2 + TAU * k, 24, Color(red.r, red.g, red.b, a), 4.0)
	var fc: Color = Color(1, 1, 1, a) if (late and blink > 0.5) else Color(1.0, 0.35, 0.2, a)
	f.draw_string(UI.FONT_BOLD, Vector2(-6, 11), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, fc)
	f.draw_set_transform(Vector2.ZERO)


# 仲間スキルで返せる技の溜め中：敵のまわりにその仲間の色の輪（残り時間で縮む）、
# 頭上に「[ボタン] ○○で止める！」の札。まだ使えない仲間なら灰色で残り秒数
static func _draw_counter_hint(f: Fighter, top: float) -> void:
	var kind: String = DB.AllySkills.counter_of(f.act)
	if kind == "":
		return
	var any: bool = kind == "any"
	var cid: String = DB.AllySkills.owner_of(kind) if not any else ""
	var d: String = f.battle.skill_dir_of(cid) if not any else "any"
	if d == "" or d == "up":
		return
	if not any:
		var ally: Fighter = f.battle.skill_slots().get(d)
		if ally == null or not ally.alive():
			return
	var wait: float = f.battle.skill_ready_in(cid) if not any else 0.0
	var ready: bool = wait <= 0.0
	# 色は仲間ごとではなく目立つ金に統一（暗い色の仲間だと見えにくかった）
	var col: Color = Color(1.0, 0.82, 0.25) if ready else Color(0.6, 0.6, 0.65)
	var pulse: float = 0.6 + sin(f.anim_t * 18.0) * 0.4
	# 残り時間（溜めが終わるまで）
	var su: float = maxf(0.01, f.act.get("startup", 0.3))
	var left: float = clampf(1.0 - f.act_t / su, 0.0, 1.0) if f.act_t < su else 0.0
	var cy: float = -f.body.y * 0.5
	var cring: Texture2D = PixelArt.fx("counter_ring")
	if ready and cring:
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		PixelArt.draw_strip(f, cring, int(f.anim_t * 10.0) % PixelArt.strip_frames(cring), PixelArt._snap(Vector2(0, cy)), col)
	elif ready:
		var rr: float = maxf(f.body.x, f.body.y) * 0.75
		f.draw_arc(Vector2(0, cy), rr + 10.0 + pulse * 6.0, 0, TAU, 36, Color(col.r, col.g, col.b, 0.35 + pulse * 0.3), 6.0)
		# 時計のように減っていく輪
		f.draw_arc(Vector2(0, cy), rr, -PI / 2, -PI / 2 + TAU * left, 36, Color(1, 1, 1, 0.95), 5.0)
		f.draw_arc(Vector2(0, cy), rr, -PI / 2, -PI / 2 + TAU * left, 36, Color(col.r, col.g, col.b, 0.9), 3.0)
	# 札
	var dir_arrow: String = {"left": "←", "right": "→", "down": "↓", "any": "交"}[d]
	var key: String = Game.btn("skill") if any else Game.btn("skill_" + d)
	var txt: String = ("%s 仲間に交代して止めろ！" % key) if any else (("%s %s で止める！" % [key, DB.cname(cid)]) if ready else ("%s あと%.0f秒" % [DB.cname(cid), ceilf(wait)]))
	var fs: int = 22 if ready else 16
	var tw: float = UI.FONT_BOLD.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw: float = tw + 64.0
	var bh: float = 40.0 if ready else 30.0
	var sc: float = 1.0 + (0.06 * pulse if ready else 0.0)
	var bp := Vector2(-bw / 2.0, top - 70.0)
	f.draw_set_transform(Vector2(0, top - 70.0 + bh / 2.0), 0.0, Vector2(sc, sc))
	var r := Rect2(Vector2(-bw / 2.0, -bh / 2.0), Vector2(bw, bh))
	f.draw_rect(r, Color(0.04, 0.03, 0.08, 0.88))
	f.draw_rect(r, Color(col.r, col.g, col.b, 0.95), false, 3.0)
	# 下向きの三角（敵を指す）
	f.draw_colored_polygon(PackedVector2Array([Vector2(-10, bh / 2.0), Vector2(10, bh / 2.0), Vector2(0, bh / 2.0 + 12)]), Color(col.r, col.g, col.b, 0.95))
	# 向きの丸
	var cc := Vector2(-bw / 2.0 + 22.0, 0)
	f.draw_circle(cc, 15.0, Color(col.r, col.g, col.b, (0.75 + pulse * 0.25) if ready else 0.5))
	f.draw_string(UI.FONT_BOLD, cc + Vector2(-9, 8), dir_arrow, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.06, 0.04, 0.1))
	f.draw_string_outline(UI.FONT_BOLD, Vector2(-bw / 2.0 + 44.0, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8))
	f.draw_string(UI.FONT_BOLD, Vector2(-bw / 2.0 + 44.0, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1) if ready else Color(0.75, 0.75, 0.8))
	f.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------ ドット絵のシート（8列。行は下の表）
# 味方: 0 待機(4) 1 走る(6) 2 ジャンプ(2:上昇/下降) 3 ガード(2) 4 通常攻撃1段目(4) 5 2段目(4) 6 3段目(4)
#       7 術技・特技(6) 8 詠唱(4) 9 のけぞり(2) 10 ダウン(3:倒れる/倒れたまま/起き上がる) 11 勝利(4)
# 敵:   0 待機(4) 1 移動(4) 2 予備動作(2) 3 攻撃(4) 4 のけぞり(2) 5 ダウン(3)
const HERO_FRAMES := [4, 6, 2, 2, 4, 4, 4, 6, 4, 2, 3, 4]
const ENEMY_FRAMES := [4, 4, 2, 4, 2, 3]


static func sheet_frame(f: Fighter) -> Vector2i:
	var t: float = f.anim_t
	var total: float = f.act.get("startup", 0.1) + f.act.get("active", 0.1) + f.act.get("recovery", 0.2)
	var k: float = clamp(f.act_t / max(0.01, total), 0.0, 0.999)
	if f.team == 0:
		match f.state:
			"move":
				return Vector2i(int(t * 12.0) % 6, 1)
			"jump":
				return Vector2i(0 if f.vy < 0.0 else 1, 2)
			"guard":
				return Vector2i(0 if f.state_t < 0.08 else 1, 3)
			"act", "link":
				if f.act_level == 0 and f.state == "act":
					return Vector2i(int(k * 4.0), 4 + min(f.combo_idx, 2))
				if f.state == "act" and f.act.has("arte_id"):
					return _arte_frame(f)
				return Vector2i(int(k * 6.0), 7)
			"cast":
				return Vector2i(int(t * 8.0) % 4, 8)
			"hit":
				return Vector2i(int(f.state_t * 10.0) % 2, 9)
			"down":
				return Vector2i(0 if f.state_t < 0.2 else (2 if f.down_t < 0.25 and f.down_t > 0.0 else 1), 10)
			"dead":
				return Vector2i(1, 10)
			"win":
				return Vector2i(int(t * 6.0) % 4, 11)
		return Vector2i(int(t * 6.0) % 4, 0)
	match f.state:
		"move", "jump":
			return Vector2i(int(t * 8.0) % 4, 1)
		"act":
			if f.act_t < f.act.get("startup", 0.0):
				return Vector2i(int(t * 8.0) % 2, 2)
			var su: float = f.act.get("startup", 0.0)
			var k2: float = clamp((f.act_t - su) / max(0.01, total - su), 0.0, 0.999)
			return Vector2i(int(k2 * 4.0), 3)
		"cast":
			return Vector2i(int(t * 8.0) % 2, 2)
		"hit":
			return Vector2i(int(f.state_t * 10.0) % 2, 4)
		"down":
			return Vector2i(0 if f.state_t < 0.2 else 1, 5)
		"dead":
			return Vector2i(2, 5)
	return Vector2i(int(t * 6.0) % 4, 0)


# ------------------------------------------------------------ 術技のモーション（12-08）
# 技の型（fx）ごとに、手持ちの行からコマを選んで並べ直す。出だし・当たり・戻りで分ける
# PCで描いた <id>_artes.png（8列×6行）があれば、その型の行を使う
const ARTE_ROW := {"thrust": 0, "punch": 0, "rise": 1, "slash": 2, "iai": 3, "burst": 4, "lion": 4, "quake": 4, "shoot": 5}
const ARTE_FRAMES := {
	# [出だし], [当たり（くり返す）], [戻り]  …… (列, 行)
	"thrust": [[Vector2i(1, 7)], [Vector2i(1, 4), Vector2i(2, 5)], [Vector2i(3, 4)]],
	"punch": [[Vector2i(1, 7)], [Vector2i(1, 4), Vector2i(2, 5)], [Vector2i(3, 4)]],
	"rise": [[Vector2i(3, 4)], [Vector2i(2, 4), Vector2i(1, 5)], [Vector2i(0, 6)]],
	"slash": [[Vector2i(0, 6), Vector2i(1, 6)], [Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7)], [Vector2i(5, 7)]],
	"iai": [[Vector2i(2, 7)], [Vector2i(5, 7)], [Vector2i(5, 7), Vector2i(4, 7)]],
	"burst": [[Vector2i(0, 6), Vector2i(1, 6)], [Vector2i(3, 6), Vector2i(3, 5)], [Vector2i(3, 5)]],
	"lion": [[Vector2i(0, 6), Vector2i(1, 6)], [Vector2i(1, 4), Vector2i(2, 5)], [Vector2i(3, 4)]],
	"quake": [[Vector2i(0, 6), Vector2i(1, 6)], [Vector2i(3, 6), Vector2i(3, 5)], [Vector2i(3, 5)]],
	"shoot": [[Vector2i(1, 6)], [Vector2i(1, 4)], [Vector2i(1, 4), Vector2i(0, 0)]],
}


static func arte_kind(f: Fighter) -> String:
	if f.act.has("projectile") or f.act.has("aoe"):
		return "shoot"
	var fx: String = f.act.get("fx", "slash")
	return fx if ARTE_FRAMES.has(fx) else "slash"


static func _arte_phase(f: Fighter) -> Array:
	var su: float = f.act.get("startup", 0.1)
	var ac: float = f.act.get("active", 0.1)
	var rc: float = f.act.get("recovery", 0.2)
	if f.act_t < su:
		return [0, f.act_t / maxf(0.01, su)]
	if f.act_t < su + ac:
		return [1, (f.act_t - su) / maxf(0.01, ac)]
	return [2, clampf((f.act_t - su - ac) / maxf(0.01, rc), 0.0, 0.999)]


static func _arte_frame(f: Fighter) -> Vector2i:
	var kind := arte_kind(f)
	var ph: Array = _arte_phase(f)
	var seq: Array = ARTE_FRAMES[kind][ph[0]]
	var i: int
	if ph[0] == 1 and seq.size() > 1:
		# 当たりのあいだは、手数（hits）に合わせてコマを往復させる
		var hits: int = int(f.act.get("hits", 1))
		i = int(float(ph[1]) * maxf(seq.size(), hits * 2)) % seq.size()
	else:
		i = mini(seq.size() - 1, int(float(ph[1]) * seq.size()))
	return seq[i]


# 型ごとの体の傾き・伸び縮み（[回転, 横の伸び, 縦の伸び]）
static func _arte_body(f: Fighter) -> Array:
	if f.team != 0 or f.state != "act" or not f.act.has("arte_id"):
		return [0.0, 1.0, 1.0]
	var ph: Array = _arte_phase(f)
	var k: float = ph[1]
	match arte_kind(f):
		"thrust", "punch", "lion":
			return [0.12, 1.08, 0.96] if ph[0] == 1 else ([-0.08, 0.95, 1.04] if ph[0] == 0 else [0.0, 1.0, 1.0])
		"rise":
			return [-0.35 * sin(k * PI), 0.94, 1.12] if ph[0] == 1 else ([0.1, 1.06, 0.9] if ph[0] == 0 else [0.0, 1.0, 1.0])
		"iai":
			if ph[0] == 0:
				return [0.18, 1.05, 0.88]
			if ph[0] == 1:
				return [0.22, 1.3, 0.86]
			return [0.06 * (1.0 - k), 1.0, 1.0]
		"burst", "quake":
			if ph[0] == 0:
				return [-0.12, 0.92, 1.12]
			if ph[0] == 1:
				return [0.16, 1.16, 0.86]
			return [0.0, 1.0, 1.0]
		"slash":
			return [0.1 * sin(k * PI), 1.05, 0.97] if ph[0] == 1 else [0.0, 1.0, 1.0]
	return [0.0, 1.0, 1.0]


# 残像や描画で使う「いまの姿」：シート・コマ・向き・傾き
static func sheet_pose(f: Fighter) -> Dictionary:
	var sheet: Texture2D = _sheet_of(f)
	if sheet == null:
		return {}
	var cols := 8
	var fr: Vector2i = sheet_frame(f)
	var alt: Texture2D = null
	if f.team == 0 and f.state == "act" and f.act.has("arte_id"):
		alt = PixelArt.tex("battle/%s_artes.png" % f.cid)
	if alt:
		var kind := arte_kind(f)
		var ph: Array = _arte_phase(f)
		var n: int = 8 if kind in ["slash", "burst", "quake"] else 6
		var cut: Array = [int(n * 0.34), int(n * 0.84)]
		var lo: int = [0, cut[0], cut[1]][ph[0]]
		var hi: int = [cut[0], cut[1], n][ph[0]]
		var col: int = lo + mini(hi - lo - 1, int(float(ph[1]) * (hi - lo)))
		sheet = alt
		fr = Vector2i(col, ARTE_ROW.get(kind if kind != "slash" else "slash", 2))
	var rows: int = max(1, int(round(sheet.get_height() / (sheet.get_width() / float(cols)))))
	var body: Array = _arte_body(f)
	return {"tex": sheet, "cols": cols, "rows": rows, "frame": Vector2i(fr.x, mini(fr.y, rows - 1)), "flip": f.facing < 0,
		"rot": float(body[0]) * f.facing, "scale": Vector2(body[1], body[2])}


# 立ち絵の高さ（画面px）。絵がなければ 0
static func art_height(f: Fighter) -> float:
	var sheet := _sheet_of(f)
	if sheet == null:
		return 0.0
	var cell: float = sheet.get_width() / 8.0
	var rows: int = maxi(1, int(round(sheet.get_height() / cell)))
	return PixelArt.stand_height(sheet, 8, rows) * PixelArt.SCALE


static func _sheet_of(f: Fighter) -> Texture2D:
	var sheet: Texture2D = null
	if f.team == 0 and Game.flags.get("costume_swim", false):
		sheet = PixelArt.tex("battle/%s_swim.png" % f.cid)
	if sheet == null and f.cid == "ren" and Game.flags.get("red_cape", false):
		sheet = PixelArt.tex("battle/ren_cape.png")
	if sheet == null:
		sheet = PixelArt.tex("battle/%s.png" % (f.data.get("sprite", f.cid) if f.team == 1 else f.cid))
	return sheet


static func _draw_sheet(f: Fighter, sheet: Texture2D, a: float) -> void:
	var pose: Dictionary = sheet_pose(f)
	if not pose.is_empty() and f.team == 0:
		_draw_pose(f, pose, a)
		return
	var cell: float = sheet.get_width() / 8.0
	var rows: int = max(1, int(round(sheet.get_height() / cell)))
	var fr: Vector2i = sheet_frame(f)
	var mod := Color(1, 1, 1, a)
	if f.team == 1 and f.data.has("tint"):
		var tn: Color = f.data["tint"]
		mod = Color(tn.r, tn.g, tn.b, a * tn.a)
	var white := false
	if f.flash_t > 0.0:
		# 敵は白抜きにせず赤みを差すだけ（形が消えず、何が起きたか追える）
		if f.team == 1:
			mod = Color(1.0, 0.55, 0.5, a)
		else:
			white = true
			mod = Color(1, 1, 1, a)
	elif f.invul > 0.0 and fmod(f.anim_t, 0.12) < 0.06 and f.team == 0:
		mod.a = 0.5 * a
	if f.state == "dead" and f.team == 1:
		mod.a *= 0.8
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 12-23：攻撃を構えている・出している敵は赤い縁取りで目立たせ、何もしていない敵は少し沈める
	if f.team == 1 and f.alive() and f.battle != null and not f.battle.ended:
		if f.state == "act":
			var winding: bool = f.act_t < float(f.act.get("startup", 0.0))
			var pulse: float = 0.75 + 0.25 * sin(f.anim_t * (22.0 if winding else 10.0))
			var oc := Color(1.0, 0.18, 0.12, a * pulse)
			var sil: Texture2D = PixelArt.silhouette(sheet)
			for off in [Vector2(-4, 0), Vector2(4, 0), Vector2(0, -4), Vector2(0, 4)]:
				PixelArt.draw_cell(f, sil, 8, rows, fr.x, min(fr.y, rows - 1), off, f.facing < 0, oc)
		elif f.flash_t <= 0.0:
			mod = Color(mod.r * 0.82, mod.g * 0.82, mod.b * 0.86, mod.a)
	PixelArt.draw_cell(f, PixelArt.silhouette(sheet) if white else sheet, 8, rows, fr.x, min(fr.y, rows - 1), Vector2.ZERO, f.facing < 0, mod)


# 味方：傾き・伸び縮みつきで描く。術技コンボ中は術技の色の縁取りで光らせる
static func _draw_pose(f: Fighter, pose: Dictionary, a: float) -> void:
	var t: Texture2D = pose["tex"]
	var cw: float = t.get_width() / float(pose["cols"])
	var chh: float = t.get_height() / float(pose["rows"])
	var fr: Vector2i = pose["frame"]
	var src := Rect2(cw * fr.x, chh * fr.y, cw, chh)
	var sz := Vector2(cw, chh) * PixelArt.SCALE
	var dst := Rect2(Vector2(-sz.x / 2.0, -sz.y), sz)
	var sc: Vector2 = pose["scale"]
	var xf := Vector2(sc.x * (-1.0 if pose["flip"] else 1.0), sc.y)
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if f.is_player and f.in_chain():
		var gc: Color = f.act.get("color", Color(0.6, 0.9, 1.0)) if not f.act.is_empty() else Color(0.6, 0.9, 1.0)
		var pulse: float = 0.75 + sin(f.anim_t * 16.0) * 0.25
		var glow := Color(gc.r * 2.0 + 0.4, gc.g * 2.0 + 0.4, gc.b * 2.0 + 0.4, 0.85 * a * pulse)
		for off in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
			f.draw_set_transform(off, pose["rot"], xf)
			f.draw_texture_rect_region(t, dst, src, glow)
	var mod := Color(1, 1, 1, a)
	# 12-18：操作キャラ以外の仲間は少し暗く沈め、自分がどこにいるか一目でわかるように
	if not f.is_player and f.team == 0 and f.battle != null and not f.battle.ended:
		mod = Color(0.5, 0.5, 0.6, a)
	var white := false
	if f.flash_t > 0.0:
		white = true
	elif f.invul > 0.0 and fmod(f.anim_t, 0.12) < 0.06:
		mod.a = 0.5 * a
	f.draw_set_transform(Vector2.ZERO, pose["rot"], xf)
	f.draw_texture_rect_region(PixelArt.silhouette(t) if white else t, dst, src, mod)
	f.draw_set_transform(Vector2.ZERO)


# 術技コンボ中：頭上に「何個目／全部で何個」。済んだ玉は金、いまの玉は大きく光り、残りは輪だけ
static func _draw_chain(f: Fighter, a: float) -> void:
	var n: int = f.chain_total
	var gap := 22.0
	var y0: float = -f.top_h() - 80.0
	var x0: float = -gap * (n - 1) / 2.0
	var col: Color = f.act.get("color", Color(0.6, 0.9, 1.0)) if not f.act.is_empty() else Color(0.6, 0.9, 1.0)
	# 足元の輪（術技の色で回る）
	var gy: float = f.h
	var carc: Texture2D = PixelArt.fx("chain_arc")
	for i in range(0 if carc else 3):
		var r: float = f.body.x * (0.75 + i * 0.18)
		var st: float = f.anim_t * (5.0 - i) + i * 2.0
		f.draw_set_transform(Vector2(0, gy), 0.0, Vector2(1.0, 0.3))
		f.draw_arc(Vector2.ZERO, r, st, st + 2.4, 18, Color(col.r, col.g, col.b, 0.75 * a), 4.0)
		f.draw_arc(Vector2.ZERO, r, st + PI, st + PI + 2.4, 18, Color(col.r, col.g, col.b, 0.75 * a), 4.0)
	f.draw_set_transform(Vector2.ZERO)
	if carc:
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		PixelArt.draw_strip(f, carc, int(f.anim_t * 10.0) % PixelArt.strip_frames(carc), PixelArt._snap(Vector2(0, gy)), Color(col.r, col.g, col.b, a))
	# 「術技コンボ」の札
	var label := "COMBO  %d / %d" % [f.chain_pos, n]
	var fs := 15
	var w: float = UI.FONT_BOLD.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var lp := Vector2(-w / 2.0, y0 - 18.0)
	f.draw_rect(Rect2(lp + Vector2(-8, -15), Vector2(w + 16, 20)), Color(0.05, 0.04, 0.1, 0.75 * a))
	f.draw_rect(Rect2(lp + Vector2(-8, -15), Vector2(w + 16, 20)), Color(1.0, 0.85, 0.4, 0.9 * a), false, 1.5)
	f.draw_string(UI.FONT_BOLD, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.92, 0.6, a))
	for i in range(n):
		var c := Vector2(x0 + gap * i, y0 + 6.0)
		var idx: int = i + 1
		f.draw_circle(c, 9.0, Color(0, 0, 0, 0.6 * a))
		if idx < f.chain_pos:
			f.draw_circle(c, 6.5, Color(1.0, 0.82, 0.35, a))
		elif idx == f.chain_pos:
			var pulse: float = 1.0 + sin(f.anim_t * 20.0) * 0.18
			f.draw_circle(c, 12.0 * pulse, Color(col.r, col.g, col.b, 0.35 * a))
			f.draw_circle(c, 7.5 * pulse, Color(1, 1, 1, a))
			f.draw_circle(c, 5.0 * pulse, Color(col.r, col.g, col.b, a))
		else:
			f.draw_arc(c, 6.0, 0, TAU, 14, Color(0.6, 0.85, 1.0, 0.8 * a), 2.0)


static func _ellipse(f: Node2D, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in range(20):
		var t = TAU * i / 20.0
		pts.append(c + Vector2(cos(t) * rx, sin(t) * ry))
	UI.poly(f, pts, col)


static func _magic_circle(f: Fighter, t: float, total: float) -> void:
	var k: float = clamp(t / max(0.01, total), 0.0, 1.0)
	var col: Color = DB.arte(f.cast_id).get("color", Color(0.6, 0.8, 1.0)) if f.cast_id != "" else Color.WHITE
	var rx = 70.0
	var ry = 18.0
	var pts = PackedVector2Array()
	for i in range(33):
		var ang = TAU * i / 32.0
		pts.append(Vector2(cos(ang) * rx, sin(ang) * ry + f.h))
	f.draw_polyline(pts, Color(col.r, col.g, col.b, 0.8), 3.0)
	var pts2 = PackedVector2Array()
	for i in range(33):
		var ang2 = TAU * i / 32.0
		pts2.append(Vector2(cos(ang2) * rx * 0.7, sin(ang2) * ry * 0.7 + f.h))
	f.draw_polyline(pts2, Color(col.r, col.g, col.b, 0.6), 2.0)
	for i in range(6):
		var ang3 = f.anim_t * 2.0 + TAU * i / 6.0
		var p = Vector2(cos(ang3) * rx * 0.85, sin(ang3) * ry * 0.85 + f.h)
		f.draw_circle(p, 4, col)
	# 詠唱ゲージ
	f.draw_rect(Rect2(-36, -f.body.y - 30, 72, 6), Color(0, 0, 0, 0.6))
	f.draw_rect(Rect2(-36, -f.body.y - 30, 72 * k, 6), col)
	for i in range(3):
		var y = -fmod(f.anim_t * 60.0 + i * 30.0, 90.0)
		f.draw_circle(Vector2(sin(f.anim_t * 3.0 + i) * 40, y), 2.5, Color(col.r, col.g, col.b, 0.6))


static func _tint(c: Color, f: Fighter, a: float) -> Color:
	var out = c
	if f.flash_t > 0.0:
		out = c.lerp(Color.WHITE, 0.75)
	if f.invul > 0.0 and fmod(f.anim_t, 0.12) < 0.06 and f.team == 0:
		out.a = 0.5 * a
	else:
		out.a = a
	return out


# ------------------------------------------------------------ 味方
static func _draw_hero(f: Fighter, a: float) -> void:
	var d: Dictionary = f.data
	var col: Color = _tint(d["color"], f, a)
	var acc: Color = _tint(d["accent"], f, a)
	var hair: Color = _tint(d["hair"], f, a)
	var skin: Color = _tint(Color(1.0, 0.86, 0.74), f, a)
	var dark = _tint(Color(0.15, 0.13, 0.16), f, a)
	var B: float = f.body.y
	var lean = 0.0
	var bob = sin(f.anim_t * 4.0) * 1.5
	var leg_swing = 0.0
	var weapon_ang = 0.6
	var weapon_ext = 1.0
	var arm_ang = 0.4
	var lying = false
	match f.state:
		"move":
			leg_swing = sin(f.anim_t * 14.0) * 0.6
			lean = 0.12
			bob = abs(sin(f.anim_t * 14.0)) * -3.0
		"jump":
			leg_swing = 0.4
		"hit":
			lean = -0.3
		"dead", "down":
			lying = true
		"win":
			weapon_ang = -1.2
			arm_ang = -1.6
			bob = sin(f.anim_t * 6.0) * 3.0
		"cast":
			weapon_ang = -0.9
			arm_ang = -1.2
		"guard":
			weapon_ang = -0.2
			arm_ang = 0.0
			lean = -0.05
		"act":
			var su: float = f.act.get("startup", 0.1)
			var ac: float = f.act.get("active", 0.1)
			var t: float = f.act_t
			var fx: String = f.act.get("fx", "slash")
			if f.act.has("projectile") or d["weapon"] in ["gun"]:
				weapon_ang = 0.0
				arm_ang = 0.0
			elif fx == "rise":
				var k: float = clamp((t - su) / max(0.01, ac), 0.0, 1.0)
				weapon_ang = lerp(1.4, -1.6, k)
				arm_ang = weapon_ang
			elif fx == "thrust" or fx == "punch":
				weapon_ang = 0.0
				arm_ang = 0.0
				weapon_ext = 1.0 + 0.4 * sin(t * 40.0)
				lean = 0.2
			elif fx == "iai":
				weapon_ang = 0.1 if t > su else 1.6
				arm_ang = weapon_ang
				lean = 0.35 if t > su else -0.1
			else:
				if t < su:
					weapon_ang = lerp(0.4, -1.8, t / max(0.01, su))
				else:
					var k2: float = clamp((t - su) / max(0.01, ac), 0.0, 1.0)
					weapon_ang = lerp(-1.8, 1.4, k2)
				arm_ang = weapon_ang
				lean = 0.1
	if lying:
		f.draw_set_transform(Vector2(0, -10), PI / 2.0 * -1.0, Vector2(f.facing, 1))
	var hip = Vector2(0, -B * 0.42 + bob)
	# 脚
	var l1 = hip + Vector2(sin(leg_swing) * B * 0.42, cos(leg_swing) * B * 0.42)
	var l2 = hip + Vector2(sin(-leg_swing) * B * 0.42, cos(-leg_swing) * B * 0.42)
	f.draw_line(hip + Vector2(-5, 0), l2 + Vector2(-5, 0), dark, 9.0)
	f.draw_line(hip + Vector2(5, 0), l1 + Vector2(5, 0), dark, 9.0)
	# 胴
	var torso_top = hip + Vector2(lean * 30.0, -B * 0.34)
	var tw = 30.0 if f.cid != "john" else 40.0
	var torso = PackedVector2Array([hip + Vector2(-tw / 2, 4), torso_top + Vector2(-tw / 2 - 2, 0), torso_top + Vector2(tw / 2 + 2, 0), hip + Vector2(tw / 2, 4)])
	UI.poly(f, torso, col)
	match f.cid:
		"ren":
			# 赤いマフラー
			var cape = _tint(Color(0.85, 0.1, 0.12), f, a)
			var flow = sin(f.anim_t * 8.0) * 4.0
			UI.poly(f, PackedVector2Array([torso_top + Vector2(-12, 2), torso_top + Vector2(12, 2), torso_top + Vector2(-26, 14 + flow), torso_top + Vector2(-34, 8 + flow)]), cape)
			if Game.flags.get("red_cape", false):
				UI.poly(f, PackedVector2Array([torso_top + Vector2(-10, 0), torso_top + Vector2(10, 0), hip + Vector2(-30 - flow, 30), hip + Vector2(-50 - flow * 2, 20)]), cape)
		"angie":
			UI.poly(f, PackedVector2Array([hip + Vector2(-tw / 2 - 6, 2), hip + Vector2(tw / 2 + 6, 2), hip + Vector2(tw / 2 + 14, 30), hip + Vector2(-tw / 2 - 14, 30)]), col.darkened(0.2))
		"sona":
			f.draw_rect(Rect2(hip + Vector2(-tw / 2, -4), Vector2(tw, 6)), _tint(Color(0.3, 0.22, 0.15), f, a))
		"jin":
			UI.poly(f, PackedVector2Array([hip + Vector2(-tw / 2 - 4, 2), hip + Vector2(tw / 2 + 4, 2), hip + Vector2(tw / 2 + 8, 26), hip + Vector2(-tw / 2 - 8, 26)]), acc.darkened(0.3))
		"john":
			f.draw_line(torso_top + Vector2(-tw / 2, 6), hip + Vector2(tw / 2, -2), _tint(Color(0.4, 0.28, 0.16), f, a), 7.0)
	# 頭
	var hc = torso_top + Vector2(lean * 10.0, -16)
	var hr = 15.0
	if f.cid == "angie":
		# 背中に流れる長い髪（頭より奥）
		var sway = sin(f.anim_t * 5.0) * 2.5
		UI.poly(f, PackedVector2Array([hc + Vector2(4, -hr), hc + Vector2(-hr - 4, -8), hc + Vector2(-hr - 9, 14), hc + Vector2(-hr - 8 + sway, 36), hc + Vector2(-hr - 2 + sway, 44), hc + Vector2(-hr + 2 + sway, 36), hc + Vector2(-4, 40), hc + Vector2(0, 20), hc + Vector2(6, 6)]), hair.darkened(0.15))
	f.draw_circle(hc, hr, skin)
	f.draw_circle(hc + Vector2(-2, -5), hr - 2, hair)
	f.draw_circle(hc + Vector2(5, 2), hr - 6, skin)
	f.draw_circle(hc + Vector2(8, 0), 2.2, dark)
	match f.cid:
		"angie":
			var hat = _tint(Color(0.35, 0.18, 0.45), f, a)
			UI.poly(f, PackedVector2Array([hc + Vector2(-24, -8), hc + Vector2(24, -8), hc + Vector2(10, -16), hc + Vector2(-10, -16)]), hat)
			UI.poly(f, PackedVector2Array([hc + Vector2(-10, -15), hc + Vector2(10, -15), hc + Vector2(-14, -44)]), hat)
		"sona":
			f.draw_rect(Rect2(hc + Vector2(-hr, -10), Vector2(hr * 2, 5)), _tint(Color(0.3, 0.25, 0.2), f, a))
			f.draw_circle(hc + Vector2(6, -8), 4.5, _tint(Color(0.4, 0.85, 0.9), f, a))
		"jin":
			f.draw_circle(hc + Vector2(-4, -hr - 2), 5.5, hair)
			f.draw_line(hc + Vector2(5, 0), hc + Vector2(11, 0), dark, 2.0)
		"john":
			f.draw_line(hc + Vector2(2, 8), hc + Vector2(12, 8), hair, 4.0)
	# 腕と武器
	var shoulder = torso_top + Vector2(4, 4)
	var hand = shoulder + Vector2(cos(arm_ang), sin(arm_ang)) * 26.0
	f.draw_line(shoulder, hand, skin.darkened(0.1), 7.0)
	_draw_weapon(f, d["weapon"], hand, weapon_ang, weapon_ext, a)
	if lying:
		f.draw_set_transform(Vector2.ZERO, 0.0, Vector2(f.facing, 1))
	# 攻撃の軌跡
	if f.state == "act" and not f.act.has("projectile") and d["weapon"] in ["sword", "katana", "fists", "rod"]:
		var su2: float = f.act.get("startup", 0.1)
		var ac2: float = f.act.get("active", 0.1)
		if f.act_t >= su2 and f.act_t <= su2 + ac2 + 0.05:
			var tc: Color = f.act.get("color", Color(1, 1, 1))
			var reach: float = f.act.get("reach", 70)
			var fx2: String = f.act.get("fx", "slash")
			var cy = -B * 0.55
			if fx2 in ["thrust", "punch", "iai"]:
				for i in range(3):
					var yy = cy + randf_range(-14, 14)
					f.draw_line(Vector2(10, yy), Vector2(f.body.x / 2 + reach, yy), Color(tc.r, tc.g, tc.b, 0.7 * a), 3.0)
			elif fx2 in ["quake", "mystic"]:
				pass
			else:
				var r0: float = f.body.x / 2 + reach * 0.6
				var st = -1.6 if fx2 != "rise" else 1.4
				var en = 1.3 if fx2 != "rise" else -1.6
				f.draw_arc(Vector2(0, cy), r0, min(st, en), max(st, en), 18, Color(tc.r, tc.g, tc.b, 0.8 * a), 7.0)
				f.draw_arc(Vector2(0, cy), r0 - 10, min(st, en), max(st, en), 18, Color(1, 1, 1, 0.5 * a), 3.0)


static func _draw_weapon(f: Fighter, w: String, hand: Vector2, ang: float, ext: float, a: float) -> void:
	var dir = Vector2(cos(ang), sin(ang))
	match w:
		"sword":
			var blade = _tint(Color(0.85, 0.88, 0.95), f, a)
			f.draw_line(hand - dir * 6, hand + dir * 52 * ext, blade, 6.0)
			f.draw_line(hand + dir.orthogonal() * 8, hand - dir.orthogonal() * 8, _tint(Color(0.8, 0.65, 0.3), f, a), 4.0)
		"katana":
			var blade2 = _tint(Color(0.92, 0.94, 1.0), f, a)
			f.draw_line(hand - dir * 10, hand + dir * 60 * ext, blade2, 4.0)
			f.draw_line(hand - dir * 10, hand, _tint(Color(0.2, 0.15, 0.3), f, a), 6.0)
		"rod":
			f.draw_line(hand - dir * 30, hand + dir * 34, _tint(Color(0.45, 0.3, 0.2), f, a), 5.0)
			f.draw_circle(hand + dir * 38, 7, _tint(Color(0.9, 0.5, 1.0), f, a))
		"gun":
			f.draw_line(hand, hand + dir * 30, _tint(Color(0.25, 0.25, 0.3), f, a), 8.0)
			f.draw_line(hand + Vector2(-2, 4), hand + Vector2(-2, 14), _tint(Color(0.3, 0.22, 0.15), f, a), 6.0)
			if f.state == "act" and f.act_t >= f.act.get("startup", 0.1) and f.act_t < f.act.get("startup", 0.1) + 0.06:
				f.draw_circle(hand + dir * 36, 9, _tint(Color(1, 0.9, 0.4), f, a))
		"fists":
			f.draw_circle(hand + dir * 4 * ext, 8, _tint(Color(0.85, 0.55, 0.3), f, a))
		"spear":
			f.draw_line(hand - dir * 30, hand + dir * 64 * ext, _tint(Color(0.5, 0.4, 0.3), f, a), 4.0)
			UI.poly(f, PackedVector2Array([hand + dir * 64 * ext, hand + dir * 52 * ext + dir.orthogonal() * 6, hand + dir * 82 * ext, hand + dir * 52 * ext - dir.orthogonal() * 6]), _tint(Color(0.85, 0.85, 0.9), f, a))
		"blades":
			f.draw_line(hand, hand + dir * 34 * ext, _tint(Color(0.9, 0.9, 0.95), f, a), 4.0)
			f.draw_line(hand + Vector2(-8, 4), hand + Vector2(-8, 4) + dir.rotated(0.6) * 30, _tint(Color(0.9, 0.9, 0.95), f, a), 4.0)


# ------------------------------------------------------------ 敵
static func _draw_enemy(f: Fighter, a: float) -> void:
	var d: Dictionary = f.data
	var col: Color = _tint(d["color"], f, a)
	var dark: Color = _tint(Color(d["color"]).darkened(0.45), f, a)
	var light: Color = _tint(Color(d["color"]).lightened(0.35), f, a)
	var eye: Color = _tint(Color(1.0, 0.95, 0.4), f, a)
	var W: float = f.body.x
	var H: float = f.body.y
	var t = f.anim_t
	var windup = f.state == "act" and f.act_t < f.act.get("startup", 0.0)
	var attacking = f.state == "act" and not windup
	if f.state == "dead":
		f.draw_set_transform(Vector2(0, 0), -0.4, Vector2(f.facing, 1))
	match d["shape"]:
		"slime":
			var squash = 1.0 + sin(t * 6.0) * 0.08
			if windup:
				squash = 0.75
			var pts = PackedVector2Array()
			for i in range(24):
				var ang = PI + PI * i / 23.0
				pts.append(Vector2(cos(ang) * W / 2 / squash, sin(ang) * H * squash))
			UI.poly(f, pts, col)
			f.draw_circle(Vector2(W * 0.12, -H * 0.55 * squash), 6, Color(1, 1, 1, a))
			f.draw_circle(Vector2(W * 0.14, -H * 0.55 * squash), 3, _tint(Color(0.1, 0.1, 0.1), f, a))
			f.draw_circle(Vector2(-W * 0.18, -H * 0.7 * squash), 5, Color(1, 1, 1, 0.5 * a))
		"bat":
			var flap = sin(t * 18.0) * 0.8
			var c = Vector2(0, -H / 2)
			UI.poly(f, PackedVector2Array([c, c + Vector2(-W * 0.9, -20 * flap - 6), c + Vector2(-W * 0.5, 10)]), dark)
			UI.poly(f, PackedVector2Array([c, c + Vector2(W * 0.9, -20 * flap - 6), c + Vector2(W * 0.5, 10)]), dark)
			f.draw_circle(c, H * 0.45, col)
			f.draw_circle(c + Vector2(6, -2), 3, eye)
		"wolf", "beast":
			var big = d["shape"] == "beast"
			var run = sin(t * (14.0 if f.state == "move" else 3.0)) * 6.0
			var bodyc = Vector2(0, -H * 0.55)
			_ellipse(f, bodyc, W * 0.42, H * 0.32, col)
			for lx in [-W * 0.28, W * 0.22]:
				f.draw_line(bodyc + Vector2(lx, H * 0.15), Vector2(lx + run * (1 if lx > 0 else -1), 0), dark, 8.0 if not big else 18.0)
			var headc = bodyc + Vector2(W * 0.42, -H * 0.18)
			f.draw_circle(headc, H * 0.24, col)
			UI.poly(f, PackedVector2Array([headc + Vector2(H * 0.1, -4), headc + Vector2(H * 0.42, 4), headc + Vector2(H * 0.1, H * 0.14)]), light)
			UI.poly(f, PackedVector2Array([headc + Vector2(-H * 0.12, -H * 0.16), headc + Vector2(-H * 0.02, -H * 0.36), headc + Vector2(H * 0.06, -H * 0.16)]), dark)
			f.draw_circle(headc + Vector2(H * 0.08, -H * 0.04), 3 if not big else 7, Color(1, 0.3, 0.2, a) if windup or attacking else eye)
			f.draw_line(bodyc + Vector2(-W * 0.42, -4), bodyc + Vector2(-W * 0.62, -H * 0.2 + run), col, 6.0 if not big else 14.0)
			if big:
				for i in range(4):
					f.draw_line(bodyc + Vector2(-W * 0.3 + i * 22, -H * 0.3), bodyc + Vector2(-W * 0.34 + i * 22, -H * 0.5), dark, 6.0)
		"golem":
			var sway = sin(t * 2.0) * 2.0
			f.draw_rect(Rect2(-W * 0.36, -H * 0.4, W * 0.24, H * 0.4), dark)
			f.draw_rect(Rect2(W * 0.12, -H * 0.4, W * 0.24, H * 0.4), dark)
			f.draw_rect(Rect2(-W * 0.5, -H * 0.85 + sway, W, H * 0.5), col)
			f.draw_rect(Rect2(-W * 0.22, -H + sway, W * 0.44, H * 0.2), light)
			f.draw_circle(Vector2(W * 0.08, -H * 0.9 + sway), 5, Color(1, 0.3, 0.2, a) if windup else eye)
			var arm = -0.4 if windup else (1.2 if attacking else 0.4)
			var sh = Vector2(W * 0.45, -H * 0.75 + sway)
			f.draw_line(sh, sh + Vector2(cos(arm), sin(arm)) * H * 0.45, col, W * 0.22)
			f.draw_circle(sh + Vector2(cos(arm), sin(arm)) * H * 0.5, W * 0.16, dark)
			for i in range(3):
				f.draw_circle(Vector2(-W * 0.3 + i * W * 0.25, -H * 0.6 + sway), 4, _tint(Color(0.4, 0.7, 0.4), f, a))
		"wisp":
			var c2 = Vector2(0, -H / 2 + sin(t * 3.0) * 6.0)
			for i in range(4):
				f.draw_circle(c2 + Vector2(-i * 6, i * 5), W * 0.5 - i * 4, Color(col.r, col.g, col.b, (0.25 - i * 0.05) * a))
			f.draw_circle(c2, W * 0.35, light)
			f.draw_circle(c2 + Vector2(5, -2), 3, _tint(Color(0.1, 0.1, 0.3), f, a))
		"ikei":
			var c3 = Vector2(0, -H * 0.55)
			_ellipse(f, c3, W * 0.45, H * 0.45, col)
			for i in range(4):
				var ph = t * 4.0 + i
				var base = c3 + Vector2(-W * 0.3 + i * W * 0.2, H * 0.35)
				f.draw_line(base, base + Vector2(sin(ph) * 8, H * 0.2), dark, 6.0)
			var reach = 0.0
			if attacking:
				reach = 60.0
			f.draw_line(c3 + Vector2(W * 0.3, 0), c3 + Vector2(W * 0.6 + reach, sin(t * 6.0) * 10), col, 8.0)
			f.draw_circle(c3 + Vector2(W * 0.1, -H * 0.15), 8, Color(1, 1, 1, a))
			f.draw_circle(c3 + Vector2(W * 0.12, -H * 0.15), 4, _tint(Color(0.2, 0, 0.3), f, a))
		"oni":
			var c4 = Vector2(0, -H * 0.5)
			f.draw_line(Vector2(-W * 0.18, 0), c4 + Vector2(-W * 0.18, H * 0.1), dark, W * 0.2)
			f.draw_line(Vector2(W * 0.18, 0), c4 + Vector2(W * 0.18, H * 0.1), dark, W * 0.2)
			_ellipse(f, c4, W * 0.42, H * 0.3, col)
			var hcen = c4 + Vector2(0, -H * 0.36)
			f.draw_circle(hcen, W * 0.3, col)
			UI.poly(f, PackedVector2Array([hcen + Vector2(-W * 0.2, -W * 0.2), hcen + Vector2(-W * 0.12, -W * 0.5), hcen + Vector2(-W * 0.04, -W * 0.24)]), _tint(Color(0.95, 0.9, 0.7), f, a))
			UI.poly(f, PackedVector2Array([hcen + Vector2(W * 0.2, -W * 0.2), hcen + Vector2(W * 0.12, -W * 0.5), hcen + Vector2(W * 0.04, -W * 0.24)]), _tint(Color(0.95, 0.9, 0.7), f, a))
			f.draw_circle(hcen + Vector2(W * 0.12, -2), 4, eye)
			var club = -1.6 if windup else (0.9 if attacking else -0.3)
			var hand = c4 + Vector2(W * 0.4, -H * 0.1)
			var cd = Vector2(cos(club), sin(club))
			f.draw_line(hand, hand + cd * H * 0.55, _tint(Color(0.35, 0.3, 0.3), f, a), W * 0.16)
		"book":
			var c5 = Vector2(0, -H / 2 + sin(t * 4.0) * 5)
			var op = 0.5 + sin(t * 6.0) * 0.3
			UI.poly(f, PackedVector2Array([c5, c5 + Vector2(-W * 0.6, -H * op), c5 + Vector2(-W * 0.6, H * 0.4), c5 + Vector2(0, H * 0.5)]), col)
			UI.poly(f, PackedVector2Array([c5, c5 + Vector2(W * 0.6, -H * op), c5 + Vector2(W * 0.6, H * 0.4), c5 + Vector2(0, H * 0.5)]), light)
			f.draw_circle(c5 + Vector2(W * 0.25, 0), 4, _tint(Color(0.9, 0.2, 0.3), f, a))
		"gearbot":
			var c6 = Vector2(0, -H / 2)
			var rot = t * (12.0 if attacking else 2.0)
			for i in range(8):
				var ang = rot + TAU * i / 8.0
				f.draw_rect(Rect2(c6 + Vector2(cos(ang), sin(ang)) * W * 0.46 - Vector2(6, 6), Vector2(12, 12)), dark)
			f.draw_circle(c6, W * 0.42, col)
			f.draw_circle(c6, W * 0.18, dark)
			f.draw_circle(c6 + Vector2(W * 0.1, -4), 5, Color(1, 0.3, 0.2, a))
		"drone":
			var c7 = Vector2(0, -H / 2 + sin(t * 5.0) * 4)
			f.draw_rect(Rect2(c7 - Vector2(W * 0.4, H * 0.3), Vector2(W * 0.8, H * 0.6)), col)
			f.draw_line(c7 + Vector2(-W * 0.6, -H * 0.5), c7 + Vector2(-W * 0.2, -H * 0.5), dark, 3)
			f.draw_line(c7 + Vector2(W * 0.2, -H * 0.5), c7 + Vector2(W * 0.6, -H * 0.5), dark, 3)
			f.draw_line(c7 + Vector2(-W * 0.4 + cos(t * 40) * 14, -H * 0.55), c7 + Vector2(-W * 0.4 - cos(t * 40) * 14, -H * 0.55), light, 2)
			f.draw_line(c7 + Vector2(W * 0.4 + cos(t * 40) * 14, -H * 0.55), c7 + Vector2(W * 0.4 - cos(t * 40) * 14, -H * 0.55), light, 2)
			f.draw_circle(c7 + Vector2(W * 0.2, 0), 5, Color(1, 0.2, 0.2, a) if windup else _tint(Color(0.3, 1, 0.9), f, a))
		"siren":
			var c8 = Vector2(0, -H * 0.55 + sin(t * 2.0) * 8)
			var tail = PackedVector2Array([c8 + Vector2(-W * 0.25, 0), c8 + Vector2(W * 0.25, 0), c8 + Vector2(W * 0.1 + sin(t * 3) * 10, H * 0.5), c8 + Vector2(-W * 0.4 + sin(t * 3) * 14, H * 0.55)])
			UI.poly(f, tail, col)
			UI.poly(f, PackedVector2Array([c8 + Vector2(-W * 0.2, 0), c8 + Vector2(W * 0.2, 0), c8 + Vector2(W * 0.15, -H * 0.35), c8 + Vector2(-W * 0.15, -H * 0.35)]), light)
			f.draw_circle(c8 + Vector2(0, -H * 0.45), W * 0.2, _tint(Color(0.9, 0.95, 1.0), f, a))
			for i in range(5):
				f.draw_line(c8 + Vector2(-W * 0.1, -H * 0.5), c8 + Vector2(-W * 0.45 - i * 4, -H * 0.2 + i * 14 + sin(t * 2 + i) * 6), _tint(Color(0.4, 0.7, 0.95), f, a), 5.0)
			for i in range(3):
				var ph = fmod(t * 0.8 + i * 0.33, 1.0)
				f.draw_string(UI.FONT, c8 + Vector2(W * 0.3 + ph * 40, -H * 0.5 - ph * 60), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.7, 0.95, 1.0, (1.0 - ph) * a))
		"humanoid":
			_draw_humanoid_enemy(f, a, col, dark, light, windup, attacking)
		_:
			f.draw_rect(Rect2(-W / 2, -H, W, H), col)
	if f.state == "dead":
		f.draw_set_transform(Vector2.ZERO, 0.0, Vector2(f.facing, 1))


static func _draw_humanoid_enemy(f: Fighter, a: float, col: Color, dark: Color, light: Color, windup: bool, attacking: bool) -> void:
	var d: Dictionary = f.data
	var H: float = f.body.y
	var t = f.anim_t
	var skin = _tint(Color(0.95, 0.82, 0.7), f, a)
	var leg = sin(t * 12.0) * 0.5 if f.state == "move" else 0.0
	var hip = Vector2(0, -H * 0.42)
	f.draw_line(hip + Vector2(-5, 0), hip + Vector2(-5 + sin(leg) * H * 0.42, H * 0.42), dark, 9.0)
	f.draw_line(hip + Vector2(5, 0), hip + Vector2(5 - sin(leg) * H * 0.42, H * 0.42), dark, 9.0)
	var top = hip + Vector2(0, -H * 0.36)
	UI.poly(f, PackedVector2Array([hip + Vector2(-16, 4), top + Vector2(-18, 0), top + Vector2(18, 0), hip + Vector2(16, 4)]), col)
	if d.get("coat", false):
		UI.poly(f, PackedVector2Array([top + Vector2(-18, 0), top + Vector2(-4, 0), hip + Vector2(-10, 40), hip + Vector2(-26, 36)]), _tint(Color(0.15, 0.15, 0.15), f, a))
	if d["weapon"] == "rod":
		UI.poly(f, PackedVector2Array([hip + Vector2(-18, 0), hip + Vector2(18, 0), hip + Vector2(24, H * 0.4), hip + Vector2(-24, H * 0.4)]), col.darkened(0.2))
	var hc = top + Vector2(0, -16)
	f.draw_circle(hc, 15, skin)
	var hair = _tint(DB.Characters.DATA.get(_officer_id(f.cid), {}).get("hair", Color(0.3, 0.3, 0.3)), f, a)
	if f.cid in ["soldier", "gunner", "mage_soldier"]:
		f.draw_circle(hc + Vector2(-1, -4), 15, _tint(Color(0.55, 0.58, 0.66), f, a))
		f.draw_rect(Rect2(hc + Vector2(-4, -2), Vector2(20, 6)), _tint(Color(0.15, 0.15, 0.2), f, a))
	else:
		f.draw_circle(hc + Vector2(-2, -5), 13, hair)
		f.draw_circle(hc + Vector2(5, 2), 9, skin)
		f.draw_circle(hc + Vector2(8, 0), 2.2, _tint(Color(0.15, 0.1, 0.1), f, a))
	if d.get("mask", false):
		UI.poly(f, PackedVector2Array([hc + Vector2(-6, 4), hc + Vector2(15, 2), hc + Vector2(12, 14), hc + Vector2(-2, 14)]), _tint(Color(0.97, 0.97, 0.98), f, a))
	if d.get("crown", false):
		UI.poly(f, PackedVector2Array([hc + Vector2(-12, -12), hc + Vector2(-14, -26), hc + Vector2(-6, -18), hc + Vector2(0, -28), hc + Vector2(6, -18), hc + Vector2(14, -26), hc + Vector2(12, -12)]), _tint(Color(1, 0.85, 0.2), f, a))
		var cape = _tint(Color(0.6, 0.1, 0.2), f, a)
		UI.poly(f, PackedVector2Array([top + Vector2(-16, 0), top + Vector2(-4, 0), hip + Vector2(-24 + sin(t * 3) * 4, 46), hip + Vector2(-40 + sin(t * 3) * 6, 40)]), cape)
	var ang = 0.5
	if windup:
		ang = -1.6
	elif attacking:
		ang = lerp(-1.6, 1.2, clamp((f.act_t - f.act.get("startup", 0.0)) / max(0.01, f.act.get("active", 0.1)), 0.0, 1.0))
	if d["weapon"] in ["gun", "rod"]:
		ang = 0.0 if (windup or attacking) else 0.5
	var sh = top + Vector2(4, 4)
	var hand = sh + Vector2(cos(ang), sin(ang)) * 26
	f.draw_line(sh, hand, skin, 7.0)
	var wpn: String = d["weapon"]
	if wpn == "rod" and (windup or attacking):
		f.draw_circle(hand + Vector2(40, 0), 10 + sin(t * 20) * 3, _tint(Color(0.8, 0.4, 1.0, 0.7), f, a))
	_draw_weapon(f, wpn, hand, ang, 1.0, a)


static func _officer_id(eid: String) -> String:
	match eid:
		"boss_nene":
			return "nene"
		"boss_val":
			return "val"
		"boss_zone":
			return "zone"
		"boss_shasta":
			return "shasta"
	return "soldier"
