extends Node3D

signal player_hit(amount: float, source: Vector3)
signal feedback(text: String, color: Color)

const ORANGE := Color("ff9474")
const GOLD := Color("ffd28e")
const GREEN := Color("a8ffdf")

var zone_id := ""
var center := Vector3.ZERO
var radius := 10.0
var clock := 0.0
var disruption := 0.0
var inside := false
var marker: Node3D
var drones: Array[Dictionary] = []
var marks: Array[Dictionary] = []
var paints: Dictionary = {}


func sync(zone: Dictionary) -> void:
	var wanted := str(zone.get("id", ""))
	if wanted == zone_id:
		return
	clear()
	if wanted.is_empty():
		return
	zone_id = wanted
	center = zone.get("center", zone.get("position", Vector3.ZERO))
	radius = clampf(float(zone.get("radius", 10.0)), 5.0, 17.0)
	marker = Node3D.new()
	marker.position = center + Vector3.UP * 0.035
	add_child(marker)
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.055
	ring.outer_radius = radius + 0.035
	ring.rings = 56
	ring.ring_segments = 6
	_mesh(marker, ring, Vector3.ZERO, Color("f7ad663e"), true)
	var light := BoxMesh.new()
	light.size = Vector3(0.63, 0.025, 0.12)
	for i in 12:
		var angle := TAU * float(i) / 12.0
		var step := Vector3(cos(angle), 0, sin(angle)) * radius
		_mesh(marker, light, step, GOLD, true).rotation.y = -angle
	for i in clampi(int(zone.get("count", 3)), 1, 5):
		var angle := PI * 0.85 + TAU * float(i) / 3.0
		var home := center + Vector3(cos(angle), 0.0, sin(angle)) * (1.4 + float(i) * 0.62)
		_add_drone(home, i)


func clear() -> void:
	zone_id = ""
	inside = false
	clock = 0.0
	disruption = 0.0
	for row in drones:
		if is_instance_valid(row.node):
			row.node.queue_free()
	for row in marks:
		if is_instance_valid(row.node):
			row.node.queue_free()
	if is_instance_valid(marker):
		marker.queue_free()
	marker = null
	drones.clear()
	marks.clear()


func remaining() -> int:
	if zone_id.is_empty():
		return -1
	var alive := 0
	for row in drones:
		alive += int(float(row.health) > 0.0)
	return alive


func jam(seconds: float) -> void:
	if not zone_id.is_empty():
		disruption = maxf(disruption, seconds)


func tick(delta: float, player: Vector3, flying: bool) -> void:
	inside = not zone_id.is_empty() and not flying and absf(player.y - center.y) <= 2.55 and _flat(player - center).length() <= radius
	clock += delta
	disruption = move_toward(disruption, 0.0, delta)
	for idx in range(marks.size() - 1, -1, -1):
		var effect := marks[idx]
		effect.left = float(effect.left) - delta
		if float(effect.left) <= 0.0:
			effect.node.queue_free()
			marks.remove_at(idx)
	for row in drones:
		var drone: Node3D = row.node
		if float(row.health) <= 0.0:
			continue
		var home: Vector3 = row.home
		var retreat := Vector3(cos(clock * 0.8 + float(row.phase)), 0, sin(clock * 0.7 + float(row.phase)))
		var goal := home + retreat * 0.85
		var eye := player + Vector3.UP * 1.15
		var distance := drone.position.distance_to(eye)
		if inside and disruption <= 0.0 and distance > 2.0 and distance < 12.0:
			var step := _flat(player - home).limit_length(2.8)
			goal += step * 0.78
		goal.y = home.y + 1.00 + sin(clock * 2.2 + float(row.phase)) * 0.15
		var next := drone.position.move_toward(goal, delta * (0.96 if inside else 0.72))
		if _visible(drone.position, next):
			drone.position = next
		var facing := _flat(player - drone.position)
		if inside and facing.length_squared() > 0.01:
			drone.rotation.y = lerp_angle(drone.rotation.y, atan2(-facing.x, -facing.z), 1.0 - exp(-delta * 5.0))
		row.rotor.rotate_y(delta * 13.0)
		var lens: MeshInstance3D = row.lens
		if not inside or distance > 11.0 or disruption > 0.0 or not _visible(drone.position, eye):
			row.wind = 0.0
			lens.material_override = _paint(GREEN if disruption > 0.0 else GOLD, true)
			continue
		row.wait = move_toward(float(row.wait), 0.0, delta)
		if float(row.wait) > 0.0:
			lens.material_override = _paint(GOLD, true)
			continue
		row.wind = float(row.wind) + delta
		lens.material_override = _paint(ORANGE, true)
		if float(row.wind) >= 0.63:
			row.wind = 0.0
			row.wait = 2.6 + float(row.phase) * 0.16
			_line(drone.position, eye, ORANGE, 0.10)
			player_hit.emit(12.0, drone.position)


func attack(eye: Vector3, aim: Vector3, profile: Dictionary) -> bool:
	if not inside:
		return false
	var reach := float(profile.get("reach", 2.5))
	var ranged := str(profile.get("kind", "")) == "weapon"
	var chosen: Dictionary = {}
	var best := -INF
	for row in drones:
		if float(row.health) <= 0.0:
			continue
		var where: Vector3 = row.node.position
		var offset := where - eye
		var distance := offset.length()
		var alignment := aim.dot(offset.normalized())
		if distance > reach or alignment < (0.962 if ranged else 0.46) or not _visible(eye, where):
			continue
		var score := alignment * 3.0 - distance / reach
		if score > best:
			best = score
			chosen = row
	var impact := eye + aim * minf(reach, 13.0)
	if not chosen.is_empty():
		impact = chosen.node.position
		chosen.health = maxf(0.0, float(chosen.health) - float(profile.get("damage", 1.0)))
		chosen.wind = 0.0
		chosen.wait = maxf(0.55, float(chosen.wait))
		if float(chosen.health) <= 0.0:
			chosen.node.hide()
			feedback.emit("GÜVENLİK DRONU DEVRE DIŞI", GREEN)
		else:
			feedback.emit("İSABET", GOLD)
	if ranged:
		_line(eye, impact, GOLD, 0.092)
	elif not chosen.is_empty():
		_line(eye - Vector3.UP * 0.30, impact, GREEN, 0.12)
	return not chosen.is_empty()


func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)


func _visible(from: Vector3, to: Vector3) -> bool:
	if from.distance_squared_to(to) <= 0.00001 or not is_inside_tree():
		return true
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _add_drone(home: Vector3, index: int) -> void:
	var drone := Node3D.new()
	drone.name = "GüvenlikDronu%d" % (index + 1)
	drone.position = home + Vector3.UP
	add_child(drone)
	var shell := SphereMesh.new()
	shell.radial_segments = 12
	shell.rings = 6
	var chassis := _mesh(drone, shell, Vector3.ZERO, Color("3a4965"))
	chassis.scale = Vector3(0.78, 0.52, 0.68)
	var rail := BoxMesh.new()
	rail.size = Vector3(1.08, 0.09, 0.21)
	_mesh(drone, rail, Vector3(0.0, -0.08, 0.02), Color("8f6562"))
	var emitter := SphereMesh.new()
	emitter.radius = 0.115
	emitter.height = 0.21
	emitter.radial_segments = 9
	emitter.rings = 5
	var lens := _mesh(drone, emitter, Vector3(0.0, -0.02, -0.347), GOLD, true)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.47
	rim.outer_radius = 0.51
	rim.rings = 20
	rim.ring_segments = 5
	var rotor := _mesh(drone, rim, Vector3(0.0, 0.16, 0.0), Color("a9cccf"))
	for side: float in [-1.0, 1.0]:
		_mesh(rotor, emitter, Vector3(side * 0.47, 0.0, 0.0), ORANGE, true).scale = Vector3.ONE * 0.52
	drones.append({"node": drone,"home": home,"lens": lens,"rotor": rotor,"health": 50.0 + float(index) * 6.0,
		"phase": float(index) * 1.8,"wind": 0.0,"wait": 1.12 + float(index) * 0.44})


func _line(from: Vector3, end: Vector3, tint: Color, lifetime: float) -> void:
	if from.distance_to(end) < 0.1:
		return
	var beam := BoxMesh.new()
	beam.size = Vector3(0.026, 0.026, from.distance_to(end))
	var effect := _mesh(self, beam, from.lerp(end, 0.5), tint, true)
	effect.look_at(end)
	marks.append({"node": effect,"left": lifetime})


func _paint(tint: Color, glow: bool) -> StandardMaterial3D:
	var key := Vector2i(tint.to_rgba32(), int(glow))
	if paints.has(key):
		return paints[key]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = 0.75
	if tint.a < 1.0:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paints[key] = paint
	return paint


func _mesh(parent: Node3D, shape: Mesh, at: Vector3, tint: Color, glow: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = _paint(tint, glow)
	node.position = at
	if glow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
