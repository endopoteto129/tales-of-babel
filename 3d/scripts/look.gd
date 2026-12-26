# 画づくり（PC版Forward+のみ）：色調・空・霧・被写界深度・画面の仕上げ
# アートディレクター批評 R0 の第1ラウンド：AgX＋自作LUTのグレーディング、空気遠近、DOF、輪郭線・周辺減光
class_name Look
extends RefCounted

static func is_pc() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"

# 色の方向性（画風C「色数を絞ったグラフィック」12-25 決定）：
# 影は紺、光はクリームと金。草の黄緑はオリーブへ寄せ、彩度を全体に絞ってコントラストを強める
const NAVY := Vector3(0.10, 0.11, 0.24)
const CREAM := Vector3(1.0, 0.95, 0.86)
static func _grade(c: Color) -> Color:
	var v := Vector3(c.r, c.g, c.b)
	var l := v.dot(Vector3(0.2126, 0.7152, 0.0722))
	# 黄緑→オリーブ：緑が勝っている分だけ灰色へ寄せ、赤を足して黄みに
	var dg: float = max(0.0, v.y - max(v.x, v.z))
	v = v.lerp(Vector3(l, l, l), clamp(dg * 2.4, 0.0, 0.5))
	v.x += dg * 0.08
	v.z -= dg * 0.04
	v *= 1.0 - minf(dg * 0.9, 0.3)   # 草は人物より一段暗く
	# 全体の彩度を少し落とし、色数が少なく見えるように
	v = v.lerp(Vector3(l, l, l), 0.04)
	# 影を紺へ、明部をクリームへ（スプリットトーン）
	var sh: float = pow(1.0 - clamp(l * 1.6, 0.0, 1.0), 2.0)
	v = v.lerp(NAVY + v * 0.55, sh * 0.6)
	var hi: float = pow(clamp((l - 0.55) / 0.45, 0.0, 1.0), 1.5)
	v = v.lerp(v * CREAM, hi * 0.35)
	v = v.clamp(Vector3.ZERO, Vector3.ONE)
	# 強めのS字：平らな面をはっきり分ける
	var s := v * v * (Vector3.ONE * 3.0 - v * 2.0)
	v = v.lerp(s, 0.32)
	# 仕上げに、残った黄緑をキーアートの枯れ草色（オリーブ）へ。人物の赤・橙・紺は動かさない
	var g2: float = max(0.0, v.y - max(v.x, v.z))
	var ye: float = max(0.0, min(v.x, v.y) - v.z) * clamp((v.y - v.x + 0.12) / 0.12, 0.0, 1.0)
	v += Vector3(g2 * 0.68, -g2 * 0.1, ye * 0.15)
	var l2 := v.dot(Vector3(0.2126, 0.7152, 0.0722))
	v = v.lerp(Vector3(1.0, 0.93, 0.74) * l2 * 1.08, clamp((l2 - 0.45) / 0.4, 0.0, 1.0) * clamp(ye * 3.0, 0.0, 1.0) * 0.22)
	v = v.clamp(Vector3.ZERO, Vector3.ONE)
	return Color(v.x, v.y, v.z)

static func lut(n := 32) -> ImageTexture3D:
	var imgs: Array[Image] = []
	for b in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGB8)
		for g in n:
			for r in n:
				img.set_pixel(r, g, _grade(Color(r / float(n - 1), g / float(n - 1), b / float(n - 1))))
		imgs.append(img)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, imgs)
	return t

static func setup_env(e: Environment, sun: DirectionalLight3D) -> void:
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("pano", load("res://assets/painted/sky_f1.png"))
	sm.set_shader_parameter("use_pano", 1.0)
	sm.set_shader_parameter("pano_gain", 1.3)
	sm.set_shader_parameter("pano_turn", 0.67)   # 塔の左に赤い雲、右に大きな雲
	sky.sky_material = sm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.45
	e.ambient_light_color = Color(0.58, 0.62, 0.86)
	e.ambient_light_energy = 0.72
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC   # AgX は色が灰色に寄り、画風Cの金と紺が濁った
	e.tonemap_exposure = 1.08
	e.tonemap_white = 6.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.0
	e.adjustment_contrast = 1.05
	e.adjustment_color_correction = lut()
	# 空気遠近：遠いものほど空の色に溶ける。低いところに薄い霞
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.84, 0.81, 0.76)   # 画風C：遠景は金がかったクリームの霞（青紫だと内壁が桃色に濁った）
	e.fog_light_energy = 1.0
	e.fog_sun_scatter = 0.25
	e.fog_density = 0.0011
	e.fog_aerial_perspective = 0.3
	e.fog_sky_affect = 0.0
	e.fog_height = 1.5
	e.fog_height_density = 0.01
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.0012
	e.volumetric_fog_albedo = Color(1.0, 0.97, 0.93)
	e.volumetric_fog_anisotropy = 0.6
	e.volumetric_fog_length = 70.0
	e.volumetric_fog_sky_affect = 0.0
	# 発光部だけが光る、広がりのあるブルーム
	e.glow_enabled = true
	e.glow_normalized = true
	for i in 7:
		e.set_glow_level(i, [0.0, 0.3, 0.6, 1.0, 0.8, 0.4, 0.0][i])
	e.glow_intensity = 0.9
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	e.glow_hdr_scale = 2.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.ssao_enabled = true
	e.ssao_radius = 1.0
	e.ssao_intensity = 1.8
	e.ssao_power = 1.4
	e.ssao_light_affect = 0.15
	e.ssil_enabled = true
	e.ssil_intensity = 0.8
	sun.light_color = Color(1.0, 0.94, 0.85)   # キーアートの夕方の金色
	sun.light_energy = 1.75
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.shadow_blur = 1.2
	sun.shadow_normal_bias = 3.0   # 髪や襟の細い面に影の点々が出ないように
	sun.light_angular_distance = 1.2

# 被写界深度：注目点より奥をやわらかくぼかす（毎フレーム距離を更新）
static func camera_attrs() -> CameraAttributesPractical:
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = 30.0
	a.dof_blur_far_transition = 90.0
	a.dof_blur_amount = 0.006
	return a

# カメラの前に全画面の仕上げ板を置く
static func attach_post(cam: Camera3D) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/post.gdshader")
	m.render_priority = -128
	mi.material_override = m
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0, -0.5)
	cam.add_child(mi)
	return m
