# 第1層フィールドの地形：北を横切る川と、東の高台（西側の坂から登る）。
# 高さ・歩けるか・橋の上の高さを、地面の形・草・小物・キャラの足元で共通に使う。
class_name Terrain
extends RefCounted

const RIVER_Z := -20.0
const RIVER_HALF := 3.0         # 水面の半幅（岸の斜面はこの外側）
const WATER_Y := -0.55
const BRIDGE_X := -4.0
const BRIDGE_HALF := 5.6        # 橋の長さの半分（川の中心から）
const BRIDGE_W := 1.15          # 橋の歩ける半幅
const HILL := Vector2(29, 5)
const HILL_R := 7.0
const HILL_H := 4.5
const RAMP_X0 := 10.0           # 坂の下端
const RAMP_Z := 5.0
const RAMP_HALF := 1.8

static func river_c(x: float) -> float:
	return RIVER_Z + sin(x * 0.07) * 2.2 + sin(x * 0.19) * 0.6

static func ground(x: float, z: float) -> float:
	var dz: float = abs(z - river_c(x))
	var h := -1.5 * (1.0 - smoothstep(RIVER_HALF - 0.4, RIVER_HALF + 1.8, dz))
	var d := Vector2(x, z).distance_to(HILL)
	var ang := atan2(z - HILL.y, x - HILL.x)
	var wob := sin(ang * 5.0) * 0.45 + sin(ang * 3.0 + 1.0) * 0.3
	var top := HILL_H * (1.0 - smoothstep(HILL_R - 0.3 + wob, HILL_R + 1.2 + wob, d))
	var ramp_end := HILL.x - HILL_R + 1.5
	var u: float = clamp((x - RAMP_X0) / (ramp_end - RAMP_X0), 0.0, 1.0)
	var side := 1.0 - smoothstep(RAMP_HALF, RAMP_HALF + 0.9, abs(z - RAMP_Z))
	var ramp := HILL_H * u * side if x <= HILL.x else 0.0
	return h + max(max(top, ramp), Level1.rise(x, z))

static func on_bridge(x: float, z: float) -> bool:
	return abs(x - BRIDGE_X) < BRIDGE_W and abs(z - river_c(BRIDGE_X)) < BRIDGE_HALF

# 橋板の上面の高さ（中央が少し盛り上がる）
static func deck(z: float) -> float:
	var u := (z - river_c(BRIDGE_X)) / BRIDGE_HALF
	return 0.1 + 0.5 * (1.0 - u * u)

static func walk_y(x: float, z: float) -> float:
	if on_bridge(x, z):
		return max(deck(z), ground(x, z))
	return ground(x, z)

static func slope(x: float, z: float) -> float:
	var e := 0.3
	var gx: float = abs(ground(x + e, z) - ground(x - e, z))
	var gz: float = abs(ground(x, z + e) - ground(x, z - e))
	return max(gx, gz) / (2.0 * e)

static func walkable(x: float, z: float) -> bool:
	if on_bridge(x, z):
		return true
	if ground(x, z) < -0.4:
		return false
	# 道の外（木の茂る斜面）へは出られない
	if Level1.off(x, z) > 0.7 and Vector2(x, z).distance_to(HILL) > HILL_R + 0.5:
		return false
	return slope(x, z) < 0.95
