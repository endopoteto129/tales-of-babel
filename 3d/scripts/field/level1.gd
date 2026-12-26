# 第1層「塔の草原」のレベルデザイン：南の入口から北の巨獣の寝床まで、曲がりくねった谷の一本道。
# 道の外は木と岩の茂る斜面がせり上がって通れない。脇道は行き止まりで、奥に宝箱と見張りの敵。
# 広場（チュートリアル・焚き火・寝床）で道が開け、細い所と広い所の緩急をつける。
class_name Level1
extends RefCounted

# 本道（南→北）。橋は (-4, -20) あたりの川の上
const MAIN := [
	Vector2(0, 47), Vector2(-6, 39), Vector2(-5, 30), Vector2(1, 22), Vector2(6, 14),
	Vector2(2, 6), Vector2(-8, 1), Vector2(-12, -6), Vector2(-6, -12), Vector2(-4, -20),
	Vector2(-4, -26), Vector2(-11, -31), Vector2(-11, -37),
]
# 橋を渡ってすぐ巨獣が見えないよう、道は木の茂る岩山を回り込んでから寝床へ開ける
const OUTCROP := [Vector2(-6.0, -33.5), 4.0]
# 脇道（最初の点は本道の点と同じ）
const BRANCHES := [
	# 東の行き止まり：ゴーレムが宝箱の前をふさぐ
	[Vector2(1, 22), Vector2(10, 25), Vector2(20, 27), Vector2(29, 26), Vector2(35, 29)],
	# 高台へ：坂を上がると宝箱と見晴らし（蝙蝠が坂の下で待ち伏せ）
	[Vector2(6, 14), Vector2(9, 8), Vector2(12, 5), Vector2(22, 5), Vector2(27, 4), Vector2(29.5, 1.5)],
	# 西の行き止まり：狼の群れの奥に宝箱
	[Vector2(-12, -6), Vector2(-20, -9), Vector2(-28, -6), Vector2(-34, 0), Vector2(-37, 5)],
]
# 広場：[中心, 半径]
const GLADES := [
	[Vector2(0, 45), 7.0],      # 入口
	[Vector2(-5, 30), 9.5],     # チュートリアル1
	[Vector2(6, 14), 8.0],      # 焚き火
	[Vector2(-8, 1), 9.5],      # チュートリアル2
	[Vector2(35, 29), 6.0],     # 東の宝箱
	[Vector2(-37, 5), 6.5],     # 西の宝箱
	[Vector2(-10, -42), 9.0],    # 巨獣の寝床（岩山の陰）
	[Vector2(-4, -20), 3.0],    # 橋のたもと（川の両岸）
]

static var _segs: Array = []   # [a, b, 幅の倍率] の線分の一覧
# 本道は広く、行き止まりの脇道は狭く：遠目にも「こっちが本筋」と読めるように（高台への坂は据え置き）
const MAIN_W := 1.2
const BRANCH_W := [0.85, 1.0, 0.85]

static func _build() -> void:
	if not _segs.is_empty():
		return
	for i in MAIN.size() - 1:
		_segs.append([MAIN[i], MAIN[i + 1], MAIN_W])
	for b in BRANCHES.size():
		var line: Array = BRANCHES[b]
		for i in line.size() - 1:
			_segs.append([line[i], line[i + 1], BRANCH_W[b]])

# 道の中心線の上で、p にいちばん近い点（自動テストで道の外へはみ出したときの戻り先）
static func nearest_center(p: Vector2) -> Vector2:
	_build()
	var best := p
	var bd := 1e9
	for s in _segs:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1] - a
		var t: float = clamp((p - a).dot(ab) / max(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q := a + ab * t
		if p.distance_to(q) < bd:
			bd = p.distance_to(q); best = q
	return best

static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t: float = clamp((p - a).dot(ab) / max(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

# 道の半幅：場所ごとに 3.2〜5.2m でゆらぐ（まっすぐな通路にしない）
static func _hw(p: Vector2) -> float:
	return 4.2 + sin(p.x * 0.21 + p.y * 0.13) * 0.7 + sin(p.y * 0.37 - p.x * 0.11) * 0.4

# 歩ける範囲の外へどれだけ出ているか（負なら中）
static func outside(x: float, z: float) -> float:
	_build()
	var p := Vector2(x, z)
	var d := 1e9
	for s in _segs:
		d = min(d, _seg_d(p, s[0], s[1]) - _hw(p) * float(s[2]))
	for g in GLADES:
		# 広場の縁もゆらがせる
		var ang := atan2(p.y - g[0].y, p.x - g[0].x)
		var wob := sin(ang * 4.0 + g[1]) * 0.9 + sin(ang * 7.0) * 0.4
		d = min(d, p.distance_to(g[0]) - (float(g[1]) + wob))
	# 高台の上
	d = min(d, p.distance_to(Terrain.HILL) - Terrain.HILL_R + 0.5)
	# 寝床手前の岩山は通れない
	d = max(d, float(OUTCROP[1]) - p.distance_to(OUTCROP[0]))
	return d

# outside() は重いので、0.5m 格子に一度だけ計算して補間で引く
const G_HALF := 56.0
const G_STEP := 0.5
static var _grid := PackedFloat32Array()
static var _tgrid := PackedFloat32Array()
static var _gn := 0

# 踏み固められた道の筋：本道は濃く、脇道は薄く、広場の中ほどは土がのぞく
static func _trail_raw(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var wob := sin(x * 0.53 + z * 0.29) * 0.35
	var v := 0.0
	for i in MAIN.size() - 1:
		v = max(v, 1.0 - smoothstep(0.7, 2.1, _seg_d(p, MAIN[i], MAIN[i + 1]) + wob))
	for line in BRANCHES:
		for i in line.size() - 1:
			v = max(v, 0.65 * (1.0 - smoothstep(0.4, 1.4, _seg_d(p, line[i], line[i + 1]) + wob)))
	for g in GLADES:
		v = max(v, 0.55 * (1.0 - smoothstep(float(g[1]) * 0.15, float(g[1]) * 0.55, p.distance_to(g[0]) + wob * 2.0)))
	return v

static func _make_grid() -> void:
	_gn = int(G_HALF * 2.0 / G_STEP) + 1
	_grid.resize(_gn * _gn)
	_tgrid.resize(_gn * _gn)
	for j in _gn:
		for i in _gn:
			var x := -G_HALF + i * G_STEP
			var z := -G_HALF + j * G_STEP
			_grid[j * _gn + i] = outside(x, z)
			_tgrid[j * _gn + i] = _trail_raw(x, z) if _grid[j * _gn + i] < 2.0 else 0.0

static func _sample(g: PackedFloat32Array, x: float, z: float) -> float:
	if _grid.is_empty():
		_make_grid()
	var fx: float = clamp((x + G_HALF) / G_STEP, 0.0, _gn - 1.001)
	var fz: float = clamp((z + G_HALF) / G_STEP, 0.0, _gn - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a: float = lerp(g[j * _gn + i], g[j * _gn + i + 1], u)
	var b: float = lerp(g[(j + 1) * _gn + i], g[(j + 1) * _gn + i + 1], u)
	return lerp(a, b, v)

static func trail(x: float, z: float) -> float:
	return _sample(_tgrid, x, z)

# 地面のシェーダーに渡す道のマスク（±56m を 1 画素 0.5m）
static func trail_texture() -> Texture2D:
	if _grid.is_empty():
		_make_grid()
	var img := Image.create(_gn, _gn, false, Image.FORMAT_L8)
	for j in _gn:
		for i in _gn:
			var v: float = _tgrid[j * _gn + i]
			img.set_pixel(i, j, Color(v, v, v))
	return ImageTexture.create_from_image(img)

static func off(x: float, z: float) -> float:
	return _sample(_grid, x, z)

static func _seg_view(p: Vector2) -> float:
	# 高台から寝床へ向かう見通し（ここは低い草地にして、木も減らす）
	return min(_seg_d(p, Terrain.HILL, Vector2(-10, -42)), _seg_d(p, Terrain.HILL, Vector2(16, -34)))

# 道の外の斜面の高さ。見晴らしの先は低く、外周（±54m の地面の端）では 0 に戻す
static func rise(x: float, z: float) -> float:
	var o := off(x, z)
	if o <= 0.2:
		return 0.0
	var p := Vector2(x, z)
	var tall := 5.6 + 1.6 * sin(x * 0.17 + 1.3) * cos(z * 0.13) + 0.8 * sin(x * 0.41 - z * 0.33)
	tall *= lerp(0.3, 1.0, smoothstep(5.0, 13.0, _seg_view(p)))
	var dz: float = abs(z - Terrain.river_c(x))
	var river_k := smoothstep(Terrain.RIVER_HALF - 0.3, Terrain.RIVER_HALF + 2.5, dz)
	var edge := 1.0 - smoothstep(47.0, 53.0, max(abs(x), abs(z)))
	# 縁はなだらかな土手、その奥で急にせり上がる（2段の起伏）
	var prof := 0.35 * smoothstep(0.2, 2.2, o) + 0.65 * smoothstep(2.0, 7.5, o)
	return tall * prof * river_k * edge

static func view_open(x: float, z: float) -> bool:
	return _seg_view(Vector2(x, z)) < 9.0

# 自動テスト用：道の点をつないだ網で、いまの場所から目的地への経由点を返す
static func route(from: Vector2, to: Vector2) -> Array:
	_build()
	var nodes: Array = []
	var edges := {}
	for line in [MAIN] + BRANCHES:
		var prev := -1
		for v in line:
			var id := -1
			for i in nodes.size():
				if (nodes[i] as Vector2).distance_to(v) < 0.1:
					id = i
			if id < 0:
				id = nodes.size()
				nodes.append(v)
				edges[id] = []
			if prev >= 0:
				edges[prev].append(id)
				edges[id].append(prev)
			prev = id
	var near := func(p: Vector2) -> int:
		var best := 0
		for i in nodes.size():
			if p.distance_to(nodes[i]) < p.distance_to(nodes[best]):
				best = i
		return best
	var s: int = near.call(from)
	var g: int = near.call(to)
	var back := {s: -1}
	var q := [s]
	while not q.is_empty():
		var c: int = q.pop_front()
		if c == g:
			break
		for n in edges[c]:
			if not back.has(n):
				back[n] = c
				q.append(n)
	var path: Array = []
	var c2 := g
	while c2 != -1 and back.has(c2):
		path.push_front(nodes[c2])
		c2 = back[c2]
	path.append(to)
	return path
