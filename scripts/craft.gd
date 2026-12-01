extends Node3D

const TRAIL_STEPS := 18
const NOZZLE := Vector3(0.71, -0.04, 1.07)

var _body := Node3D.new()
var _trail_mesh := ImmediateMesh.new()
var _wake := MeshInstance3D.new()
var _wake_material: StandardMaterial3D
var _ivory: StandardMaterial3D
var _navy: StandardMaterial3D
var _teal: StandardMaterial3D
var _bronze: StandardMaterial3D
var _glass: StandardMaterial3D
var _jet: StandardMaterial3D
var _cream_light: StandardMaterial3D
var _thrust := 0.25
var _flare := 0.0
var _clock := 0.0
var _history: Array[Transform3D] = []
var _sample_time := 0.0


func _ready() -> void:
	_body.name = "CourierAirframe"
	add_child(_body)
	_ivory = _paint(Color("e8d9b3"), 0.08, 0.37, 0.13)
	_navy = _paint(Color("18283b"), 0.24, 0.48, 0.035)
	_teal = _paint(Color("396c72"), 0.18, 0.43, 0.08)
	_bronze = _paint(Color("a26738"), 0.40, 0.39, 0.12)
	_glass = _paint(Color("bd722c"), 0.28, 0.25, 0.33)
	_jet = _paint(Color("ff8e40"), 0.0, 0.40, 1.1)
	_cream_light = _paint(Color("ffe9a5"), 0.0, 0.40, 1.0)
	_wake_material = StandardMaterial3D.new()
	_wake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wake_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wake_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wake_material.vertex_color_use_as_albedo = true
	_wake.name = "IonWake"
	_wake.mesh = _trail_mesh
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wake)
	_build_airframe()


func reset_fx() -> void:
	_history.clear()
	_trail_mesh.clear_surfaces()
	_sample_time = 0.0
	_thrust = 0.25
	_flare = 0.0
	_body.rotation.z = 0.0


func update_fx(delta: float, throttle: float, boost: bool, bank: float) -> void:
	_clock += delta
	_thrust = lerpf(_thrust, clampf(throttle, 0.0, 1.4), 1.0 - exp(-9.0 * delta))
	_flare = lerpf(_flare, float(boost), 1.0 - exp(-9.0 * delta))
	_body.rotation.z = lerpf(_body.rotation.z, clampf(bank, -1.0, 1.0) * 0.28, 1.0 - exp(-10.0 * delta))
	_jet.emission_energy_multiplier = 0.83 + _thrust * 0.45 + _flare * 1.4 + sin(_clock * 29.0) * 0.11
	_sample_time += delta
	if _sample_time >= 1.0 / 45.0:
		_sample_time = fmod(_sample_time, 1.0 / 45.0)
		_history.push_front(_body.global_transform)
		if _history.size() > TRAIL_STEPS:
			_history.pop_back()
	_draw_wakes()


func _build_airframe() -> void:
	# Vertical octagons along the flight axis describe the ceramic central shell.
	_loft(_body, [
		Vector4(-1.68, 0.055, 0.14, -0.07), Vector4(-1.34, 0.29, 0.27, -0.13),
		Vector4(-0.62, 0.43, 0.38, -0.23), Vector4(0.33, 0.46, 0.34, -0.29),
		Vector4(1.01, 0.35, 0.27, -0.23), Vector4(1.30, 0.20, 0.14, -0.13),
	], Vector3.ZERO, [_ivory, _teal, _navy, _bronze])
	_loft(_body, [
		Vector4(-0.95, 0.055, 0.36, 0.32), Vector4(-0.68, 0.19, 0.49, 0.33),
		Vector4(-0.22, 0.245, 0.61, 0.31), Vector4(0.18, 0.21, 0.57, 0.31),
		Vector4(0.46, 0.095, 0.41, 0.30),
	], Vector3.ZERO, [_glass, _bronze, _navy, _teal])
	_box(_body, Vector3(0.56, 0.10, 0.36), Vector3(0.0, 0.29, 0.66), _navy)
	for ridge in 4:
		_box(_body, Vector3(0.47 - float(ridge) * 0.036, 0.022, 0.028), Vector3(0.0, 0.351, 0.536 + float(ridge) * 0.081), _bronze)
	_box(_body, Vector3(0.25, 0.052, 0.036), Vector3(0.0, 0.223, 1.256), _cream_light)
	for side in [-1.0, 1.0]:
		_build_wing(side)
		var pod_offset := Vector3(side * NOZZLE.x, -0.04, 0.0)
		_loft(_body, [
			Vector4(-0.68, 0.055, 0.045, -0.055), Vector4(-0.30, 0.163, 0.16, -0.13),
			Vector4(0.30, 0.192, 0.22, -0.22), Vector4(0.85, 0.190, 0.19, -0.18),
			Vector4(1.11, 0.143, 0.14, -0.14),
		], pod_offset, [_ivory, _teal, _navy, _bronze])
		_disc(pod_offset + Vector3(0, 0, 1.104), 0.154, 0.125, _navy)
		_disc(pod_offset + Vector3(0, 0, 1.181), 0.119, 0.042, _bronze)
		_disc(pod_offset + Vector3(0, 0, 1.207), 0.088, 0.017, _jet)
		_disc(pod_offset + Vector3(0, 0, 1.218), 0.052, 0.014, _cream_light)
		for groove in 3:
			_box(_body, Vector3(0.12, 0.017, 0.024), pod_offset + Vector3(0.0, 0.187, 0.55 + float(groove) * 0.078), _navy)
		var fin := PackedVector3Array([
			Vector3(side * 0.85, 0.10, 0.48), Vector3(side * 1.07, 0.45, 0.76),
			Vector3(side * 1.10, 0.45, 1.02), Vector3(side * 0.88, 0.11, 1.12),
		])
		_plate(fin, Vector3(side * 0.048, 0, 0), Vector3(-side, 0.25, 0), _ivory, _teal, _bronze)


func _build_wing(side: float) -> void:
	var planform := PackedVector3Array([
		Vector3(side * 0.33, 0.14, -0.90), Vector3(side * 0.65, 0.14, -0.55),
		Vector3(side * 1.56, -0.01, 0.42), Vector3(side * 1.57, 0.02, 0.64),
		Vector3(side * 1.37, 0.08, 0.84), Vector3(side * 0.36, 0.13, 0.98),
	])
	_plate(planform, Vector3(0, -0.114, 0), Vector3.UP, _ivory, _navy, _teal)
	var stripe := PackedVector3Array([
		Vector3(side * 0.94, 0.082, -0.22), Vector3(side * 1.08, 0.061, -0.08),
		Vector3(side * 1.33, 0.066, 0.80), Vector3(side * 1.18, 0.086, 0.827),
	])
	_plate(stripe, Vector3(0, -0.01, 0), Vector3.UP, _teal, _teal, _teal)
	var lamp := _box(_body, Vector3(0.14, 0.028, 0.046), Vector3(side * 1.47, 0.043, 0.65), _cream_light)
	lamp.rotation.y = side * 0.59
	var trim := _box(_body, Vector3(0.25, 0.029, 0.031), Vector3(side * 1.08, 0.105, 0.867), _bronze)
	trim.rotation.y = side * 0.12


func _loft(parent: Node3D, sections: Array, offset: Vector3, palette: Array) -> void:
	var rings: Array[PackedVector3Array] = []
	for section: Vector4 in sections:
		var z := section.x
		var w := section.y
		var top := section.z
		var base := section.w
		var depth := top - base
		var ring := PackedVector3Array([
			Vector3(-w * 0.60, top, z), Vector3(w * 0.60, top, z),
			Vector3(w, top - depth * 0.33, z), Vector3(w * 0.89, base + depth * 0.23, z),
			Vector3(w * 0.53, base, z), Vector3(-w * 0.53, base, z),
			Vector3(-w * 0.89, base + depth * 0.23, z), Vector3(-w, top - depth * 0.33, z),
		])
		rings.append(ring)
	var builders := _surfaces(palette)
	var strips := [0, 0, 1, 2, 2, 2, 1, 0]
	for step in rings.size() - 1:
		var a := rings[step]
		var b := rings[step + 1]
		for index in 8:
			var next := (index + 1) % 8
			var outward := Vector3((a[index].x + a[next].x) * 0.5, (a[index].y + a[next].y) * 0.5 - (a[0].y + a[4].y) * 0.5, 0.0)
			var builder: SurfaceTool = builders[strips[index]]
			_triangle(builder, a[index], a[next], b[next], outward)
			_triangle(builder, a[index], b[next], b[index], outward)
	var last := rings.size() - 1
	for index in range(1, 7):
		_triangle(builders[3], rings[0][0], rings[0][index], rings[0][index + 1], Vector3.FORWARD)
		_triangle(builders[3], rings[last][0], rings[last][index], rings[last][index + 1], Vector3.BACK)
	_join_surfaces(parent, builders, offset)


func _plate(points: PackedVector3Array, depth: Vector3, outward: Vector3, top: Material, bottom: Material, edge: Material) -> void:
	var builders := _surfaces([top, bottom, edge])
	var center := Vector3.ZERO
	for point in points:
		center += point
	center /= float(points.size())
	for index in range(1, points.size() - 1):
		_triangle(builders[0], points[0], points[index], points[index + 1], outward)
		_triangle(builders[1], points[0] + depth, points[index] + depth, points[index + 1] + depth, -outward)
	for index in points.size():
		var a := points[index]
		var b := points[(index + 1) % points.size()]
		var edge_normal := (a + b) * 0.5 - center
		_triangle(builders[2], a, b, b + depth, edge_normal)
		_triangle(builders[2], a, b + depth, a + depth, edge_normal)
	_join_surfaces(_body, builders, Vector3.ZERO)


func _surfaces(palette: Array) -> Array[SurfaceTool]:
	var builders: Array[SurfaceTool] = []
	for material: Material in palette:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material)
		builders.append(surface)
	return builders


func _join_surfaces(parent: Node3D, builders: Array[SurfaceTool], offset: Vector3) -> void:
	var mesh := ArrayMesh.new()
	for builder in builders:
		builder.commit(mesh)
	_instance(parent, mesh, offset, null)


func _triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(outward) < 0.0:
		builder.set_normal(-normal)
		builder.add_vertex(a)
		builder.add_vertex(c)
		builder.add_vertex(b)
	else:
		builder.set_normal(normal)
		builder.add_vertex(a)
		builder.add_vertex(b)
		builder.add_vertex(c)


func _disc(center: Vector3, radius: float, depth: float, material: Material) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius * 0.97
	cylinder.height = depth
	cylinder.radial_segments = 12
	cylinder.rings = 1
	var disc := _instance(_body, cylinder, center, material)
	disc.rotation.x = PI * 0.5


func _box(parent: Node3D, size: Vector3, center: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _instance(parent, box, center, material)


func _instance(parent: Node3D, mesh: Mesh, center: Vector3, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = center
	parent.add_child(piece)
	return piece


func _paint(color: Color, metal: float, roughness: float, emission: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = roughness
	material.emission_enabled = emission > 0.0
	material.emission = color
	material.emission_energy_multiplier = emission
	return material


func _draw_wakes() -> void:
	_trail_mesh.clear_surfaces()
	var inverse := global_transform.affine_inverse()
	var body_to_wake := inverse * _body.global_transform
	var wake_color := Color("67d9ec").lerp(Color("ff9c43"), 0.22 + _flare * 0.78)
	for side in [-1.0, 1.0]:
		var origin := Vector3(NOZZLE.x * side, NOZZLE.y, 1.23)
		var start := body_to_wake * origin
		var spark_length := 0.72 + _thrust * 0.83 + _flare * 1.8
		var tip := body_to_wake * (origin + Vector3(0, 0, spark_length))
		_ribbon(start, tip, body_to_wake.basis.x, 0.095 + _flare * 0.052, wake_color, 0.58)
		_ribbon(start, tip, body_to_wake.basis.y, 0.095 + _flare * 0.052, wake_color, 0.51)
		_ribbon(start, start.lerp(tip, 0.44), body_to_wake.basis.x, 0.052, Color("fff1bf"), 0.79)
		if _history.size() < 2:
			continue
		var tail_length := 5.0 + _thrust * 8.0 + _flare * 9.0
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _wake_material)
			for index in _history.size() + 1:
				var moment := _body.global_transform if index == 0 else _history[index - 1]
				var relative := inverse * moment
				var center := relative * origin
				var age := float(index) / float(TRAIL_STEPS)
				var distance := start.distance_to(center)
				var fade := maxf(age, distance / tail_length)
				var width := (0.08 + _flare * 0.10) * (1.0 + sin(age * PI) * 0.3) * maxf(1.0 - fade, 0.0)
				var opacity := (0.17 + _thrust * 0.16 + _flare * 0.33) * maxf(1.0 - fade, 0.0)
				var edge := relative.basis * axis * width
				_trail_vertex(center - edge, wake_color, opacity)
				_trail_vertex(center + edge, wake_color, opacity)
			_trail_mesh.surface_end()


func _ribbon(start: Vector3, tip: Vector3, axis: Vector3, width: float, tint: Color, opacity: float) -> void:
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _wake_material)
	_trail_vertex(start - axis * width, tint, opacity)
	_trail_vertex(start + axis * width, tint, opacity)
	_trail_vertex(start.lerp(tip, 0.43) - axis * width * 0.57, tint, opacity * 0.54)
	_trail_vertex(start.lerp(tip, 0.43) + axis * width * 0.57, tint, opacity * 0.54)
	_trail_vertex(tip, tint, 0.0)
	_trail_mesh.surface_end()


func _trail_vertex(vertex: Vector3, tint: Color, opacity: float) -> void:
	tint.a = opacity
	_trail_mesh.surface_set_color(tint)
	_trail_mesh.surface_add_vertex(vertex)
