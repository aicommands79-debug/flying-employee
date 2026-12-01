extends Node3D

const Story := preload("res://scripts/story.gd")

var finish_time := -1.0
var progress_m := 0.0
var _call_sign: Label3D
var display_name := ""

var _slot := 0
var _chapter := 0
var _pace_scale := 1.0
var _waypoints := PackedVector3Array()
var _length := 0.0
var _segment := 0
var _clock := 0.0
var _forward_speed := 23.0
var _wake: MeshInstance3D


func setup(points: Array, slot: int, chapter: int, pace_scale: float, radius: float, hazards: Array = []) -> void:
	assert(points.size() >= 2)
	_slot = clampi(slot, 0, 1)
	_chapter = maxi(chapter, 0)
	_pace_scale = clampf(pace_scale, 0.75, 1.25)
	display_name = Story.opponent_names()[_slot]
	name = display_name
	_waypoints.clear()
	for i in points.size():
		var center: Vector3 = points[i]
		_waypoints.append(center + _gate_offset(i, radius, i in hazards))
	_length = _waypoints[0].z - _waypoints[-1].z
	if not is_instance_valid(_wake):
		_build_airframe()
	reset()


func reset() -> void:
	finish_time = -1.0
	progress_m = 0.0
	_segment = 0
	_clock = 0.0
	_forward_speed = 23.0
	position = _waypoints[0]
	rotation = Vector3.ZERO
	_wake.scale.z = 0.22


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera) and is_instance_valid(_call_sign):
		var depth := (camera.global_position - _call_sign.global_position).dot(camera.global_basis.z)
		_call_sign.scale = Vector3.ONE * clampf(depth / 20.0, 0.10, 1.0)


func tick(delta: float) -> void:
	if finish_time >= 0.0:
		# Leave the finish gate open while the other couriers cross it.
		_forward_speed = move_toward(_forward_speed, 0.0, delta * 49.0)
		position.z -= _forward_speed * delta
		rotation = rotation.lerp(Vector3.ZERO, 1.0 - exp(-delta * 6.0))
		_wake.scale.z = 0.22 + _forward_speed * 0.018
		return
	var target := _speed_target()
	_forward_speed = move_toward(_forward_speed, target, delta * 27.0)
	var advance := _forward_speed * delta
	if progress_m + advance >= _length:
		finish_time = _clock + (_length - progress_m) / _forward_speed
	progress_m = minf(progress_m + advance, _length)
	_clock += delta
	var z := _waypoints[0].z - progress_m
	while _segment < _waypoints.size() - 2 and z < _waypoints[_segment + 1].z:
		_segment += 1
	var before := _waypoints[_segment]
	var after := _waypoints[_segment + 1]
	var fractional := clampf(inverse_lerp(before.z, after.z, z), 0.0, 1.0)
	var softened := lerpf(fractional, smoothstep(0.0, 1.0, fractional), 0.23)
	var previous := position
	position = before.lerp(after, softened)
	position.z = z
	var heading := (position - previous).normalized()
	var tilt := Vector3(asin(heading.y), atan2(-heading.x, -heading.z), -heading.x * 0.44)
	rotation = rotation.lerp(tilt, 1.0 - exp(-delta * 7.5))
	_wake.scale.z = 0.22 + _forward_speed * 0.027 + sin(_clock * 24.0) * 0.052


func _gate_offset(index: int, radius: float, hazard: bool) -> Vector3:
	var side := -1.0 if _slot == 0 else 1.0
	if hazard:
		var open_side := -1.0 if index % 2 == 0 else 1.0
		var spread := 0.39 if _slot == 0 else 0.67
		return Vector3(radius * open_side * spread, -side * radius * 0.23, 0.0)
	var weave := sin(float(index) * 1.34 + _slot) * 0.06
	return Vector3(radius * side * (0.42 + weave), -side * radius * 0.19, 0.0)


func _speed_target() -> float:
	var fraction := progress_m / _length
	var before := _waypoints[_segment]
	var after := _waypoints[_segment + 1]
	var climb_and_turn := Vector2(after.x - before.x, after.y - before.y).length() / (before.z - after.z)
	var careful := clampf(climb_and_turn * 4.0, 0.0, 2.6)
	if _slot == 0:
		var end_burst := smoothstep(0.69, 0.90, fraction) * 3.3
		return (30.0 + _chapter * 1.25 + end_burst + sin(_clock * 0.85) - careful * 0.55) * _pace_scale
	var straight_burst := pow(maxf(0.0, sin(fraction * TAU * 2.0 + 0.10)), 4.0) * 5.6
	return (31.9 + _chapter * 1.65 + straight_burst + sin(_clock * 1.32 + 0.9) * 1.65 - careful) * _pace_scale


func _build_airframe() -> void:
	var airframe := Node3D.new()
	airframe.name = "Airframe"
	add_child(airframe)
	var hue := Color("c98973") if _slot == 0 else Color("9b96da")
	var beacon_tint := Color("ffb57c") if _slot == 0 else Color("c2b4ff")
	var shell := _paint(hue, 0.08)
	var rim := _paint(Color("ecd1a8") if _slot == 0 else Color("d2e2f3"), 0.045)
	var under := _paint(Color("35465d"), 0.02)
	var lamp := _paint(beacon_tint, 1.1)
	var canopy := _paint(Color("893c3e") if _slot == 0 else Color("4e438b"), 0.23)
	var hull := _capsule(airframe, Vector3(0.0, -0.04, 0.06), Vector3(0.43, 0.31, 1.57), shell)
	hull.name = "CentralShell"
	_capsule(airframe, Vector3(0.0, 0.27, -0.37), Vector3(0.22, 0.27, 0.63), canopy)
	_capsule(airframe, Vector3(0.0, -0.22, -0.04), Vector3(0.32, 0.23, 1.21), under)
	_capsule(airframe, Vector3(0.0, 0.0, -1.14), Vector3(0.21, 0.14, 0.37), rim)
	for side: float in [-1.0, 1.0]:
		_wing(airframe, side, shell, rim, under)
		_capsule(airframe, Vector3(side * 0.7, -0.12, 0.47), Vector3(0.22, 0.20, 0.82), under)
		_capsule(airframe, Vector3(side * 0.7, -0.12, 1.19), Vector3(0.12, 0.12, 0.12), lamp)
		_capsule(airframe, Vector3(side * 1.51, 0.04, 0.88), Vector3(0.08, 0.07, 0.15), lamp)
	_wake = MeshInstance3D.new()
	_wake.name = "IonWake"
	_wake.position = Vector3(0.0, -0.18, 2.2)
	_wake.mesh = _wake_geometry()
	var translucent := _paint(Color(beacon_tint, 0.36), 0.85)
	translucent.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	translucent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	translucent.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wake.material_override = translucent
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wake)
	var call_sign := Label3D.new()
	_call_sign = call_sign
	call_sign.name = "CallSign"
	call_sign.text = display_name
	call_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	call_sign.modulate = beacon_tint.lightened(0.3)
	call_sign.outline_modulate = Color("18263a")
	call_sign.outline_size = 10
	call_sign.font_size = 42
	call_sign.pixel_size = 0.014
	call_sign.position.y = 0.96
	add_child(call_sign)


func _wing(airframe: Node3D, side: float, shell: Material, rim: Material, under: Material) -> void:
	var points := PackedVector3Array([
		Vector3(side * 0.27, 0.02, -0.61), Vector3(side * 0.65, 0.03, -0.27),
		Vector3(side * 1.61, 0.09, 0.90), Vector3(side * 1.11, 0.04, 0.81),
		Vector3(side * 0.36, -0.07, 1.17), Vector3(side * 0.66, 0.14, 0.37),
		Vector3(side * 0.62, -0.19, 0.45),
	])
	var panel := ArrayMesh.new()
	_face_surface(panel, points, [5, 1, 0, 5, 2, 1, 5, 3, 2, 5, 4, 3, 5, 0, 4], shell, side)
	_face_surface(panel, points, [6, 0, 1, 6, 1, 2, 6, 2, 3, 6, 3, 4, 6, 4, 0], under, side)
	_face_surface(panel, points, [5, 2, 1, 5, 3, 2], rim, side, 0.008)
	var instance := MeshInstance3D.new()
	instance.mesh = panel
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	airframe.add_child(instance)


func _face_surface(mesh: ArrayMesh, points: PackedVector3Array, indices: Array, material: Material, side: float, lift: float = 0.0) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for i in range(0, indices.size(), 3):
		surface.set_smooth_group(-1)
		surface.add_vertex(points[indices[i]] + Vector3.UP * lift)
		surface.add_vertex(points[indices[i + (1 if side > 0.0 else 2)]] + Vector3.UP * lift)
		surface.add_vertex(points[indices[i + (2 if side > 0.0 else 1)]] + Vector3.UP * lift)
	surface.generate_normals()
	surface.commit(mesh)


func _wake_geometry() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.70
		var tip := Vector3(x, 0.02, 2.2)
		var origin := Vector3(x, 0.06, -1.02)
		for fin: Vector3 in [Vector3(0.085, 0.0, 0.0), Vector3(0.0, 0.085, 0.0)]:
			surface.add_vertex(origin - fin)
			surface.add_vertex(origin + fin)
			surface.add_vertex(tip)
	return surface.commit()


func _paint(hue: Color, emission: float) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = hue
	surface.roughness = 0.5
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.emission_enabled = true
	surface.emission = Color(hue, 1.0)
	surface.emission_energy_multiplier = emission
	return surface


func _capsule(parent: Node3D, at: Vector3, extents: Vector3, paint: Material) -> MeshInstance3D:
	var geometry := SphereMesh.new()
	geometry.radius = 1.0
	geometry.height = 2.0
	geometry.radial_segments = 12
	geometry.rings = 6
	var instance := MeshInstance3D.new()
	instance.mesh = geometry
	instance.scale = extents
	instance.position = at
	instance.material_override = paint
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
