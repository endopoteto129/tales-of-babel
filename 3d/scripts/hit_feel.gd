## テイルズオブバベル3D：スキル impact-hit-feedback のテンプレートを流用（カメラの揺れはリグに渡す形に変更）。
## hit_feel.gd - generic Godot 4 hit-feedback hub (template from the impact-hit-feedback skill).
## Parse-checked with Godot 4.7.2 --check-only and smoke-tested headless (--fixed-fps 60: a "kill" froze the dummy
## for 27 frames, then 42 frames at time scale 0.3, then 1.0). NOT run in a real game. Values are OATHBLADE's (UE5) converted to
## Godot units where they apply; tune per game. Add as an autoload named HitFeel, or as a child of the battle scene.
##
## Channels: hit-stop (per target, frozen through a "freeze" hook), slow-mo (Engine.time_scale with a real clock),
## trauma shake + elastic FOV snap on a Camera3D, controller rumble (weak / strong motor), and a settings / test gate.
extends Node

signal feel_event(kind: String, data: Dictionary)   # log hook for tests (frame-stamped by the listener)

# ---- settings (wire these to the options menu) ----
var rumble_on := true
var motion_scale := 1.0        # 0 = reduced motion: no shake, no FOV snap
var test_run := false          # bots / scripted / offscreen runs: never touch the real pad

# ---- the budget: hit-stop s, slow-mo scale x s, FOV kick deg, shake trauma, rumble weak/strong/s ----
const BUDGET := {
	"light":   {"stop": 0.075, "slow": [1.0, 0.0],  "fov": -1.0,  "shake": 0.35, "rumble": [0.30, 0.13, 0.12]},
	"heavy":   {"stop": 0.12,  "slow": [1.0, 0.0],  "fov": -2.5,  "shake": 0.60, "rumble": [0.49, 0.44, 0.12]},
	"crit":    {"stop": 0.22,  "slow": [0.2, 0.35], "fov": -6.0,  "shake": 0.90, "rumble": [0.68, 0.61, 0.25]},
	"parry":   {"stop": 0.13,  "slow": [0.4, 0.22], "fov": -5.0,  "shake": 0.60, "rumble": [0.53, 0.47, 0.20]},
	"perfect": {"stop": 0.20,  "slow": [0.15, 0.45], "fov": -10.0, "shake": 1.00, "rumble": [0.75, 0.68, 0.28]},
	"kill":    {"stop": 0.45,  "slow": [0.3, 0.7],  "fov": -7.0,  "shake": 1.10, "rumble": [0.75, 0.68, 0.28], "slow_after_stop": true},
}
const COMBO_STOP := 0.012      # extra hit-stop per combo step
const COMBO_STEPS := 5

var camera: Camera3D
var roll := 0.0
var base_fov := 70.0

var _clock := 0.0             # own real-time clock: stops while paused, follows Movie Maker's fixed step
var _stopped := {}             # Node -> end time on _clock
var _slow_scale := 1.0
var _slow_end := 0.0
var _pending_slow: Array = []  # [scale, seconds] to start when the current hit-stop releases (kill)
var _trauma := 0.0
var _fov_kick := 0.0
var _fov_vel := 0.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps counting while slowed; pause handling is below
	_noise.frequency = 1.0
	test_run = OS.get_cmdline_user_args().size() > 0 or DisplayServer.get_name() == "headless"


func _exit_tree() -> void:
	Engine.time_scale = 1.0                   # never leave the next scene in slow motion


## One call per connected hit. `targets` are the nodes to freeze (attacker and victim); each must have
## a `set_hitstop(frozen: bool)` method (AnimationPlayer.speed_scale = 0, skip its own movement step...).
## `pan` -1..1 = where the blade lands on screen (left .. right).
func hit(kind: String, targets: Array, combo := 0, pan := 0.0) -> void:
	var b: Dictionary = BUDGET[kind]
	var stop: float = b.stop + COMBO_STOP * clampi(combo - 1, 0, COMBO_STEPS)
	hit_stop(stop, targets)
	var slow: Array = b.slow
	if slow[1] > 0.0:
		if b.get("slow_after_stop", false):
			_pending_slow = slow           # the kill freezes first, then the world slows (OATHBLADE order)
		else:
			slow_mo(slow[0], slow[1])
	add_trauma(b.shake)
	fov_kick(b.fov)
	var r: Array = b.rumble
	rumble(r[0], r[1], r[2], pan)
	feel_event.emit(kind, {"stop": stop, "combo": combo, "pan": pan})


## Same feel as hit() but with no hit-stop and no slow-mo: shake, FOV kick and rumble only.
## Used for the party's own hits so enemy telegraph timing never shifts.
func impact(kind: String, pan := 0.0) -> void:
	var b: Dictionary = BUDGET[kind]
	add_trauma(b.shake * 0.7)
	fov_kick(b.fov * 0.6)
	var r: Array = b.rumble
	rumble(r[0], r[1], r[2], pan)
	feel_event.emit(kind, {"stop": 0.0, "combo": 0, "pan": pan})


func hit_stop(seconds: float, targets: Array) -> void:
	var end := _clock + seconds
	for n in targets:
		if n == null or not n.has_method("set_hitstop"):
			continue
		_stopped[n] = maxf(_stopped.get(n, 0.0), end)   # overlapping stops: the later end wins
		n.set_hitstop(true)


## Stacking rule: the deepest scale and the latest end win (OATHBLADE let the last call win, which let a weaker
## slow-mo override a stronger one in the same frame).
func slow_mo(scale: float, seconds: float) -> void:
	var end := _clock + seconds
	_slow_scale = minf(_slow_scale, scale) if _slow_end > _clock else scale
	_slow_end = maxf(_slow_end, end)
	Engine.time_scale = _slow_scale


## End the current slow-mo now (the player finished choosing).
func end_slow() -> void:
	if _slow_end > 0.0:
		_slow_end = _clock


func add_trauma(amount: float) -> void:
	_trauma = maxf(_trauma, amount)          # max, not sum: a flurry must not saturate


func fov_kick(deg: float) -> void:
	_fov_kick = minf(_fov_kick, deg)         # snap in at once, return on a spring
	_fov_vel = 0.0


## weak = high-frequency (small) motor, strong = low-frequency (large) motor.
## On XInput-style pads the motors sit in the right and left grips; leaning the mix toward one motor is the only
## "direction" a two-motor pad can give (untested by feel; see the skill's rumble section).
func rumble(weak: float, strong: float, seconds: float, pan := 0.0) -> void:
	if not rumble_on or test_run:
		return
	var w := clampf(weak * (1.0 + 0.5 * pan), 0.0, 0.75)
	var s := clampf(strong * (1.0 - 0.5 * pan), 0.0, 0.75)
	for dev in Input.get_connected_joypads():
		Input.start_joy_vibration(dev, w, s, minf(seconds, 0.28))


func _process(_delta: float) -> void:
	# unscaled step: `delta` is multiplied by Engine.time_scale, so divide it back out. Not the wall clock
	# (Time.get_ticks_msec): under --write-movie the frame step is fixed and a wall clock runs at render speed.
	var real_dt := minf(get_process_delta_time() / maxf(Engine.time_scale, 0.0001), 0.05)
	if get_tree().paused:
		return                                 # the clock stops, so pause cannot eat a hit-stop or slow-mo
	_clock += real_dt
	for n in _stopped.keys():
		if not is_instance_valid(n):
			_stopped.erase(n)
		elif _clock >= _stopped[n]:
			n.set_hitstop(false)
			_stopped.erase(n)
	if _stopped.is_empty() and not _pending_slow.is_empty():
		slow_mo(_pending_slow[0], _pending_slow[1])
		_pending_slow = []
	if _slow_end > 0.0 and _clock >= _slow_end and _stopped.is_empty():
		Engine.time_scale = 1.0                # slow-mo ends only after the hit-stop
		_slow_scale = 1.0
		_slow_end = 0.0
	_tick_camera(real_dt)


func _tick_camera(dt: float) -> void:
	if camera == null:
		return
	_trauma = maxf(0.0, _trauma - dt * 2.2)
	var tr := _trauma * _trauma * motion_scale
	var f := _clock * 30.0
	camera.h_offset = _noise.get_noise_2d(f, 0.0) * 0.12 * tr
	camera.v_offset = _noise.get_noise_2d(0.0, f) * 0.12 * tr
	roll = deg_to_rad(_noise.get_noise_2d(f, 50.0) * 2.0 * tr)   # カメラリグが自分の回転に足す
	# under-damped spring: k 110, damping 12 -> ~11 % overshoot, settles in ~0.6 s
	_fov_vel += (-110.0 * _fov_kick - 12.0 * _fov_vel) * dt
	_fov_kick += _fov_vel * dt
	camera.fov = base_fov + _fov_kick * motion_scale
