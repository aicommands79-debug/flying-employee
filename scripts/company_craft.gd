extends "res://scripts/craft.gd"

const VARIANTS := ["marti", "kervan", "sahin", "fener", "turna", "simsek"]

var _variant := "marti"
var _engines: Array[Vector3] = []
var _wake_tint := Color("8acbe1")
var _wake_width := 0.09
var _searchlight: Node3D
var _gear_roots: Array[Node3D] = []
var _gear_pads: Array[Node3D] = []
var _gear_wheels: Array[Node3D] = []
var _gear_wanted := true
var _gear_blend := 1.0
var _ion_halo: StandardMaterial3D
var _pulse_rate := 4.8
var _main_rotor: Node3D
var _tail_rotor: Node3D
var _rotor_skin: StandardMaterial3D
var _rotor_tip: StandardMaterial3D
var _rotor_blur: StandardMaterial3D
var _rotor_speed := 0.0
var _rotor_powered := false
var _hover_hold := false
var _vertical_speed := 0.0
var _winch: Node3D
var _winch_line: MeshInstance3D
var _winch_hook: Node3D
var _winch_goal := 0.0
var _winch_extension := 0.0
var _winch_length := 9.0
var _bucket: Node3D
var _bucket_line: MeshInstance3D
var _bucket_vessel: Node3D
var _bucket_surface: MeshInstance3D
var _bucket_goal := 0.0
var _bucket_extension := 0.0
var _bucket_length := 3.9
var _water := 0
var _airbrake_goal := 0.0
var _airbrake_extension := 0.0
var _spoilers: Array[Node3D] = []
var _elevons: Array[Node3D] = []


func configure(id: String) -> void:
	var variant := id if id in VARIANTS else "marti"
	if variant == _variant:
		return
	_variant = variant
	if not is_node_ready():
		return
	for component in _body.get_children():
		component.free()
	reset_fx()
	_build_airframe()


func set_searchlight(active: bool) -> void:
	if is_instance_valid(_searchlight):
		_searchlight.visible = active


func set_landing_gear(deployed: bool) -> void:
	_gear_wanted = deployed


func set_mission_rig(data: Dictionary) -> void:
	_winch_goal = clampf(float(data.get("winch", 0.0)), 0.0, 1.0)
	_winch_length = clampf(float(data.get("winch_length", 9.0)), 0.8, 18.0)
	_water = maxi(0, int(data.get("water", 0)))
	_bucket_goal = 1.0 if bool(data.get("bucket", false)) or _water > 0 else 0.0
	_bucket_length = clampf(float(data.get("bucket_length", 3.9)), 0.7, 10.0)
	_airbrake_goal = float(bool(data.get("airbrake", false)))
	_hover_hold = bool(data.get("hover_hold", false))
	_vertical_speed = clampf(float(data.get("vertical_speed", 0.0)), -30.0, 30.0)
	_rotor_powered = bool(data.get("rotor_active", false))


func update_fx(delta: float, throttle: float, boost: bool, bank: float) -> void:
	_gear_blend = move_toward(_gear_blend, float(_gear_wanted), delta * (2.35 if _gear_wanted else 2.0))
	_pose_gear()
	var idle := (1.0 - smoothstep(0.02, 0.34, throttle)) * _gear_blend
	var tremor := sin(_clock * _pulse_rate) * 0.025 + sin(_clock * 10.8) * 0.006
	_body.position.y = lerpf(_body.position.y, tremor * idle, 1.0 - exp(-7.3 * delta))
	super.update_fx(delta, throttle, boost, bank)
	var pulse := sin(_clock * _pulse_rate) * 0.11 + sin(_clock * 18.0) * 0.064
	_jet.emission_energy_multiplier = 0.55 + _thrust * 0.58 + _flare * 1.18 + pulse
	var energy := 0.13 + _thrust * 0.25 + _flare * 0.26 + pulse * 0.35
	_ion_halo.albedo_color = Color(_wake_tint.lerp(Color("ffba73"), 0.77 * _flare), energy)
	if _variant == "turna":
		_update_rotors(delta, throttle, boost)
		_update_sling_gear(delta, bank)
	elif _variant == "simsek":
		_update_jet_controls(delta, bank)


func reset_fx() -> void:
	super.reset_fx()
	set_searchlight(false)
	_body.position.y = 0.0
	set_mission_rig({})
	_winch_extension = 0.0
	_bucket_extension = 0.0
	_airbrake_extension = 0.0
	if is_instance_valid(_winch):
		_winch.hide()
	if is_instance_valid(_bucket):
		_bucket.hide()


func _build_airframe() -> void:
	_engines.clear()
	_gear_roots.clear()
	_gear_pads.clear()
	_gear_wheels.clear()
	_spoilers.clear()
	_elevons.clear()
	_rotor_speed = 0.0
	match _variant:
		"kervan":
			_livery("b68b63", "263643", "de9a47", "76502f", "5e9da5", "ffe3a3")
			_build_freighter()
			_pulse_rate = 3.4
			_build_gear(Vector3(0, -0.36, -1.44), Vector3(1.27, -0.23, 0.78), 0.24)
			_marking("K2", Vector3(1.49, 0.149, 0.68), 0.027, _navy.albedo_color)
		"sahin":
			_livery("9ac0bf", "1f263d", "3d6c86", "a7b8a1", "8d65ad", "b5e4ff")
			_build_chaser()
			_pulse_rate = 6.1
			_build_gear(Vector3(0, -0.12, -1.24), Vector3(0.82, -0.16, 0.89), 0.16)
			_marking("S3", Vector3(1.51, 0.193, 1.05), -0.12, _navy.albedo_color)
		"fener":
			_livery("efe3c6", "233946", "a14540", "e6a642", "b8723e", "9ef9df")
			_build_rescue()
			_pulse_rate = 4.1
			_build_gear(Vector3(0, -0.29, -1.30), Vector3(1.37, -0.04, 0.53), 0.21)
			_marking("F4", Vector3(1.39, 0.244, -0.11), 0.04, _teal.albedo_color)
		"turna":
			_livery("e5e0c8", "223d42", "ba5e39", "ceb26d", "4b838c", "7ac9d0")
			_pulse_rate = 8.7
			_build_helicopter()
		"simsek":
			_livery("bbcbcf", "15263a", "466a79", "ab7e4c", "bc8858", "b6d7f7")
			_pulse_rate = 8.1
			_build_interceptor()
		_:
			_livery("e8d9b3", "18283b", "396c72", "a26738", "bd722c", "80cde3")
			super._build_airframe()
			_pulse_rate = 4.8
			_engines.append(Vector3(-NOZZLE.x, NOZZLE.y, 1.23))
			_engines.append(Vector3(NOZZLE.x, NOZZLE.y, 1.23))
			_build_gear(Vector3(0, -0.19, -0.77), Vector3(0.62, -0.18, 0.52), 0.17)
			_marking("M1", Vector3(0.98, 0.118, 0.32), 0.07, _navy.albedo_color)
	_build_ion_halos()
	_build_searchlight()


func _livery(shell: String, underside: String, accent: String, detail: String, canopy: String, wake: String) -> void:
	_ivory = _paint(Color(shell), 0.08, 0.37, 0.13)
	_navy = _paint(Color(underside), 0.24, 0.48, 0.05)
	_teal = _paint(Color(accent), 0.18, 0.43, 0.08)
	_bronze = _paint(Color(detail), 0.40, 0.39, 0.12)
	_glass = _paint(Color(canopy), 0.28, 0.21, 0.38)
	_jet = _paint(Color(wake).lerp(Color("ffb166"), 0.26), 0.0, 0.40, 1.1)
	_cream_light = _paint(Color("ffedba"), 0.0, 0.40, 1.0)
	_wake_tint = Color(wake)


func _build_gear(nose: Vector3, rear: Vector3, shoe_width: float) -> void:
	_add_gear_joint(nose, shoe_width * 0.82)
	_add_gear_joint(Vector3(-rear.x, rear.y, rear.z), shoe_width)
	_add_gear_joint(rear, shoe_width)
	_pose_gear()


func _add_gear_joint(at: Vector3, width: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "LandingStrut"
	pivot.position = at
	_body.add_child(pivot)
	_gear_roots.append(pivot)
	var length := 0.590 + at.y
	_box(pivot, Vector3(width * 0.58, length * 0.65, width * 0.44), Vector3(0, -length * 0.37, 0), _navy)
	_box(pivot, Vector3(width * 0.24, length * 0.72, width * 0.26), Vector3(0, -length * 0.56, -width * 0.21), _bronze)
	_box(pivot, Vector3(width * 0.53, 0.065, width * 0.55), Vector3(0, -length * 0.74, 0), _teal)
	var shoe := Node3D.new()
	shoe.name = "LandingPad"
	shoe.position.y = -length
	pivot.add_child(shoe)
	_gear_pads.append(shoe)
	if _variant == "simsek":
		_add_wheel(shoe, width)
		return
	_box(shoe, Vector3(width, 0.074, width * 1.35), Vector3.ZERO, _navy)
	_box(shoe, Vector3(width * 0.73, 0.012, width * 0.72), Vector3(0, -0.041, 0.0), _cream_light)
	_box(shoe, Vector3(width * 0.62, 0.019, 0.025), Vector3(0, -0.013, width * 0.68), _teal)


func _add_wheel(shoe: Node3D, width: float) -> void:
	var axle := Node3D.new()
	axle.name = "RollingWheel"
	shoe.add_child(axle)
	_gear_wheels.append(axle)
	var tire := CylinderMesh.new()
	tire.top_radius = 0.105
	tire.bottom_radius = 0.105
	tire.height = width * 0.69
	tire.radial_segments = 14
	_instance(axle, tire, Vector3.ZERO, _navy).rotation.z = PI * 0.5
	var rim := CylinderMesh.new()
	rim.top_radius = 0.061
	rim.bottom_radius = 0.061
	rim.height = width * 0.74
	rim.radial_segments = 10
	_instance(axle, rim, Vector3.ZERO, _bronze).rotation.z = PI * 0.5
	_box(axle, Vector3(width * 0.76, 0.028, 0.012), Vector3(0.0, 0.023, 0.02), _cream_light)


func _pose_gear() -> void:
	var extension := smoothstep(0.0, 1.0, _gear_blend)
	for index in _gear_roots.size():
		var pivot := _gear_roots[index]
		var side := signf(pivot.position.x)
		var fold := 1.0 - extension
		pivot.rotation.x = fold * (1.43 if index == 0 else -0.24)
		pivot.rotation.z = -side * fold * 1.41
		_gear_pads[index].rotation.x = -pivot.rotation.x * 0.82
		_gear_pads[index].rotation.z = -pivot.rotation.z * 0.82


func _marking(code: String, at: Vector3, tilt: float, color: Color) -> void:
	var stamp := Label3D.new()
	stamp.text = code
	stamp.font_size = 56
	stamp.pixel_size = 0.0053
	stamp.outline_size = 1
	stamp.outline_modulate = color.darkened(0.22)
	stamp.modulate = color
	stamp.position = at
	stamp.rotation = Vector3(-PI * 0.5, tilt, 0)
	stamp.shaded = false
	stamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(stamp)
	var stripe := _box(_body, Vector3(0.26, 0.014, 0.036), at + Vector3(-at.x * 1.96, -0.015, 0.03), _teal)
	stripe.rotation.y = tilt


func _build_ion_halos() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.29, 0.66, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.57), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 1.0)
	_ion_halo = StandardMaterial3D.new()
	_ion_halo.albedo_texture = texture
	_ion_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ion_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ion_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ion_halo.albedo_color = Color(_wake_tint, 0.18)
	var halo := QuadMesh.new()
	var diameter := 5.8 * _wake_width if _variant != "marti" else 0.50
	halo.size = Vector2.ONE * diameter
	for nozzle in _engines:
		var piece := _instance(_body, halo, nozzle + Vector3.BACK * 0.01, _ion_halo)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_freighter() -> void:
	_wake_width = 0.115
	_loft(_body, [
		Vector4(-2.18, 0.65, 0.15, -0.30), Vector4(-1.65, 1.02, 0.47, -0.51),
		Vector4(-0.43, 1.13, 0.40, -0.56), Vector4(1.42, 1.14, 0.36, -0.54),
		Vector4(2.08, 0.84, 0.18, -0.32),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	_loft(_body, [
		Vector4(-1.97, 0.42, 0.22, 0.10), Vector4(-1.61, 0.66, 0.74, 0.31),
		Vector4(-1.16, 0.65, 0.88, 0.27), Vector4(-0.62, 0.53, 0.60, 0.30),
	], Vector3.ZERO, [_glass, _glass, _navy, _bronze])
	for side in [-1.0, 1.0]:
		var carrier := PackedVector3Array([
			Vector3(side * 0.76, 0.15, -1.04), Vector3(side * 2.28, 0.02, -0.68),
			Vector3(side * 2.43, 0.04, 1.22), Vector3(side * 1.92, 0.13, 1.65),
			Vector3(side * 0.80, 0.15, 1.58),
		])
		_plate(carrier, Vector3(0, -0.29, 0), Vector3.UP, _ivory, _navy, _teal)
		_pod(Vector3(side * 2.06, -0.05, 0.34), 0.39, 1.11, true)
		_pod(Vector3(side * 0.76, -0.21, 1.15), 0.23, 0.76, true)
		_box(_body, Vector3(0.23, 0.12, 2.37), Vector3(side * 0.54, -0.62, 0.27), _bronze)
		_box(_body, Vector3(0.05, 0.17, 1.65), Vector3(side * 1.13, 0.15, 0.54), _teal)
		for row in 2:
			var depth := float(row) * 0.94 + 0.12
			_box(_body, Vector3(0.86, 0.53, 0.85), Vector3(side * 0.53, 0.55, depth), _navy)
			_box(_body, Vector3(0.79, 0.05, 0.78), Vector3(side * 0.53, 0.838, depth), _ivory)
			for strap in [-0.27, 0.27]:
				_box(_body, Vector3(0.075, 0.558, 0.863), Vector3(side * 0.53 + strap, 0.563, depth), _teal)
		_box(_body, Vector3(0.38, 0.072, 0.07), Vector3(side * 0.51, 0.22, 2.042), _cream_light)


func _build_chaser() -> void:
	_wake_width = 0.056
	_loft(_body, [
		Vector4(-2.50, 0.055, 0.07, -0.03), Vector4(-1.84, 0.24, 0.18, -0.11),
		Vector4(-0.86, 0.38, 0.31, -0.18), Vector4(0.57, 0.52, 0.31, -0.23),
		Vector4(1.66, 0.31, 0.20, -0.20),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	_loft(_body, [
		Vector4(-1.70, 0.065, 0.195, 0.13), Vector4(-1.18, 0.19, 0.46, 0.20),
		Vector4(-0.59, 0.245, 0.53, 0.26), Vector4(0.05, 0.13, 0.36, 0.26),
	], Vector3.ZERO, [_glass, _glass, _navy, _bronze])
	for side in [-1.0, 1.0]:
		var wing := PackedVector3Array([
			Vector3(side * 0.28, 0.10, -1.29), Vector3(side * 1.00, 0.11, -0.50),
			Vector3(side * 2.91, 0.18, 1.65), Vector3(side * 2.34, 0.17, 1.81),
			Vector3(side * 0.38, 0.14, 1.35),
		])
		_plate(wing, Vector3(0, -0.11, 0), Vector3.UP, _ivory, _navy, _teal)
		var leading := PackedVector3Array([
			Vector3(side * 0.82, 0.136, -0.60), Vector3(side * 1.01, 0.136, -0.48),
			Vector3(side * 2.86, 0.205, 1.62), Vector3(side * 2.64, 0.205, 1.63),
		])
		_plate(leading, Vector3(0, -0.01, 0), Vector3.UP, _teal, _teal, _teal)
		var tail := PackedVector3Array([
			Vector3(side * 0.57, 0.17, 0.37), Vector3(side * 0.81, 0.73, 1.37),
			Vector3(side * 0.79, 0.68, 1.72), Vector3(side * 0.57, 0.17, 1.55),
		])
		_plate(tail, Vector3(side * 0.055, 0, 0), Vector3(-side, 0.0, 0), _teal, _ivory, _bronze)
		_pod(Vector3(side * 0.65, -0.10, 0.69), 0.24, 0.93, false)
		var wing_lamp := _box(_body, Vector3(0.044, 0.048, 0.49), Vector3(side * 2.48, 0.193, 1.68), _cream_light)
		wing_lamp.rotation.y = side * 1.37
	_box(_body, Vector3(0.31, 0.051, 0.046), Vector3(0.0, 0.17, 1.67), _cream_light)


func _build_rescue() -> void:
	_wake_width = 0.105
	_loft(_body, [
		Vector4(-2.00, 0.15, 0.14, -0.20), Vector4(-1.49, 0.63, 0.45, -0.40),
		Vector4(-0.49, 0.77, 0.49, -0.43), Vector4(0.91, 0.79, 0.37, -0.39),
		Vector4(1.81, 0.51, 0.20, -0.31),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	_loft(_body, [
		Vector4(-1.47, 0.28, 0.51, 0.39), Vector4(-1.07, 0.43, 0.72, 0.42),
		Vector4(-0.44, 0.48, 0.75, 0.38), Vector4(-0.04, 0.24, 0.50, 0.39),
	], Vector3.ZERO, [_glass, _glass, _navy, _bronze])
	for side in [-1.0, 1.0]:
		var linkage := PackedVector3Array([
			Vector3(side * 0.62, 0.12, -0.71), Vector3(side * 2.30, 0.26, -0.42),
			Vector3(side * 2.46, 0.33, 0.28), Vector3(side * 1.92, 0.30, 0.61),
			Vector3(side * 0.61, 0.14, 0.61),
		])
		_plate(linkage, Vector3(0, -0.20, 0), Vector3.UP, _ivory, _navy, _teal)
		_pod(Vector3(side * 1.95, 0.21, 0.65), 0.33, 1.04, true)
		var fin := PackedVector3Array([
			Vector3(side * 1.96, 0.39, 0.92), Vector3(side * 2.04, 0.91, 1.23),
			Vector3(side * 2.05, 1.01, 1.71), Vector3(side * 1.96, 0.39, 1.72),
		])
		_plate(fin, Vector3(side * 0.085, 0, 0), Vector3(-side, 0, 0), _teal, _ivory, _bronze)
		_box(_body, Vector3(0.16, 0.09, 1.38), Vector3(side * 0.51, -0.51, 0.51), _navy)
		_box(_body, Vector3(0.09, 0.06, 0.41), Vector3(side * 2.37, 0.34, 0.19), _cream_light)
		_box(_body, Vector3(0.09, 0.09, 0.32), Vector3(side * 0.63, 0.349, 0.39), _glass)
	_box(_body, Vector3(0.45, 0.076, 0.43), Vector3(0.0, 0.444, 0.66), _teal)
	_box(_body, Vector3(0.35, 0.026, 0.095), Vector3(0.0, 0.488, 0.66), _ivory)
	_box(_body, Vector3(0.095, 0.026, 0.34), Vector3(0.0, 0.488, 0.66), _ivory)


func _build_helicopter() -> void:
	_wake_width = 0.060
	_loft(_body, [
		Vector4(-2.18, 0.16, 0.23, -0.19), Vector4(-1.87, 0.51, 0.48, -0.37),
		Vector4(-1.18, 0.75, 0.67, -0.47), Vector4(0.70, 0.80, 0.70, -0.47),
		Vector4(1.25, 0.61, 0.59, -0.30), Vector4(1.63, 0.34, 0.47, -0.04),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	_loft(_body, [
		Vector4(-2.07, 0.13, 0.33, 0.19), Vector4(-1.79, 0.49, 0.56, 0.24),
		Vector4(-1.36, 0.63, 0.79, 0.29), Vector4(-0.86, 0.64, 0.82, 0.33),
		Vector4(-0.56, 0.49, 0.69, 0.34),
	], Vector3.ZERO, [_glass, _glass, _navy, _bronze])
	_loft(_body, [
		Vector4(0.88, 0.50, 0.64, 0.19), Vector4(1.49, 0.29, 0.55, 0.12),
		Vector4(2.51, 0.14, 0.72, 0.36), Vector4(3.21, 0.10, 0.83, 0.50),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	var windshield_post := _box(_body, Vector3(0.038, 0.038, 0.82), Vector3(0.0, 0.614, -1.68), _ivory)
	windshield_post.rotation.x = -0.45
	_loft(_body, [
		Vector4(-0.68, 0.26, 0.78, 0.56), Vector4(-0.37, 0.49, 0.96, 0.54),
		Vector4(0.53, 0.54, 0.91, 0.55), Vector4(0.97, 0.36, 0.67, 0.54),
	], Vector3.ZERO, [_ivory, _navy, _navy, _bronze])
	for side in [-1.0, 1.0]:
		var window := _box(_body, Vector3(0.044, 0.26, 0.59), Vector3(side * 0.696, 0.37, 0.03), _glass)
		window.rotation.z = -side * 0.23
		var window_post := _box(_body, Vector3(0.053, 0.275, 0.042), Vector3(side * 0.710, 0.37, -0.11), _ivory)
		window_post.rotation.z = -side * 0.23
		_box(_body, Vector3(0.065, 0.059, 1.24), Vector3(side * 0.761, 0.156, 0.08), _bronze)
		_box(_body, Vector3(0.065, 0.071, 0.27), Vector3(side * 0.788, 0.05, 0.37), _ivory)
		_box(_body, Vector3(0.065, 0.22, 0.077), Vector3(side * 0.788, 0.05, 0.37), _ivory)
		for z in [-0.88, 0.59]:
			var strut := _box(_body, Vector3(0.092, 0.50, 0.115), Vector3(side * 0.59, -0.56, z), _navy)
			strut.rotation.z = side * 0.30
		_box(_body, Vector3(0.142, 0.105, 2.37), Vector3(side * 0.69, -0.80, -0.16), _navy)
		var skid_tip := _box(_body, Vector3(0.142, 0.106, 0.30), Vector3(side * 0.69, -0.746, -1.44), _bronze)
		skid_tip.rotation.x = -0.41
		_box(_body, Vector3(0.142, 0.035, 1.92), Vector3(side * 0.69, -0.85, -0.13), _teal)
		var exhaust := Vector3(side * 0.463, 0.704, 0.68)
		_disc(exhaust, 0.144, 0.18, _navy)
		_disc(exhaust + Vector3.BACK * 0.096, 0.088, 0.041, _bronze)
		_disc(exhaust + Vector3.BACK * 0.13, 0.050, 0.023, _jet)
		_engines.append(exhaust + Vector3.BACK * 0.15)
		var stabilizer := PackedVector3Array([
			Vector3(side * 0.07, 0.558, 2.48), Vector3(side * 0.72, 0.54, 2.56),
			Vector3(side * 0.76, 0.57, 2.86), Vector3(side * 0.08, 0.575, 2.79),
		])
		_plate(stabilizer, Vector3(0, -0.058, 0), Vector3.UP, _ivory, _navy, _teal)
		_box(_body, Vector3(0.079, 0.049, 0.19), Vector3(side * 0.73, 0.575, 2.72), _cream_light)
	_box(_body, Vector3(0.36, 0.056, 0.068), Vector3(0.0, -0.07, -2.075), _cream_light)
	_build_rotors()
	_build_sling_gear()


func _build_rotors() -> void:
	var rotor_paint := Color("344342")
	_rotor_skin = _paint(rotor_paint, 0.06, 0.59, 0.06)
	_rotor_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rotor_tip = _paint(_bronze.albedo_color.lightened(0.18), 0.0, 0.54, 0.11)
	_rotor_tip.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mast := CylinderMesh.new()
	mast.top_radius = 0.073
	mast.bottom_radius = 0.091
	mast.height = 0.46
	mast.radial_segments = 12
	_instance(_body, mast, Vector3(0.0, 1.094, 0.10), _bronze)
	_main_rotor = _rig_pivot(_body, "MainRotor", Vector3(0.0, 1.31, 0.10))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.14
	cap.bottom_radius = 0.19
	cap.height = 0.11
	cap.radial_segments = 12
	_instance(_main_rotor, cap, Vector3.ZERO, _ivory)
	for ordinal in 4:
		var blade := _rig_pivot(_main_rotor, "RotorBlade", Vector3.ZERO)
		blade.rotation.y = float(ordinal) * PI * 0.5
		var wing := PackedVector3Array([
			Vector3(0.17, 0.0, -0.074), Vector3(0.62, 0.008, -0.134), Vector3(2.89, 0.00, -0.090),
			Vector3(3.48, -0.014, -0.010), Vector3(3.33, -0.018, 0.110), Vector3(0.24, 0.0, 0.090),
		])
		_panel_on(blade, wing, Vector3(0, -0.026, 0), Vector3.UP, _rotor_skin, _rotor_tip).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_box(blade, Vector3(0.21, 0.015, 0.15), Vector3(3.19, -0.006, 0.027), _rotor_tip).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotor_blur = _rotor_blur_material()
	_rotor_disc(_main_rotor, 7.0, _rotor_blur)
	var center := Vector3(0.08, 1.034, 2.968)
	var fin := PackedVector3Array([
		Vector3(0.03, 0.49, 2.44), Vector3(0.04, 0.87, 2.60), Vector3(0.035, 1.22, 2.92),
		Vector3(0.034, 1.30, 3.28), Vector3(0.040, 0.47, 3.26),
	])
	_plate(fin, Vector3(-0.11, 0, 0), Vector3.RIGHT, _teal, _ivory, _bronze)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.23
	ring.outer_radius = 0.35
	ring.rings = 24
	ring.ring_segments = 9
	_instance(_body, ring, center, _ivory).rotation.z = PI * 0.5
	_tail_rotor = _rig_pivot(_body, "TailRotor", center + Vector3.RIGHT * 0.060)
	for ordinal in 5:
		var spoke := _rig_pivot(_tail_rotor, "FanBlade", Vector3.ZERO)
		spoke.rotation.x = float(ordinal) * TAU / 5.0
		_box(spoke, Vector3(0.031, 0.22, 0.068), Vector3(0, 0.12, 0), _rotor_skin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotor_disc(_tail_rotor, 0.55, _rotor_blur).rotation = Vector3(0, PI * 0.5, 0)
	_instance(_tail_rotor, cap, Vector3.RIGHT * 0.02, _bronze).scale = Vector3.ONE * 0.33
	_box(_body, Vector3(0.11, 0.073, 0.15), Vector3(0, 1.327, 3.21), _cream_light)


func _rotor_blur_material() -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.64, 0.85, 0.94, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.12),
		Color(1, 1, 1, 0.28), Color(1, 1, 1, 0.59), Color(1, 1, 1, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	material.albedo_color = Color("b6d9d600")
	return material


func _rotor_disc(parent: Node3D, diameter: float, material: Material) -> MeshInstance3D:
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE * diameter
	var disc := _instance(parent, plane, Vector3.ZERO, material)
	disc.rotation.x = -PI * 0.5
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disc


func _update_rotors(delta: float, throttle: float, boosting: bool) -> void:
	var airborne := _rotor_powered or not _gear_wanted or throttle > 0.08 or _hover_hold or _winch_goal > 0.0 or _bucket_goal > 0.0
	var power := 17.0 + throttle * 12.0 + absf(_vertical_speed) * 0.19 + float(boosting) * 5.0
	_rotor_speed = lerpf(_rotor_speed, power if airborne else 1.45, 1.0 - exp(-delta * (2.4 if airborne else 1.75)))
	_main_rotor.rotation.y = fposmod(_main_rotor.rotation.y + delta * _rotor_speed, TAU)
	_tail_rotor.rotation.x = fposmod(_tail_rotor.rotation.x - delta * _rotor_speed * 3.65, TAU)
	var veil := smoothstep(6.8, 21.0, _rotor_speed)
	_rotor_skin.albedo_color.a = lerpf(1.0, 0.17, veil)
	_rotor_tip.albedo_color.a = lerpf(1.0, 0.18, veil)
	_rotor_blur.albedo_color.a = veil * 0.39


func _build_sling_gear() -> void:
	_box(_body, Vector3(0.32, 0.15, 0.26), Vector3(0.80, 0.552, 0.12), _bronze)
	_box(_body, Vector3(0.32, 0.083, 0.11), Vector3(0.968, 0.532, 0.12), _navy)
	_box(_body, Vector3(0.19, 0.14, 0.20), Vector3(1.113, 0.470, 0.12), _teal)
	_winch = _rig_pivot(_body, "RescueWinch", Vector3(1.119, 0.45, 0.12))
	_winch_line = _build_sling_line(_winch)
	_winch_hook = _rig_pivot(_winch, "RescueHook", Vector3.ZERO)
	var hook := TorusMesh.new()
	hook.inner_radius = 0.062
	hook.outer_radius = 0.101
	hook.rings = 14
	hook.ring_segments = 8
	_instance(_winch_hook, hook, Vector3.DOWN * 0.103, _bronze).rotation.x = PI * 0.5
	_box(_winch_hook, Vector3(0.084, 0.047, 0.071), Vector3.ZERO, _cream_light)
	_bucket = _rig_pivot(_body, "WaterSling", Vector3(0.0, -0.456, 0.30))
	_bucket_line = _build_sling_line(_bucket)
	_bucket_vessel = _rig_pivot(_bucket, "WaterBucket", Vector3.ZERO)
	var body := CylinderMesh.new()
	body.top_radius = 0.295
	body.bottom_radius = 0.20
	body.height = 0.43
	body.radial_segments = 12
	_instance(_bucket_vessel, body, Vector3.DOWN * 0.3, _teal)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.244
	rim.outer_radius = 0.319
	rim.rings = 16
	rim.ring_segments = 8
	_instance(_bucket_vessel, rim, Vector3.DOWN * 0.078, _bronze)
	var water := CylinderMesh.new()
	water.top_radius = 0.243
	water.bottom_radius = 0.243
	water.height = 0.019
	water.radial_segments = 16
	_bucket_surface = _instance(_bucket_vessel, water, Vector3.DOWN * 0.056, _paint(Color("75d2d4"), 0.10, 0.28, 0.22))
	for index in 3:
		var angle := float(index) * TAU / 3.0
		var frame := _rig_pivot(_bucket_vessel, "BucketHarness", Vector3.ZERO)
		frame.rotation.y = angle
		var sling := _box(frame, Vector3(0.024, 0.31, 0.024), Vector3(0.130, 0.036, 0.0), _ivory)
		sling.rotation.z = 0.93
	_winch.hide()
	_bucket.hide()


func _build_sling_line(parent: Node3D) -> MeshInstance3D:
	var cable := CylinderMesh.new()
	cable.top_radius = 0.027
	cable.bottom_radius = 0.027
	cable.height = 1.0
	cable.radial_segments = 6
	var piece := _instance(parent, cable, Vector3.ZERO, _bronze)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece


func _update_sling_gear(delta: float, bank: float) -> void:
	_winch_extension = move_toward(_winch_extension, _winch_goal, delta * 2.4)
	_bucket_extension = move_toward(_bucket_extension, _bucket_goal, delta * 1.7)
	_place_sling(_winch, _winch_line, _winch_hook,
		_winch_extension, lerpf(0.24, _winch_length, _winch_extension), bank)
	_place_sling(_bucket, _bucket_line, _bucket_vessel,
		_bucket_extension, lerpf(0.20, _bucket_length, _bucket_extension), bank * 0.82)
	_bucket_surface.visible = _water > 0


func _place_sling(sling: Node3D, line: MeshInstance3D, payload: Node3D, extension: float, length: float, turn: float) -> void:
	sling.visible = extension > 0.015
	if not sling.visible:
		return
	var gravity := sling.global_transform.basis.inverse() * Vector3.DOWN
	var sway_strength := 0.025 if _hover_hold else 0.062
	var sway := Vector3(sin(_clock * 2.1) * sway_strength + turn * 0.064, 0, cos(_clock * 2.55) * sway_strength)
	var direction := (gravity + sway).normalized()
	var endpoint := direction * length
	var cable_basis := Basis(Quaternion(Vector3.DOWN, direction))
	line.transform = Transform3D(cable_basis.scaled_local(Vector3(1, length, 1)), endpoint * 0.5)
	payload.transform = Transform3D(cable_basis, endpoint)


func _build_interceptor() -> void:
	_wake_width = 0.112
	_loft(_body, [
		Vector4(-3.06, 0.023, 0.057, -0.049), Vector4(-2.52, 0.20, 0.16, -0.14),
		Vector4(-1.43, 0.41, 0.30, -0.20), Vector4(-0.45, 0.71, 0.35, -0.34),
		Vector4(1.64, 0.76, 0.32, -0.32), Vector4(2.28, 0.51, 0.20, -0.21),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	_loft(_body, [
		Vector4(-2.27, 0.060, 0.18, 0.146), Vector4(-1.75, 0.23, 0.42, 0.20),
		Vector4(-1.18, 0.32, 0.57, 0.27), Vector4(-0.70, 0.29, 0.53, 0.31),
		Vector4(-0.37, 0.19, 0.43, 0.31),
	], Vector3.ZERO, [_glass, _glass, _navy, _bronze])
	_loft(_body, [
		Vector4(-0.39, 0.19, 0.43, 0.29), Vector4(-0.07, 0.37, 0.44, 0.29),
		Vector4(1.24, 0.49, 0.41, 0.25), Vector4(2.22, 0.30, 0.23, 0.14),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	var dark_fairing := _paint(Color("203442"), 0.19, 0.42, 0.05)
	var warning := _paint(Color("c98345"), 0.17, 0.52, 0.14)
	for side in [-1.0, 1.0]:
		var wing := PackedVector3Array([
			Vector3(side * 0.34, 0.13, -1.29), Vector3(side * 0.96, 0.143, -0.90),
			Vector3(side * 3.06, 0.102, 0.55), Vector3(side * 3.13, 0.104, 0.94),
			Vector3(side * 2.89, 0.109, 1.07), Vector3(side * 1.34, 0.145, 1.43),
			Vector3(side * 0.56, 0.148, 1.32),
		])
		_plate(wing, Vector3(0, -0.142, 0), Vector3.UP, _ivory, _navy, _teal)
		var leading := PackedVector3Array([
			Vector3(side * 0.94, 0.152, -0.89), Vector3(side * 1.19, 0.147, -0.61),
			Vector3(side * 3.08, 0.111, 0.83), Vector3(side * 3.06, 0.112, 0.58),
		])
		_plate(leading, Vector3(0, -0.021, 0), Vector3.UP, dark_fairing, _navy, _bronze)
		var chevron := PackedVector3Array([
			Vector3(side * 1.95, 0.146, -0.08), Vector3(side * 2.09, 0.145, 0.02),
			Vector3(side * 2.43, 0.141, 1.16), Vector3(side * 2.31, 0.142, 1.19),
		])
		_plate(chevron, Vector3(0, -0.012, 0), Vector3.UP, warning, _teal, _teal)
		var light := _box(_body, Vector3(0.08, 0.042, 0.25), Vector3(side * 3.087, 0.122, 0.746), _cream_light)
		light.rotation.y = side * -0.11
		_pod(Vector3(side * 0.57, -0.033, 0.83), 0.355, 1.41, false)
		var inlet := _box(_body, Vector3(0.39, 0.267, 0.073), Vector3(side * 0.70, -0.007, -0.795), dark_fairing)
		inlet.rotation.y = side * -0.49
		var ramp := _box(_body, Vector3(0.427, 0.083, 0.37), Vector3(side * 0.716, 0.146, -0.662), _teal)
		ramp.rotation.y = side * -0.47
		for slat in 2:
			var strip := _box(_body, Vector3(0.31, 0.025, 0.039), Vector3(side * 0.70, -0.046 + float(slat) * 0.091, -0.835), _bronze)
			strip.rotation.y = side * -0.49
		var tail := PackedVector3Array([
			Vector3(side * 0.64, 0.227, 0.79), Vector3(side * 0.88, 0.62, 1.16),
			Vector3(side * 1.05, 1.17, 1.76), Vector3(side * 1.11, 1.11, 2.13),
			Vector3(side * 0.72, 0.22, 2.27),
		])
		_plate(tail, Vector3(side * 0.079, 0, 0), Vector3(-side, 0, 0), _ivory, _teal, _bronze)
		var fin_cap := _box(_body, Vector3(0.085, 0.079, 0.26), Vector3(side * 1.078, 1.154, 1.94), _navy)
		fin_cap.rotation.x = 0.17
		var elevon := _rig_pivot(_body, "ActiveElevon", Vector3(side * 1.86, 0.144, 1.094))
		_elevons.append(elevon)
		var flap := PackedVector3Array([
			Vector3(side * -0.64, 0.0, 0.19), Vector3(side * 0.81, -0.019, -0.14),
			Vector3(side * 0.55, -0.016, 0.18), Vector3(side * -0.61, 0.001, 0.47),
		])
		_panel_on(elevon, flap, Vector3(0, -0.052, 0), Vector3.UP, _teal, _navy)
		var brake_panel := _rig_pivot(_body, "DorsalAirBrake", Vector3(side * 0.357, 0.433, 0.43))
		_spoilers.append(brake_panel)
		var brake_face := PackedVector3Array([
			Vector3(side * -0.18, 0.005, 0), Vector3(side * 0.15, 0.005, 0.06),
			Vector3(side * 0.17, -0.012, 0.61), Vector3(side * -0.13, -0.006, 0.66),
		])
		_panel_on(brake_panel, brake_face, Vector3(0, -0.042, 0), Vector3.UP, _teal, warning)
		_box(brake_panel, Vector3(0.18, 0.020, 0.053), Vector3(0, 0.018, 0.46), _ivory)
	_box(_body, Vector3(0.23, 0.054, 0.071), Vector3(0, 0.224, 2.21), _cream_light)
	_build_gear(Vector3(0, -0.16, -1.64), Vector3(0.88, -0.22, 1.11), 0.248)
	_marking("ŞJ", Vector3(1.46, 0.177, 0.84), 0.13, _navy.albedo_color)


func _update_jet_controls(delta: float, bank: float) -> void:
	var easing := 1.0 - exp(-delta * 8.25)
	_airbrake_extension = lerpf(_airbrake_extension, _airbrake_goal, easing)
	for index in _spoilers.size():
		var side := -1.0 if index == 0 else 1.0
		_spoilers[index].rotation.x = -_airbrake_extension * 1.05
		_spoilers[index].rotation.z = side * _airbrake_extension * 0.19
		var goal := clampf(0.20 * _airbrake_extension + side * bank * 0.36, -0.38, 0.38)
		_elevons[index].rotation.x = lerpf(_elevons[index].rotation.x, goal, easing)
	if _gear_blend > 0.75:
		for wheel in _gear_wheels:
			wheel.rotation.x = fposmod(wheel.rotation.x + _thrust * delta * 39.0, TAU)


func _rig_pivot(parent: Node3D, title: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = title
	pivot.position = at
	parent.add_child(pivot)
	return pivot


func _panel_on(parent: Node3D, points: PackedVector3Array, depth: Vector3, outward: Vector3, skin: Material, rim: Material) -> MeshInstance3D:
	var sides := _surfaces([skin, rim])
	var center := Vector3.ZERO
	for point in points:
		center += point
	center /= float(points.size())
	for i in range(1, points.size() - 1):
		_triangle(sides[0], points[0], points[i], points[i + 1], outward)
		_triangle(sides[1], points[0] + depth, points[i] + depth, points[i + 1] + depth, -outward)
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var normal := (a + b) * 0.5 - center
		_triangle(sides[1], a, b, b + depth, normal)
		_triangle(sides[1], a, b + depth, a + depth, normal)
	var mesh := ArrayMesh.new()
	for surface in sides:
		surface.commit(mesh)
	return _instance(parent, mesh, Vector3.ZERO, null)


func _pod(center: Vector3, radius: float, length: float, armored: bool) -> void:
	_loft(_body, [
		Vector4(-length, radius * 0.46, radius * 0.37, -radius * 0.37),
		Vector4(-length * 0.56, radius, radius * 0.81, -radius * 0.78),
		Vector4(length * 0.62, radius, radius * 0.77, -radius * 0.78),
		Vector4(length, radius * 0.83, radius * 0.70, -radius * 0.70),
	], center, [_ivory, _teal, _navy, _bronze])
	var end := center + Vector3(0.0, 0.0, length)
	_disc(end, radius * 0.79, 0.16, _navy)
	_disc(end + Vector3.BACK * 0.096, radius * 0.64, 0.066, _bronze)
	_disc(end + Vector3.BACK * 0.137, radius * 0.46, 0.029, _jet)
	_disc(end + Vector3.BACK * 0.159, radius * 0.25, 0.028, _cream_light)
	_engines.append(end + Vector3.BACK * 0.18)
	if armored:
		for slot in 3:
			_box(_body, Vector3(radius * 0.86, 0.027, 0.050), center + Vector3(0, radius * 0.81, 0.13 + float(slot) * 0.15), _navy)


func _build_searchlight() -> void:
	var rescue_airframe := _variant == "fener" or _variant == "turna"
	var aperture := 0.19 if rescue_airframe else 0.095
	var length := 44.0 if _variant == "turna" else (39.0 if rescue_airframe else 25.0)
	var housing := Node3D.new()
	housing.name = "ProjectorGimbal"
	housing.position = Vector3(0, -0.48, -0.96) if rescue_airframe else Vector3(0, -0.43, -0.56)
	housing.rotation_degrees.x = -28.0
	_body.add_child(housing)
	var shell := SphereMesh.new()
	shell.radius = aperture + 0.037
	shell.height = 2.0 * shell.radius
	shell.radial_segments = 12
	shell.rings = 6
	_instance(housing, shell, Vector3.ZERO, _navy)
	var lens := CylinderMesh.new()
	lens.top_radius = aperture
	lens.bottom_radius = aperture
	lens.height = 0.06
	lens.radial_segments = 16
	var lens_piece := _instance(housing, lens, Vector3.FORWARD * (aperture + 0.005), _cream_light)
	lens_piece.rotation.x = PI * 0.5
	_searchlight = Node3D.new()
	_searchlight.name = "Searchlight"
	_searchlight.position = Vector3.FORWARD * (aperture + 0.06)
	housing.add_child(_searchlight)
	var spot := SpotLight3D.new()
	spot.light_color = Color("ffe4ae")
	spot.light_energy = 3.3 if rescue_airframe else 1.85
	spot.spot_range = length
	spot.spot_angle = 17.0 if rescue_airframe else 13.0
	spot.spot_attenuation = 0.55
	_searchlight.add_child(spot)
	var volume := _beam_mesh(length, aperture, 6.2 if rescue_airframe else 2.7)
	var beam_material := StandardMaterial3D.new()
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_material.vertex_color_use_as_albedo = true
	var beam := _instance(_searchlight, volume, Vector3.ZERO, beam_material)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_searchlight(false)


func _beam_mesh(length: float, opening: float, outer_width: float) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	var tint := Color("e6f7d3")
	for panel in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.FORWARD, float(panel) * PI / 3.0)
		for side in [-1.0, 1.0]:
			mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for time: float in [0.0, 0.08, 0.31, 0.60, 1.0]:
				var center := Vector3.FORWARD * time * length
				var width := lerpf(opening, outer_width, time)
				mesh.surface_set_color(Color(tint, 0.115 * (1.0 - time) * (1.0 - time)))
				mesh.surface_add_vertex(center)
				mesh.surface_set_color(Color(tint, 0.0))
				mesh.surface_add_vertex(center + axis * width * side)
			mesh.surface_end()
	return mesh


func _draw_wakes() -> void:
	if _variant == "turna" or (_thrust < 0.035 and _flare < 0.035):
		_trail_mesh.clear_surfaces()
		return
	if _variant == "marti":
		super._draw_wakes()
		return
	_trail_mesh.clear_surfaces()
	var inverse := global_transform.affine_inverse()
	var local_body := inverse * _body.global_transform
	var tint := _wake_tint.lerp(Color("ffb35d"), 0.74 * _flare)
	var afterburner := 1.0 + _flare * 0.78 if _variant == "simsek" else 1.0
	for source in _engines:
		var start := local_body * source
		var tip := start + local_body.basis.z * (0.58 + _thrust * 1.03 + _flare * 1.85) * afterburner
		var width := _wake_width + _flare * 0.047
		_ribbon(start, tip, local_body.basis.x, width, tint, 0.62)
		_ribbon(start, tip, local_body.basis.y, width, tint, 0.48)
		if _variant == "simsek":
			_ribbon(start, start.lerp(tip, 0.34 + _flare * 0.31), local_body.basis.x, width * 0.52, Color("fff3cf"), 0.58 + _flare * 0.22)
		if _history.size() < 2:
			continue
		_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _wake_material)
		var tail_length := 4.0 + _thrust * 10.0 + _flare * 11.0
		for index in _history.size() + 1:
			var moment := _body.global_transform if index == 0 else _history[index - 1]
			var point: Vector3 = inverse * (moment * source)
			var age := float(index) / float(TRAIL_STEPS)
			var trail_fade := maxf(1.0 - maxf(age, point.distance_to(start) / tail_length), 0.0)
			var edge := (inverse.basis * moment.basis.x) * (width * trail_fade)
			var opacity := trail_fade * (0.20 + _thrust * 0.15 + _flare * 0.30)
			_trail_vertex(point - edge, tint, opacity)
			_trail_vertex(point + edge, tint, opacity)
		_trail_mesh.surface_end()
