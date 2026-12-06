extends Node3D

signal exit_requested

const World := preload("res://scripts/company_world.gd")
const GroundWorld := preload("res://scripts/ground_world.gd")
const BurnedSky := preload("res://scripts/burned_sky.gd")
const WarCampaign := preload("res://scripts/war_campaign.gd")
const Cinema := preload("res://scripts/war_cinema.gd")
const Company := preload("res://scripts/company.gd")
const CompanyHUD := preload("res://scripts/company_ui.gd")
const Airframe := preload("res://scripts/company_craft.gd")
const Mission := preload("res://scripts/company_mission.gd")
const Incident := preload("res://scripts/company_incident.gd")
const Gear := preload("res://scripts/company_gear.gd")
const Encounter := preload("res://scripts/company_encounter.gd")
const Interiors := preload("res://scripts/company_interiors.gd")
const Actor := preload("res://scripts/company_actor.gd")
const SAVE_PATH := "user://mavi_saat_company.cfg"

const GOLD := Color("ffcb87")
const TEAL := Color("92f1d3")
const RED := Color("fb9e91")
const DEFAULT_AIRSPACE := Rect2(-465.0, -610.0, 970.0, 800.0)
const FOOT_CLEARANCE := 0.24
const HUD_UPDATE_INTERVAL := 1.0 / 12.0
const REGION_NAMES := {"sky": "Gök Adaları", "ground": "Külova Havzası", "embers": "Kuşatma Altındaki Adalar"}
const INCIDENTS := ["fire_rescue", "firefighting", "sealed_delivery", "jet_escort"]

enum Overlay { NONE, PHONE, PAUSE, DIALOG, RESULT, PLACE, CINEMA }

var company := Company.new()
var world: World
var realm := "sky"
var campaign: WarCampaign
var cinema: Cinema
var pending_final: Dictionary = {}
var incoming_dispatch := false
var saved_phase := 0
var interiors: Interiors
var hud: CompanyHUD
var mission: Node3D
var routine: Mission
var incident: Incident
var encounter: Encounter
var gear := Gear.new()
var camera: Camera3D
var pilot: Actor
var craft: Airframe
var sound: Node
var pois: Dictionary = {}
var contacts: Array[Dictionary] = []
var airspace := DEFAULT_AIRSPACE
var sites: Dictionary = {}
var site_paths: Dictionary = {}
var outdoor_points: Array[Dictionary] = []
var places_by_id: Dictionary = {}
var visited_places: Dictionary = {}
var known_notes: Dictionary = {}
var exploration_by_world: Dictionary = {}
var location_nav := ""
var current_building := ""
var location_choices: Array = []
var movement_transition := false
var overlay := Overlay.NONE
var hud_elapsed := 0.0
var hud_prompt := ""
var indoor_environment: Environment
var flight_stats: Dictionary = {}
var active_id := ""
var nav_id := "base"
var parked_at := "base"
var outcome_quality := 0
var awaiting_decision := false
var intro_seen := false
var phone_seen_count := 0
var known_message_count := 0
var touch_mode := false
var touch_controls: Node

var flying := false
var flying_yaw := 0.0
var flying_pitch := 0.0
var flying_roll := 0.0
var speed := 0.0
var charge := 1.0
var range_left := 660.0
var boosting := false
var walk_yaw := 0.0
var walk_view_height := 0.0
var walk_velocity := Vector3.ZERO
var stride_velocity := Vector3.ZERO
var stride_running := false
var visual_time := 0.0
var last_limit_notice := -30.0
var last_roof_notice := -30.0
var altitude_floor := 5.0
var vehicle_id := "marti"
var vehicle_type := "plane"
var throttle_setting := 0.60
var power_display := 0.60
var vertical_speed := 0.0
var heli_motion := Vector3.ZERO
var hover_hold := true
var airbrake := false
var health := 100.0
var stamina := 100.0
var guarding := false
var use_cooldown := 0.0
var gadget_timer := 0.0
var pulse_gadget := ""
var pulse_applied := false
var strike_cooldown := 0.0
var ammo_save_timer := 0.0
var ammo_dirty := false


func _ready() -> void:
	_setup_controls()
	_load()
	known_message_count = company.menu().get("messages", []).size()
	var restored := company.mission(active_id)
	_build_realm(str(restored.get("realm", realm)))
	pilot = Actor.new()
	pilot.name = "Pilot"
	pilot.configure("player")
	add_child(pilot)
	pilot.position = world.get_hub_spawn()
	pilot.reset_physics_interpolation()
	pilot.footstep.connect(_footfall)
	craft = Airframe.new()
	craft.name = "SirketUcağı"
	add_child(craft)
	_equip_current_airframe()
	craft.position = world.get_hub_craft() + Vector3.UP * 1.25
	craft.reset_physics_interpolation()
	routine = Mission.new()
	incident = Incident.new()
	campaign = WarCampaign.new()
	cinema = Cinema.new()
	add_child(cinema)
	cinema.finished.connect(_cinema_finished)
	add_child(routine)
	add_child(incident)
	add_child(campaign)
	for controller in [routine, incident, campaign]:
		controller.cue.connect(_mission_cue)
		controller.ended.connect(_mission_ended)
	mission = routine
	encounter = Encounter.new()
	add_child(encounter)
	encounter.player_hit.connect(_ground_hit)
	encounter.feedback.connect(func(text: String, tint: Color) -> void: hud.flash(text, tint))
	if not active_id.is_empty() and not _begin_assignment(company.mission(active_id)):
		active_id = ""
		_equip_current_airframe()
	elif mission == campaign and saved_phase > 0:
		campaign.resume_stage(saved_phase)
	camera = Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.name = "SirketKamerasi"
	camera.current = true
	camera.far = 1600.0
	add_child(camera)
	Graphics.changed.connect(_apply_interior_background)
	hud = CompanyHUD.new()
	add_child(hud)
	_connect_hud()
	_update_camera(0.0, true)
	_update_status()
	_cursor()
	if not intro_seen:
		intro_seen = true
		var welcome: Dictionary = company.contact("selin")
		welcome["body"] += " Telefonundaki Rehber ile adalardaki binaların girişini de bulabilirsin."
		_open_dialog(welcome)
		_save()
	elif restored.has("chapter") and mission.running and saved_phase == 0:
		_play_chapter(int(restored.chapter), str(restored.title))


func _build_realm(destination: String) -> void:
	if is_instance_valid(world):
		_remember_exploration()
		world.free()
		interiors.free()
	realm = destination
	var journal: Dictionary = exploration_by_world.get("ground" if realm == "ground" else "sky", {})
	visited_places = _read_string_set(journal.get("places", []))
	known_notes = _read_string_set(journal.get("notes", []))
	world = GroundWorld.new() if realm == "ground" else World.new()
	add_child(world)
	world.build()
	if realm == "embers":
		var damage := BurnedSky.new()
		world.add_child(damage)
		damage.build(world)
	pois = world.get_pois()
	contacts = world.get_npcs().duplicate()
	_retire_dispatcher()
	airspace = world.get_map_bounds()
	sites = world.get_interior_sites()
	interiors = Interiors.new()
	interiors.name = "CokKatliYapilar"
	add_child(interiors)
	interiors.build(sites)
	site_paths.clear()
	places_by_id.clear()
	for path: Dictionary in interiors.debug_sites():
		site_paths[str(path.id)] = path
	outdoor_points = world.get_landmark_interactions()
	_index_places()
	nav_id = "base"
	location_nav = ""
	current_building = ""
	indoor_environment = null
	_apply_interior_background()
	if is_instance_valid(pilot):
		parked_at = "base"
		flying = false
		pilot.position = world.get_hub_spawn()
		pilot.show()
		craft.position = world.get_hub_craft() + Vector3.UP * 1.25
		craft.rotation = Vector3.ZERO
		pilot.reset_physics_interpolation()
		craft.reset_physics_interpolation()
		speed = 0.0
		walk_velocity = Vector3.ZERO
		stride_velocity = Vector3.ZERO
		walk_yaw = 0.0
		_update_camera(0.0, true)


func _retire_dispatcher() -> void:
	if realm != "embers":
		return
	for person in contacts.duplicate():
		if person.id == "selin":
			person.node.hide()
			contacts.erase(person)


func _remember_exploration() -> void:
	exploration_by_world["ground" if realm == "ground" else "sky"] = {"places": visited_places.keys(), "notes": known_notes.keys()}


func _play_chapter(chapter: int, title: String) -> void:
	if chapter == 4 and campaign.phase == 0:
		# Enter the basin in flight, facing the breach below the cloud layer.
		flying = true
		parked_at = ""
		current_building = ""
		_apply_interior_background()
		charge = 1.0
		range_left = float(flight_stats.range)
		boosting = false
		heli_motion = Vector3.ZERO
		flying_yaw = 0.0
		flying_pitch = -0.26 if vehicle_type != "heli" else 0.0
		flying_roll = 0.0
		speed = 0.0 if vehicle_type == "heli" else float(flight_stats.cruise)
		craft.position = campaign.target + Vector3(0, 39, 112)
		craft.rotation = Vector3(flying_pitch, flying_yaw, flying_roll)
		craft.reset_physics_interpolation()
		pilot.hide()
	overlay = Overlay.CINEMA
	hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cinema.play(chapter, title, craft.position if flying else pilot.position, camera)


func _cinema_finished() -> void:
	hud.show()
	overlay = Overlay.NONE
	_update_camera(0.0, true)
	if not pending_final.is_empty():
		var report := pending_final
		pending_final = {}
		_show_report(true, report.quality, report.reason)
	else:
		_cursor()


func _connect_hud() -> void:
	hud.graphics_requested.connect(Graphics.open_panel)
	hud.phone_requested.connect(_toggle_phone)
	hud.close_requested.connect(_close_overlay)
	hud.menu_requested.connect(_leave)
	hud.resume_requested.connect(_close_overlay)
	hud.mission_requested.connect(_accept)
	hud.aircraft_buy_requested.connect(_buy_aircraft)
	hud.aircraft_equip_requested.connect(_equip_aircraft)
	hud.upgrade_requested.connect(_buy_upgrade)
	hud.decision_requested.connect(_claim)
	hud.abandon_requested.connect(_abandon)
	hud.nav_requested.connect(_set_nav)
	hud.item_equip_requested.connect(_equip_item)
	hud.item_use_requested.connect(_use_item)
	hud.item_buy_requested.connect(_buy_item)
	hud.location_action_requested.connect(_location_action)
	if hud.has_signal("pause_requested"):
		hud.connect(&"pause_requested", _pause)


func _setup_controls() -> void:
	_bind_key(&"company_phone", KEY_TAB, JOY_BUTTON_BACK)
	_bind_key(&"company_interact", KEY_E, JOY_BUTTON_X)
	_bind_key(&"company_action", KEY_F, JOY_BUTTON_RIGHT_SHOULDER)
	_bind_key(&"company_orbit_left", KEY_Q)
	_bind_key(&"company_orbit_right", KEY_R)
	_bind_key(&"company_attack", KEY_K, JOY_BUTTON_RIGHT_STICK)
	_bind_key(&"company_guard", KEY_J, JOY_BUTTON_LEFT_STICK)
	_bind_key(&"company_gadget", KEY_G, JOY_BUTTON_LEFT_SHOULDER)
	_bind_key(&"company_food", KEY_H)
	_bind_key(&"company_weapon_one", KEY_1)
	_bind_key(&"company_weapon_two", KEY_2)
	_bind_key(&"company_weapon_three", KEY_3)
	_bind_key(&"company_heli_up", KEY_R)
	_bind_key(&"company_heli_down", KEY_C)
	_bind_key(&"company_hover_hold", KEY_Z)
	_bind_key(&"company_airbrake", KEY_X)
	_bind_key(&"company_throttle_up", KEY_EQUAL)
	_bind_key(&"company_throttle_down", KEY_MINUS)
	_add_key(&"company_throttle_up", KEY_KP_ADD)
	_add_key(&"company_throttle_down", KEY_KP_SUBTRACT)
	_add_mouse(&"company_attack", MOUSE_BUTTON_LEFT)
	_add_mouse(&"company_guard", MOUSE_BUTTON_RIGHT)
	_add_mouse(&"company_throttle_up", MOUSE_BUTTON_WHEEL_UP)
	_add_mouse(&"company_throttle_down", MOUSE_BUTTON_WHEEL_DOWN)
	_add_axis(&"company_heli_up", JOY_AXIS_TRIGGER_RIGHT)
	_add_axis(&"company_heli_down", JOY_AXIS_TRIGGER_LEFT)


func _bind_key(action: StringName, key: Key, button: int = -1) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	_add_key(action, key)
	if button < 0:
		return
	var controller := InputEventJoypadButton.new()
	controller.button_index = button as JoyButton
	InputMap.action_add_event(action, controller)


func _add_key(action: StringName, key: Key) -> void:
	var keyboard := InputEventKey.new()
	keyboard.physical_keycode = key
	if not InputMap.action_has_event(action, keyboard):
		InputMap.action_add_event(action, keyboard)


func _add_mouse(action: StringName, button: MouseButton) -> void:
	var input := InputEventMouseButton.new()
	input.button_index = button
	if not InputMap.action_has_event(action, input):
		InputMap.action_add_event(action, input)


func _add_axis(action: StringName, axis: JoyAxis) -> void:
	var input := InputEventJoypadMotion.new()
	input.axis = axis
	input.axis_value = 1.0
	if not InputMap.action_has_event(action, input):
		InputMap.action_add_event(action, input)


func _input(event: InputEvent) -> void:
	if overlay == Overlay.CINEMA or Graphics.panel_open:
		return
	if movement_transition and (event.is_action_pressed(&"company_phone") or event.is_action_pressed(&"flight_pause")):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"company_phone"):
		_toggle_phone()
	elif event.is_action_pressed(&"flight_pause"):
		if overlay == Overlay.NONE:
			_pause()
		else:
			_close_overlay()
	elif event is InputEventScreenDrag and touch_mode and overlay == Overlay.NONE and not flying:
		if is_instance_valid(touch_controls) and touch_controls.owns_touch(event.index):
			return
		walk_yaw -= event.relative.x * 0.0042
		walk_view_height = clampf(walk_view_height + event.relative.y * 0.012, -0.9, 2.8)
	elif event is InputEventMouseMotion and not touch_mode and overlay == Overlay.NONE and not flying:
		walk_yaw -= event.relative.x * 0.0033
		walk_view_height = clampf(walk_view_height + event.relative.y * 0.010, -0.9, 2.8)
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if overlay != Overlay.NONE or movement_transition or Graphics.panel_open:
		return
	if event.is_action_pressed(&"company_interact"):
		if flying:
			_land_nearby()
		else:
			_interact_on_foot()
	elif flying and event.is_action_pressed(&"company_hover_hold") and vehicle_type == "heli":
		hover_hold = not hover_hold
		hud.flash("HOVER SABİTLEMESİ AÇIK" if hover_hold else "HOVER SABİTLEMESİ KAPALI", TEAL)
	elif flying and (event.is_action_pressed(&"company_throttle_up") or event.is_action_pressed(&"company_throttle_down")):
		if vehicle_type != "heli":
			throttle_setting = clampf(throttle_setting + (0.10 if event.is_action_pressed(&"company_throttle_up") else -0.10), 0.0, 1.0)
	elif not flying and event.is_action_pressed(&"company_weapon_one"):
		_equip_item("tabanca")
	elif not flying and event.is_action_pressed(&"company_weapon_two"):
		_equip_item("kilic")
	elif not flying and event.is_action_pressed(&"company_weapon_three"):
		_equip_item("bicak")
	elif event.is_action_pressed(&"company_gadget"):
		_use_item(gear.selected("gadget"))
	elif not flying and event.is_action_pressed(&"company_food"):
		_use_item("erzak")
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(hud) and overlay == Overlay.NONE:
		_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(hud):
		_save()


func _physics_process(delta: float) -> void:
	if overlay != Overlay.NONE or movement_transition:
		return
	if flying:
		_fly(delta)
	else:
		_walk(delta)
	var at := craft.position if flying else pilot.position
	_encounter_tick(delta, at)
	var held := Input.is_action_pressed(&"company_action")
	var tapped := Input.is_action_just_pressed(&"company_action")
	if mission == campaign:
		var context := _incident_context()
		context["forward"] = _direction(flying_yaw, flying_pitch)
		context["firing"] = Input.is_action_pressed(&"company_attack")
		var before := campaign.phase
		campaign.tick(delta, at, speed, flying, held, tapped, flight_stats, context)
		if campaign.running and before != campaign.phase:
			_save()
	elif mission == incident:
		incident.tick(delta, at, speed, flying, held, tapped, flight_stats, _incident_context())
	else:
		routine.tick(delta, at, speed, flying, held, tapped, flight_stats)


func _walk(delta: float) -> void:
	walk_yaw += Input.get_axis(&"company_orbit_right", &"company_orbit_left") * delta * 1.4
	var axes := Input.get_vector(&"flight_left", &"flight_right", &"flight_up", &"flight_down")
	var desire := Basis(Vector3.UP, walk_yaw) * Vector3(axes.x, 0.0, axes.y)
	var running := Input.is_action_pressed(&"flight_brake") and stamina > 6.0 and not guarding
	var pace := 6.0 if running else 3.9
	if current_building.is_empty():
		pace = 7.2 if running else 4.5
	if guarding:
		pace *= 0.55
	walk_velocity = walk_velocity.lerp(desire * pace, 1.0 - exp(-delta * 13.0))
	var step := walk_velocity * delta
	var start := pilot.position
	var next := _foot_step(start, step)
	if next == start and step.length_squared() > 0.00001:
		next = _foot_step(start, Vector3(step.x, 0.0, 0.0))
		next = _foot_step(next, Vector3(0.0, 0.0, step.z))
	pilot.position = next
	stride_velocity = (next - start) / delta
	stride_running = running
	_update_building()
	if desire.length_squared() > 0.035:
		pilot.rotation.y = lerp_angle(pilot.rotation.y, atan2(-desire.x, -desire.z), 1.0 - exp(-delta * 15.0))


func _foot_step(start: Vector3, step: Vector3) -> Vector3:
	var next := interiors.constrain_walk(start, start + step, FOOT_CLEARANCE)
	var y := interiors.floor_height_at(next, world.ground_height(next))
	if not is_finite(y) or absf(y - start.y) > 0.46:
		return start
	if world.blocks_walking(next) and interiors.get_building(next).is_empty():
		return start
	next.y = y
	return next


func _begin_assignment(row: Dictionary) -> bool:
	if row.is_empty():
		return false
	if row.has("chapter"):
		if not campaign.begin(row, pois, {"ground_height": world.ground_height}):
			return false
		mission = campaign
	elif str(row.get("type", "")) in INCIDENTS:
		var points := {}
		for id: String in ["gozlemevi", "iskele", "sinyal", "enkaz"]:
			if site_paths.has(id):
				var front: Vector3 = site_paths[id].inside
				points[id] = front + Vector3(0.0, 0.0, -4.0)
		if not incident.begin(row, pois, {"building_points": points}):
			return false
		mission = incident
	else:
		if not routine.begin(row, pois):
			return false
		mission = routine
	return true


func _incident_context() -> Dictionary:
	return {"vehicle": vehicle_id, "vertical_speed": vertical_speed, "weapon": gear.selected("weapon"),
		"gadget": pulse_gadget if gadget_timer > 0.0 else gear.selected("gadget"), "gadgets": gear.items,
		"gadget_pulse": gadget_timer > 0.0, "hostile_count": encounter.remaining(), "clearance": altitude_floor}


func _encounter_tick(delta: float, at: Vector3) -> void:
	use_cooldown = move_toward(use_cooldown, 0.0, delta)
	gadget_timer = move_toward(gadget_timer, 0.0, delta)
	strike_cooldown = move_toward(strike_cooldown, 0.0, delta)
	var zone := incident.encounter_zone() if mission == incident and incident.running else {}
	if mission == campaign and campaign.running:
		zone = campaign.encounter_zone()
	var previous := encounter.zone_id
	encounter.sync(zone)
	if gadget_timer > 0.0 and (not pulse_applied or previous != encounter.zone_id) and not encounter.zone_id.is_empty():
		encounter.jam(gadget_timer)
		pulse_applied = true
	var was_inside := encounter.inside
	guarding = not flying and not gear.selected("shield").is_empty() and stamina > 1.0 and Input.is_action_pressed(&"company_guard")
	encounter.tick(delta, at, flying)
	if encounter.inside and not was_inside:
		hud.flash("GÜVENLİK BÖLGESİ  ·  DRONLAR ETKİN", GOLD)
	if guarding and encounter.inside:
		stamina = maxf(0.0, stamina - delta * 7.0)
	elif not flying and stride_running and stride_velocity.length_squared() > 0.3:
		stamina = maxf(0.0, stamina - delta * 7.8)
	else:
		stamina = minf(100.0, stamina + delta * 13.0)
	if encounter.inside and encounter.remaining() > 0 and not flying and Input.is_action_pressed(&"company_attack") and strike_cooldown <= 0.0:
		_ground_attack()
	if ammo_dirty:
		ammo_save_timer += delta
		if ammo_save_timer >= 2.0:
			_save()


func _ground_attack() -> void:
	var weapon := gear.selected("weapon")
	var profile := gear.description(weapon)
	if profile.is_empty() or gear.count(weapon) == 0:
		return
	strike_cooldown = float(profile.delay)
	var strain := float(profile.get("strain", 0.0))
	if stamina < strain:
		hud.flash("DAYANIKLILIK YETERSİZ  ·  H ERZAK", GOLD)
		return
	var ranged := weapon == "tabanca"
	if ranged and not gear.take("mermi"):
		hud.flash("MERMİ BİTTİ  ·  2 KILIÇ / 3 BIÇAK", GOLD)
		return
	if ranged:
		ammo_dirty = true
	stamina -= strain
	var heading := _direction(walk_yaw)
	pilot.rotation.y = walk_yaw
	pilot.play_strike()
	encounter.attack(pilot.position + Vector3.UP * 1.12, heading, profile)
	sound.play_cue("shot" if ranged else "slash")


func _ground_hit(amount: float, source: Vector3) -> void:
	if health <= 0.0:
		return
	var threat := source - pilot.position
	threat.y = 0.0
	var blocked := guarding and _direction(walk_yaw).dot(threat.normalized()) >= 0.05
	if blocked:
		stamina = maxf(0.0, stamina - 5.0)
		hud.flash("KALKAN DARBEYİ EMDİ", TEAL)
	else:
		hud.flash("DRON İSABETİ  ·  H ERZAK", RED)
	var armor := 0.70 if not gear.selected("armor").is_empty() else 1.0
	health = maxf(0.0, health - amount * armor * (0.20 if blocked else 1.0))
	sound.play_cue("guard" if blocked else "miss")
	if health <= 0.0:
		_return_to_company.call_deferred()


func _return_to_company() -> void:
	var row: Dictionary = company.mission(active_id)
	mission.clear()
	encounter.clear()
	if not row.is_empty():
		_begin_assignment(row)
	flying = false
	parked_at = "base"
	health = 100.0
	stamina = 100.0
	guarding = false
	speed = 0.0
	walk_velocity = Vector3.ZERO
	stride_velocity = Vector3.ZERO
	pilot.position = world.get_hub_spawn()
	pilot.show()
	craft.position = world.get_hub_craft() + Vector3.UP * 1.25
	craft.rotation = Vector3.ZERO
	pilot.reset_physics_interpolation()
	craft.reset_physics_interpolation()
	_equip_current_airframe()
	_update_building()
	_update_camera(0.0, true)
	_save()
	hud.flash("ÜSSE DÖNDÜN  ·  ETKİN GÖREVİ YENİDEN DENE", GOLD)
	_cursor()


func _fly(delta: float) -> void:
	if vehicle_type == "heli":
		_fly_helicopter(delta)
		return
	var turn := Input.get_axis(&"flight_right", &"flight_left")
	var climb := Input.get_axis(&"flight_down", &"flight_up")
	var jet := vehicle_type == "jet"
	airbrake = jet and Input.is_action_pressed(&"company_airbrake")
	var repositioning := Input.is_action_pressed(&"flight_brake")
	var slowing := repositioning or airbrake
	var was_boosting := boosting
	boosting = not slowing and range_left > 0.0 and Input.is_action_pressed(&"flight_boost") and charge > (0.012 if boosting else 0.12)
	if boosting and not was_boosting:
		sound.play_cue("boost")
	var capacity := maxf(float(flight_stats.get("capacity", 1.0)), 0.5)
	charge = clampf(charge + delta * (-0.20 / capacity if boosting else 0.087), 0.0, 1.0)
	var handling := clampf(float(flight_stats.get("handling", 1.0)), 0.65, 1.65)
	if mission.cargo_loaded():
		var settings: Dictionary = mission.job.get("config", {})
		var mass := float(settings.get("cargo_mass", 0.28))
		handling *= 1.0 - clampf(mass / capacity, 0.0, 1.0) * 0.40
	var cruise := float(flight_stats.get("cruise", 27.0)) * (0.58 + throttle_setting * 0.7)
	if range_left <= 0.0:
		cruise = minf(cruise, 19.0)
	var boost_speed := float(flight_stats.get("boost_speed", 46.0))
	var brake := clampf(float(flight_stats.get("braking", 1.0)), 0.65, 2.0)
	var slow_speed := 12.0 if airbrake and not repositioning else (4.0 if absf(climb) < 0.13 else 9.0)
	var goal_speed := slow_speed if slowing else (boost_speed if boosting else cruise)
	var acceleration := (30.0 if airbrake else 22.0) * brake if slowing else (31.0 if boosting else (10.0 if jet else 14.0))
	speed = move_toward(speed, goal_speed, delta * acceleration)
	var agility := (0.85 if jet and speed > 53.0 else 1.0) * (1.68 if slowing else 0.94)
	flying_yaw = wrapf(flying_yaw + turn * delta * handling * agility, -PI, PI)
	flying_pitch = lerpf(flying_pitch, climb * (0.74 if slowing else 0.58), 1.0 - exp(-delta * 4.3 * handling))
	flying_roll = lerpf(flying_roll, turn * (0.38 if slowing else 0.55), 1.0 - exp(-delta * 5.2))
	var heading := _direction(flying_yaw, flying_pitch)
	var next := craft.position + heading * speed * delta
	if slowing:
		next.y += climb * 5.5 * delta
	power_display = 1.0 if boosting else (0.22 if slowing else throttle_setting)
	_finish_flight_step(next, delta)


func _fly_helicopter(delta: float) -> void:
	var turn := Input.get_axis(&"flight_right", &"flight_left")
	var movement := Input.get_axis(&"flight_down", &"flight_up")
	var ascend := maxf(Input.get_action_strength(&"company_heli_up"), Input.get_action_strength(&"flight_boost"))
	var collective := ascend - Input.get_action_strength(&"company_heli_down")
	var slow := Input.is_action_pressed(&"flight_brake")
	airbrake = false
	boosting = false
	charge = minf(1.0, charge + delta * 0.078)
	flying_yaw = wrapf(flying_yaw + turn * delta * (1.67 if slow or speed < 12.0 else 1.33), -PI, PI)
	var limit := float(flight_stats.get("cruise", 28.0))
	if range_left <= 0.0:
		limit = minf(limit, 16.0)
	if slow:
		limit = minf(limit, 7.0)
	var local_speed := movement * limit * (0.56 if movement < 0.0 else 1.0)
	var target := _direction(flying_yaw) * local_speed
	if not hover_hold and absf(movement) < 0.1 and not slow:
		target = Vector3(heli_motion.x, 0.0, heli_motion.z) * 0.72
	target.y = collective * (8.3 if collective >= 0.0 else 7.1)
	var planar := Vector3(heli_motion.x, 0.0, heli_motion.z).move_toward(Vector3(target.x, 0.0, target.z), delta * (25.0 if slow else (19.0 if hover_hold else 12.0)))
	heli_motion = planar + Vector3.UP * move_toward(heli_motion.y, target.y, 17.0 * delta)
	speed = planar.length()
	flying_pitch = lerpf(flying_pitch, -movement * 0.19, 1.0 - exp(-delta * 4.1))
	flying_roll = lerpf(flying_roll, turn * 0.22 + (0.025 * sin(visual_time * 6.0) if speed < 5.0 else 0.0), 1.0 - exp(-delta * 5.8))
	power_display = clampf(0.46 + absf(movement) * 0.25 + collective * 0.24, 0.10, 0.99)
	_finish_flight_step(craft.position + heli_motion * delta, delta)


func _finish_flight_step(next: Vector3, delta: float) -> void:
	var ridge := world.ground_height(next)
	altitude_floor = maxf(4.75, ridge + 2.7) if is_finite(ridge) else 4.75
	next.y = clampf(next.y, altitude_floor, 152.0 if vehicle_type == "jet" else 130.0)
	var edge := not airspace.has_point(Vector2(next.x, next.z))
	next.x = clampf(next.x, airspace.position.x, airspace.end.x)
	next.z = clampf(next.z, airspace.position.y, airspace.end.y)
	next = _avoid_building(next, delta)
	if edge and visual_time - last_limit_notice >= 4.0:
		last_limit_notice = visual_time
		hud.flash("HAVA SAHASI SINIRI  ·  HAVZAYA DÖN" if realm == "ground" else "HAVA SAHASI SINIRI  ·  ADALARA DÖN", GOLD)
	var previous_range := range_left
	range_left = maxf(0.0, range_left - _horizontal(craft.position, next) * (1.1 if boosting else 0.94))
	if vehicle_type == "heli":
		range_left = maxf(0.0, range_left - delta * (0.9 + absf(heli_motion.y) * 0.16))
	if previous_range > 0.0 and range_left <= 0.0:
		hud.flash("MENZİL AZALDI  ·  İNİŞTE REZERV YENİLENİR", GOLD)
	vertical_speed = (next.y - craft.position.y) / maxf(delta, 0.001)
	if vehicle_type == "heli" and not is_equal_approx(heli_motion.y, vertical_speed):
		heli_motion.y = clampf(vertical_speed, -8.0, 8.5)
	craft.position = next
	craft.rotation = Vector3(flying_pitch, flying_yaw, flying_roll)


func _interact_on_foot() -> void:
	var person := _nearest_contact()
	if not person.is_empty():
		pilot.interact()
		if is_instance_valid(person.node) and person.node.has_method("interact"):
			person.node.interact()
		_open_dialog(company.contact(str(person.id)))
		return
	var site := _nearby_place()
	if not site.is_empty():
		pilot.interact()
		_use_place(site)
		return
	if not _can_board():
		return
	pilot.interact()
	flying = true
	movement_transition = true
	flying_yaw = craft.rotation.y
	flying_pitch = 0.06
	flying_roll = 0.0
	speed = 0.0
	boosting = false
	parked_at = ""
	current_building = ""
	_apply_interior_background()
	sound.play_cue("start")
	var shift := create_tween()
	shift.tween_callback(pilot.hide).set_delay(0.14)
	shift.tween_property(craft, "position:y", craft.position.y + 3.25, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shift.tween_callback(_takeoff_finished)
	_cursor()


func _takeoff_finished() -> void:
	movement_transition = false
	heli_motion = Vector3.ZERO
	vertical_speed = 0.0
	speed = 0.0 if vehicle_type == "heli" else 8.0


func _can_board() -> bool:
	return _horizontal(pilot.position, craft.position) <= 5.3 and absf(pilot.position.y - craft.position.y + 1.25) <= 1.15


func _land_nearby() -> void:
	var pad := _landing_pad()
	if pad.is_empty():
		hud.flash("İNİŞ İÇİN PLATFORM ÜZERİNDE ALÇAL VE YAVAŞLA", GOLD)
		return
	var pad_id := str(pad.id)
	var touchdown: Vector3 = world.get_hub_craft() if pad_id == "base" else pad.position
	movement_transition = true
	boosting = false
	var glide := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glide.tween_property(craft, "position", touchdown + Vector3.UP * 1.25, 0.72)
	glide.tween_property(craft, "rotation", Vector3(0.0, flying_yaw, 0.0), 0.72)
	glide.tween_property(self, "speed", 0.0, 0.72)
	glide.finished.connect(_landing_finished.bind(pad_id, touchdown))


func _landing_finished(pad_id: String, touchdown: Vector3) -> void:
	parked_at = pad_id
	movement_transition = false
	var side := Vector3(2.55, 0.0, 0.0)
	var exit_spot := touchdown + side
	if not is_finite(world.ground_height(exit_spot)) or (world.has_method("blocks_walking") and world.call("blocks_walking", exit_spot)):
		exit_spot = touchdown - side
	pilot.position = exit_spot
	pilot.show()
	pilot.rotation.y = flying_yaw
	pilot.reset_physics_interpolation()
	walk_yaw = flying_yaw
	walk_velocity = Vector3.ZERO
	stride_velocity = Vector3.ZERO
	flying = false
	boosting = false
	speed = 0.0
	vertical_speed = 0.0
	heli_motion = Vector3.ZERO
	airbrake = false
	charge = 1.0
	range_left = float(flight_stats.get("range", 660))
	if parked_at == "base":
		health = 100.0
		stamina = 100.0
		if vehicle_id != _requested_vehicle():
			_equip_current_airframe()
	craft.reset_fx()
	sound.play_cue("gate")
	_update_building()
	_cursor()


func _landing_pad() -> Dictionary:
	if speed > (10.0 if vehicle_type == "heli" else 17.0) or (vehicle_type == "heli" and absf(vertical_speed) > 4.5):
		return {}
	for key: String in pois:
		var point: Dictionary = pois[key]
		var landing: Vector3 = world.get_hub_craft() if key == "base" else point.position
		if bool(point.land) and _horizontal(landing, craft.position) <= clampf(float(point.radius) * 0.68, 7.0, 12.0) and absf(craft.position.y - landing.y) <= 9.8:
			var pad := point.duplicate()
			pad["id"] = key
			return pad
	return {}


func _nearest_contact() -> Dictionary:
	var nearest: Dictionary = {}
	var distance := 3.7
	for person in contacts:
		var d := pilot.position.distance_to(person.position)
		if d < distance:
			distance = d
			nearest = person
	return nearest


func _avoid_building(next: Vector3, delta: float) -> Vector3:
	for site: Dictionary in sites.values():
		var center: Vector3 = site.position
		var extent: Vector2 = site.size * 0.5
		var roof := center.y + float(site.get("roof_height", 13.0)) + 1.7
		if next.y >= roof or absf(next.x - center.x) > extent.x or absf(next.z - center.z) > extent.y:
			continue
		if visual_time - last_roof_notice >= 5.0:
			last_roof_notice = visual_time
			hud.flash("YAPIYA YAKLAŞIYORSUN  ·  İRTİFA AL", GOLD)
		speed = move_toward(speed, 6.0, delta * 45.0)
		return Vector3(craft.position.x, move_toward(craft.position.y, roof + 1.0, delta * 16.0), craft.position.z)
	return next


func _clip_walk_camera(eye: Vector3, goal: Vector3) -> Vector3:
	if eye.distance_squared_to(goal) < 0.02:
		return goal
	var ray := PhysicsRayQueryParameters3D.create(eye, goal, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return goal
	var tap: Vector3 = hit.position
	return tap.move_toward(eye, minf(0.18, eye.distance_to(tap)))


func _index_places() -> void:
	for entry: Dictionary in interiors.interactions + outdoor_points:
		var id := String(entry.get("id", ""))
		if not id.is_empty():
			places_by_id[id] = entry


func _nearby_place() -> Dictionary:
	var closest := interiors.nearby_interaction(pilot.position, 2.7)
	if not closest.is_empty():
		return closest
	if not current_building.is_empty():
		return {}
	var best := 2.7
	for point in outdoor_points:
		var distance := pilot.position.distance_to(point.position)
		if distance < best:
			best = distance
			closest = point
	return closest


func _label_for_place(place: Dictionary) -> String:
	var key := String(place.get("building", current_building))
	return str(sites[key].title) if sites.has(key) else String(place.get("district", "Takımadalar"))


func _use_place(place: Dictionary) -> void:
	var id := String(place.get("id", ""))
	var kind := String(place.get("kind", "log"))
	if kind == "door":
		var opened := interiors.toggle_door(id)
		hud.flash("KAPI AÇILDI" if opened else "KAPI KAPANDI", TEAL)
		sound.play_cue("menu")
		return
	if kind == "lift":
		_choose_floor(place)
		return
	interiors.activate_fixture(id)
	if not id.is_empty() and not known_notes.has(id):
		known_notes[id] = true
		_save()
	match kind:
		"terminal": _show_phone("messages")
		"workbench", "shop": _show_phone("hangar")
		"map", "chart": _show_phone("map")
		_:
			overlay = Overlay.PLACE
			location_choices.clear()
			hud.show_location({
				"building": _label_for_place(place), "title": place.get("title", "Saha notu"),
				"body": place.get("body", ""), "choices": [],
			})
			sound.play_cue("menu")
			_cursor()


func _choose_floor(place: Dictionary) -> void:
	var choices: Array = []
	location_choices.clear()
	for option: Dictionary in place.get("destinations", []):
		var at: Variant = option.get("position")
		if not at is Vector3:
			continue
		location_choices.append(option)
		choices.append({
			"title": option.get("title", _floor_name(int(option.get("level", 0)))),
			"disabled": absf((at as Vector3).y - pilot.position.y) < 0.7,
		})
	if choices.is_empty():
		return
	overlay = Overlay.PLACE
	hud.show_location({
		"building": _label_for_place(place), "title": place.get("title", "Asansör"),
		"body": place.get("body", "Gitmek istediğin katı seç."), "choices": choices,
	})
	sound.play_cue("menu")
	_cursor()


func _location_action(index: int) -> void:
	if overlay != Overlay.PLACE or index < 0 or index >= location_choices.size():
		return
	var option: Dictionary = location_choices[index]
	var destination: Vector3 = option.position
	if absf(destination.y - pilot.position.y) < 0.7:
		return
	_close_overlay()
	movement_transition = true
	hud.floor_transition()
	var ride := create_tween()
	ride.tween_interval(0.18)
	ride.tween_callback(_arrive_at_floor.bind(destination, int(option.get("level", 0))))
	ride.tween_interval(0.23)
	ride.tween_callback(func() -> void: movement_transition = false)


func _arrive_at_floor(destination: Vector3, level: int) -> void:
	pilot.position = destination
	pilot.reset_physics_interpolation()
	walk_velocity = Vector3.ZERO
	stride_velocity = Vector3.ZERO
	_update_building()
	_update_camera(0.0, true)
	hud.flash(_floor_name(level), TEAL)
	sound.play_cue("gate")


func _floor_name(level: int) -> String:
	return "Zemin kat" if level <= 0 else "%d. kat" % level


func _current_floor() -> String:
	var floor := interiors.floor_info(pilot.position)
	if absf(pilot.position.y - float(floor.get("floor_y", pilot.position.y))) > 0.55:
		return "Merdiven"
	return _floor_name(int(floor.get("level", 0)))


func _update_building() -> void:
	var id := interiors.get_building(pilot.position)
	if id == current_building:
		return
	current_building = id
	_apply_interior_background()
	if not id.is_empty() and not visited_places.has(id):
		visited_places[id] = true
		hud.flash("YENİ YER  ·  %s" % str(sites[id].title), TEAL)
		_save()


func _apply_interior_background() -> void:
	if not is_instance_valid(camera):
		return
	var preserve_desktop := not OS.has_feature("mobile") and not OS.has_feature("web") and Graphics.atmosphere == "full"
	if current_building.is_empty() or preserve_desktop:
		camera.environment = null
		return
	if indoor_environment == null:
		var world_environment := world.get_node("Twilight") as WorldEnvironment
		indoor_environment = world_environment.environment.duplicate() as Environment
		indoor_environment.background_mode = Environment.BG_COLOR
		indoor_environment.background_color = indoor_environment.fog_light_color
	camera.environment = indoor_environment


func _exploration_notes() -> Array[Dictionary]:
	var report: Array[Dictionary] = []
	var ids := known_notes.keys()
	ids.reverse()
	for id in ids:
		if not places_by_id.has(id):
			continue
		var note: Dictionary = places_by_id[id]
		report.append({"title": note.get("title", "Saha notu"), "body": note.get("body", ""), "building": _label_for_place(note)})
	return report


func _read_string_set(value: Variant) -> Dictionary:
	var result := {}
	if value is Array:
		for item in value.slice(0, 256):
			if item is String and not item.is_empty():
				result[item] = true
	return result


func _direction(yaw: float, pitch: float = 0.0) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func _horizontal(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _process(delta: float) -> void:
	if overlay == Overlay.CINEMA:
		return
	visual_time += delta
	if not flying or movement_transition:
		var moving := stride_velocity if overlay == Overlay.NONE and not movement_transition else Vector3.ZERO
		pilot.show_equipment(gear.selected("weapon"), not gear.selected("armor").is_empty(), guarding, encounter.inside and encounter.remaining() > 0)
		pilot.animate(delta, moving, stride_running)
	_update_crew_attention()
	var throttle := clampf(speed / maxf(float(flight_stats.get("boost_speed", 46.0)), 1.0), 0.0, 1.0)
	if vehicle_type == "heli" and flying:
		throttle = power_display
	craft.set_searchlight(flying and mission.searchlight())
	var rig: Dictionary = mission.rig_state() if mission in [incident, campaign] else {}
	rig.merge({"airbrake": airbrake, "hover_hold": hover_hold, "vertical_speed": vertical_speed, "rotor_active": flying or movement_transition}, true)
	craft.set_mission_rig(rig)
	craft.set_landing_gear(not flying or movement_transition or not _landing_pad().is_empty())
	craft.update_fx(delta, throttle if flying else 0.0, boosting and overlay == Overlay.NONE, flying_roll)
	sound.update_engine(delta, throttle, boosting and overlay == Overlay.NONE, flying and overlay == Overlay.NONE)
	_update_camera(delta)
	_update_status(delta, rig)


func _update_crew_attention() -> void:
	for person in contacts:
		var actor := person.node as Actor
		if not is_instance_valid(actor):
			continue
		if not flying and actor.position.distance_squared_to(pilot.position) < 26.0:
			actor.look_at_target(pilot.position + Vector3.UP * 1.45)
		else:
			actor.clear_look_target()


func _footfall(strength: float) -> void:
	if overlay == Overlay.NONE and not flying:
		sound.play_footstep(not current_building.is_empty(), strength)


func _update_camera(delta: float, snap: bool = false) -> void:
	var at: Vector3
	var aim_at: Vector3
	var desired_field := 62.0
	if flying:
		var heading := _direction(flying_yaw)
		var follow_back := 13.1 if vehicle_type == "heli" else (14.4 if boosting and vehicle_type == "jet" else (12.7 if boosting else 10.7))
		var follow_high := 5.2 if vehicle_type == "heli" else 4.3
		at = craft.position - heading * follow_back + Vector3.UP * follow_high
		aim_at = craft.position + heading * (7.0 if vehicle_type == "heli" else 10.5) + Vector3.UP * (0.9 + flying_pitch * 4.2)
		desired_field = 74.0 if boosting and vehicle_type == "jet" else (70.0 if boosting else 62.0)
	else:
		var heading := _direction(walk_yaw)
		var shoulder := Vector3(-heading.z, 0.0, heading.x) * 0.70
		var indoors := not current_building.is_empty()
		var distance := 3.2 if indoors else 4.9
		var elevation := 2.05 + walk_view_height * 0.42 if indoors else 2.8 + walk_view_height
		at = pilot.position - heading * distance + Vector3.UP * elevation + shoulder
		aim_at = pilot.position + heading * 1.5 + Vector3.UP * 1.48
		desired_field = 64.0 if indoors else 57.0
	var ground := world.ground_height(at)
	if is_finite(ground):
		at.y = maxf(at.y, ground + 1.25)
	var blend := 1.0 if snap else 1.0 - exp(-delta * (8.0 if flying else 11.0))
	var next := camera.position.lerp(at, blend)
	if not flying:
		var eye := pilot.position + Vector3.UP * 1.50
		next = _clip_walk_camera(eye, next)
		pilot.visible = next.distance_to(eye) >= 0.92
	camera.position = next
	camera.look_at(aim_at)
	camera.fov = lerpf(camera.fov, desired_field, blend)


func _update_status(delta := HUD_UPDATE_INTERVAL, rig: Dictionary = {}) -> void:
	hud_elapsed += delta
	var at := craft.position if flying else pilot.position
	if hud_elapsed >= HUD_UPDATE_INTERVAL:
		hud_elapsed = fposmod(hud_elapsed, HUD_UPDATE_INTERVAL)
		hud_prompt = _interaction_prompt()
		_update_hud_labels(at, rig)
	_update_guidance(at)


func _interaction_prompt() -> String:
	if movement_transition:
		return "Uçak manevrada…" if flying else "Asansör hareket ediyor…"
	var key := "" if touch_mode else "E · "
	if flying:
		return key + "İn ve uçaktan çık" if not _landing_pad().is_empty() else ""
	var person := _nearest_contact()
	if not person.is_empty():
		return key + "%s ile konuş" % str(person.name)
	var place := _nearby_place()
	if not place.is_empty():
		return key + str(place.get("prompt", place.get("title", "İncele")))
	return key + "Uçağa bin" if _can_board() else ""


func _update_guidance(at: Vector3) -> void:
	var target := Vector3.ZERO
	var target_name := ""
	if mission == campaign and mission.running and not flying and _horizontal(at, mission.target) > 95.0:
		target = craft.position + Vector3.UP * 1.2
		target_name = "Görev için uçağa bin"
	elif mission.running and (mission == campaign or flying or _horizontal(at, mission.target) <= 28.0):
		target = mission.target
		target_name = mission.target_name
	elif flying and pois.has(nav_id):
		var navigation: Vector3 = world.get_hub_craft() if nav_id == "base" else pois[nav_id].position
		target = navigation + Vector3.UP * 3.0
		target_name = str(pois[nav_id].name)
	elif not flying and hud_prompt.is_empty() and location_nav != current_building and sites.has(location_nav) and str(sites[location_nav].poi) == parked_at:
		var site: Dictionary = sites[location_nav]
		var path: Dictionary = site_paths.get(location_nav, {})
		target = (path.get("approach", site.position) as Vector3) + Vector3.UP * 1.0
		target_name = str(site.title)
	elif not flying and hud_prompt.is_empty() and current_building.is_empty():
		target = craft.position + Vector3.UP * 0.85
		target_name = "Park halindeki uçak"
	var has_target := not target_name.is_empty()
	var behind := has_target and camera.is_position_behind(target)
	var screen := camera.unproject_position(target) if has_target else Vector2.ZERO
	hud.update_guidance(screen, has_target, behind, at.distance_to(target) if has_target else 0.0, target_name, flying)


func _update_hud_labels(at: Vector3, rig: Dictionary) -> void:
	var district := "Açık hava sahası"
	var best := 55.0
	for point: Dictionary in pois.values():
		var distance := _horizontal(at, point.position)
		if distance < best:
			best = distance
			district = str(point.name)
	var floor := ""
	if not flying and sites.has(current_building):
		district = str(sites[current_building].title)
		floor = _current_floor()
	hud.update_status({
		"flight": flying, "prompt": hud_prompt, "task": mission.job.get("title", "") if mission.running else "",
		"detail": mission.detail if mission.running else (("Haritadan rota belirle" if touch_mode else "Tab · Haritadan rota belirle") if flying else ("Şirket telefonu" if touch_mode else "Tab · Şirket telefonu")),
		"progress": mission.progress, "speed": speed, "altitude": maxf(0.0, at.y - 4.0), "charge": charge,
		"current_district": district, "floor": floor, "phone_unread": maxi(0, known_message_count - phone_seen_count),
		"cash": company.balance, "aircraft": company.active_aircraft,
		"range_left": range_left, "range_max": int(flight_stats.get("range", 660)),
		"vehicle_type": vehicle_type, "vehicle_name": str(flight_stats.get("name", vehicle_id)),
		"vehicle_loan": vehicle_id != company.active_aircraft, "throttle": power_display,
		"vertical_speed": vertical_speed, "hover_hold": hover_hold, "heading": -rad_to_deg(flying_yaw),
		"dogfight": mission == campaign and campaign.is_dogfight(),
		"health": health, "stamina": stamina, "ammo": gear.count("mermi"),
		"equipped_weapon": gear.label(gear.selected("weapon")), "equipped_gadget": gear.label(gear.selected("gadget")),
		"combat": encounter.inside and encounter.remaining() > 0, "hostiles": maxi(0, encounter.remaining()), "guarding": guarding,
		"water": int(rig.get("water", 0)) if bool(rig.get("bucket", false)) else -1,
	})


func _toggle_phone() -> void:
	if movement_transition:
		return
	if overlay == Overlay.PHONE:
		_close_overlay()
	elif overlay == Overlay.NONE:
		_show_phone()


func _show_phone(tab: String = "messages") -> void:
	overlay = Overlay.PHONE
	phone_seen_count = known_message_count
	hud.show_phone(_phone_data(), tab)
	sound.play_cue("menu")
	_cursor()


func _phone_data() -> Dictionary:
	var data: Dictionary = company.menu()
	data.merge({
		"active_task": mission.job.get("title", "") if mission.running else "",
		"active_task_id": active_id, "vehicle_parked": _hangar_available(), "pois": pois,
		"player_position": craft.position if flying else pilot.position, "active_nav": nav_id,
		"mission_active": not active_id.is_empty(),
		"map_bounds": airspace, "locations": sites, "visited_locations": visited_places.keys(),
		"region": REGION_NAMES[realm],
		"location_notes": _exploration_notes(), "location_nav": location_nav,
		"equipment": gear.menu(company.balance, _hangar_available()), "loadout": gear.slots.duplicate(),
		"vehicle_name": str(flight_stats.get("name", vehicle_id)), "vehicle_loan": vehicle_id != company.active_aircraft,
	}, true)
	return data


func _refresh_phone() -> void:
	if overlay == Overlay.PHONE:
		hud.refresh_phone(_phone_data())


func _open_dialog(data: Dictionary) -> void:
	if data.is_empty():
		return
	overlay = Overlay.DIALOG
	hud.show_dialog(data)
	sound.play_cue("menu")
	_cursor()


func _pause() -> void:
	if overlay != Overlay.NONE or movement_transition:
		return
	overlay = Overlay.PAUSE
	hud.show_pause()
	_cursor()


func _close_overlay() -> void:
	match overlay:
		Overlay.PHONE: hud.hide_phone()
		Overlay.PAUSE: hud.hide_pause()
		Overlay.DIALOG: hud.hide_dialog()
		Overlay.PLACE:
			hud.hide_location()
			location_choices.clear()
		Overlay.RESULT:
			if awaiting_decision:
				return
			hud.hide_mission_result()
		Overlay.NONE: return
	overlay = Overlay.NONE
	if incoming_dispatch:
		incoming_dispatch = false
		_show_phone("messages")
		return
	_cursor()


func _cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if touch_mode else (Input.MOUSE_MODE_CAPTURED if overlay == Overlay.NONE and not flying else Input.MOUSE_MODE_VISIBLE)


func _accept(id: String) -> void:
	if overlay != Overlay.PHONE:
		return
	if not active_id.is_empty():
		hud.flash("ÖNCE ETKİN GÖREVİ TAMAMLA", GOLD)
		return
	var row: Dictionary = company.mission(id)
	if not company.can_start(id):
		hud.flash("ÖNCE AÇIK GÖREVİ TAMAMLA", GOLD)
		return
	var destination := str(row.get("realm", "sky"))
	if destination != realm:
		_build_realm(destination)
	var required := str(row.get("vehicle", ""))
	if not row.has("chapter") and not required.is_empty() and vehicle_id != required and not _hangar_available():
		hud.flash("GÖREV ARACINI TESLİM ALMAK İÇİN ANA ÜSSE İN", GOLD)
		return
	if not _begin_assignment(row):
		hud.flash("BU GÖREV ŞU AN AÇIK DEĞİL", GOLD)
		return
	active_id = id
	if row.has("chapter") and vehicle_id != _requested_vehicle():
		if flying:
			flying = false
			parked_at = "base"
			craft.position = world.get_hub_craft() + Vector3.UP * 1.25
			pilot.position = world.get_hub_spawn()
			craft.reset_physics_interpolation()
			pilot.reset_physics_interpolation()
			pilot.show()
		_equip_current_airframe()
	elif _hangar_available() and vehicle_id != _requested_vehicle():
		_equip_current_airframe()
	_save()
	_close_overlay()
	hud.flash("GÖREV ALINDI  ·  %s" % str(mission.job.title), TEAL)
	sound.play_cue("start")
	if row.has("chapter"):
		_play_chapter(int(row.chapter), str(row.title))


func _abandon() -> void:
	if overlay != Overlay.PHONE or active_id.is_empty():
		return
	active_id = ""
	mission.clear()
	encounter.clear()
	_restore_parked_airframe()
	_save()
	_refresh_phone()
	hud.flash("GÖREV BIRAKILDI", GOLD)


func _mission_cue(message: String, color: Color) -> void:
	hud.flash(message, color)
	sound.play_cue("gate")


func _mission_ended(success: bool, quality: int, reason: String) -> void:
	if success and active_id == "hat-21":
		pending_final = {"quality": quality, "reason": reason}
		_play_chapter(22, "Son vardiya")
		return
	_show_report(success, quality, reason)


func _show_report(success: bool, quality: int, reason: String) -> void:
	outcome_quality = quality
	awaiting_decision = success
	overlay = Overlay.RESULT
	var current := company.mission(active_id)
	if not success:
		active_id = ""
		mission.clear()
		encounter.clear()
		_restore_parked_airframe()
		_save()
	var reward := int(current.get("next_reward", current.get("reward", 0)))
	var choices: Array = current.get("choices", []) if success else []
	if success and choices.is_empty():
		choices = [{"title": "Raporu gönder", "detail": "Ücreti al ve görevi kapat."}]
	hud.show_mission_result({"title": str(current.get("title", "Görev raporu")), "body": reason,
		"reward": reward if success else 0, "choices": choices, "success": success})
	sound.play_cue("finish" if success else "miss")
	_cursor()


func _claim(choice: int) -> void:
	if not awaiting_decision or overlay != Overlay.RESULT:
		return
	var payment: Dictionary = company.complete(active_id, true, choice, outcome_quality)
	if not bool(payment.get("ok", false)):
		hud.flash(str(payment.get("message", "RAPOR ALINAMADI")), RED)
		return
	awaiting_decision = false
	var cleared_id := active_id
	active_id = ""
	mission.clear()
	encounter.clear()
	if bool(payment.get("first_clear", false)):
		incoming_dispatch = cleared_id in ["hat-03", "hat-18"]
		if cleared_id == "hat-18":
			_build_realm("embers")
	_restore_parked_airframe()
	known_message_count = company.menu().get("messages", []).size()
	_save()
	var amount := int(payment.get("reward", 0))
	var response := str(payment.get("body", payment.get("message", "Görev tamamlandı.")))
	var title := str(payment.get("ending", ""))
	if title.is_empty():
		title = str(payment.get("title", "Rapor gönderildi"))
	hud.show_mission_result({"title": title, "body": response,
		"reward": amount, "choices": [], "success": true})
	_cursor()


func _set_nav(id: String) -> void:
	var building := id.trim_prefix("site:") if id.begins_with("site:") else ""
	if sites.has(building):
		location_nav = building
		nav_id = str(sites[building].poi)
		_refresh_phone()
		hud.flash("GİRİŞ ROTASI  ·  %s" % str(sites[building].title), TEAL)
	elif pois.has(id):
		location_nav = ""
		nav_id = id
		_refresh_phone()
		hud.flash("ROTA  ·  %s" % str(pois[id].name), TEAL)


func _hangar_available() -> bool:
	return not flying and parked_at == "base"


func _equip_item(id: String) -> void:
	if flying:
		hud.flash("TEÇHİZATI YERDE DEĞİŞTİR", GOLD)
		return
	if gear.equip(id):
		_save()
		_refresh_phone()
		hud.flash("TEÇHİZAT  ·  %s" % gear.label(id), TEAL)


func _use_item(id: String) -> void:
	if flying and id != "tarayici":
		hud.flash("UÇUŞTA YALNIZ TARAYICI KULLANILIR", GOLD)
		return
	if id == "erzak":
		if health >= 99.5 and stamina >= 99.5:
			hud.flash("CAN VE DAYANIKLILIK DOLU", TEAL)
			return
		if not gear.take(id):
			hud.flash("ERZAK KALMADI", GOLD)
			return
		health = minf(100.0, health + 27.0)
		stamina = minf(100.0, stamina + 52.0)
		_save()
		_refresh_phone()
		sound.play_cue("gate")
		hud.flash("ERZAK KULLANILDI  ·  CAN VE DAYANIKLILIK", TEAL)
		return
	if id not in ["tarayici", "sis_isareti"] or gear.count(id) <= 0:
		hud.flash("ALET ÇANTADA YOK", GOLD)
		return
	if use_cooldown > 0.0:
		hud.flash("ALET HAZIRLANIYOR  ·  %d sn" % ceili(use_cooldown), GOLD)
		return
	gear.equip(id, false)
	if id == "sis_isareti":
		gear.take(id)
	use_cooldown = 6.0
	gadget_timer = 6.0 if id == "sis_isareti" else 5.0
	pulse_gadget = id
	pulse_applied = false
	_save()
	_refresh_phone()
	sound.play_cue("pulse")
	hud.flash("DRON SİNYALİ ŞAŞIRTILDI" if id == "sis_isareti" else "FREKANS TARANIYOR", TEAL)


func _buy_item(id: String) -> void:
	var cost := gear.cost(id)
	if not _hangar_available() or cost < 0 or company.balance < cost:
		hud.flash("İKMAL İÇİN ÜS VE YETERLİ KREDİ GEREKİR", GOLD)
		return
	company.balance -= cost
	gear.restock(id)
	_save()
	_refresh_phone()
	sound.play_cue("gate")
	hud.flash("İKMAL ALINDI  ·  %s" % gear.label(id), TEAL)


func _buy_aircraft(id: String) -> void:
	if not _hangar_available():
		hud.flash("UÇAK ALIMI İÇİN ŞİRKET ÜSSÜNE İN", GOLD)
		return
	var previous := company.active_aircraft
	var transaction := company.buy_aircraft(id)
	if bool(transaction.get("ok", false)) and not active_id.is_empty() and not company.can_start(active_id):
		company.equip_aircraft(previous)
		transaction["message"] = "%s filoya katıldı. Etkin görev için önceki uçak hazır tutuldu." % str(id).capitalize()
	_apply_transaction(transaction)


func _equip_aircraft(id: String) -> void:
	if not _hangar_available():
		hud.flash("UÇAK DEĞİŞTİRMEK İÇİN ÜSSE İN", GOLD)
		return
	var previous := company.active_aircraft
	var transaction := company.equip_aircraft(id)
	if bool(transaction.get("ok", false)) and not active_id.is_empty() and not company.can_start(active_id):
		company.equip_aircraft(previous)
		transaction = {"ok": false, "message": "Bu uçağın menzili etkin sözleşme için yetersiz."}
	_apply_transaction(transaction)


func _buy_upgrade(id: String) -> void:
	if not _hangar_available():
		hud.flash("GELİŞTİRMELER MERT’İN HANGARINDA YAPILIR", GOLD)
		return
	_apply_transaction(company.buy_upgrade(id))


func _apply_transaction(result: Dictionary) -> void:
	var ok := bool(result.get("ok", false))
	if ok:
		_equip_current_airframe()
		_save()
	_refresh_phone()
	hud.flash(str(result.get("message", "İŞLEM TAMAMLANDI")), TEAL if ok else GOLD)
	sound.play_cue("gate" if ok else "menu")


func _equip_current_airframe() -> void:
	vehicle_id = _requested_vehicle()
	vehicle_type = "heli" if vehicle_id == "turna" else ("jet" if vehicle_id == "simsek" else "plane")
	flight_stats = company.flight_stats(vehicle_id)
	craft.configure(vehicle_id)
	charge = 1.0
	range_left = float(flight_stats.get("range", 660))
	throttle_setting = 0.60
	power_display = throttle_setting
	vertical_speed = 0.0
	heli_motion = Vector3.ZERO
	hover_hold = true
	airbrake = false


func _restore_parked_airframe() -> void:
	if _hangar_available() and vehicle_id != _requested_vehicle():
		_equip_current_airframe()


func _requested_vehicle() -> String:
	if active_id.is_empty():
		return company.active_aircraft
	return company.aircraft_for_mission(active_id)


func _leave() -> void:
	_save()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	exit_requested.emit()


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK and config.load(SAVE_PATH + ".bak") != OK:
		return
	company.load_profile(config.get_value("company", "profile", {}))
	var saved_realm := str(config.get_value("company", "realm", "sky"))
	realm = saved_realm if saved_realm in ["sky", "ground", "embers"] else "sky"
	gear.load_profile(config.get_value("equipment", "inventory", {}))
	var candidate := str(config.get_value("company", "active_id", ""))
	if not candidate.is_empty() and company.can_start(candidate):
		active_id = candidate
		saved_phase = maxi(0, int(config.get_value("company", "phase", 0)))
	intro_seen = bool(config.get_value("company", "intro_seen", false))
	phone_seen_count = maxi(0, int(config.get_value("company", "phone_seen", 0)))
	var saved_journals: Variant = config.get_value("exploration", "worlds", {})
	if saved_journals is Dictionary:
		for key: String in ["sky", "ground"]:
			if saved_journals.get(key) is Dictionary:
				exploration_by_world[key] = saved_journals[key]
	if exploration_by_world.is_empty():
		exploration_by_world["sky"] = {"places": config.get_value("exploration", "places", []), "notes": config.get_value("exploration", "notes", [])}


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("company", "profile", company.profile())
	config.set_value("company", "realm", realm)
	config.set_value("company", "active_id", active_id)
	if is_instance_valid(campaign) and mission == campaign and not active_id.is_empty():
		config.set_value("company", "phase", campaign.phase)
	config.set_value("company", "intro_seen", intro_seen)
	config.set_value("company", "phone_seen", phone_seen_count)
	config.set_value("equipment", "inventory", gear.profile())
	_remember_exploration()
	config.set_value("exploration", "worlds", exploration_by_world)
	var tmp := SAVE_PATH + ".tmp"
	if config.save(tmp) != OK:
		return
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), path) == OK:
		ammo_dirty = false
		ammo_save_timer = 0.0
