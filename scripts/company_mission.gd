extends Node3D

signal cue(text: String, color: Color)
signal ended(success: bool, quality: int, reason: String)

const GOLD := Color("ffd297")
const TEAL := Color("9cf5d7")
const RED := Color("ff9e8d")

var job: Dictionary = {}
var stations: Array[Dictionary] = []
var target := Vector3.ZERO
var target_name := ""
var detail := ""
var progress := -1.0
var phase := 0
var flight_clock := 0.0
var action_time := 0.0
var signal_lock := 0.0
var away_time := 0.0
var drone_progress := 0.0
var search_hit := Vector3.ZERO
var landmark: Node3D
var marker: Node3D
var running := false


func begin(mission: Dictionary, pois: Dictionary) -> bool:
	clear()
	for key: String in mission.get("route", []):
		if not pois.has(key):
			return false
		stations.append(pois[key])
	if stations.size() < 2:
		return false
	job = mission
	running = true
	match str(job.type):
		"cargo":
			_set_station(0, "Kargoyu al")
			_make_crates()
		"pursuit":
			target = _flight_waypoint(0)
			target_name = "Ölçüm dronu"
			_make_drone()
		"rescue":
			_set_station(0, "Arama bölgesi", 12.0)
			var origin: Vector3 = stations[0].position
			var side := -1.0 if str(job.id).hash() % 2 == 0 else 1.0
			search_hit = origin + Vector3(17.0 * side, 3.3, -19.0)
	_make_marker()
	_update_visuals()
	return true


func clear() -> void:
	job = {}
	stations.clear()
	running = false
	phase = 0
	flight_clock = 0.0
	action_time = 0.0
	signal_lock = 0.0
	away_time = 0.0
	drone_progress = 0.0
	progress = -1.0
	target_name = ""
	detail = ""
	if is_instance_valid(landmark):
		landmark.free()
	if is_instance_valid(marker):
		marker.free()


func tick(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, stats: Dictionary) -> void:
	if not running:
		return
	if flying:
		flight_clock += delta
	match str(job.type):
		"cargo": _cargo(p, speed, flying, pressed)
		"pursuit": _pursuit(delta, p, flying, held, stats)
		"rescue": _rescue(delta, p, speed, flying, held, pressed, stats)
	if running:
		_update_visuals()


func cargo_loaded() -> bool:
	return running and str(job.type) == "cargo" and phase == 1


func has_passenger() -> bool:
	return running and str(job.type) == "rescue" and phase == 2


func searchlight() -> bool:
	return running and str(job.type) == "rescue" and phase < 2


func _cargo(p: Vector3, speed: float, flying: bool, pressed: bool) -> void:
	var can_load := _service_range(p, speed, flying)
	progress = 0.0 if phase == 0 else 0.55
	if phase == 0:
		detail = "Görev · Yükü al" if can_load else "Yükleme alanına alçal ve frenle yavaşla."
	elif phase == 1:
		detail = "Görev · Kargoyu teslim et" if can_load else "Yüklü uçuyorsun. Teslimat alanında alçal ve yavaşla."
	if not can_load or not pressed:
		return
	if phase == 0:
		phase = 1
		_set_station(1, "Teslimat")
		cue.emit("KARGO SABİTLENDİ", GOLD)
	else:
		_finish(true, 100 if flight_clock < 85.0 else 60, "Kargo eksiksiz teslim edildi.")


func _pursuit(delta: float, p: Vector3, flying: bool, held: bool, stats: Dictionary) -> void:
	var distance := p.distance_to(target)
	var lock_range := clampf(float(stats.get("scan_range", 45.0)), 40.0, 85.0)
	var settings: Dictionary = job.get("config", {})
	var lock_required := maxf(5.0, float(settings.get("lock_time", 7.0)))
	if phase == 0:
		detail = "Ölçüm dronuna yaklaş. Yaklaşınca harekete geçecek."
		if flying and distance <= lock_range + 13.0:
			phase = 1
			flight_clock = 0.0
			cue.emit("DRON YOLA ÇIKTI  ·  SİNYALİ TAKİP ET", TEAL)
		return
	if not flying:
		detail = "Sinyali havadan takip etmek için uçağa dön."
		away_time += delta
		if away_time > 19.0:
			_finish(false, 0, "Ölçüm dronu menzil dışına çıktı.")
		return
	var segment := mini(int(drone_progress), stations.size() - 2)
	var a := _flight_waypoint(segment)
	var b := _flight_waypoint(segment + 1)
	var last_point := float(stations.size() - 1)
	var drone_speed := clampf(float(settings.get("target_speed", 24.0)), 18.0, 34.0)
	drone_progress = minf(last_point, drone_progress + delta * drone_speed / maxf(a.distance_to(b), 1.0))
	target = a.lerp(b, clampf(drone_progress - float(segment), 0.0, 1.0))
	target.y += sin(drone_progress * 7.1) * 2.5
	if is_instance_valid(landmark):
		landmark.rotation.y = atan2(a.x - b.x, a.z - b.z)
	distance = p.distance_to(target)
	var can_lock := distance <= lock_range
	if can_lock and held:
		signal_lock = minf(lock_required, signal_lock + delta)
	progress = signal_lock / lock_required
	if distance > lock_range * 2.4 or drone_progress >= last_point:
		away_time += delta
	else:
		away_time = maxf(0.0, away_time - delta * 2.0)
	if signal_lock >= lock_required and drone_progress >= minf(0.44, last_point) and distance <= lock_range + 12.0:
		_finish(true, 100 if away_time < 4.0 else 65, "Dronun rota kaydı alındı.")
	elif away_time > 19.0 or flight_clock > float(settings.get("duration", 60.0)):
		_finish(false, 0, "Sinyal koptu. Dronun kaydı alınamadı.")
	elif can_lock:
		detail = "F’yi basılı tut · Sinyal %d / %d sn" % [floori(signal_lock), ceili(lock_required)]
	else:
		detail = "Dronu %d m içinde tut. Sinyal %%%d." % [roundi(lock_range), roundi(progress * 100.0)]


func _rescue(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, stats: Dictionary) -> void:
	if phase == 0:
		var settings: Dictionary = job.get("config", {})
		var scan := clampf(float(stats.get("scan_range", 45.0)) * float(settings.get("signal_strength", 1.0)), 34.0, 85.0)
		var in_search := flying and p.distance_to(target) <= scan
		progress = 0.12
		detail = "Görev · Acil durum frekansını tara" if in_search else "Arama bölgesine yaklaş ve Görev düğmesiyle frekansı tara."
		if in_search and pressed:
			phase = 1
			target = search_hit
			target_name = "Yardıma ihtiyaç duyan pilot"
			_make_rescue_beacon()
			cue.emit("ACİL DURUM İŞARETİ BULUNDU", TEAL)
	elif phase == 1:
		var close := flying and _horizontal(p, target) <= 14.0 and absf(p.y - target.y) <= 12.0 and speed <= 18.0
		action_time = move_toward(action_time, 1.65 if close and held else 0.0, delta * (1.0 if close and held else 1.7))
		progress = 0.30 + action_time / 1.65 * 0.39
		detail = "F’yi basılı tut · Kurtarma vinci" if close else "İşaretin üzerinde alçal ve frenle yavaşla."
		if action_time >= 1.65:
			phase = 2
			_set_station(1, "Güvenli nokta")
			landmark.hide()
			cue.emit("PİLOT GÜVENDE  ·  GERİ DÖN", TEAL)
	else:
		progress = 0.78
		var can_unload := _service_range(p, speed, flying)
		detail = "Görev · Pilotu sağlık ekibine teslim et" if can_unload else "Sağlık ekibinin olduğu platforma alçal ve yavaşla."
		if can_unload and pressed:
			_finish(true, 100 if flight_clock < 100.0 else 65, "Pilot güvenle sağlık ekibine ulaştı.")


func _service_range(p: Vector3, speed: float, flying: bool) -> bool:
	return _horizontal(p, target) <= (18.0 if flying else 11.5) and absf(p.y - target.y) <= 15.0 and speed <= 22.0


func _horizontal(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _set_station(index: int, prefix: String, elevation: float = 1.0) -> void:
	target = (stations[index].position as Vector3) + Vector3.UP * elevation
	target_name = "%s · %s" % [prefix, stations[index].name]


func _flight_waypoint(index: int) -> Vector3:
	return (stations[index].position as Vector3) + Vector3.UP * (19.0 + 4.0 * sin(index * 2.0))


func _finish(success: bool, quality: int, reason: String) -> void:
	running = false
	if is_instance_valid(marker):
		marker.hide()
	ended.emit(success, quality, reason)


func _update_visuals() -> void:
	if is_instance_valid(marker):
		marker.position = target + Vector3.UP * (1.7 + sin(flight_clock * 2.0) * 0.25)
		marker.rotation.y = flight_clock * 0.65
	if is_instance_valid(landmark) and landmark.visible:
		landmark.position = target


func _make_marker() -> void:
	marker = Node3D.new()
	marker.name = "GorevIsareti"
	add_child(marker)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.55
	ring.outer_radius = 1.72
	ring.rings = 32
	ring.ring_segments = 8
	_visual(marker, ring, Vector3.ZERO, TEAL)
	var prism := BoxMesh.new()
	prism.size = Vector3(0.44, 1.6, 0.44)
	var diamond := _visual(marker, prism, Vector3.UP * 0.6, GOLD)
	diamond.rotation.z = PI * 0.22


func _make_crates() -> void:
	landmark = Node3D.new()
	add_child(landmark)
	var crate := BoxMesh.new()
	crate.size = Vector3(1.8, 1.2, 1.4)
	for x in [-2.4, 0.0, 2.4]:
		_visual(landmark, crate, Vector3(x, -0.38, 1.8), Color("ad704b"), false)
	var stripe := BoxMesh.new()
	stripe.size = Vector3(5.3, 0.16, 0.22)
	_visual(landmark, stripe, Vector3(0.0, 0.09, 2.56), GOLD)


func _make_drone() -> void:
	landmark = Node3D.new()
	add_child(landmark)
	var hull := BoxMesh.new()
	hull.size = Vector3(1.6, 0.54, 2.8)
	_visual(landmark, hull, Vector3.ZERO, Color("b4775b"), false)
	var wing := BoxMesh.new()
	wing.size = Vector3(5.6, 0.18, 0.8)
	_visual(landmark, wing, Vector3(0.0, -0.08, 0.19), Color("294655"), false)
	var motor := SphereMesh.new()
	motor.radius = 0.42
	motor.height = 0.70
	for x in [-2.30, 2.30]:
		_visual(landmark, motor, Vector3(x, 0.02, 0.4), GOLD)


func _make_rescue_beacon() -> void:
	landmark = Node3D.new()
	add_child(landmark)
	var raft := CylinderMesh.new()
	raft.top_radius = 1.7
	raft.bottom_radius = 1.45
	raft.height = 0.30
	_visual(landmark, raft, Vector3.DOWN * 0.42, Color("f88c60"), false)
	var body := CapsuleMesh.new()
	body.radius = 0.29
	body.height = 1.38
	_visual(landmark, body, Vector3.UP * 0.68, Color("fff0c1"), false)
	var head := SphereMesh.new()
	head.radius = 0.19
	head.height = 0.38
	_visual(landmark, head, Vector3.UP * 1.49, Color("b96048"), false)


func _visual(parent: Node3D, geometry: Mesh, at: Vector3, hue: Color, luminous: bool = true) -> MeshInstance3D:
	var ink := StandardMaterial3D.new()
	ink.albedo_color = hue
	if luminous:
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var item := MeshInstance3D.new()
	item.mesh = geometry
	item.material_override = ink
	item.position = at
	parent.add_child(item)
	return item
