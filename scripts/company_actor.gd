extends Node3D

signal footstep(strength: float)

const UPPER_LEG := 0.398
const LOWER_LEG := 0.389
const ANKLE_HEIGHT := 0.086
const SIDES := [-1.0, 1.0]
const ROLES := {
	"pilot": ["ad6747", "254d56", "ebcb8b", "354957", "be896f", "3c2a25", 1.0, 1.0],
	"selin": ["6f4968", "43394e", "f1c697", "343546", "bb8266", "392b34", 0.94, 0.98],
	"mert": ["9c7641", "365b54", "e2af5e", "4d5551", "a16f52", "302825", 1.09, 1.02],
	"narin": ["3e7d77", "2f465e", "e5886d", "39566a", "ce9a80", "c6bdc2", 0.96, 0.97],
}

static var _materials: Dictionary[Color, StandardMaterial3D] = {}

var _role := "pilot"
var _jacket: Color
var _panel: Color
var _trim: Color
var _pants: Color
var _skin: Color
var _hair: Color
var _width := 1.0
var _height := 1.0
var _rig: Node3D
var _chest: Node3D
var _head: Node3D
var _trailing_cloth: Node3D
var _eye: Array[Node3D] = []
var _thigh: Array[Node3D] = []
var _shin: Array[Node3D] = []
var _shoe: Array[Node3D] = []
var _upper_arm: Array[Node3D] = []
var _forearm: Array[Node3D] = []
var _time := 0.0
var _stride_clock := 0.0
var _gait_blend := 0.0
var _sprint_blend := 0.0
var _turn_lean := 0.0
var _last_heading := 0.0
var _has_heading := false
var _blink_phase := 2.8
var _gesture_time := 0.0
var _target := Vector3.ZERO
var _tracking := false
var _weapons: Dictionary = {}
var _shield_mesh: Node3D
var _armor_mesh: Node3D
var _combat_weapon := ""
var _combat_ready := false
var _guarding := false
var _strike := 0.0


func _ready() -> void:
	_build()
	animate(0.0, Vector3.ZERO, false)


func configure(role: String) -> void:
	var next_role := role.to_lower()
	if not ROLES.has(next_role):
		next_role = "pilot"
	if next_role == _role:
		return
	_role = next_role
	if is_node_ready():
		_rig.free()
		_build()
		animate(0.0, Vector3.ZERO, false)


func interact() -> void:
	_gesture_time = 1.15


func look_at_target(target_world: Vector3) -> void:
	_target = target_world
	_tracking = true


func clear_look_target() -> void:
	_tracking = false


func show_equipment(weapon: String, armored: bool, guarding: bool, ready: bool) -> void:
	if not is_instance_valid(_rig):
		return
	if _weapons.is_empty():
		_build_equipment()
	_combat_weapon = weapon
	_combat_ready = ready
	_guarding = guarding
	for id in _weapons:
		(_weapons[id] as Node3D).visible = ready and id == weapon
	_armor_mesh.visible = armored
	_shield_mesh.visible = guarding


func play_strike() -> void:
	_strike = 0.28


func animate(delta: float, movement: Vector3, running: bool) -> void:
	if not is_instance_valid(_rig):
		return
	_time += delta
	_gesture_time = maxf(0.0, _gesture_time - delta)
	_strike = maxf(0.0, _strike - delta)
	var response := 1.0 - exp(-delta * 12.0)
	var planar_motion := Vector3(movement.x, 0.0, movement.z)
	var speed := planar_motion.length()
	_gait_blend = lerpf(_gait_blend, smoothstep(0.13, 1.1, speed), response)
	_sprint_blend = lerpf(_sprint_blend, float(running) * smoothstep(2.5, 5.8, speed), response)
	var heading := rotation.y
	var turn_speed := angle_difference(_last_heading, heading) / maxf(delta, 0.001) if _has_heading else 0.0
	_last_heading = heading
	_has_heading = true
	_turn_lean = lerpf(_turn_lean, clampf(turn_speed * 0.034, -0.19, 0.19), response)
	var direction := Vector3.FORWARD
	if speed > 0.05:
		direction = (global_transform.basis.inverse() * planar_motion).normalized()
	var cadence := lerpf(clampf(speed / 1.92, 0.66, 2.52), clampf(speed / 2.37, 1.7, 3.1), _sprint_blend)
	var previous_clock := _stride_clock
	_stride_clock += cadence * delta * _gait_blend
	if _gait_blend >= 0.72 and floori(previous_clock * 2.0) != floori(_stride_clock * 2.0):
		footstep.emit(lerpf(0.45, 0.95, _sprint_blend))
	var phase := _stride_clock * TAU
	var hip_sway := sin(phase) * 0.033 * _gait_blend
	var idle_swell := sin(_time * 2.55 + _blink_phase) * 0.008
	var compression := (1.0 - cos(phase * 2.0)) * lerpf(0.013, 0.033, _sprint_blend)
	_rig.position = Vector3(hip_sway, idle_swell * (1.0 - _gait_blend) + (compression - 0.036 - _sprint_blend * 0.019) * _gait_blend, 0.0)
	_chest.rotation = Vector3((-0.08 - _sprint_blend * 0.27) * _gait_blend,
		-cos(phase) * 0.17 * _gait_blend + _turn_lean * 0.55,
		-hip_sway * 2.5 + _turn_lean * 0.64 - direction.x * 0.105 * _gait_blend)
	_chest.position.y = 1.068 * _height + idle_swell * 0.42
	var stance := lerpf(0.60, 0.44, _sprint_blend)
	var reach := clampf(speed / maxf(cadence, 0.1) * 0.22, 0.22, lerpf(0.41, 0.49, _sprint_blend))
	var gesture := sin(PI * clampf(_gesture_time / 1.15, 0.0, 1.0)) * (1.0 - _gait_blend)
	for side_index in 2:
		var side: float = SIDES[side_index]
		var progress := fposmod(_stride_clock + float(side_index) * 0.5, 1.0)
		var stride := _foot_progress(progress, stance)
		var knee_lift := sin(stride.y * PI) * lerpf(0.166, 0.300, _sprint_blend)
		var slope := stride.z * _gait_blend
		var sole_clearance := maxf(sin(slope) * 0.09, -sin(slope) * 0.146)
		var foot_position := Vector3(side * 0.103 * _width, ANKLE_HEIGHT + sole_clearance, 0.008 * side)
		foot_position += (direction * (stride.x * reach) + Vector3.UP * knee_lift + Vector3.RIGHT * side * knee_lift * 0.13) * _gait_blend
		_set_leg(side_index, foot_position, slope)
		_set_arm(side_index, side, cos(phase + float(side_index) * PI), gesture)
	if is_instance_valid(_trailing_cloth):
		_trailing_cloth.rotation.x = -_gait_blend * (0.57 + _sprint_blend * 0.55) + sin(_time * 7.6) * (0.06 + _gait_blend * 0.15)
		_trailing_cloth.rotation.z = _turn_lean * 0.53 + sin(_time * 4.2) * (0.085 + _gait_blend * 0.10)
	_animate_face(response, gesture)


func _foot_progress(progress: float, stance: float) -> Vector3:
	if progress < stance:
		var planted := progress / stance
		var angle := 0.18 * (1.0 - smoothstep(0.03, 0.31, planted)) - 0.30 * smoothstep(0.72, 1.0, planted)
		return Vector3(1.0 - planted * 2.0, 0.0, angle)
	var swing := (progress - stance) / (1.0 - stance)
	return Vector3(lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, swing)), swing, lerpf(-0.30, 0.18, smoothstep(0.04, 0.83, swing)))


func _set_leg(index: int, desired_foot: Vector3, slope: float) -> void:
	var hip := _thigh[index].position
	var desired := _rig.transform.affine_inverse() * (desired_foot * _height)
	var toward := desired - hip
	var direction := toward.normalized()
	var length_a := UPPER_LEG * _height
	var length_b := LOWER_LEG * _height
	var span := clampf(toward.length(), 0.18, length_a + length_b - 0.002)
	var projection := (length_a * length_a - length_b * length_b + span * span) / (2.0 * span)
	var knee_height := sqrt(maxf(0.0, length_a * length_a - projection * projection))
	var bend := (Vector3.FORWARD - direction * direction.dot(Vector3.FORWARD)).normalized()
	var knee := hip + direction * projection + bend * knee_height
	var ankle := hip + direction * span
	_thigh[index].basis = _limb_basis(knee - hip)
	_shin[index].position = knee
	_shin[index].basis = _limb_basis(ankle - knee)
	_shoe[index].position = ankle
	_shoe[index].rotation.x = slope


func _limb_basis(down: Vector3) -> Basis:
	var up := -down.normalized()
	var right := Vector3.FORWARD.cross(up).normalized()
	return Basis(right, up, right.cross(up))


func _set_arm(index: int, side: float, cycle: float, gesture: float) -> void:
	var motion := cycle * _gait_blend
	var default_arm := 0.03 + motion * lerpf(0.51, 0.92, _sprint_blend)
	var default_elbow := 0.15 + absf(motion) * 0.23 + _sprint_blend * 0.78
	var reach_gesture := gesture if index == 1 else 0.0
	var clipboard := 1.0 - _gait_blend if _role == "selin" and index == 0 else 0.0
	_upper_arm[index].rotation = Vector3(default_arm + clipboard * 0.48 + reach_gesture * 1.63,
		side * (0.03 - reach_gesture * 0.08), side * (0.14 + _gait_blend * 0.10 + reach_gesture * 0.55))
	_forearm[index].rotation = Vector3(default_elbow + clipboard * 0.80 + reach_gesture * 0.73,
		0.06 * side, side * reach_gesture * (0.52 + sin(_time * 17.0) * 0.24))
	if _combat_ready and index == 1:
		var hit := sin(PI * _strike / 0.28)
		var pistol := _combat_weapon == "tabanca"
		_upper_arm[index].rotation = Vector3(1.14 - hit * 0.19 if pistol else 0.48 + hit * 1.13, hit * -0.65 if not pistol else -0.17, 0.15 + hit * 0.31)
		_forearm[index].rotation = Vector3(0.34 + hit * 0.19, -hit * 0.3, hit * 0.25)
	elif _guarding and index == 0:
		_upper_arm[index].rotation = Vector3(0.85, -0.20, -0.21)
		_forearm[index].rotation = Vector3(0.98, 0.32, -0.10)


func _build_equipment() -> void:
	var blue := Color("263746")
	var steel := Color("b9d4d4")
	var glow := Color("75eccd")
	for id: String in ["tabanca", "kilic", "bicak"]:
		var tool := _pivot(_forearm[1], id, Vector3(0.0, -0.228, -0.025))
		_weapons[id] = tool
		if id == "tabanca":
			_bar(tool, Vector3(0, 0.02, -0.086), Vector3(0.075, 0.105, 0.125), blue)
			_bar(tool, Vector3(0, -0.035, -0.17), Vector3(0.068, 0.061, 0.21), steel)
			_bar(tool, Vector3(0, 0.005, -0.219), Vector3(0.019, 0.014, 0.109), glow)
		else:
			var length := 0.56 if id == "kilic" else 0.24
			_bar(tool, Vector3(0, 0, -0.072), Vector3(0.045, 0.047, 0.126), blue)
			_bar(tool, Vector3(0, 0, -0.130), Vector3(0.165 if id == "kilic" else 0.084, 0.043, 0.038), Color("d89a65"))
			_bar(tool, Vector3(0, 0, -0.143 - length * 0.49), Vector3(0.088 if id == "kilic" else 0.068, 0.030, length), steel)
			_bar(tool, Vector3(0, 0.012, -0.158 - length * 0.43), Vector3(0.022, 0.010, length * 0.76), glow)
		tool.hide()
	_shield_mesh = _pivot(_forearm[0], "Kalkan", Vector3(-0.052, -0.150, 0.0))
	_ellipsoid(_shield_mesh, Vector3(-0.044, 0, 0), Vector3(0.087, 0.47, 0.40), blue)
	_ellipsoid(_shield_mesh, Vector3(-0.084, 0, 0), Vector3(0.047, 0.39, 0.31), Color("599696"))
	_ellipsoid(_shield_mesh, Vector3(-0.112, 0, 0), Vector3(0.044, 0.125, 0.124), glow)
	_armor_mesh = _pivot(_chest, "TakviyeliYelek", Vector3(0, 0.027, -0.095))
	_bar(_armor_mesh, Vector3(0, 0.03, -0.022), Vector3(0.242, 0.132, 0.055), blue)
	for side: float in [-1.0, 1.0]:
		_bar(_armor_mesh, Vector3(side * 0.071, -0.028, -0.058), Vector3(0.094, 0.048, 0.025), Color("698e91"))


func _animate_face(response: float, gesture: float) -> void:
	var yaw := sin(_time * 0.76 + _blink_phase) * 0.092 * (1.0 - _gait_blend)
	var pitch := sin(_time * 2.0 + _blink_phase) * 0.026
	if _tracking:
		var direction := global_transform.basis.inverse() * (_target - _head.global_position)
		yaw = clampf(atan2(-direction.x, -direction.z) - _chest.rotation.y, -0.90, 0.90)
		pitch += clampf(atan2(direction.y, Vector2(direction.x, direction.z).length()), -0.39, 0.40)
	_head.rotation.y = lerpf(_head.rotation.y, yaw, response)
	_head.rotation.x = lerpf(_head.rotation.x, pitch + _sprint_blend * 0.11 + gesture * sin(_time * 8.0) * 0.14, response)
	_head.rotation.z = lerpf(_head.rotation.z, -_chest.rotation.z * 0.58, response)
	var blink := fposmod(_time + _blink_phase, 4.13)
	var openness := 1.0 - 0.94 * maxf(1.0 - absf(blink - 0.10) / 0.082, 0.0)
	for eyes in _eye:
		eyes.scale.y = openness


func _build() -> void:
	var look: Array = ROLES[_role]
	_jacket = Color(look[0])
	_panel = Color(look[1])
	_trim = Color(look[2])
	_pants = Color(look[3])
	_skin = Color(look[4])
	_hair = Color(look[5])
	_width = float(look[6])
	_height = float(look[7])
	_blink_phase = 0.7 + float(ROLES.keys().find(_role)) * 0.72
	_eye.clear()
	_thigh.clear()
	_shin.clear()
	_shoe.clear()
	_upper_arm.clear()
	_forearm.clear()
	_trailing_cloth = null
	_rig = _pivot(self, "AircrewRig", Vector3.ZERO)
	_chest = _pivot(_rig, "Chest", Vector3(0.0, 1.068, 0.0) * _height)
	_head = _pivot(_chest, "Head", Vector3(0.0, 0.370, 0.0) * _height)
	_build_clothes()
	_build_head()
	for index in 2:
		_build_leg(index)
		_build_arm(index)
	_build_accessories()


func _build_clothes() -> void:
	_tailored(_rig, [
		Vector4(0.788, 0.125, 0.077, 0.025), Vector4(0.833, 0.173, 0.107, 0.023),
		Vector4(0.935, 0.176, 0.110, 0.012), Vector4(1.007, 0.161, 0.089, 0.008),
	], _pants)
	_tailored(_chest, [
		Vector4(-0.142, 0.166, 0.094, 0.007), Vector4(-0.108, 0.173, 0.108, 0.011),
		Vector4(0.031, 0.164, 0.118, 0.000), Vector4(0.179, 0.194, 0.131, 0.002),
		Vector4(0.237, 0.201, 0.112, 0.012), Vector4(0.286, 0.125, 0.083, 0.013),
		Vector4(0.303, 0.077, 0.062, 0.005),
	], _jacket)
	_tailored(_chest, [
		Vector4(-0.145, 0.160, 0.095, 0.008), Vector4(-0.123, 0.175, 0.109, 0.009),
		Vector4(-0.087, 0.172, 0.109, 0.009),
	], _panel.darkened(0.19))
	_ellipsoid(_chest, Vector3(0.0, 0.329, -0.001), Vector3(0.121, 0.163, 0.128), _skin.darkened(0.15))
	_tailored(_chest, [Vector4(0.286, 0.105, 0.077, 0.007), Vector4(0.327, 0.079, 0.071, 0.000)], _trim)
	_bar(_chest, Vector3(0.0, 0.072, -0.123), Vector3(0.019, 0.272, 0.017), _panel.darkened(0.28), Vector3(-0.025, 0, 0))
	_bar(_chest, Vector3(0.005, 0.184, -0.139), Vector3(0.022, 0.042, 0.013), _trim)
	_bar(_chest, Vector3(0.0, -0.109, -0.112), Vector3(0.061, 0.040, 0.026), _trim.darkened(0.19))
	for side: float in SIDES:
		_bar(_chest, Vector3(side * 0.091, 0.032, -0.111), Vector3(0.098, 0.053, 0.021), _jacket.darkened(0.18), Vector3(0.08, side * -0.48, side * 0.20))
		_bar(_chest, Vector3(side * 0.089, 0.063, -0.118), Vector3(0.091, 0.015, 0.022), _panel, Vector3(0.08, side * -0.45, side * 0.20))
	_badge(_chest, Vector3(-0.101, 0.174, -0.109), _trim)


func _build_head() -> void:
	_tailored(_head, [
		Vector4(-0.006, 0.052, 0.063, -0.015), Vector4(0.014, 0.070, 0.072, -0.018),
		Vector4(0.053, 0.092, 0.087, -0.009), Vector4(0.119, 0.111, 0.101, 0.001),
		Vector4(0.183, 0.103, 0.104, 0.004), Vector4(0.226, 0.087, 0.087, 0.007),
		Vector4(0.261, 0.058, 0.059, 0.010), Vector4(0.271, 0.016, 0.015, 0.014),
	], _skin, 16)
	for side: float in SIDES:
		_ellipsoid(_head, Vector3(side * 0.109, 0.103, 0.006), Vector3(0.042, 0.061, 0.040), _skin)
		_ellipsoid(_head, Vector3(side * 0.122, 0.104, -0.010), Vector3(0.013, 0.031, 0.017), _skin.darkened(0.18))
		var eyes := _pivot(_head, "Eye", Vector3(side * 0.047, 0.143, -0.094) * _height)
		eyes.rotation.y = side * 0.16
		_eye.append(eyes)
		_ellipsoid(eyes, Vector3.ZERO, Vector3(0.046, 0.021, 0.012), Color("463034"))
		_ellipsoid(eyes, Vector3(0.0, -0.001, -0.004), Vector3(0.035, 0.012, 0.009), Color("eadccb"))
		_ellipsoid(eyes, Vector3(side * -0.002, -0.001, -0.010), Vector3(0.014, 0.013, 0.006), Color("424f4c"))
		_ellipsoid(eyes, Vector3(side * -0.004, 0.002, -0.013), Vector3(0.005, 0.004, 0.004), Color("f6e3c3"))
		_ellipsoid(_head, Vector3(side * 0.048, 0.169, -0.095), Vector3(0.050, 0.012, 0.013), _hair.darkened(0.20), Vector3(0, side * 0.19, side * 0.11))
	_ellipsoid(_head, Vector3(0.0, 0.110, -0.106), Vector3(0.031, 0.054, 0.046), _skin.lightened(0.075))
	_ellipsoid(_head, Vector3(0.0, 0.061, -0.095), Vector3(0.045, 0.009, 0.014), _skin.darkened(0.39), Vector3(0, 0, -0.06))
	_ellipsoid(_head, Vector3(0.0, 0.056, -0.098), Vector3(0.033, 0.005, 0.009), _skin.lightened(0.12))
	_ellipsoid(_head, Vector3(0.0, 0.213, 0.019), Vector3(0.223, 0.130, 0.205), _hair)
	match _role:
		"selin":
			_ellipsoid(_head, Vector3(0.008, 0.178, 0.083), Vector3(0.202, 0.135, 0.111), _hair)
			_ellipsoid(_head, Vector3(0.019, 0.148, 0.140), Vector3(0.125, 0.129, 0.127), _hair.darkened(0.13))
			_ellipsoid(_head, Vector3(0.015, 0.141, 0.096), Vector3(0.119, 0.083, 0.056), _trim)
			_fringe(-0.047, 0.198, -0.078, -0.48)
			for side: float in SIDES:
				_ellipsoid(_head, Vector3(side * 0.122, 0.072, -0.005), Vector3(0.026, 0.032, 0.022), _trim)
		"mert":
			_tailored(_head, [Vector4(0.183, 0.120, 0.111, 0.007), Vector4(0.230, 0.120, 0.115, 0.012), Vector4(0.276, 0.096, 0.085, 0.017)], _panel)
			_ellipsoid(_head, Vector3(0.0, 0.190, -0.073), Vector3(0.250, 0.030, 0.185), _panel.darkened(0.18))
			_ellipsoid(_head, Vector3(0.0, 0.028, -0.048), Vector3(0.162, 0.085, 0.105), _hair)
			for side: float in SIDES:
				_ellipsoid(_head, Vector3(side * 0.081, 0.064, -0.034), Vector3(0.061, 0.090, 0.115), _hair)
			_bar(_head, Vector3(-0.041, 0.211, -0.091), Vector3(0.033, 0.023, 0.020), _trim)
		"narin":
			_ellipsoid(_head, Vector3(0.013, 0.157, 0.062), Vector3(0.229, 0.224, 0.169), _hair)
			_fringe(0.054, 0.198, -0.066, 0.69)
			_fringe(0.098, 0.169, -0.047, 0.11)
			_ellipsoid(_head, Vector3(-0.086, 0.252, 0.009), Vector3(0.090, 0.034, 0.072), _trim)
		"pilot":
			_fringe(0.011, 0.214, -0.083, 0.57)
			_ellipsoid(_head, Vector3(0.0, 0.193, 0.022), Vector3(0.238, 0.038, 0.217), _panel)
			for side: float in SIDES:
				_ellipsoid(_head, Vector3(side * 0.125, 0.118, 0.014), Vector3(0.060, 0.087, 0.071), _panel)
				_ellipsoid(_head, Vector3(side * 0.149, 0.119, 0.013), Vector3(0.024, 0.064, 0.054), _trim)
			_bar(_head, Vector3(-0.123, 0.101, -0.039), Vector3(0.014, 0.015, 0.096), _panel, Vector3(-0.34, -0.48, 0))
			_ellipsoid(_head, Vector3(-0.097, 0.079, -0.087), Vector3(0.023, 0.021, 0.034), _panel)


func _fringe(x: float, y: float, z: float, angle: float) -> void:
	_ellipsoid(_head, Vector3(x, y, z), Vector3(0.143, 0.079, 0.093), _hair, Vector3(0.11, 0.0, angle))


func _build_leg(index: int) -> void:
	var side: float = SIDES[index]
	var thigh := _pivot(_rig, "Thigh", Vector3(side * 0.103 * _width, 0.844, 0.0) * _height)
	_thigh.append(thigh)
	_tailored(thigh, [
		Vector4(-0.411, 0.050, 0.048, -0.003), Vector4(-0.331, 0.064, 0.057, 0.004),
		Vector4(-0.154, 0.077, 0.070, 0.011), Vector4(-0.041, 0.083, 0.077, 0.008),
		Vector4(0.028, 0.076, 0.071, 0.008),
	], _pants)
	_bar(thigh, Vector3(side * 0.071, -0.127, 0.005), Vector3(0.018, 0.132, 0.087), _pants.lightened(0.14), Vector3(0, 0, side * -0.047))
	_bar(thigh, Vector3(side * 0.075, -0.076, -0.006), Vector3(0.023, 0.018, 0.066), _panel)
	var shin := _pivot(_rig, "Shin", Vector3.ZERO)
	_shin.append(shin)
	_tailored(shin, [
		Vector4(-0.397, 0.047, 0.048, -0.001), Vector4(-0.342, 0.052, 0.055, 0.001),
		Vector4(-0.176, 0.060, 0.062, 0.009), Vector4(-0.047, 0.061, 0.058, 0.002),
		Vector4(0.028, 0.052, 0.053, 0.000),
	], _pants.darkened(0.14))
	_ellipsoid(shin, Vector3(0, -0.018, -0.053), Vector3(0.108, 0.102, 0.034), _panel.darkened(0.14))
	_tailored(shin, [Vector4(-0.370, 0.051, 0.055, 0.001), Vector4(-0.323, 0.055, 0.060, 0.002)], Color("2a303b"))
	var shoe := _pivot(_rig, "Boot", Vector3.ZERO)
	_shoe.append(shoe)
	_tailored(shoe, [
		Vector4(-0.073, 0.073, 0.119, -0.029), Vector4(-0.051, 0.074, 0.120, -0.028),
		Vector4(-0.021, 0.066, 0.109, -0.026), Vector4(0.018, 0.054, 0.064, 0.004),
		Vector4(0.056, 0.049, 0.049, 0.003),
	], Color("2d343e"))
	_tailored(shoe, [Vector4(-0.086, 0.070, 0.117, -0.028), Vector4(-0.066, 0.075, 0.121, -0.028)], Color("81654d"))
	_bar(shoe, Vector3(0, -0.016, -0.078), Vector3(0.085, 0.010, 0.024), _trim.darkened(0.38), Vector3(0.42, 0, 0))


func _build_arm(index: int) -> void:
	var side: float = SIDES[index]
	var arm := _pivot(_chest, "Shoulder", Vector3(side * 0.194 * _width, 0.196, 0.005) * _height)
	_upper_arm.append(arm)
	_tailored(arm, [
		Vector4(-0.263, 0.046, 0.047, 0.001), Vector4(-0.185, 0.054, 0.056, 0.004),
		Vector4(-0.086, 0.064, 0.067, 0.006), Vector4(-0.018, 0.066, 0.068, 0.008),
		Vector4(0.041, 0.057, 0.042, 0.006),
	], _jacket)
	_ellipsoid(arm, Vector3(side * 0.020, -0.044, 0.012), Vector3(0.123, 0.142, 0.142), _panel)
	_bar(arm, Vector3(side * 0.071, -0.085, 0.005), Vector3(0.012, 0.048, 0.086), _trim, Vector3(-0.13, 0, side * 0.055))
	var elbow := _pivot(arm, "Elbow", Vector3(0.0, -0.244 * _height, 0.0))
	_forearm.append(elbow)
	var sleeve := _jacket.darkened(0.08) if _role != "mert" else _panel
	_tailored(elbow, [
		Vector4(-0.208, 0.035, 0.039, 0.002), Vector4(-0.165, 0.041, 0.042, 0.001),
		Vector4(-0.068, 0.048, 0.052, 0.004), Vector4(0.028, 0.046, 0.047, 0.001),
	], sleeve)
	_tailored(elbow, [Vector4(-0.205, 0.038, 0.040, 0.001), Vector4(-0.169, 0.043, 0.043, 0.001)], _trim.darkened(0.16))
	_ellipsoid(elbow, Vector3(side * -0.003, -0.235, -0.006), Vector3(0.067, 0.097, 0.060), _skin)
	_ellipsoid(elbow, Vector3(side * -0.029, -0.213, -0.023), Vector3(0.026, 0.052, 0.029), _skin.lightened(0.04), Vector3(0.13, 0, side * -0.21))


func _build_accessories() -> void:
	match _role:
		"pilot":
			_tailored(_chest, [
				Vector4(-0.083, 0.089, 0.043, 0.158), Vector4(-0.056, 0.123, 0.067, 0.165),
				Vector4(0.149, 0.128, 0.069, 0.173), Vector4(0.203, 0.087, 0.052, 0.164),
			], _panel)
			_bar(_chest, Vector3(0.0, 0.132, 0.232), Vector3(0.174, 0.062, 0.021), _trim.darkened(0.12))
			for side: float in SIDES:
				_bar(_chest, Vector3(side * 0.129, 0.177, -0.107), Vector3(0.030, 0.170, 0.028), _panel, Vector3(-0.15, side * 0.21, side * 0.065))
				_bar(_chest, Vector3(side * 0.096, 0.029, 0.236), Vector3(0.024, 0.144, 0.020), _trim.darkened(0.50))
			_scarf_tail(0.074, _trim)
		"selin":
			for side: float in SIDES:
				_bar(_chest, Vector3(side * 0.059, 0.241, -0.086), Vector3(0.056, 0.131, 0.027), _trim.lightened(0.15), Vector3(-0.31, side * -0.26, side * 0.37))
				_bar(_chest, Vector3(side * 0.139, 0.110, 0.067), Vector3(0.034, 0.172, 0.058), _jacket.lightened(0.09), Vector3(0.08, 0, side * 0.095))
			var board := _pivot(_forearm[0], "DispatchBoard", Vector3(-0.013, -0.208, -0.061) * _height)
			board.rotation = Vector3(-0.19, -0.14, -0.31)
			_bar(board, Vector3(0, 0.059, 0), Vector3(0.128, 0.174, 0.024), Color("8a6149"))
			_bar(board, Vector3(0, 0.062, -0.016), Vector3(0.109, 0.150, 0.012), Color("eee0bc"))
			_bar(board, Vector3(0, 0.133, -0.024), Vector3(0.048, 0.025, 0.012), _panel)
			for line in 3:
				_bar(board, Vector3(0, 0.112 - float(line) * 0.026, -0.023), Vector3(0.063, 0.006, 0.005), _jacket)
		"mert":
			for side: float in SIDES:
				_bar(_chest, Vector3(side * 0.110, 0.178, -0.115), Vector3(0.041, 0.153, 0.030), _panel.darkened(0.10), Vector3(-0.16, side * 0.27, side * -0.21))
				_bar(_chest, Vector3(side * 0.094, 0.114, -0.131), Vector3(0.043, 0.034, 0.022), _trim)
			_bar(_chest, Vector3(0.129, -0.085, 0.115), Vector3(0.12, 0.17, 0.085), _trim.darkened(0.34), Vector3(0.02, 0.57, 0.17))
			var tool := _pivot(_chest, "Tool", Vector3(0.11, -0.058, 0.153) * _height)
			tool.rotation.z = -0.37
			_bar(tool, Vector3(0, 0.056, 0.01), Vector3(0.020, 0.133, 0.024), Color("abb2b0"))
			var socket := TorusMesh.new()
			socket.inner_radius = 0.018
			socket.outer_radius = 0.032
			socket.rings = 12
			socket.ring_segments = 6
			_mesh(tool, socket, Vector3(0, 0.105, 0.01), Color("abb2b0"), Vector3(PI * 0.5, 0, 0))
		"narin":
			for side: float in SIDES:
				_bar(_chest, Vector3(side * 0.142, 0.060, -0.070), Vector3(0.029, 0.178, 0.023), _panel.lightened(0.11), Vector3(-0.08, side * -0.67, side * -0.21))
				_ellipsoid(_head, Vector3(side * 0.055, 0.219, -0.090), Vector3(0.091, 0.039, 0.033), _panel, Vector3(0.19, side * 0.22, 0))
				_ellipsoid(_head, Vector3(side * 0.054, 0.219, -0.106), Vector3(0.071, 0.025, 0.021), Color("a3c7c4"), Vector3(0.19, side * 0.22, 0))
			_scarf_tail(-0.052, _trim)


func _scarf_tail(side: float, hue: Color) -> void:
	_trailing_cloth = _pivot(_chest, "LooseScarf", Vector3(side, 0.301, 0.064) * _height)
	_tailored(_trailing_cloth, [
		Vector4(-0.271, 0.010, 0.009, 0.129), Vector4(-0.220, 0.030, 0.017, 0.108),
		Vector4(-0.134, 0.036, 0.020, 0.064), Vector4(-0.055, 0.036, 0.018, 0.020),
		Vector4(0.002, 0.040, 0.020, 0.001),
	], hue, 8)


func _badge(parent: Node3D, at: Vector3, hue: Color) -> void:
	for side: float in SIDES:
		_bar(parent, at + Vector3(side * 0.016, 0.0, 0.0), Vector3(0.035, 0.012, 0.012), hue, Vector3(0.0, side * -0.22, side * 0.32))


func _tailored(parent: Node3D, sections: Array, hue: Color, sides: int = 12) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := sections.size() - 1
	for level in last:
		for edge in sides:
			var a := float(edge) * TAU / float(sides)
			var b := float(edge + 1) * TAU / float(sides)
			_wardrobe_vertex(surface, sections, level, a)
			_wardrobe_vertex(surface, sections, level + 1, b)
			_wardrobe_vertex(surface, sections, level, b)
			_wardrobe_vertex(surface, sections, level, a)
			_wardrobe_vertex(surface, sections, level + 1, a)
			_wardrobe_vertex(surface, sections, level + 1, b)
	var bottom: Vector4 = sections[0]
	var top: Vector4 = sections[last]
	for edge in sides:
		var a := float(edge) * TAU / float(sides)
		var b := float(edge + 1) * TAU / float(sides)
		surface.set_normal(Vector3.DOWN)
		surface.add_vertex(Vector3(0, bottom.x * _height, bottom.w * _height))
		surface.add_vertex(_section_point(bottom, a))
		surface.add_vertex(_section_point(bottom, b))
		surface.set_normal(Vector3.UP)
		surface.add_vertex(Vector3(0, top.x * _height, top.w * _height))
		surface.add_vertex(_section_point(top, b))
		surface.add_vertex(_section_point(top, a))
	_mesh(parent, surface.commit(), Vector3.ZERO, hue)


func _wardrobe_vertex(surface: SurfaceTool, sections: Array, index: int, angle: float) -> void:
	var row: Vector4 = sections[index]
	var point := _section_point(row, angle)
	var edge := Vector3(cos(angle) * row.y * _width, 0.0, -sin(angle) * row.z * _height)
	var vertical := _section_point(sections[mini(index + 1, sections.size() - 1)], angle) - _section_point(sections[maxi(index - 1, 0)], angle)
	surface.set_normal(edge.cross(vertical).normalized())
	surface.add_vertex(point)


func _section_point(row: Vector4, angle: float) -> Vector3:
	return Vector3(sin(angle) * row.y * _width, row.x * _height, (cos(angle) * row.z + row.w) * _height)


func _pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = at
	parent.add_child(node)
	return node


func _ellipsoid(parent: Node3D, at: Vector3, size: Vector3, hue: Color, euler := Vector3.ZERO) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var piece := _mesh(parent, sphere, _dimensions(at), hue, euler)
	piece.scale = _dimensions(size)
	if size.length_squared() < 0.008:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bar(parent: Node3D, at: Vector3, size: Vector3, hue: Color, euler := Vector3.ZERO) -> void:
	var box := BoxMesh.new()
	box.size = _dimensions(size)
	var piece := _mesh(parent, box, _dimensions(at), hue, euler)
	if minf(size.x, minf(size.y, size.z)) < 0.026:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _mesh(parent: Node3D, geometry: Mesh, at: Vector3, hue: Color, euler := Vector3.ZERO) -> MeshInstance3D:
	if not _materials.has(hue):
		var material := StandardMaterial3D.new()
		material.albedo_color = hue
		material.roughness = 0.75
		material.emission_enabled = true
		material.emission = hue
		material.emission_energy_multiplier = 0.09
		_materials[hue] = material
	var part := MeshInstance3D.new()
	part.mesh = geometry
	part.material_override = _materials[hue]
	part.position = at
	part.rotation = euler
	parent.add_child(part)
	return part


func _dimensions(value: Vector3) -> Vector3:
	return Vector3(value.x * _width, value.y * _height, value.z * _height)
