extends Node3D

signal cue(text: String, color: Color)
signal ended(success: bool, quality: int, reason: String)

const FIRE_RESCUE := "fire_rescue"
const FIREFIGHTING := "firefighting"
const SEALED_DELIVERY := "sealed_delivery"
const JET_ESCORT := "jet_escort"
const GOLD := Color("ffd294")
const TEAL := Color("a1f5db")
const RED := Color("ffa18a")
const WATER_SLOTS := 3
const CUT_STRAP_SECONDS := 0.65
const RELEASE_STRAP_SECONDS := 2.15
const HOTSPOT_OFFSETS := [Vector3(-21.0, 0.13, -14.0), Vector3(-23.0, 0.13, 13.0), Vector3(-4.0, 0.13, -24.0)]

var job: Dictionary = {}
var target := Vector3.ZERO
var target_name := ""
var detail := ""
var progress := -1.0
var phase := 0
var running := false

var _kind := ""
var _stations: Array[Vector3] = []
var _settings: Dictionary = {}
var _root: Node3D
var _marker: Node3D
var _case: Node3D
var _survivor: Node3D
var _search_radar: Node3D
var _secure_ring: Node3D
var _escort: Node3D
var _propeller: Node3D
var _checkpoint_rings: Array[Node3D] = []
var _fire: Array[Dictionary] = []
var _rain: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _time := 0.0
var _flight_time := 0.0
var _interacting := 0.0
var _water := 0
var _hotspot := 0
var _ground_rescue := Vector3.ZERO
var _strap_progress := 0.0
var _strap_open := false
var _knife_used := false
var _rescue_close := false
var _water_site := Vector3.ZERO
var _document_points: Array[Vector3] = []
var _document_bypassed := false
var _disruption_time := 0.0
var _escort_points: Array[Vector3] = []
var _escort_segment := 0
var _escort_fraction := 0.0
var _lost_time := 0.0
var _font: SystemFont
var _materials: Dictionary = {}


func begin(mission: Dictionary, pois: Dictionary, context: Dictionary = {}) -> bool:
	clear()
	var category := str(mission.get("type", ""))
	if category not in [FIRE_RESCUE, FIREFIGHTING, SEALED_DELIVERY, JET_ESCORT]:
		return false
	var keys: Array = mission.get("route", [])
	var needed := 3 if category == JET_ESCORT else 2
	if keys.size() != needed:
		return false
	for key: String in keys:
		if not pois.has(key) or not pois[key].get("position") is Vector3:
			_stations.clear()
			return false
		_stations.append(pois[key].position)
	job = mission
	_kind = category
	_settings = mission.get("config", {})
	_root = Node3D.new()
	_root.name = "OlaySahasi"
	add_child(_root)
	_prepare_materials()
	match _kind:
		FIRE_RESCUE:
			_ground_rescue = _stations[0] + Vector3(-17.5, 0.0, -11.0)
			_ignite(_ground_rescue + Vector3(-8.5, 0.1, -3.4), 1)
			_ignite(_ground_rescue + Vector3(-5.8, 0.1, 6.7), 2)
			_survivor = _make_survivor(_ground_rescue)
			_search_radar = _make_target_ring(_ground_rescue + Vector3.UP * 0.16, 2.35, TEAL)
			_set_target(_ground_rescue + Vector3.UP * 10.0, "Duman içindeki yardım işareti")
			progress = 0.10
			detail = "Yardım işaretine Turna ile yaklaş."
		FIREFIGHTING:
			_water_site = _stations[0] + Vector3(-21.3, 0.12, -10.5)
			_make_basin(_water_site)
			for i in HOTSPOT_OFFSETS.size():
				_ignite(_stations[1] + (HOTSPOT_OFFSETS[i] as Vector3), i)
			_point_to_water()
		SEALED_DELIVERY:
			var buildings: Dictionary = context.get("building_points", {})
			for i in 2:
				var candidate: Variant = buildings.get(keys[i], _stations[i])
				_document_points.append(candidate if candidate is Vector3 else _stations[i])
			_case = _make_document(_document_points[0])
			_secure_ring = _make_target_ring(_document_points[0] + Vector3.UP * 0.055, 6.5, RED)
			_set_target(_document_points[0], "Mühürlü evrak · Gözlemevi")
			detail = "Gözlemevine in. Dosyayı teslim masasından yaya al."
			progress = 0.02
		JET_ESCORT:
			for i in _stations.size():
				_escort_points.append(_stations[i] + Vector3.UP * (27.0 + sin(float(i) * 1.2) * 4.0))
			for i in _escort_points.size():
				var pos := _escort_points[i]
				var ahead := _escort_points[i + 1] if i < _escort_points.size() - 1 else pos + (pos - _escort_points[i - 1])
				var ring := _make_target_ring(pos, 14.0, TEAL if i == 0 else GOLD)
				ring.look_at(ahead, Vector3.UP)
				ring.rotate_object_local(Vector3.RIGHT, PI / 2.0)
				_checkpoint_rings.append(ring)
			_escort = _make_escort_airframe(_escort_points[0], _escort_points[1])
			_set_target(_escort_points[0], "Narin · Refakat buluşması")
			detail = "Şimşek ile ilk koridor halkasına yaklaş."
			progress = 0.02
	_marker = _make_target_ring(target, 2.05, GOLD)
	if _kind == JET_ESCORT:
		_marker.hide()
	running = true
	return true


func clear() -> void:
	job = {}
	running = false
	target = Vector3.ZERO
	target_name = ""
	detail = ""
	progress = -1.0
	phase = 0
	_kind = ""
	_settings = {}
	_stations.clear()
	_escort_points.clear()
	_checkpoint_rings.clear()
	_document_points.clear()
	_fire.clear()
	_rain.clear()
	_drops.clear()
	_time = 0.0
	_flight_time = 0.0
	_interacting = 0.0
	_water = 0
	_hotspot = 0
	_strap_progress = 0.0
	_strap_open = false
	_knife_used = false
	_rescue_close = false
	_disruption_time = 0.0
	_document_bypassed = false
	_escort_segment = 0
	_escort_fraction = 0.0
	_lost_time = 0.0
	if is_instance_valid(_root):
		_root.free()
	_root = null
	_marker = null
	_case = null
	_survivor = null
	_search_radar = null
	_secure_ring = null
	_escort = null
	_propeller = null


func tick(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, stats: Dictionary, context: Dictionary = {}) -> void:
	if not running:
		return
	_time += delta
	if flying:
		_flight_time += delta
	var required := str(job.get("vehicle", ""))
	var vehicle := str(context.get("vehicle", stats.get("id", "")))
	if not required.is_empty() and vehicle != required:
		var label := str(job.get("vehicle_name", "Turna H1" if required == "turna" else "Şimşek J1"))
		detail = "Bu görev için şirketin tahsis ettiği %s aracına bin." % label
		_animate_scene(delta)
		return
	match _kind:
		FIRE_RESCUE: _rescue(delta, p, speed, flying, held, pressed, context)
		FIREFIGHTING: _fight_fire(delta, p, speed, flying, held, pressed, context)
		SEALED_DELIVERY: _deliver(delta, p, flying, pressed, context)
		JET_ESCORT: _follow(delta, p, flying)
	if running:
		_animate_scene(delta)


func cargo_loaded() -> bool:
	return running and _kind == SEALED_DELIVERY and phase == 1


func has_passenger() -> bool:
	return running and _kind == FIRE_RESCUE and phase == 2


func searchlight() -> bool:
	return running and _kind == FIRE_RESCUE and phase < 2


func rig_state() -> Dictionary:
	var winch := 0.0
	if running and _kind == FIRE_RESCUE and phase == 1:
		if _strap_open and (_rescue_close or _interacting > 0.0):
			winch = 0.60 + 0.40 * _interacting / _winch_seconds()
		elif not _strap_open:
			winch = _strap_progress * 0.60
	return {"winch": clampf(winch, 0.0, 1.0), "water": _water if running else 0,
		"bucket": running and _kind == FIREFIGHTING, "capacity": _water_capacity(),
		"strap_open": _strap_open, "knife_used": _knife_used}


func encounter_zone() -> Dictionary:
	if not running or _kind != SEALED_DELIVERY or phase != 0:
		return {}
	var center := _document_points[0]
	return {"id": "gozlemevi-evrak-korumasi", "center": center, "position": center,
		"radius": clampf(float(_settings.get("dossier_zone", 13.0)), 8.0, 19.0),
		"kind": "guards", "title": "İşaretli koruma bölgesi"}


func _rescue(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, context: Dictionary) -> void:
	match phase:
		0:
			var scanner := str(context.get("gadget", "")) == "tarayici" and bool(context.get("gadget_pulse", false))
			var in_signal := p.distance_to(target) <= (80.0 if scanner else 37.0)
			detail = "Görev · Ada’nın işaretini doğrula" if flying and in_signal else "Dumana yaklaş. Tarayıcı, yardım işaretini daha uzaktan doğrular."
			if flying and in_signal and (pressed or scanner):
				phase = 1
				progress = 0.24
				_set_target(_ground_rescue + Vector3.UP * 8.3, "Ada · Vinç noktası")
				cue.emit("YARDIM İŞARETİ DOĞRULANDI", TEAL)
		1:
			var steady := _can_hover(p, _ground_rescue, speed, flying, context, 13.0, 4.5, 15.0)
			_rescue_close = steady
			if not _strap_open:
				_free_rescue_strap(delta, steady, held, context)
				return
			var needed := _winch_seconds()
			_interacting = move_toward(_interacting, needed if steady and held else 0.0, delta * (1.0 if steady and held else 1.65))
			progress = 0.41 + 0.27 * _interacting / needed
			detail = "F’yi basılı tut · Kurtarma vinci %%%d" % roundi(100.0 * _interacting / needed) if steady else "İşaretin üzerinde alçal. Shift ile yavaşla ve dikey hareketi durdur."
			if _interacting >= needed:
				phase = 2
				_interacting = 0.0
				_survivor.hide()
				_search_radar.hide()
				_set_target(_stations[1], "Üs Hangarı · Sağlık ekibi")
				cue.emit("ADA GÜVENDE  ·  ÜSSE DÖN", TEAL)
		2:
			progress = 0.78
			var ready := _foot_range(p, target, 13.0) and not flying
			detail = "Görev · Ada’yı sağlık ekibine teslim et" if ready else "Üs platformuna in, sonra Ada’yı sağlık ekibine teslim et."
			if ready and pressed:
				var report := "Sıkışan kemer bıçakla kesildi. Ada güvenle sağlık ekibine ulaştı." if _knife_used else "Kemer tokası açıldı. Ada güvenle sağlık ekibine ulaştı."
				_finish(true, 100 if _flight_time < 130.0 else 76, report)


func _free_rescue_strap(delta: float, steady: bool, held: bool, context: Dictionary) -> void:
	var inventory: Dictionary = context.get("gadgets", {})
	var knife := int(inventory.get("bicak", 0)) > 0
	var seconds := CUT_STRAP_SECONDS if knife else RELEASE_STRAP_SECONDS
	_strap_progress = move_toward(_strap_progress, 1.0 if steady and held else 0.0, delta / (seconds if steady and held else 0.75))
	progress = 0.24 + 0.17 * _strap_progress
	if steady:
		detail = "F’yi basılı tut · Bıçakla sıkışan kemeri kes" if knife else "F’yi basılı tut · Sıkışan kemerin tokasını gevşet"
	else:
		detail = "Ada’nın kemeri sıkıştı. İşaretin üzerinde sabitlen ve F’yi basılı tut."
	if _strap_progress >= 1.0:
		_strap_open = true
		_knife_used = knife
		cue.emit("KEMER BIÇAKLA KESİLDİ  ·  VİNCİ ÇALIŞTIR" if knife else "KEMER TOKASI AÇILDI  ·  VİNCİ ÇALIŞTIR", TEAL)


func _fight_fire(delta: float, p: Vector3, speed: float, flying: bool, held: bool, pressed: bool, context: Dictionary) -> void:
	if phase == 2:
		_interacting += delta
		progress = 0.98
		if _interacting >= 1.20:
			_finish(true, 100 if _flight_time < 160.0 else 78, "Üç yangın odağı söndürüldü. Orman ekibine rapor gönderildi.")
		return
	if phase == 0:
		var stable := _can_hover(p, _water_site, speed, flying, context, 14.5, 4.0, 15.5)
		var needed := clampf(float(_settings.get("fill_seconds", 1.9)), 0.6, 5.0)
		_interacting = move_toward(_interacting, needed if stable and held else 0.0, delta * (1.0 if stable and held else 1.65))
		progress = 0.04 + 0.20 * _interacting / needed
		detail = "F’yi basılı tut · Kovayı doldur %%%d" % roundi(100.0 * _interacting / needed) if stable else "Turkuaz sarnıca alçal ve Shift ile üzerinde sabitlen."
		if _interacting >= needed:
			_water = _water_capacity()
			_interacting = 0.0
			phase = 1
			_point_to_fire()
			cue.emit("SU KOVASI DOLDU  ·  %d BÖLME" % _water, TEAL)
		return
	var field: Dictionary = _fire[_hotspot]
	var base: Vector3 = field.at
	var altitude := p.y - base.y
	var can_release := flying and _horizontal(p, base) <= 18.0 and altitude >= 5.5 and altitude <= 23.0 and speed <= 26.0
	progress = 0.25 + 0.23 * _hotspot
	detail = "Görev · Su bırak  ·  Kova %d/%d" % [_water, _water_capacity()] if can_release else "Kırmızı işaretin üzerinde alçal ve yavaşla. Kova %d/%d." % [_water, _water_capacity()]
	if not can_release or not pressed or _water <= 0:
		return
	_water -= 1
	_extinguish(_hotspot, p)
	_hotspot += 1
	cue.emit("YANGIN ODAĞI SÖNDÜ  ·  %d/%d" % [_hotspot, _fire.size()], TEAL)
	if _hotspot == _fire.size():
		phase = 2
		_set_target(_stations[1], "Söndürülen orman · Dalış tamamlandı")
		detail = "Söndürme tamamlandı. Sağlık ve saha raporu hazırlanıyor."
		return
	if _water == 0:
		_point_to_water()
	else:
		_point_to_fire()


func _deliver(delta: float, p: Vector3, flying: bool, pressed: bool, context: Dictionary) -> void:
	_disruption_time = maxf(0.0, _disruption_time - delta)
	var on_foot := not flying and _foot_range(p, target, 3.25)
	if phase == 0:
		var gadget := str(context.get("gadget", ""))
		if not flying and _foot_range(p, target, 17.5) and gadget == "sis_isareti" and bool(context.get("gadget_pulse", false)):
			_disruption_time = 8.0
		var drones := int(context.get("hostile_count", -1))
		var can_pickup := on_foot and (drones <= 0 or _disruption_time > 0.0)
		if flying:
			detail = "Gözlemevi platformuna in. İşaretli teslim masasına yürü."
		elif not on_foot:
			detail = "İşaretli iç mekânda dosyayı bul."
		elif not can_pickup:
			detail = "Dronlar noktayı koruyor. Sis işaretini kullan ya da alanı güvene al."
		else:
			detail = "Görev · Mühürlü dosyayı al"
		if can_pickup and pressed:
			_document_bypassed = drones > 0 and _disruption_time > 0.0
			phase = 1
			progress = 0.54
			_case.hide()
			_secure_ring.hide()
			_set_target(_document_points[1], "Mühürlü evrak · Teslim masası")
			cue.emit("DOSYA ALINDI  ·  MÜHÜR SAĞLAM", GOLD)
	else:
		detail = "Görev · Dosyayı mühürlü teslim et" if on_foot else "Doğu İskelesi’ne in. İstasyonun teslim masasına yürü."
		if on_foot and pressed:
			_finish(true, 100 if _document_bypassed or _flight_time < 120.0 else 82, "Dosya mührü bozulmadan teslim edildi. Yetkili alıcıyı seç.")


func _follow(delta: float, p: Vector3, flying: bool) -> void:
	var band := clampf(float(_settings.get("escort_range", 83.0)), 52.0, 105.0)
	if phase == 0:
		var close := flying and _horizontal(p, target) <= band and absf(p.y - target.y) <= 32.0
		detail = "İlk halkanın irtifasına çık ve Narin’e katıl."
		if close:
			phase = 1
			_checkpoint_rings[0].hide()
			cue.emit("REFAKAT BAŞLADI  ·  1/3", TEAL)
		return
	var a := _escort_points[_escort_segment]
	var b := _escort_points[_escort_segment + 1]
	var air_speed := clampf(float(_settings.get("escort_speed", 37.0)), 25.0, 49.0)
	_escort_fraction = minf(1.0, _escort_fraction + delta * air_speed / a.distance_to(b))
	var craft_at := a.lerp(b, _escort_fraction)
	var waiting := _escort_fraction >= 1.0
	if waiting:
		# The convoy holds at the checkpoint until the pilot closes the separation gap.
		var circle := _time * 0.62
		craft_at += Vector3(cos(circle) * 7.0, sin(circle * 0.8) * 1.0, sin(circle) * 7.0)
		_escort.position = craft_at
		_escort.look_at(craft_at + Vector3(-sin(circle), 0.0, cos(circle)), Vector3.UP)
	else:
		_escort.position = craft_at
		_escort.look_at(b, Vector3.UP)
	_set_target(b if waiting else craft_at, "Narin · Koridor %d/%d" % [_escort_segment + 2, _escort_points.size()])
	var within := flying and _horizontal(p, craft_at) <= band and absf(p.y - craft_at.y) <= 34.0
	if not within:
		_lost_time += delta
	progress = 0.14 + 0.39 * (_escort_segment + _escort_fraction)
	detail = "Narin’le aynı koridorda kal  ·  Mesafe %d m" % roundi(p.distance_to(craft_at)) if within else "Refakat bandına geri dön. Narin sonraki halkada seni bekliyor."
	if not waiting or not within:
		return
	var passed := _escort_segment + 1
	_checkpoint_rings[passed].hide()
	if passed == _escort_points.size() - 1:
		_finish(true, clampi(100 - roundi(_lost_time * 3.0), 66, 100), "Refakat tamamlandı. Ölçüm uçağı koridoru güvenle geçti.")
	else:
		_escort_segment = passed
		_escort_fraction = 0.0
		cue.emit("REFAKAT NOKTASI GEÇİLDİ  ·  %d/%d" % [passed + 1, _escort_points.size()], TEAL)


func _set_target(next: Vector3, caption: String) -> void:
	target = next
	target_name = caption
	if is_instance_valid(_marker):
		_marker.position = target


func _finish(success: bool, score: int, reason: String) -> void:
	running = false
	progress = 1.0 if success else progress
	if is_instance_valid(_marker):
		_marker.hide()
	ended.emit(success, score, reason)


func _point_to_water() -> void:
	phase = 0
	_set_target(_water_site + Vector3.UP * 8.0, "Liman · Yağmur suyu sarnıcı")
	detail = "Turkuaz sarnıca alçal. F ile kovayı doldur."


func _point_to_fire() -> void:
	var site: Vector3 = _fire[_hotspot].at
	_set_target(site + Vector3.UP * 11.0, "Yangın odağı %d/%d" % [_hotspot + 1, _fire.size()])


func _horizontal(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _foot_range(p: Vector3, at: Vector3, width: float) -> bool:
	return _horizontal(p, at) <= width and absf(p.y - at.y) <= 1.35


func _can_hover(p: Vector3, at: Vector3, speed: float, flying: bool, context: Dictionary, width: float, low: float, high: float) -> bool:
	var clearance := p.y - at.y
	return flying and speed <= 12.0 and absf(float(context.get("vertical_speed", 0.0))) <= 4.5 \
		and _horizontal(p, at) <= width and clearance >= low and clearance <= high


func _winch_seconds() -> float:
	return clampf(float(_settings.get("winch_seconds", 2.25)), 0.7, 6.0)


func _water_capacity() -> int:
	return clampi(int(_settings.get("water_capacity", WATER_SLOTS)), 1, WATER_SLOTS)


func _prepare_materials() -> void:
	if not _materials.is_empty():
		return
	_materials = {
		"coal": _pigment(Color("2d2b30"), 0.017), "bark": _pigment(Color("4e3433"), 0.025),
		"leaf": _pigment(Color("3f5b51"), 0.012), "dry": _pigment(Color("674638"), 0.030),
		"ember": _pigment(Color("ff5535"), 0.80), "flame": _pigment(Color("ff8f46"), 0.9),
		"core": _pigment(Color("ffdf79"), 0.82), "cloud": _pigment(Color("563d4490"), 0.06),
		"cloud_soft": _pigment(Color("84565b64"), 0.05), "steam": _pigment(Color("aeedf07a"), 0.12),
		"water": _pigment(Color("59aeb9ac"), 0.24), "drop": _pigment(Color("86e0efbe"), 0.41),
		"shore": _pigment(Color("617f84"), 0.12), "white": _pigment(Color("e8d8b2"), 0.05),
		"teal": _pigment(Color("45747c"), 0.06), "blue": _pigment(Color("3a485f"), 0.10),
		"gold": _pigment(Color("f8b777"), 0.61), "wax": _pigment(Color("b5483f"), 0.18),
	}
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Segoe UI", "Liberation Sans", "DejaVu Sans"])
	_font.font_weight = 650


func _make_target_ring(at: Vector3, radius: float, hue: Color) -> Node3D:
	var node := Node3D.new()
	node.position = at
	_root.add_child(node)
	var body := TorusMesh.new()
	var band := 0.19 if radius > 4.0 else 0.10
	body.inner_radius = radius - band
	body.outer_radius = radius + band
	body.rings = 32
	body.ring_segments = 5
	var painted := _pigment(hue, 0.66)
	_shape(node, body, Vector3.ZERO, Vector3.ONE, painted)
	var count := 12 if radius > 4.0 else 6
	var ticks := BoxMesh.new()
	for i in count:
		var angle := TAU * float(i) / count
		var pos := Vector3(sin(angle), 0.04, cos(angle)) * radius
		var piece := _shape(node, ticks, pos, Vector3(0.16, 0.085, 0.48 if radius > 4.0 else 0.29), painted)
		piece.rotation.y = angle
	return node


func _ignite(at: Vector3, index: int) -> void:
	var blaze := Node3D.new()
	blaze.name = "AtesOdak_%d" % (index + 1)
	blaze.position = at
	_root.add_child(blaze)
	var fire_members: Array[Dictionary] = []
	var smoke_members: Array[Dictionary] = []
	var smoke := SphereMesh.new()
	smoke.radial_segments = 10
	smoke.rings = 5
	var scars := CylinderMesh.new()
	scars.height = 0.24
	scars.top_radius = 4.5
	scars.bottom_radius = 4.2
	scars.radial_segments = 15
	_shape(blaze, scars, Vector3.DOWN * 0.08, Vector3.ONE, _materials.coal)
	for i in 7:
		var angle := float(i) * 2.39996 + float(index) * 0.63
		var range_from := 2.2 + float(i % 4) * 0.83
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * range_from
		_make_pine(blaze, offset, 2.3 + float(i % 3) * 0.68, i < 4)
	for i in 10:
		var angle := float(i) * 2.39996 + index
		var radius := 0.54 + float(i % 4) * 0.83
		var at_local := Vector3(cos(angle) * radius, 0.84, sin(angle) * radius)
		var height := 1.8 + float(i % 4) * 0.42
		var width := 0.75 + float(i % 5) * 0.14
		var tip := CylinderMesh.new()
		tip.radial_segments = 5
		tip.top_radius = 0.02
		tip.bottom_radius = 0.53
		tip.height = 1.0
		var flame := _shape(blaze, tip, at_local, Vector3(width, height, width), _materials.ember if i % 3 == 0 else _materials.flame)
		var tag := float(i) * 0.67
		flame.rotation.z = sin(tag) * 0.24
		fire_members.append({"shape": flame, "scale": flame.scale, "seed": tag})
		if i < 6:
			var hot := _shape(blaze, tip, at_local + Vector3.DOWN * 0.37, Vector3(width * 0.61, height * 0.78, width * 0.61), _materials.core)
			fire_members.append({"shape": hot, "scale": hot.scale, "seed": tag + 0.28})
	for i in 9:
		var puff := _shape(blaze, smoke, Vector3.UP, Vector3.ONE, _materials.cloud if i % 2 == 0 else _materials.cloud_soft)
		smoke_members.append({"shape": puff, "phase": float(i) / 9.0})
	var heat := OmniLight3D.new()
	heat.position.y = 1.5
	heat.light_color = Color("ff874f")
	heat.light_energy = 2.1
	heat.omni_range = 12.0
	heat.omni_attenuation = 1.48
	blaze.add_child(heat)
	_fire.append({"at": at, "node": blaze, "flames": fire_members, "smoke": smoke_members, "light": heat,
		"seed": float(index) * 1.31, "out_at": -1.0})


func _make_pine(parent: Node3D, at: Vector3, height: float, scorched: bool) -> void:
	var trunk := CylinderMesh.new()
	trunk.height = height
	trunk.radial_segments = 5
	trunk.top_radius = 0.08
	trunk.bottom_radius = 0.20
	var body := _shape(parent, trunk, at + Vector3.UP * height * 0.49, Vector3.ONE, _materials.bark)
	body.rotation.z = sin(height) * 0.11
	var crown := CylinderMesh.new()
	crown.height = 1.0
	crown.radial_segments = 6
	crown.top_radius = 0.025
	crown.bottom_radius = 0.63
	for layer in (2 if scorched else 3):
		var factor := 1.3 - float(layer) * 0.29
		_shape(parent, crown, at + Vector3.UP * (height * 0.52 + float(layer) * height * 0.18),
			Vector3(factor, height * 0.52, factor), _materials.dry if scorched else _materials.leaf)


func _make_basin(at: Vector3) -> void:
	var basin := Node3D.new()
	basin.position = at
	basin.name = "YagmurSarnici"
	_root.add_child(basin)
	var rim := CylinderMesh.new()
	rim.height = 0.68
	rim.top_radius = 6.9
	rim.bottom_radius = 7.25
	rim.radial_segments = 28
	_shape(basin, rim, Vector3.DOWN * 0.18, Vector3.ONE, _materials.shore)
	var pool := CylinderMesh.new()
	pool.height = 0.13
	pool.top_radius = 6.38
	pool.bottom_radius = 6.36
	pool.radial_segments = 32
	_shape(basin, pool, Vector3.UP * 0.19, Vector3.ONE, _materials.water)
	_make_target_ring(at + Vector3.UP * 0.24, 6.8, Color("93e6e5"))
	var surface := SphereMesh.new()
	surface.radial_segments = 9
	surface.rings = 6
	for i in 7:
		var phase_at := TAU * float(i) / 7.0
		var sheet := _shape(basin, surface, Vector3(cos(phase_at), 0.247, sin(phase_at)) * 3.65,
			Vector3(0.76, 0.011, 1.5), _materials.drop)
		_rain.append({"shape": sheet, "angle": phase_at})
	_label(basin, "SU SARNICI", Vector3(0, 1.12, 0), Color("9ef9e3"), 0.030)


func _make_survivor(at: Vector3) -> Node3D:
	var person := Node3D.new()
	person.name = "AdaVinckurtarma"
	person.position = at
	_root.add_child(person)
	var shell := SphereMesh.new()
	shell.radial_segments = 12
	shell.rings = 6
	_shape(person, shell, Vector3(0, 1.03, 0), Vector3(0.50, 0.80, 0.40), _materials.teal)
	_shape(person, shell, Vector3(0, 1.69, 0), Vector3(0.42, 0.42, 0.44), _materials.gold)
	var box := BoxMesh.new()
	for side: float in [-1.0, 1.0]:
		_shape(person, box, Vector3(side * 0.13, 0.37, 0), Vector3(0.18, 0.72, 0.24), _materials.blue)
		_shape(person, box, Vector3(side * 0.34, 1.02, 0), Vector3(0.15, 0.58, 0.19), _materials.teal)
	_shape(person, box, Vector3(0, 1.06, 0.22), Vector3(0.37, 0.15, 0.065), _materials.white)
	_label(person, "ADA", Vector3.UP * 2.47, TEAL, 0.018)
	return person


func _make_document(at: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.name = "MuhurluEvrak"
	holder.position = at
	_root.add_child(holder)
	var box := BoxMesh.new()
	_shape(holder, box, Vector3(0, 0.52, -0.42), Vector3(0.85, 1.04, 0.52), _materials.blue)
	_shape(holder, box, Vector3(0, 1.04, -0.42), Vector3(1.04, 0.10, 0.66), _materials.teal)
	_shape(holder, box, Vector3(0, 1.14, -0.42), Vector3(0.72, 0.085, 0.46), _materials.white)
	_shape(holder, box, Vector3(0, 1.19, -0.42), Vector3(0.44, 0.022, 0.086), _materials.gold)
	var seal := CylinderMesh.new()
	seal.height = 0.04
	seal.top_radius = 0.10
	seal.bottom_radius = 0.10
	seal.radial_segments = 15
	_shape(holder, seal, Vector3(0.08, 1.22, -0.41), Vector3.ONE, _materials.wax)
	_label(holder, "MÜHÜRLÜ EVRAK", Vector3(0, 1.58, -0.42), GOLD, 0.015)
	return holder


func _make_escort_airframe(at: Vector3, next: Vector3) -> Node3D:
	var ship := Node3D.new()
	ship.name = "NarinRefakatUcağı"
	ship.position = at
	_root.add_child(ship)
	ship.look_at(next, Vector3.UP)
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 8
	_shape(ship, ball, Vector3.ZERO, Vector3(2.15, 1.52, 8.25), _materials.white)
	_shape(ship, ball, Vector3(0, 0.68, -1.97), Vector3(1.24, 0.77, 2.15), _materials.blue)
	var box := BoxMesh.new()
	for side: float in [-1.0, 1.0]:
		var wing := _shape(ship, box, Vector3(side * 2.80, -0.17, 0.57), Vector3(4.48, 0.26, 1.42), _materials.teal)
		wing.rotation.y = side * (PI / 9.0)
		_shape(ship, box, Vector3(side * 4.94, -0.12, 1.26), Vector3(0.25, 0.36, 0.44), _materials.gold)
	_shape(ship, box, Vector3(0, 0.76, 3.22), Vector3(0.19, 1.62, 0.87), _materials.teal)
	_shape(ship, box, Vector3(0, 0.08, 3.25), Vector3(3.37, 0.19, 0.79), _materials.white)
	_propeller = Node3D.new()
	_propeller.position = Vector3(0, 0.0, -4.03)
	ship.add_child(_propeller)
	_shape(_propeller, box, Vector3.ZERO, Vector3(2.92, 0.16, 0.13), _materials.blue)
	_shape(_propeller, ball, Vector3(0, 0, -0.10), Vector3(0.55, 0.55, 0.44), _materials.gold)
	_label(ship, "NARİN", Vector3.UP * 2.38, TEAL, 0.025)
	return ship


func _extinguish(index: int, release_point: Vector3) -> void:
	var fire: Dictionary = _fire[index]
	fire["out_at"] = _time
	(fire.light as OmniLight3D).hide()
	for lick in fire.flames:
		(lick.shape as Node3D).hide()
	for puff in fire.smoke:
		(puff.shape as MeshInstance3D).material_override = _materials.steam
	var burst := Node3D.new()
	_root.add_child(burst)
	var drop := SphereMesh.new()
	drop.radial_segments = 8
	drop.rings = 5
	for i in 13:
		var offset := Vector3(sin(i * 2.32), 0.0, cos(i * 2.32)) * (1.15 + float(i % 4) * 1.50)
		var splash := _shape(burst, drop, release_point, Vector3(0.46, 0.88, 0.46), _materials.drop)
		var at: Vector3 = (fire.at as Vector3) + offset
		_drops.append({"shape": splash, "from": release_point, "to": at, "born": _time - float(i % 4) * 0.035})


func _animate_scene(delta: float) -> void:
	if is_instance_valid(_marker) and _marker.visible:
		_marker.scale = Vector3.ONE * (1.05 + sin(_time * 2.7) * 0.14)
	if is_instance_valid(_propeller):
		_propeller.rotation.z = fmod(_propeller.rotation.z + delta * 31.0, TAU)
	for ring in _rain:
		var sheen: Node3D = ring.shape
		sheen.rotation.y = _time * 0.14 + float(ring.angle)
		sheen.scale.x = 0.76 + sin(_time * 1.9 + float(ring.angle)) * 0.23
	for fire in _fire:
		var seed: float = fire.seed
		var age := _time - float(fire.out_at)
		var burning := float(fire.out_at) < 0.0
		if burning:
			(fire.light as OmniLight3D).light_energy = 2.18 + (sin(_time * 13.2 + seed) + sin(_time * 22.4)) * 0.20
			for flame in fire.flames:
				var shape: Node3D = flame.shape
				var base: Vector3 = flame.scale
				var lick := float(flame.seed)
				shape.scale.y = maxf(0.2, base.y * (0.94 + sin(_time * 8.7 + lick) * 0.20 + sin(_time * 15.1 + seed) * 0.10))
				shape.rotation.z = sin(_time * 6.1 + lick) * 0.21
		for puff in fire.smoke:
			var shape: Node3D = puff.shape
			if not burning and age > 2.35:
				shape.hide()
				continue
			var flow := fposmod(_time / 4.7 + float(puff.phase), 1.0)
			var curl := sin(flow * TAU + seed)
			shape.position = Vector3(flow * 5.1 + curl * 0.62, 1.4 + flow * 12.3, -flow * 3.1 + curl)
			var size := lerpf(0.95, 6.0, flow) * (1.0 if burning else maxf(0.0, 1.0 - age * 0.40))
			shape.scale = Vector3(size, size * 0.73, size * 0.88)
	for i in range(_drops.size() - 1, -1, -1):
		var drop := _drops[i]
		var shape: Node3D = drop.shape
		var elapsed := _time - float(drop.born)
		if elapsed > 0.9:
			shape.queue_free()
			_drops.remove_at(i)
		else:
			var t := clampf(elapsed / 0.68, 0.0, 1.0)
			shape.position = (drop.from as Vector3).lerp(drop.to, t * t)
			if elapsed > 0.68:
				var c := (elapsed - 0.68) / 0.22
				shape.scale = Vector3(0.46 + c * 1.6, 0.12, 0.46 + c * 1.6)


func _label(parent: Node3D, title: String, at: Vector3, hue: Color, size: float) -> void:
	var label := Label3D.new()
	label.text = title
	label.font = _font
	label.font_size = 58
	label.pixel_size = size
	label.modulate = hue
	label.outline_modulate = Color("202d3b")
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	parent.add_child(label)


func _shape(parent: Node3D, mesh: Mesh, at: Vector3, factor: Vector3, paint: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint
	piece.position = at
	piece.scale = factor
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece


func _pigment(hue: Color, glow: float) -> StandardMaterial3D:
	var color := StandardMaterial3D.new()
	color.albedo_color = hue
	color.roughness = 0.74
	color.emission_enabled = glow > 0.0
	color.emission = Color(hue, 1.0)
	color.emission_energy_multiplier = glow
	if hue.a < 1.0:
		color.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		color.cull_mode = BaseMaterial3D.CULL_DISABLED
	return color
