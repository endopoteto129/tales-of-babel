# 戦闘中のキャラと敵の共通部分（体力・のけぞり・吹き飛び・ヒットストップ）
class_name Actor
extends Node3D

signal died(a)

var battle: Node
var team := "party"
var disp_name := ""
var max_hp := 1000
var hp := 1000
var atk := 50
var radius := 0.5
var dead := false
var vel := Vector3.ZERO      # 吹き飛び・突進の速度（水平）
var vy := 0.0                # 打ち上げ
var air := false
var stun := 0.0              # のけぞり残り時間
var down := 0.0              # ダウン残り時間
var invuln := 0.0
var frozen := false          # ヒットストップ中
var model: Node3D
var fly_height := 0.0
var combo_taken := 0         # 受けた連続ヒット
var combo_timer := 0.0

# 足元の接地影（PC版）：やわらかい円のデカールで地面に落とす
static var _blob_tex: Texture2D
func _ready() -> void:
	if not Look.is_pc():
		return
	if _blob_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.55))
		g.set_color(1, Color(0, 0, 0, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64; gt.height = 64
		_blob_tex = gt
	var dc := Decal.new()
	dc.texture_albedo = _blob_tex
	var r := radius * 2.4
	dc.size = Vector3(r, 3.0, r)
	dc.position = Vector3(0, 0.5, 0)
	dc.upper_fade = 0.2
	dc.lower_fade = 0.2
	dc.albedo_mix = 1.0
	# 影はキャラ自身には落とさない：体のメッシュを描画レイヤー2へ移し、デカールはレイヤー1だけに投影
	dc.cull_mask = 1
	for mi in find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).layers = 2
	add_child(dc)

func set_hitstop(on: bool) -> void:
	frozen = on
	if model:
		model.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

func alive() -> bool:
	return not dead

func center() -> Vector3:
	return global_position + Vector3(0, 1.0 + fly_height, 0)

func flat_dir_to(p: Vector3) -> Vector3:
	var d := p - global_position
	d.y = 0
	return d.normalized() if d.length() > 0.001 else -global_basis.z

func face_dir(d: Vector3, rate := 1.0) -> void:
	d.y = 0
	if d.length() < 0.001:
		return
	var target := atan2(-d.x, -d.z)
	rotation.y = lerp_angle(rotation.y, target, rate)

func forward() -> Vector3:
	return -global_basis.z

# 物理の更新（ノックバック・空中）。サブクラスの _physics から呼ぶ
func phys(delta: float) -> void:
	if frozen:
		return
	position += vel * delta
	vel = vel.move_toward(Vector3.ZERO, (14.0 if not air else 3.0) * delta)
	if air or position.y > 0.0:
		vy -= 22.0 * delta
		position.y += vy * delta
		if position.y <= 0.0:
			position.y = 0.0
			if vy < -6.0:
				Fx.ring(global_position, Color(0.9, 0.85, 0.7), 2.0, 0.3)
			vy = 0.0
			air = false
	# 闘技場の外に出ない
	var flat := Vector2(position.x, position.z)
	var lim: float = battle.arena_radius - radius if battle else 30.0
	if flat.length() > lim:
		flat = flat.normalized() * lim
		position.x = flat.x; position.z = flat.y
	stun = max(0.0, stun - delta)
	down = max(0.0, down - delta)
	invuln = max(0.0, invuln - delta)
	combo_timer -= delta
	if combo_timer <= 0.0:
		combo_taken = 0

func heal(amount: int) -> void:
	if dead:
		return
	hp = min(max_hp, hp + amount)
	Fx.number(center() + Vector3(0, 0.8, 0), str(amount), Color(0.5, 1.0, 0.6), 60)
