extends Node3D

signal cue(text: String, color: Color)
signal ended(success: bool, quality: int, reason: String)

const Actor := preload("res://scripts/company_actor.gd")
const AMBER := Color("#ffc881")
const MINT := Color("#83efd5")
const RED := Color("#ff856f")
const VIOLET := Color("#ce9aff")
const HULL := Color("#364961")
const IVORY := Color("#e4dcc3")
const BLUE := Color("#74c6ed")
const MOVING := ["escort", "convoy", "rail", "lure", "ascent"]

var job: Dictionary = {}
var target := Vector3.ZERO
var target_name := ""
var detail := ""
var progress := -1.0
var phase := 0
var running := false
var _pois: Dictionary
var _ground: Callable
var _step: Dictionary
var _stage: Node3D
var _marker: Node3D
var _unit: Node3D
var _troupe: Array[Node3D] = []
var _enemies: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _material: Dictionary = {}
var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _time := 0.0
var _work := 0.0
var _journey := 0.0
var _ready_to_move := false
var _cooldown := 0.0
var _shield := 4
var _enemy_timer := 0.0
var _warning := false
var _warning_at := Vector3.ZERO
var _tone := 0.0
var _tone_lock := 0.0
var _has_cargo := false
var _passengers := 0
var _glass_wear := 0.0


func begin(row: Dictionary, pois: Dictionary, context := {}) -> bool:
	clear()
	var steps: Array = row.get("steps", [])
	if steps.is_empty():
		return false
	for step: Dictionary in steps:
		if not pois.has(step.at) or (not str(step.to).is_empty() and not pois.has(step.to)):
			return false
	job = row
	_pois = pois
	_ground = context.get("ground_height", Callable())
	running = true
	resume_stage(0)
	return true


func clear() -> void:
	_dispose_stage()
	running = false
	job = {}
	_pois = {}
	_ground = Callable()
	progress = -1.0
	phase = 0
	detail = ""
	target_name = ""
	_has_cargo = false
	_passengers = 0
	_glass_wear = 0.0


func _dispose_stage() -> void:
	if is_instance_valid(_stage):
		_stage.free()
	_stage = null
	_unit = null
	_marker = null
	_troupe.clear()
	_enemies.clear()
	_flashes.clear()


func resume_stage(index: int) -> void:
	if not running:
		return
	phase = clampi(index, 0, job.steps.size() - 1)
	_has_cargo = false
	_passengers = 0
	for i in phase:
		match str(job.steps[i].kind):
			"load": _has_cargo = true
			"hoist": _passengers += 1
			"deliver":
				_has_cargo = false
				_passengers = 0
	_open_stage()


func _open_stage() -> void:
	_dispose_stage()
	_stage = Node3D.new()
	_stage.name = "SeferHedefi"
	add_child(_stage)
	_step = job.steps[phase]
	var kind := str(_step.kind)
	_start = _pois[_step.at].position
	_end = _pois[_step.to].position if not str(_step.to).is_empty() else _start
	_time = 0.0
	_work = 0.0
	_journey = 0.0
	_ready_to_move = false
	_shield = 4
	_cooldown = 0.0
	_enemy_timer = 4.5
	_warning = false
	_tone_lock = 0.0
	target_name = "%s · %s" % [str(_pois[_step.at].name), str(_step.label)]
	detail = str(_step.label)
	target = _start
	match kind:
		"duel":
			for i in int(_step.count):
				var craft := _airframe(_stage, RED if job.realm != "embers" else VIOLET, job.realm == "embers")
				craft.scale = Vector3.ONE * 1.35
				_enemies.append({"node": craft, "hp": 3, "offset": TAU * i / float(_step.count)})
			_position_enemies()
			target = _enemies[0].node.position
		"escort", "convoy", "rail", "lure", "ascent":
			if kind in ["rail", "lure"]:
				_start.y = _floor_y(_start)
				_end.y = _floor_y(_end)
			else:
				_start.y += 29.0
				_end.y += 88.0 if kind == "ascent" else 29.0
			var amount := int(_step.count) if kind != "rail" else 4
			for i in amount:
				var model: Node3D
				if kind == "rail":
					model = _carriage(i)
				elif kind == "lure":
					model = _calf()
				elif job.chapter == 12:
					model = _courier()
				else:
					model = _airframe(_stage, AMBER if i == 0 else BLUE)
				_troupe.append(model)
			_position_troupe()
			target = _troupe[0].position
		"gate":
			target.y += 29.0
			_ring(_stage, target, 9.0, MINT).rotation.x = PI / 2.0
		"scan":
			_unit = _terminal(BLUE)
			_unit.position = _start
			target.y += 11.0
		"sync":
			_unit = _terminal(AMBER)
			_unit.position = _start
			target.y += 2.0
		"hoist", "farewell", "visit", "guard":
			target += Vector3(3.0, 0.0, 2.0)
			if kind == "hoist" and phase > 0:
				target += Vector3(-8.0, 0.0, -3.0)
			if kind == "hoist":
				var roof_height := 3.0 if job.chapter == 5 else 4.6
				if job.chapter == 5:
					var tram := _carriage(0)
					tram.position = target
				else:
					var roof := _box(_stage, target + Vector3.UP * (roof_height * 0.5), Vector3(5.8, roof_height, 4.0), HULL)
					_box(roof, Vector3.UP * (roof_height * 0.5), Vector3(6.5, 0.17, 4.7), MINT)
					_box(roof, Vector3(0.0, 0.12, 2.02), Vector3(3.8, 1.45, 0.07), BLUE)
				target.y += roof_height
			_unit = Actor.new()
			_unit.configure("selin" if kind == "farewell" else ("narin" if kind == "hoist" else "mert"))
			_stage.add_child(_unit)
			_unit.position = target
			if kind == "farewell":
				_box(_stage, target + Vector3(0.75, 0.45, -0.2), Vector3(0.8, 0.9, 1.15), HULL)
				_box(_stage, target + Vector3(0.75, 0.96, -0.2), Vector3(0.45, 0.08, 0.62), AMBER)
		_:
			_unit = _parcel()
			_unit.position = target
	_marker = _ring(_stage, target, 2.4 if kind not in ["duel", "gate"] else 5.5, VIOLET if kind == "duel" else MINT)
	progress = float(phase) / job.steps.size()


func tick(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, _stats: Dictionary, context: Dictionary = {}) -> void:
	if not running:
		return
	_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_tick_flashes(delta)
	var kind := str(_step.kind)
	match kind:
		"duel": _duel(delta, p, flying, context)
		"escort", "convoy", "rail", "lure", "ascent": _follow(delta, p, flying, held)
		"sync": _tune(delta, p, pressed)
		"gate":
			detail = "Havadaki turkuaz halkanın merkezinden geç."
			if flying and p.distance_to(target) <= 19.0:
				_next()
		_: _service(delta, p, speed, flying, held, pressed, context)
	if running:
		var partial := _journey if kind in MOVING else _work
		progress = clampf((phase + clampf(partial, 0, 0.98)) / float(job.steps.size()), 0.0, 1.0)
		_marker.position = target + Vector3.UP * (1.0 + sin(_time * 2.1) * 0.3)
		if is_instance_valid(_unit) and _unit.has_method("animate"):
			_unit.animate(delta, Vector3.ZERO, false)


func _service(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, context: Dictionary) -> void:
	var kind := str(_step.kind)
	var flat := Vector2(p.x - target.x, p.z - target.z).length()
	var height := p.y - target.y
	match kind:
		"scan":
			var close := p.distance_to(target) <= 65.0
			_work = minf(1.0, _work + delta / 2.4) if held and close else _work
			detail = "İşarete yaklaş. Görev düğmesini basılı tut · Sinyal %%%d" % roundi(_work * 100)
		"hoist":
			var stable := flying and str(context.get("vehicle", "")) == "turna" and speed <= 13.0 and flat <= 18.0 and height >= 1.0 and height <= 25.0
			_work = move_toward(_work, 1.0 if stable and held else 0.0, delta * (0.47 if stable and held else 0.14))
			detail = "Turna’yı işaret üzerinde yavaşlat. Görev’e basılı tut · Vinç %%%d" % roundi(_work * 100)
			if _work >= 1.0:
				_passengers += 1
		"visit", "guard", "farewell":
			detail = "Platforma in ve işarete yürü. Görev düğmesiyle konuş."
			if kind == "guard" and int(context.get("hostile_count", -1)) != 0:
				detail = "Platforma in. İşaretli alanda güvenlik dronlarını silahınla uzaklaştır."
				return
			if not flying and flat <= 7.5 and absf(height) <= 4.0 and pressed:
				_work = 1.0
		_:
			detail = "Yük alanına yaklaş, alçal ve yavaşla. Görev düğmesine dokun."
			if job.chapter == 2 and _has_cargo:
				if flying and speed > 34.0:
					_glass_wear = minf(28.0, _glass_wear + delta * 1.6)
				detail = "Cam %%%d sağlam. 34 m/s altında taşı, limana alçal ve Görev’e dokun." % (100 - roundi(_glass_wear))
			if flat <= (22.0 if flying else 12.0) and absf(height) <= 18 and (not flying or speed <= 25.0) and pressed:
				_has_cargo = kind == "load"
				if kind == "deliver":
					_passengers = 0
				_work = 1.0
	if _work >= 1.0:
		_next()


func _tune(delta: float, p: Vector3, pressed: bool) -> void:
	var close := p.distance_to(target) <= 48.0
	_tone_lock = maxf(0, _tone_lock - delta)
	_tone = 0.5 + 0.5 * sin(_time * 1.75)
	var aligned := _tone >= 0.32 and _tone <= 0.72
	var channel := "UYUMLU · Şimdi Görev’e dokun" if aligned else "Ton aranıyor…"
	detail = "%s  |  Sinyal %%%d" % [channel, roundi(_tone * 100)] if close else "Vericiye 48 m kadar yaklaş; iki uyumlu tonu yakala."
	_marker.scale = Vector3.ONE * (0.7 + _tone * 0.8)
	if not close or not pressed or _tone_lock > 0.0:
		return
	_tone_lock = 0.45
	if aligned:
		_work += 0.5
		if _work >= 1.0:
			_next()
		else:
			cue.emit("İlk ses oturdu. İkinci tonu yakala.", MINT)
	else:
		cue.emit("Ton kaçtı. İbre ortadayken tekrar dokun.", AMBER)


func _follow(delta: float, p: Vector3, flying: bool, held: bool) -> void:
	var kind := str(_step.kind)
	var close := flying and p.distance_to(target) <= (120.0 if kind == "ascent" else 94.0)
	if kind == "lure":
		detail = "Turna’yı yavruya yaklaştır. Görev’e basılı tutarak çağır · %%%d" % roundi(_journey * 100)
		close = close and held
	else:
		detail = "Kılavuza yaklaş ve görüş mesafesinde uç · Yol %%%d" % roundi(_journey * 100)
	_ready_to_move = _ready_to_move or close
	if close:
		var pace := 15.0 if kind in ["lure", "rail"] else 32.0
		_journey = minf(1.0, _journey + pace * delta / maxf(10.0, _start.distance_to(_end)))
	elif _ready_to_move:
		detail = "Sürü çağrını bekliyor. Geri dön ve Görev’e basılı tut." if kind == "lure" else "Kafile seni bekliyor. İşaretli araca yeniden yaklaş."
	_position_troupe()
	target = _troupe[0].position
	if _journey >= 1.0:
		_next()


func _position_troupe() -> void:
	var kind := str(_step.kind)
	var dir := _start.direction_to(_end)
	var side := Vector3(-dir.z, 0, dir.x)
	var lead := _start.lerp(_end, _journey)
	for i in _troupe.size():
		var member := _troupe[i]
		var at := lead - dir * i * (6.8 if kind == "rail" else 10.0)
		if kind in ["rail", "lure"]:
			at.y = _floor_y(at)
			if kind == "lure":
				at.y += absf(sin(_time * 3.0)) * 0.32
		else:
			at += side * float(0 if i == 0 else (-1 if i % 2 else 1)) * 8.5
			at.y += sin(_time + i) * 0.45
		member.position = at
		member.rotation.y = atan2(-dir.x, -dir.z)


func _duel(delta: float, p: Vector3, flying: bool, context: Dictionary) -> void:
	_position_enemies()
	var forward: Vector3 = context.get("forward", Vector3.FORWARD)
	var best := -1
	var best_score := -INF
	var alive := 0
	for i in _enemies.size():
		var plane: Node3D = _enemies[i].node
		if not plane.visible:
			continue
		alive += 1
		var score := forward.dot(p.direction_to(plane.position)) - p.distance_to(plane.position) / 650.0
		if score > best_score:
			best_score = score
			best = i
	if best < 0:
		_next()
		return
	var hostile := _enemies[best]
	var selected: Node3D = hostile.node
	target = selected.position
	var distance := p.distance_to(target)
	var locked := flying and distance < 165.0 and forward.dot(p.direction_to(target)) >= 0.67
	target_name = "%s · %d kanat" % ["Sönük Koro" if job.realm == "embers" else "Kadran avcısı", alive]
	detail = "%s · Gövde %d/4 · Hedef %d/3" % ["Hedef kilitlendi. Ateş düğmesini basılı tut" if locked else "Şimşek’in burnunu işaretli kanada çevir", _shield, int(hostile.hp)]
	_work = 1.0 - (float(alive - 1) + float(hostile.hp) / 3.0) / float(_enemies.size())
	if not flying or distance > 190.0:
		_enemy_timer = maxf(_enemy_timer, 2.0)
		_warning = false
		return
	if bool(context.get("firing", false)) and _cooldown <= 0:
		_cooldown = 0.24
		_beam(p + forward * 4.0, target if locked else p + forward * 90.0, MINT)
		if locked:
			hostile.hp = int(hostile.hp) - 1
			if int(hostile.hp) <= 0:
				_flash(target, AMBER)
				selected.hide()
				cue.emit("Koro gemisi çekiliyor" if job.realm == "embers" else "Avcı çatışmadan ayrıldı", MINT)
				if alive == 1:
					_next()
					return
	_enemy_timer -= delta
	if _enemy_timer < 1.2 and not _warning:
		_warning = true
		_warning_at = p
		_beam(target, p, AMBER)
	if _warning:
		detail += "  ·  Karşı ateş! Harekete devam et."
	if _enemy_timer <= 0:
		_beam(target, _warning_at, RED)
		if p.distance_to(_warning_at) < 16.0:
			_shield -= 1
			cue.emit("Darbe alındı · Gövde %d/4" % _shield, RED)
			if _shield <= 0:
				running = false
				ended.emit(false, 0, "Şimşek’in acil dönüş sistemi pilotu üsse getirdi. Görevi yeniden alabilirsin.")
				return
		_enemy_timer = 4.0
		_warning = false


func _position_enemies() -> void:
	for e in _enemies:
		var node: Node3D = e.node
		var a := _time * 0.43 + float(e.offset)
		node.position = _start + Vector3(cos(a) * 40.0, 28.0 + sin(a * 2.0) * 6.0, sin(a) * 34.0)
		node.rotation = Vector3(cos(a * 2.0) * 0.14, atan2(sin(a) * 40.0, -cos(a) * 34.0), -0.39 + sin(a) * 0.16)


func _next() -> void:
	if phase + 1 >= job.steps.size():
		running = false
		progress = 1.0
		ended.emit(true, 100 - (4 - _shield) * 4 - roundi(_glass_wear), str(job.outcome))
		return
	phase += 1
	_open_stage()
	cue.emit(target_name, MINT)


func cargo_loaded() -> bool:
	return running and _has_cargo


func has_passenger() -> bool:
	return running and _passengers > 0


func searchlight() -> bool:
	return running and str(_step.kind) in ["hoist", "scan", "lure"]


func is_dogfight() -> bool:
	return running and str(_step.kind) == "duel"


func rig_state() -> Dictionary:
	return {"winch": _work if running and str(_step.kind) == "hoist" else 0.0, "water": 0, "bucket": false}


func encounter_zone() -> Dictionary:
	if running and str(_step.kind) == "guard":
		return {"id": str(job.id) + "-guards", "position": target, "center": target, "radius": 15.0, "count": _step.count}
	return {}


func _floor_y(at: Vector3) -> float:
	if _ground.is_valid():
		var y := float(_ground.call(at))
		if is_finite(y):
			return y
	return at.y


func _paint(color: Color) -> StandardMaterial3D:
	if not _material.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.72
		if color in [MINT, RED, AMBER, VIOLET, BLUE]:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = 0.45
		_material[color] = material
	return _material[color]


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _paint(color)
	mi.position = at
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _mesh(parent, mesh, at, color)


func _oval(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 4
	var node := _mesh(parent, mesh, at, color)
	node.scale = dimensions
	return node


func _ring(parent: Node3D, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.92
	mesh.outer_radius = radius
	mesh.rings = 28
	mesh.ring_segments = 5
	return _mesh(parent, mesh, at, color)


func _airframe(parent: Node3D, hue: Color, alien := false) -> Node3D:
	var body := Node3D.new()
	parent.add_child(body)
	if alien:
		_oval(body, Vector3.ZERO, Vector3(2.8, 0.8, 2.5), HULL)
		_ring(body, Vector3.ZERO, 2.35, hue).rotation.z = 0.16
		_oval(body, Vector3.UP * 0.4, Vector3(1.2, 0.6, 1.4), hue)
	else:
		_oval(body, Vector3.ZERO, Vector3(1.55, 1.25, 6.8), HULL)
		_oval(body, Vector3(0, 0.52, -1.1), Vector3(1.18, 0.82, 1.9), BLUE)
		for side in [-1.0, 1.0]:
			_box(body, Vector3(side * 1.57, -0.03, 0.42), Vector3(3.35, 0.18, 1.32), hue).rotation.y = -side * 0.36
			var tail := _box(body, Vector3(side * 0.59, 0.55, 2.3), Vector3(0.16, 1.55, 1.36), hue)
			tail.rotation.z = -side * 0.28
			_oval(body, Vector3(side * 0.41, 0, 2.95), Vector3(0.42, 0.43, 1.4), AMBER)
	return body


func _crate() -> Node3D:
	var body := Node3D.new()
	_stage.add_child(body)
	_box(body, Vector3(0, 0.68, 0), Vector3(2.5, 1.36, 1.6), HULL)
	for side in [-0.8, 0.8]:
		_box(body, Vector3(side, 0.69, 0), Vector3(0.15, 1.43, 1.68), AMBER)
	_box(body, Vector3(0, 0.8, 0.82), Vector3(0.72, 0.48, 0.04), IVORY)
	return body


func _parcel() -> Node3D:
	var box := _crate()
	match int(job.chapter):
		1:
			_oval(box, Vector3(0, 1.63, 0), Vector3(1.68, 1.17, 0.86), AMBER)
			_box(box, Vector3(0, 1.88, 0.42), Vector3(0.56, 0.38, 0.08), IVORY).rotation.z = 0.18
		2:
			_ring(box, Vector3(0, 1.95, 0), 0.66, MINT).rotation.x = PI / 2
			_box(box, Vector3(0.14, 1.98, 0.06), Vector3(0.08, 0.67, 0.1), AMBER).rotation.z = -0.65
		3:
			var spool := CylinderMesh.new()
			spool.top_radius = 0.47
			spool.bottom_radius = 0.47
			spool.height = 1.85
			spool.radial_segments = 14
			_mesh(box, spool, Vector3(0, 1.72, 0), AMBER).rotation.z = PI / 2
			for side in [-0.94, 0.94]:
				_ring(box, Vector3(side, 1.72, 0), 0.58, IVORY).rotation.z = PI / 2
		9:
			for i in 3:
				_oval(box, Vector3(i * 0.66 - 0.66, 1.65, 0), Vector3(0.48, 0.70, 0.48), AMBER)
	return box


func _courier() -> Node3D:
	var craft := _airframe(_stage, IVORY)
	_oval(craft, Vector3(0.0, -0.4, 0.4), Vector3(2.2, 2.0, 2.2), AMBER)
	_ring(craft, Vector3(0.0, -0.4, 0.4), 1.4, HULL).rotation.x = 0.68
	return craft


func _terminal(tint: Color) -> Node3D:
	var terminal := _crate()
	_box(terminal, Vector3(0, 2.0, 0), Vector3(0.22, 2.4, 0.22), HULL)
	var antenna := _ring(terminal, Vector3(0, 3.4, 0), 1.2, tint)
	antenna.rotation.x = PI / 2
	return terminal


func _carriage(number: int) -> Node3D:
	var car := Node3D.new()
	_stage.add_child(car)
	_box(car, Vector3(0, 1.5, 0), Vector3(2.6, 2.5, 5.8), HULL)
	_box(car, Vector3(0, 2.8, 0), Vector3(2.82, 0.24, 5.94), MINT)
	for side in [-1.0, 1.0]:
		for i in 3:
			_box(car, Vector3(side * 1.32, 1.8, (i - 1) * 1.48), Vector3(0.08, 0.88, 0.95), AMBER)
	if number == 0:
		_box(car, Vector3(0, 1.2, -2.99), Vector3(1.3, 0.44, 0.23), IVORY)
	return car


func _calf() -> Node3D:
	var calf := Node3D.new()
	_stage.add_child(calf)
	_oval(calf, Vector3(0, 2.9, 0), Vector3(3.9, 3.3, 5.6), Color("#4e756e"))
	_oval(calf, Vector3(0, 3.15, -2.9), Vector3(2.05, 1.9, 2.6), Color("#769d83"))
	for side in [-1.0, 1.0]:
		_box(calf, Vector3(side * 1.1, 1.2, 1.45), Vector3(0.79, 2.4, 0.82), HULL)
		_box(calf, Vector3(side * 1.1, 1.15, -1.4), Vector3(0.74, 2.3, 0.82), HULL)
		_box(calf, Vector3(side * 0.93, 4.45, -2.45), Vector3(0.28, 2.4, 0.34), IVORY).rotation.z = -side * 0.4
		_oval(calf, Vector3(side * 1.0, 3.45, -3.35), Vector3(0.23, 0.24, 0.31), AMBER)
	for i in 4:
		_oval(calf, Vector3(0, 4.3, -0.94 + i * 0.76), Vector3(0.55, 0.85, 0.6), MINT)
	return calf


func _beam(from: Vector3, to: Vector3, tint: Color) -> void:
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var beam := _box(_stage, from.lerp(to, 0.5), Vector3(0.16, 0.16, length), tint)
	var direction := from.direction_to(to)
	beam.basis = Basis.looking_at(direction, Vector3.RIGHT if absf(direction.y) > 0.98 else Vector3.UP)
	_flashes.append({"node": beam, "left": 0.1})


func _flash(at: Vector3, tint: Color) -> void:
	var pulse := _ring(_stage, at, 4.5, tint)
	_flashes.append({"node": pulse, "left": 0.34})


func _tick_flashes(delta: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		var fx := _flashes[i]
		fx.left = float(fx.left) - delta
		if fx.left <= 0:
			(fx.node as Node3D).queue_free()
			_flashes.remove_at(i)
