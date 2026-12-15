# オーバーリミッツ中の「空気の変わった」背景。背景の上・キャラの下に描く。
# 藍の空間に金の光の流れ、足もとの大きな魔法陣、昇る光の粒。assets/ui/ovl_bg.png があれば、それを流して重ねる
extends Node2D

var battle: Node
var k := 0.0      # 0〜1：出入りのフェード
var t := 0.0
var art: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists("res://assets/ui/ovl_bg.png"):
		art = load("res://assets/ui/ovl_bg.png")


func _process(delta: float) -> void:
	var want: float = 1.0 if battle.ovl_t > 0.0 else 0.0
	k = move_toward(k, want, delta * (4.0 if want > k else 2.0))
	t += delta
	visible = k > 0.0
	if battle.bg:
		battle.bg.modulate = Color(1, 1, 1).lerp(Color(0.35, 0.32, 0.5), k)
	if visible:
		queue_redraw()


func _draw() -> void:
	var a := k
	# 空間の色：藍の地に、中央から金の光
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.04, 0.16, 0.72 * a))
	for i in range(10):
		var r := 700.0 - i * 60.0
		draw_circle(Vector2(640, 420), r, Color(1.0, 0.78, 0.35, 0.018 * a))
	if art:
		# ドット版：4倍でくっきり、4pxずつ横に流す（線や粒はコードで足さない）
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var off: float = floor(fmod(t * 60.0, 1280.0) / 4.0) * 4.0
		draw_texture_rect(art, Rect2(-off, 0, 1280, 720), false, Color(1, 1, 1, a))
		draw_texture_rect(art, Rect2(1280 - off, 0, 1280, 720), false, Color(1, 1, 1, a))
		return
	# 斜めに流れる光の帯
	for i in range(16):
		var y0: float = fmod(i * 97.0 + t * (180.0 + (i % 4) * 70.0), 1100.0) - 200.0
		var x0: float = fmod(i * 173.0, 1280.0)
		var ln: float = 260.0 + (i % 5) * 80.0
		var c := Color(1.0, 0.85, 0.45, (0.07 + (i % 3) * 0.03) * a)
		draw_line(Vector2(x0, y0 + ln * 0.35), Vector2(x0 + ln, y0), c, 2.0 + (i % 3))
	# 足もとの魔法陣（ゆっくり回る）
	var gy: float = 560.0
	if battle.player and is_instance_valid(battle.player):
		gy = battle.GROUND_Y + battle.world.position.y
	var cx := 640.0
	for ring in [[420.0, 0.3], [330.0, -0.45], [240.0, 0.6]]:
		var rr: float = ring[0]
		var pts := PackedVector2Array()
		for j in range(65):
			var ang: float = TAU * j / 64.0
			pts.append(Vector2(cx + cos(ang) * rr, gy + sin(ang) * rr * 0.2))
		draw_polyline(pts, Color(1.0, 0.82, 0.4, 0.35 * a), 2.0)
		for j in range(12):
			var ang2: float = TAU * j / 12.0 + t * float(ring[1])
			var p := Vector2(cx + cos(ang2) * rr, gy + sin(ang2) * rr * 0.2)
			draw_circle(p, 3.0, Color(1.0, 0.95, 0.7, 0.6 * a))
	# 昇る光の粒
	for j in range(40):
		var x: float = fmod(j * 131.0 + sin(j * 1.7) * 50.0, 1280.0)
		var y: float = 720.0 - fmod(t * (40.0 + (j % 6) * 22.0) + j * 47.0, 720.0)
		draw_circle(Vector2(x, y), 1.2 + (j % 3), Color(1.0, 0.92, 0.6, 0.55 * a * (y / 720.0)))
