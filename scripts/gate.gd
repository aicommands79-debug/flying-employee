extends Node3D

const FRAME := Color("305968")
const INACTIVE := Color("81bdba")
const ACTIVE := Color("9effe3")
const SPECIAL := Color("ffcf87")
const LOST := Color("c57682")

var radius := 7.0
var has_hazard := false
var ordinal := 0
var landing := false
var state := 0
var illusion: Node3D
var hazard: Node3D
var label: Label3D
var lit: StandardMaterial3D
var flare: StandardMaterial3D
var segments: Node3D


func build(size: float, index: int, finish: bool, danger: bool, station: bool = false) -> void:
	radius = size
	ordinal = index
	landing = finish
	has_hazard = danger
	name = "BakimIstasyonu" if station else ("FinisKapisi" if landing else "Kapi%02d" % index)
	lit = _ink(INACTIVE)
	flare = _ink(Color(0.59, 1.0, 0.92, 0.14))
	var structure := _ink(FRAME)
	var brass := _ink(Color("bc946c"))
	_torus(self, radius + 0.085, 0.26, structure)
	_torus(self, radius + 0.34, 0.061, brass)
	_torus(self, radius - 0.045, 0.068, lit)
	illusion = _torus(self, radius - 0.045, 0.28, flare)
	segments = Node3D.new()
	add_child(segments)
	var clasp := BoxMesh.new()
	clasp.size = Vector3(1.38, 0.23, 0.60)
	var filament := BoxMesh.new()
	filament.size = Vector3(1.04, 0.085, 0.62)
	var tiny := BoxMesh.new()
	tiny.size = Vector3(0.42, 0.075, 0.42)
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var direction := Vector3(cos(angle), sin(angle), 0.0)
		_shape(self, clasp, brass, direction * (radius + 0.19), angle + PI / 2.0)
		_shape(self, filament, lit, direction * (radius - 0.27), angle + PI / 2.0)
		_shape(segments, tiny, lit, direction * (radius + 0.95), angle)
	if landing:
		_torus(self, radius + 0.95, 0.088, lit)
		_torus(self, radius + 1.26, 0.037, brass)
	label = Label3D.new()
	label.text = "BAKIM" if station else ("FİNİŞ" if landing else "%02d" % index)
	label.font_size = 60
	label.outline_size = 11
	label.outline_modulate = Color("192637")
	label.pixel_size = 0.022
	label.position = Vector3(0.0, radius + (2.0 if landing else 1.28), 0.43)
	label.shaded = false
	add_child(label)
	if has_hazard:
		_make_hazard()
	set_state(0)


func set_hazard_enabled(enabled: bool) -> void:
	has_hazard = enabled and is_instance_valid(hazard)
	if is_instance_valid(hazard):
		hazard.visible = has_hazard


func set_state(value: int) -> void:
	state = value
	var color := ACTIVE if state == 1 else INACTIVE
	if landing and state <= 1:
		color = SPECIAL if state == 1 else Color("cba579")
	elif state == 2:
		color = Color("5aafa9")
	elif state == 3:
		color = LOST
	lit.albedo_color = color
	label.modulate = color
	flare.albedo_color = Color(color, 0.16 if state == 1 else 0.055)
	illusion.visible = state <= 1
	segments.visible = state == 1 or landing


func animate(clock: float, race_time: float) -> void:
	if state == 1:
		segments.rotation.z = sin(clock * 1.36) * 0.17
		illusion.scale = Vector3.ONE * (1.0 + sin(clock * 3.2) * 0.008)
	if has_hazard:
		var offset := hazard_offset(race_time)
		hazard.position = Vector3(offset.x, offset.y, 0.16)
		hazard.rotation.z = clock * (0.75 if ordinal % 2 == 0 else -0.75)


func hazard_offset(race_time: float) -> Vector2:
	var side := 1.0 if ordinal % 2 == 0 else -1.0
	var phase := race_time * 2.05 + ordinal * 0.82
	return Vector2(side * 3.15 + sin(phase) * 1.8, cos(phase * 0.79) * 1.85)


func _make_hazard() -> void:
	hazard = Node3D.new()
	hazard.name = "Turbulans"
	add_child(hazard)
	var soft := _ink(Color("ff756448"))
	var hot := _ink(Color("ff8977"))
	var pale := _ink(Color("ffe0ab"))
	_torus(hazard, 2.02, 0.10, hot)
	_torus(hazard, 1.75, 0.05, pale)
	_torus(hazard, 2.21, 0.15, soft)
	var core := SphereMesh.new()
	core.radius = 1.82
	core.height = 3.64
	core.radial_segments = 12
	core.rings = 6
	_shape(hazard, core, soft, Vector3.ZERO, 0.0)
	var axis := BoxMesh.new()
	axis.size = Vector3(1.92, 0.19, 0.46)
	_shape(hazard, axis, hot, Vector3.ZERO, PI * 0.25)
	_shape(hazard, axis, hot, Vector3.ZERO, PI * -0.25)
	var slash := BoxMesh.new()
	slash.size = Vector3(0.74, 0.13, 0.21)
	for i in 4:
		var angle := TAU * float(i) / 4.0
		_shape(hazard, slash, hot, Vector3(cos(angle), sin(angle), 0.19) * 2.39, angle)


func _ink(hue: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = hue
	if hue.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _torus(parent: Node3D, center: float, width: float, material: Material) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = center - width
	ring.outer_radius = center + width
	ring.rings = 64
	ring.ring_segments = 8
	var instance := _shape(parent, ring, material, Vector3.ZERO, 0.0)
	instance.rotation.x = PI / 2.0
	return instance


func _shape(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, angle: float) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	item.position = at
	item.rotation.z = angle
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item
