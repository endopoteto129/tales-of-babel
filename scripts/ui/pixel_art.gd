# ドット絵素材の差し替え口。res://assets/pixel/ に画像があればそれを使い、なければ図形で描く。
# 画像は基本「1ドット＝画面の4ピクセル」（320×180 相当）。マップ用は2倍の細かさの HD 版も置ける（fit_k）。
class_name PixelArt
extends RefCounted

const SCALE := 4.0
const ROOT := "res://assets/pixel/"

static var _cache := {}


# 画像のまわりに 1 ドットの縁取りだけを描いた画像（マップで自分のキャラを見つけやすくする）。
# 各コマの中で作るので、隣のコマにはみ出さない。
static func outline(rel: String, cols: int, rows: int, col: Color) -> Texture2D:
	var key := "%s#ol" % rel
	if _cache.has(key):
		return _cache[key]
	var src: Texture2D = tex(rel)
	if src == null:
		return null
	var img := src.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var cw := w / cols
	var chh := h / rows
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.5:
				continue
			var hit := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h or nx / cw != x / cw or ny / chh != y / chh:
					continue
				if img.get_pixel(nx, ny).a > 0.5:
					hit = true
					break
			if hit:
				out.set_pixel(x, y, col)
	var t := ImageTexture.create_from_image(out)
	_cache[key] = t
	return t


# 相対パス（例 "field/chara_ren.png"）の画像。なければ null
static func tex(rel: String) -> Texture2D:
	if _cache.has(rel):
		return _cache[rel]
	var t: Texture2D = null
	var p := ROOT + rel
	if ResourceLoader.exists(p):
		t = load(p)
	_cache[rel] = t
	return t


static func has(rel: String) -> bool:
	return tex(rel) != null


# シート（cols×rows の等分割）の1コマを描く。anchor は「コマの下端中央」が来る位置
static func draw_cell(ci: CanvasItem, t: Texture2D, cols: int, rows: int, col: int, row: int, anchor: Vector2,
		flip: bool = false, mod: Color = Color.WHITE, k: float = SCALE) -> void:
	var cw: float = t.get_width() / float(cols)
	var ch: float = t.get_height() / float(rows)
	var src = Rect2(cw * (col % cols), ch * (row % rows), cw, ch)
	var size = Vector2(cw, ch) * k
	var dst = Rect2(anchor - Vector2(size.x / 2.0, size.y), size)
	if flip:
		ci.draw_set_transform(Vector2(anchor.x * 2.0, 0), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect_region(t, dst, src, mod)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		ci.draw_texture_rect_region(t, dst, src, mod)


# 正方形のコマを横に並べたシート（コマ数は 高さ から自動）の1コマ。中心に描く
static func draw_strip(ci: CanvasItem, t: Texture2D, frame: int, center: Vector2, mod: Color = Color.WHITE, k: float = SCALE, flip: bool = false) -> void:
	var n: int = max(1, int(t.get_width() / t.get_height()))
	var s: float = t.get_height()
	var src = Rect2(s * (frame % n), 0, s, s)
	var size = Vector2(s, s) * k
	var dst = Rect2(center - size / 2.0, size)
	if flip:
		ci.draw_set_transform(Vector2(center.x * 2.0, 0), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect_region(t, dst, src, mod)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		ci.draw_texture_rect_region(t, dst, src, mod)


# 高精細版（HD）への対応：1コマの高さが base_h の何倍かで、画面に出す倍率を決める。
# 例：マップを歩くキャラは基準が 16×24。32×48 で描かれた HD 版なら倍率 2（画面上の大きさは同じで、細かさが2倍）
static func fit_k(frame_h: float, base_h: float) -> float:
	return SCALE * base_h / max(1.0, frame_h)


static func strip_frames(t: Texture2D) -> int:
	return max(1, int(t.get_width() / t.get_height()))


# ---- ドットのエフェクト（assets/pixel/fx/<name>.png、正方形のコマを横に並べた帯）----
# 拡大は常に SCALE（4倍）。引き伸ばしも半透明のフェードもしない（消え方はコマで描く）。
static func fx(name: String) -> Texture2D:
	return tex("fx/%s.png" % name)


# k は 0..1 の進み具合。最後のコマで止まる
static func fx_frame(t: Texture2D, k: float) -> int:
	var n := strip_frames(t)
	return clampi(int(k * n), 0, n - 1)


static func draw_fx(ci: CanvasItem, name: String, k: float, center: Vector2, mod: Color = Color.WHITE, flip: bool = false) -> bool:
	var t := fx(name)
	if t == null:
		return false
	draw_strip(ci, t, fx_frame(t, k), _snap(center), mod, SCALE, flip)
	return true


# 帯の1コマを横に並べて敷く（地面を走る範囲・光線など）。y は中心
static func tile_x(ci: CanvasItem, t: Texture2D, frame: int, x0: float, x1: float, y: float, mod: Color = Color.WHITE) -> void:
	var s: float = t.get_height()
	var n := strip_frames(t)
	var src := Rect2(s * (frame % n), 0, s, s)
	var w := s * SCALE
	var a := minf(x0, x1)
	var b := maxf(x0, x1)
	var x := a
	while x < b - 0.5:
		var cw := minf(w, b - x)
		ci.draw_texture_rect_region(t, Rect2(_snap(Vector2(x, y - w / 2.0)), Vector2(cw, w)), Rect2(src.position, Vector2(cw / SCALE, s)), mod)
		x += w


# 縦に並べて敷く（柱・光の柱）。x は中心、y0 が上
static func tile_y(ci: CanvasItem, t: Texture2D, frame: int, x: float, y0: float, y1: float, mod: Color = Color.WHITE) -> void:
	var s: float = t.get_height()
	var n := strip_frames(t)
	var src := Rect2(s * (frame % n), 0, s, s)
	var w := s * SCALE
	var a := minf(y0, y1)
	var b := maxf(y0, y1)
	var y := a
	while y < b - 0.5:
		var chh := minf(w, b - y)
		ci.draw_texture_rect_region(t, Rect2(_snap(Vector2(x - w / 2.0, y)), Vector2(w, chh)), Rect2(src.position, Vector2(s, chh / SCALE)), mod)
		y += w


static func _snap(v: Vector2) -> Vector2:
	return (v / SCALE).round() * SCALE


# 模様の帯を床に敷く：高さ4px（1ドット）の行を、画面に固定した模様で並べる（予告の斜線・満ちる部分など）
static func pattern_row(ci: CanvasItem, t: Texture2D, frame: int, x0: float, x1: float, y: float, mod: Color = Color.WHITE) -> void:
	var s: int = int(t.get_height())
	var n := strip_frames(t)
	var fx0: float = s * (frame % n)
	var yy: float = round(y / SCALE) * SCALE
	var row: int = posmod(int(yy / SCALE), s)
	var x: float = round(minf(x0, x1) / SCALE) * SCALE
	var xe: float = round(maxf(x0, x1) / SCALE) * SCALE
	while x < xe:
		var col: int = posmod(int(x / SCALE), s)
		var run: float = minf(float(s - col) * SCALE, xe - x)
		ci.draw_texture_rect_region(t, Rect2(x, yy, run, SCALE), Rect2(fx0 + col, row, run / SCALE, 1), mod)
		x += run


static func pattern_rect(ci: CanvasItem, t: Texture2D, frame: int, r: Rect2, mod: Color = Color.WHITE) -> void:
	var y: float = round(r.position.y / SCALE) * SCALE
	while y < r.end.y:
		pattern_row(ci, t, frame, r.position.x, r.end.x, y, mod)
		y += SCALE


# 楕円（中心 c、半径 rx, ry）を模様で埋める。hole>0 ならその割合の内側は空ける（ドーナツ）
static func pattern_ellipse(ci: CanvasItem, t: Texture2D, frame: int, c: Vector2, rx: float, ry: float, mod: Color = Color.WHITE, hole: float = 0.0) -> void:
	if rx < 1.0 or ry < 1.0:
		return
	var y: float = round((c.y - ry) / SCALE) * SCALE
	while y < c.y + ry:
		var v: float = (y + SCALE * 0.5 - c.y) / ry
		if absf(v) < 1.0:
			var hw: float = rx * sqrt(1.0 - v * v)
			var iw: float = 0.0
			if hole > 0.0 and absf(v) < hole:
				iw = rx * hole * sqrt(1.0 - pow(v / hole, 2.0))
			if iw <= 0.0:
				pattern_row(ci, t, frame, c.x - hw, c.x + hw, y, mod)
			else:
				pattern_row(ci, t, frame, c.x - hw, c.x - iw, y, mod)
				pattern_row(ci, t, frame, c.x + iw, c.x + hw, y, mod)
		y += SCALE


# 1行目（立ち）のコマで、絵のいちばん上が足元から何ドット上か（HPバーなどを頭の上に置くため）
static func stand_height(t: Texture2D, cols: int, rows: int) -> float:
	var key := "%d#sh" % t.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	var cw: int = t.get_width() / cols
	var ch: int = t.get_height() / rows
	var top: int = ch
	for y in range(ch):
		var hit := false
		for x in range(cw * cols):
			if img.get_pixel(x, y).a > 0.5:
				hit = true
				break
		if hit:
			top = y
			break
	var h: float = float(ch - top)
	_cache[key] = h
	return h


# 一色の白い影絵（当たった瞬間の白い光。中間色を出さない）
static func silhouette(t: Texture2D) -> Texture2D:
	var key := "%d#white" % t.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	for i in range(0, data.size(), 4):
		if data[i + 3] > 0:
			data[i] = 255
			data[i + 1] = 255
			data[i + 2] = 255
			data[i + 3] = 255
	var out := ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data))
	_cache[key] = out
	return out
