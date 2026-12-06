extends Node3D

const Routes := preload("res://scripts/routes.gd")
const GateVisual := preload("res://scripts/gate.gd")
const WorldScene := preload("res://scripts/world.gd")
const CraftScene := preload("res://scripts/craft.gd")
const HudScene := preload("res://scripts/hud.gd")
const AudioScene := preload("res://scripts/game_audio.gd")
const Story := preload("res://scripts/story.gd")
const RivalScene := preload("res://scripts/rival.gd")
const EndlessRoute := preload("res://scripts/endless_route.gd")
const CompanyMode := preload("res://scripts/company_mode.gd")
const TouchControls := preload("res://scripts/touch_controls.gd")

const CREAM := Color("fff1cb")
const GOLD := Color("ffc477")
const AQUA := Color("8ef3d9")
const RED := Color("ff9382")
const CRUISE := 33.0
const MAX_SPEED := 54.0
const BRAKE_SPEED := 16.0
const SAVE_FILE := "user://mavi_saat.cfg"
const SAVE_VERSION := 2
const RACE_MODE := "race"
const ENDLESS_MODE := "endless"

enum Mode { MENU, COUNTDOWN, FLIGHT, PAUSED, RESULTS, RACE_SELECT, COMPANY }

var mode: Mode = Mode.MENU
var previous_mode: Mode = Mode.FLIGHT
var game_mode := RACE_MODE
var course := 0
var world_course := -1
var records: Array = [-1.0, -1.0, -1.0]
var company_mode: CompanyMode
var touch_controls: TouchControls
var control_scheme := ""
var legacy_decisions: Array = []
var spark_count := 0
var rivals: Array[RivalScene] = []
var endless_best := -1.0
var endless_prior_best := -1.0
var endless: EndlessRoute
var endless_cursor := EndlessRoute.START
var endless_chunks: Array[Dictionary] = []
var endless_sector := 1
var rescue_timer := 0.0
var muted := false
var profile_writable := true
var route: Array
var gates: Array[GateVisual] = []
var next_gate := 0
var missed := 0
var integrity := 3
var combo := 0
var elapsed := 0.0
var countdown := 0.0
var charge := 1.0
var speed := 0.0
var visual_clock := 0.0
var stage_clock := 0.0
var drift := Vector2.ZERO
var aim := Vector3.ZERO
var boosting := false
var braking := false
var sparks: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var _hud_clock := 0.0
var _menu_world: Node3D
var _menu_art: Node3D
var _menu_gates: Array[GateVisual] = []
var _menu_sparks: Array[Dictionary] = []
var _burst_materials: Dictionary = {}

var world: Node3D
var course_art: Node3D
var craft: Node3D
var camera: Camera3D
var hud: CanvasLayer
var sound: Node


func _ready() -> void:
	_setup_controls()
	Graphics.apply_loaded(_load_profile())
	Graphics.changed.connect(_save_profile)
	if OS.has_feature("mobile"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	craft = CraftScene.new()
	craft.name = "KuryeAraci"
	add_child(craft)
	camera = Camera3D.new()
	camera.name = "UcusKamerasi"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.current = true
	camera.far = 1850.0
	add_child(camera)
	sound = AudioScene.new()
	add_child(sound)
	sound.set_muted(muted)
	hud = HudScene.new()
	add_child(hud)
	touch_controls = TouchControls.new()
	touch_controls.name = "DokunmatikKontroller"
	add_child(touch_controls)
	touch_controls.set_scheme("pc" if control_scheme.is_empty() else control_scheme)
	hud.start_requested.connect(_start_mode)
	hud.restart_requested.connect(_restart)
	hud.resume_requested.connect(_resume)
	hud.menu_requested.connect(_menu_requested)
	hud.mute_requested.connect(_toggle_mute)
	hud.quit_requested.connect(_quit)
	hud.race_requested.connect(_start_race)
	hud.pause_requested.connect(_pause)
	hud.control_scheme_selected.connect(_set_control_scheme)
	hud.graphics_requested.connect(Graphics.open_panel)
	hud.set_muted(muted)
	_menu()
	hud.set_control_scheme("pc" if control_scheme.is_empty() else control_scheme)
	if control_scheme.is_empty():
		hud.show_control_prompt()
	_sync_touch()


func _setup_controls() -> void:
	_bind(&"flight_left", [KEY_A, KEY_LEFT], JOY_BUTTON_DPAD_LEFT)
	_bind(&"flight_right", [KEY_D, KEY_RIGHT], JOY_BUTTON_DPAD_RIGHT)
	_bind(&"flight_up", [KEY_W, KEY_UP], JOY_BUTTON_DPAD_UP)
	_bind(&"flight_down", [KEY_S, KEY_DOWN], JOY_BUTTON_DPAD_DOWN)
	_bind(&"flight_boost", [KEY_SPACE], JOY_BUTTON_A)
	_bind(&"flight_brake", [KEY_SHIFT], JOY_BUTTON_B)
	_bind(&"flight_restart", [KEY_R], JOY_BUTTON_Y)
	_bind(&"flight_pause", [KEY_ESCAPE], JOY_BUTTON_START)
	_bind(&"flight_mute", [KEY_M])
	_bind(&"flight_fullscreen", [KEY_F11])
	_bind_axis(&"flight_left", JOY_AXIS_LEFT_X, -1)
	_bind_axis(&"flight_right", JOY_AXIS_LEFT_X, 1)
	_bind_axis(&"flight_up", JOY_AXIS_LEFT_Y, -1)
	_bind_axis(&"flight_down", JOY_AXIS_LEFT_Y, 1)


func _bind(action: StringName, keys: Array, button: int = -1) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.24)
	for key: int in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key as Key
		InputMap.action_add_event(action, event)
	if button >= 0:
		var event := InputEventJoypadButton.new()
		event.button_index = button as JoyButton
		InputMap.action_add_event(action, event)


func _bind_axis(action: StringName, axis: JoyAxis, axis_value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = axis_value
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
	if Graphics.panel_open:
		return
	if event.is_action_pressed(&"flight_fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif event.is_action_pressed(&"flight_mute"):
		_toggle_mute()
	elif mode == Mode.COMPANY:
		return
	elif event.is_action_pressed(&"flight_pause"):
		if mode == Mode.PAUSED:
			_resume()
		elif mode in [Mode.COUNTDOWN, Mode.FLIGHT]:
			_pause()
		elif mode in [Mode.RESULTS, Mode.RACE_SELECT]:
			_menu()
		else:
			return
	elif event.is_action_pressed(&"flight_restart") and mode in [Mode.COUNTDOWN, Mode.FLIGHT, Mode.PAUSED, Mode.RESULTS]:
		_restart()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.FLIGHT:
		_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(endless):
		_save_endless_best()


func _exit_tree() -> void:
	if is_instance_valid(_menu_world) and not _menu_world.is_inside_tree():
		_menu_world.free()
		_menu_art.free()


func _menu() -> void:
	mode = Mode.MENU
	game_mode = RACE_MODE
	endless = null
	course = 0
	_clear_rivals()
	_build_course(course)
	_reset_course()
	hud.show_menu({
		"race_records": records.duplicate(), "endless_best": endless_best,
	})
	_update_camera(0.0, true)


func _menu_requested() -> void:
	if mode == Mode.PAUSED and game_mode == ENDLESS_MODE:
		_finish_endless()
	else:
		_menu()


func _quit() -> void:
	_save_endless_best()
	get_tree().quit()


func _start_mode(mode_name: String) -> void:
	if mode != Mode.MENU:
		return
	if mode_name == ENDLESS_MODE:
		_start_endless()
	elif mode_name == RACE_MODE:
		mode = Mode.RACE_SELECT
		hud.show_race_selector(records.duplicate())
	elif mode_name == "story":
		_start_company()


func _start_company() -> void:
	mode = Mode.COMPANY
	hud.hide_ui()
	_clear_rivals()
	_detach_track()
	craft.hide()
	company_mode = CompanyMode.new()
	company_mode.name = "MaviHatHavacilik"
	company_mode.sound = sound
	company_mode.exit_requested.connect(_exit_company, CONNECT_DEFERRED)
	add_child(company_mode)
	company_mode.touch_mode = control_scheme == "mobile"
	company_mode.touch_controls = touch_controls
	company_mode.hud.set_control_scheme("pc" if control_scheme.is_empty() else control_scheme)
	company_mode.hud.control_scheme_selected.connect(_set_control_scheme)
	company_mode._cursor()


func _exit_company() -> void:
	if mode != Mode.COMPANY:
		return
	company_mode.free()
	craft.show()
	camera.make_current()
	_menu()


func _start_race(index: int) -> void:
	if mode != Mode.RACE_SELECT or index < 0 or index >= Routes.COURSES.size():
		return
	game_mode = RACE_MODE
	course = index
	_build_course(course)
	_start_race_heat()


func _start_race_heat() -> void:
	_clear_rivals()
	_reset_course()
	var definition: Dictionary = Routes.COURSES[course]
	for slot in 2:
		var rival := RivalScene.new()
		add_child(rival)
		rival.setup(route, slot, course, 1.0, float(definition.radius), definition.hazards)
		rivals.append(rival)
	_begin_countdown()


func _begin_countdown() -> void:
	mode = Mode.COUNTDOWN
	countdown = 2.85
	hud.show_run(course, game_mode)
	_update_camera(0.0, true)
	_update_hud()


func _restart() -> void:
	if game_mode == ENDLESS_MODE:
		_save_endless_best()
		_start_endless(endless.seed_value)
	else:
		_start_race_heat()


func _pause() -> void:
	if mode not in [Mode.COUNTDOWN, Mode.FLIGHT]:
		return
	previous_mode = mode
	mode = Mode.PAUSED
	sound.play_cue("menu")
	hud.show_pause(game_mode)


func _resume() -> void:
	if mode != Mode.PAUSED:
		return
	mode = previous_mode
	hud.show_run(course, game_mode)
	_update_hud()
	sound.play_cue("menu")


func _toggle_mute() -> void:
	muted = not muted
	sound.set_muted(muted)
	hud.set_muted(muted)
	_save_profile()


func _set_control_scheme(scheme: String) -> void:
	if scheme not in ["pc", "mobile"]:
		return
	control_scheme = scheme
	_save_profile()
	hud.set_control_scheme(control_scheme)
	if is_instance_valid(touch_controls):
		touch_controls.set_scheme(control_scheme)
	if is_instance_valid(company_mode):
		company_mode.touch_mode = control_scheme == "mobile"
		if is_instance_valid(company_mode.hud):
			company_mode.hud.set_control_scheme(control_scheme)
		company_mode._cursor()
	_sync_touch()


func _build_course(index: int) -> void:
	if world_course == index:
		return
	_detach_track()
	world_course = index
	endless_chunks.clear()
	var definition: Dictionary = Routes.COURSES[index]
	route = definition.points
	if index == 0 and is_instance_valid(_menu_world):
		world = _menu_world
		course_art = _menu_art
		add_child(world)
		add_child(course_art)
		gates.assign(_menu_gates)
		sparks.assign(_menu_sparks)
		world.call("apply_atmosphere", Graphics.atmosphere == "full")
		return
	world = WorldScene.new()
	world.name = "Takimadalar"
	add_child(world)
	if world.has_method("set_theme"):
		world.set_theme(index)
	world.build(route)
	course_art = Node3D.new()
	course_art.name = "UcusRotasi"
	add_child(course_art)
	for i in range(1, route.size()):
		var gate := GateVisual.new()
		gate.position = route[i]
		course_art.add_child(gate)
		var finish := i == route.size() - 1
		var width: float = float(definition.radius) + (1.2 if finish else 0.0)
		gate.build(width, i, finish, i in definition.hazards)
		gates.append(gate)
		if i in definition.sparks:
			_make_spark(i, route, course_art)
		_make_beacons(i, route, course_art)
	if index == 0:
		_menu_world = world
		_menu_art = course_art
		_menu_gates.assign(gates)
		_menu_sparks.assign(sparks)


func _detach_track() -> void:
	_clear_bursts()
	if is_instance_valid(world):
		if world == _menu_world:
			remove_child(world)
			remove_child(course_art)
		else:
			world.free()
			course_art.free()
	world = null
	course_art = null
	world_course = -1
	gates.clear()
	sparks.clear()


func _clear_rivals() -> void:
	for rival in rivals:
		rival.free()
	rivals.clear()


func _start_endless(seed_value: int = -1) -> void:
	game_mode = ENDLESS_MODE
	course = 0
	_clear_rivals()
	_detach_track()
	endless = EndlessRoute.new(randi() if seed_value < 0 else seed_value)
	endless_prior_best = endless_best
	endless_cursor = EndlessRoute.START
	endless_sector = 1
	endless_chunks.clear()
	route = [EndlessRoute.START]
	world = WorldScene.new()
	world.name = "GeceTakimadalari"
	add_child(world)
	world.begin_endless(endless.seed_value, EndlessRoute.START)
	course_art = Node3D.new()
	course_art.name = "SonsuzRota"
	add_child(course_art)
	for id in 3:
		_append_endless_chunk(id)
	_reset_course()
	_begin_countdown()


func _append_endless_chunk(id: int) -> void:
	var data := endless.make_chunk(id, endless_cursor)
	var points: Array = data.points
	endless_cursor = points.back()
	world.add_endless_chunk(id, points)
	var holder := Node3D.new()
	holder.name = "Sektor%04d" % (id + 1)
	course_art.add_child(holder)
	for i in range(1, points.size()):
		var gate := GateVisual.new()
		var station := i == points.size() - 1
		gate.position = points[i]
		holder.add_child(gate)
		gate.build(float(data.radius) + (1.6 if station else 0.0), id * EndlessRoute.GATES_PER_CHUNK + i, station, i in data.hazards, station)
		gates.append(gate)
		if i in data.sparks:
			_make_spark(i, points, holder)
		_make_beacons(i, points, holder)
	endless_chunks.append({"id": id, "node": holder})


func _advance_endless_sector() -> void:
	endless_sector += 1
	var last: Dictionary = endless_chunks.back()
	_append_endless_chunk(int(last.id) + 1)
	if endless_chunks.size() > 4:
		var old: Dictionary = endless_chunks.pop_front()
		var holder: Node3D = old.node
		sparks = sparks.filter(func(spark: Dictionary) -> bool: return is_instance_valid(spark.node) and spark.node.get_parent() != holder)
		gates = gates.slice(EndlessRoute.GATES_PER_CHUNK)
		next_gate -= EndlessRoute.GATES_PER_CHUNK
		holder.free()
		world.remove_endless_chunk(int(old.id))
	_save_endless_best()


func _shift_endless_origin() -> void:
	var offset := Vector3(0.0, 0.0, -EndlessRoute.ORIGIN_LIMIT)
	craft.position += offset
	camera.position += offset
	aim += offset
	endless_cursor += offset
	for item in course_art.get_children():
		(item as Node3D).position += offset
	world.shift_endless_origin(offset)


func _rescue_endless() -> void:
	endless.recover()
	_save_endless_best()
	integrity = 3
	charge = maxf(charge, 0.55)
	speed = 0.0
	drift = Vector2.ZERO
	boosting = false
	braking = false
	rescue_timer = 1.7
	hud.flash("KURTARMA EKİBİ  ·  UÇUŞ SÜRÜYOR", GOLD)


func _save_endless_best() -> void:
	if is_instance_valid(endless) and endless.longest_streak > endless_best and endless.longest_streak > 0.0:
		endless_best = endless.longest_streak
		_save_profile()


func _finish_endless() -> void:
	_save_endless_best()
	mode = Mode.RESULTS
	boosting = false
	braking = false
	sound.play_cue("finish")
	hud.show_results({
		"mode_name": ENDLESS_MODE, "course": 0, "success": true,
		"time": elapsed, "distance": endless.total_distance, "best_distance": endless_best,
		"streak_distance": endless.longest_streak, "rescues": endless.rescues,
		"sector": endless_sector, "new_best": endless.longest_streak > maxf(0.0, endless_prior_best),
	})


func _reset_course() -> void:
	next_gate = 0
	missed = 0
	integrity = 3
	combo = 0
	elapsed = 0.0
	stage_clock = 0.0
	countdown = 0.0
	charge = 1.0
	speed = 0.0
	drift = Vector2.ZERO
	boosting = false
	braking = false
	rescue_timer = 0.0
	spark_count = 0
	craft.position = route[0]
	craft.rotation = Vector3.ZERO
	craft.reset_physics_interpolation()
	if craft.has_method("reset_fx"):
		craft.reset_fx()
	for i in gates.size():
		gates[i].set_state(1 if i == 0 else 0)
	for spark in sparks:
		spark["active"] = true
		(spark.node as Node3D).show()
	_clear_bursts()


func _physics_process(delta: float) -> void:
	if mode == Mode.COUNTDOWN:
		countdown -= delta
		if countdown <= 0.0:
			mode = Mode.FLIGHT
			speed = 23.0
			sound.play_cue("start")
			hud.flash("YARIŞ BAŞLADI" if game_mode == RACE_MODE else "GECE DEVRİYESİ BAŞLADI", AQUA)
		return
	if mode != Mode.FLIGHT:
		return
	elapsed += delta
	if rescue_timer > 0.0:
		rescue_timer = maxf(0.0, rescue_timer - delta)
		var target := gates[next_gate].global_position
		craft.position.x = move_toward(craft.position.x, target.x, delta * 45.0)
		craft.position.y = move_toward(craft.position.y, target.y, delta * 25.0)
		craft.rotation = craft.rotation.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
		return
	stage_clock += delta
	for rival in rivals:
		rival.tick(delta)
	var lateral := Input.get_axis(&"flight_left", &"flight_right")
	var vertical := Input.get_axis(&"flight_down", &"flight_up")
	var steering := Vector2(lateral, vertical)
	if steering.length_squared() > 1.0:
		steering = steering.normalized()
	var old_boost := boosting
	var old_brake := braking
	braking = Input.is_action_pressed(&"flight_brake")
	boosting = not braking and Input.is_action_pressed(&"flight_boost") and charge > (0.018 if boosting else 0.13)
	if boosting and not old_boost:
		sound.play_cue("boost")
	if braking and not old_brake:
		sound.play_cue("brake")
	charge = clampf(charge + delta * (-0.36 if boosting else 0.039), 0.0, 1.0)
	var goal_speed := BRAKE_SPEED if braking else (MAX_SPEED if boosting else CRUISE)
	speed = move_toward(speed, goal_speed, delta * (39.0 if braking or boosting else 30.0))
	var lateral_speed := 32.0 if boosting else 27.0
	var steering_speed := Vector2(lateral_speed, lateral_speed * 0.84)
	drift = drift.lerp(steering * steering_speed, 1.0 - exp(-delta * (10.0 if braking else 8.5)))
	var previous_position := craft.position
	craft.position.x = clampf(craft.position.x + drift.x * delta, -75.0, 75.0)
	craft.position.y = clampf(craft.position.y + drift.y * delta, 5.0, 58.0)
	craft.position.z -= speed * delta
	var tilt := Vector3(drift.y * 0.0125, -drift.x * 0.009, -drift.x * 0.014)
	craft.rotation = craft.rotation.lerp(tilt, 1.0 - exp(-delta * 7.0))
	if game_mode == ENDLESS_MODE:
		endless.advance(previous_position.z - craft.position.z)
	_check_sparks(previous_position, craft.position)
	_check_gates(previous_position, craft.position)
	if game_mode == ENDLESS_MODE and craft.position.z < EndlessRoute.ORIGIN_LIMIT:
		_shift_endless_origin()


func _check_gates(previous_position: Vector3, current_position: Vector3) -> void:
	while mode == Mode.FLIGHT and next_gate < gates.size():
		var gate := gates[next_gate]
		var center := gate.global_position
		if current_position.z > center.z:
			break
		var crossing := previous_position.lerp(current_position, inverse_lerp(previous_position.z, current_position.z, center.z))
		var offset := Vector2(crossing.x - center.x, crossing.y - center.y)
		var distance := offset.length()
		var station := game_mode == ENDLESS_MODE and gate.landing
		var finish := game_mode == RACE_MODE and next_gate == gates.size() - 1
		var has_hit := gate.has_hazard and offset.distance_to(gate.hazard_offset(stage_clock)) < 2.1
		var cleared := distance <= float(gate.radius) and not has_hit
		if cleared:
			combo += 1
			gate.set_state(2)
			if finish:
				_finish(true, "Yarış tamamlandı")
			elif station:
				integrity = mini(3, integrity + 1)
				charge = minf(1.0, charge + 0.38)
				sound.play_cue("gate")
				hud.flash("BAKIM NOKTASI  ·  GÖVDE + ENERJİ", GOLD)
				_burst(center, gate.radius, GOLD)
			else:
				var clean := distance <= float(gate.radius) * 0.58
				charge = minf(charge + (0.145 if clean else 0.075), 1.0)
				sound.play_cue("gate")
				if clean:
					hud.flash("TAM İSABET  ·  %d SERİ" % combo if combo >= 2 else "TAM İSABET", AQUA)
				else:
					hud.flash("KAPI GEÇİLDİ", CREAM)
				_burst(center, float(gate.radius), AQUA)
		else:
			missed += 1
			integrity -= 1
			combo = 0
			gate.set_state(3)
			sound.play_cue("miss")
			_burst(center, float(gate.radius), RED)
			var message := "TÜRBÜLANS  ·  GÖVDE HASARI" if has_hit else ("KAPI KAÇTI  ·  GÖVDE HASARI" if game_mode == ENDLESS_MODE else "KAPI KAÇTI  ·  +2,50 SN")
			hud.flash(message, RED)
			if finish:
				_finish(false, "Finiş kapısı kaçtı")
			elif integrity <= 0:
				if game_mode == ENDLESS_MODE:
					_rescue_endless()
				else:
					_finish(false, "Gövde bütünlüğü tükendi")
		next_gate += 1
		if station:
			_advance_endless_sector()
		if next_gate < gates.size() and mode == Mode.FLIGHT:
			gates[next_gate].set_state(1)


func _finish(success: bool, reason: String) -> void:
	mode = Mode.RESULTS
	var score := elapsed + missed * 2.5
	var definition: Dictionary = Routes.COURSES[course]
	var medal := "—"
	var new_best := false
	var rank := _race_rank(true)
	if success:
		medal = "Altın" if score <= float(definition.gold) else ("Gümüş" if score <= float(definition.silver) else "Bronz")
		if float(records[course]) < 0.0 or score < float(records[course]):
			records[course] = score
			new_best = true
		_save_profile()
		sound.play_cue("finish")
	boosting = false
	braking = false
	hud.show_results({
		"mode_name": RACE_MODE, "rank": rank, "racers": rivals.size() + 1,
		"course": course, "success": success, "time": score, "best": records[course],
		"medal": medal, "missed": missed, "total": gates.size(), "new_best": new_best,
		"reason": reason, "spark_count": spark_count,
	})


func _race_rank(finished: bool = false) -> int:
	var rank := 1
	var start: Vector3 = route[0]
	var progress := start.z - craft.position.z
	for rival in rivals:
		if finished:
			if rival.finish_time >= 0.0 and rival.finish_time < elapsed - 0.001:
				rank += 1
		elif rival.progress_m > progress + 0.05:
			rank += 1
	return rank


func _process(delta: float) -> void:
	_sync_touch()
	var story_running := mode == Mode.COMPANY and is_instance_valid(company_mode) and company_mode.overlay == 0
	Graphics.sample_gameplay(not Graphics.panel_open and (mode == Mode.FLIGHT or story_running))
	if mode == Mode.COMPANY:
		return
	if mode != Mode.PAUSED:
		visual_clock += delta
		if mode in [Mode.MENU, Mode.RACE_SELECT, Mode.COUNTDOWN]:
			var start: Vector3 = route[0]
			craft.position = start + Vector3(0.0, sin(visual_clock * 1.8) * 0.3, 0.0)
		if mode == Mode.RESULTS:
			craft.position.z -= move_toward(speed, 0.0, delta * 22.0) * delta * 0.8
			speed = move_toward(speed, 0.0, delta * 22.0)
			craft.rotation = craft.rotation.lerp(Vector3.ZERO, 1.0 - exp(-delta * 3.5))
		var throttle := clampf(speed / MAX_SPEED, 0.14, 1.0)
		craft.update_fx(delta, throttle, boosting, 0.0 if mode == Mode.RESULTS else drift.x / 32.0)
		for gate in gates:
			gate.animate(visual_clock, stage_clock)
		_update_sparks()
		_update_bursts(delta)
		_update_camera(delta)
	if mode in [Mode.COUNTDOWN, Mode.FLIGHT]:
		_hud_clock += delta
		if _hud_clock >= 0.033:
			_hud_clock = 0.0
			_update_hud()
	sound.update_engine(delta, speed / MAX_SPEED, boosting and mode == Mode.FLIGHT, mode in [Mode.COUNTDOWN, Mode.FLIGHT])


func _sync_touch() -> void:
	if not is_instance_valid(touch_controls):
		return
	var shown := control_scheme == "mobile"
	var context := "race"
	if mode == Mode.COMPANY:
		if is_instance_valid(company_mode):
			if company_mode.flying:
				context = company_mode.vehicle_type
				if context not in ["plane", "jet", "heli"]:
					context = "plane"
			else:
				context = "walk"
			shown = shown and company_mode.overlay == 0 and not company_mode.movement_transition
		else:
			shown = false
	else:
		shown = shown and mode == Mode.FLIGHT
	var combat := context == "walk" and company_mode.encounter.inside and company_mode.encounter.remaining() > 0
	if context == "jet" and company_mode.mission == company_mode.campaign:
		combat = company_mode.campaign.is_dogfight()
	touch_controls.set_runtime(shown, context, combat)


func _update_camera(delta: float, snap: bool = false) -> void:
	var goal: Vector3
	var look: Vector3
	var field := 61.0
	if mode in [Mode.MENU, Mode.RACE_SELECT]:
		goal = Vector3(-18.2 + sin(visual_clock * 0.17) * 1.7, 20.0 + cos(visual_clock * 0.13) * 0.9, 32.0)
		look = Vector3(-1.0, 13.5, -54.0)
		field = 57.0
	else:
		goal = craft.position + Vector3(drift.x * -0.09, 3.2 - drift.y * 0.035, 10.8)
		var lead := Vector2.ZERO
		if next_gate < gates.size():
			var target := gates[next_gate].global_position
			lead = Vector2(target.x - craft.position.x, target.y - craft.position.y).limit_length(15.0)
		look = craft.position + Vector3(lead.x * 0.47 + drift.x * 0.085, 1.35 + lead.y * 0.50, -26.0)
		field = 61.0 + (8.0 if boosting else 0.0) - (3.0 if braking else 0.0)
	var blend := 1.0 if snap else 1.0 - exp(-delta * 12.0)
	camera.position = camera.position.lerp(goal, blend)
	aim = aim.lerp(look, 1.0 if snap else 1.0 - exp(-delta * 8.0))
	camera.look_at(aim)
	camera.fov = lerpf(camera.fov, field, 1.0 if snap else 1.0 - exp(-delta * 5.0))


func _update_hud() -> void:
	var target := gates[mini(next_gate, gates.size() - 1)].global_position
	var behind := camera.is_position_behind(target)
	var screen := camera.unproject_position(target)
	var data := {
		"mode_name": game_mode,
		"course": course, "time": elapsed + missed * 2.5, "speed": speed, "altitude": craft.position.y,
		"charge": charge, "gate": next_gate, "total": gates.size(), "integrity": integrity,
		"target_screen": screen, "target_visible": not behind, "target_behind": behind,
		"target_distance": craft.position.distance_to(target), "countdown": ceili(maxf(0.0, countdown)),
		"boost_active": boosting, "combo": combo, "spark_count": spark_count,
	}
	if game_mode == ENDLESS_MODE:
		data.merge({
			"time": elapsed, "sector": endless_sector, "distance": endless.total_distance,
			"streak_distance": endless.streak_distance(), "rescues": endless.rescues,
			"best_distance": maxf(endless_best, endless.longest_streak),
			"gate": (gates[next_gate].ordinal - 1) % EndlessRoute.GATES_PER_CHUNK,
			"total": EndlessRoute.GATES_PER_CHUNK,
		}, true)
	else:
		data.merge({
			"rank": _race_rank(), "racers": rivals.size() + 1, "rival_names": Story.opponent_names(),
		})
	hud.update_run(data)


func _load_profile() -> ConfigFile:
	var config := ConfigFile.new()
	if config.load(SAVE_FILE) != OK and config.load(SAVE_FILE + ".bak") != OK:
		return ConfigFile.new()
	if int(config.get_value("profile", "version", 1)) > SAVE_VERSION:
		profile_writable = false
		return config
	for i in records.size():
		records[i] = _positive_profile_number(config.get_value("records", str(i), -1.0))
	endless_best = _positive_profile_number(config.get_value("endless", "record", -1.0))
	muted = bool(config.get_value("audio", "muted", false))
	var scheme := str(config.get_value("input", "control_scheme", ""))
	if scheme in ["pc", "mobile"]:
		control_scheme = scheme
	var saved: Variant = config.get_value("story", "decisions", [])
	if saved is Array:
		legacy_decisions = saved
	return config


func _positive_profile_number(stored: Variant) -> float:
	if stored is float or stored is int:
		var value := float(stored)
		if is_finite(value) and value > 0.0:
			return value
	return -1.0


func _save_profile() -> void:
	if not profile_writable:
		return
	var config := ConfigFile.new()
	config.set_value("profile", "version", SAVE_VERSION)
	for i in records.size():
		config.set_value("records", str(i), records[i])
	config.set_value("audio", "muted", muted)
	config.set_value("input", "control_scheme", control_scheme)
	config.set_value("endless", "record", endless_best)
	if not legacy_decisions.is_empty():
		config.set_value("story", "decisions", legacy_decisions)
	Graphics.write_profile(config)
	var temporary := SAVE_FILE + ".tmp"
	if config.save(temporary) != OK:
		return
	var original := ProjectSettings.globalize_path(SAVE_FILE)
	if FileAccess.file_exists(SAVE_FILE):
		DirAccess.copy_absolute(original, original + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), original)


func _make_spark(index: int, points: Array, parent: Node3D) -> void:
	var previous: Vector3 = points[index - 1]
	var target: Vector3 = points[index]
	var center := previous.lerp(target, 0.55) + Vector3(2.5 if index % 2 == 0 else -2.5, 0.9, 0.0)
	var holder := Node3D.new()
	holder.name = "EnerjiKristali"
	holder.position = center
	parent.add_child(holder)
	var diamond := PrismMesh.new()
	diamond.size = Vector3(2.0, 2.3, 0.55)
	var first := _mesh(holder, diamond, _unlit(GOLD), Vector3(0.0, -0.7, 0.0))
	first.rotation.z = PI
	_mesh(holder, diamond, _unlit(Color("fff4b3")), Vector3(0.0, 0.7, 0.0))
	var ring := TorusMesh.new()
	ring.inner_radius = 1.42
	ring.outer_radius = 1.49
	ring.rings = 24
	ring.ring_segments = 6
	_mesh(holder, ring, _unlit(GOLD), Vector3.ZERO).rotation.x = PI / 2.0
	sparks.append({"node": holder, "center": center, "active": true, "phase": index * 1.8})


func _update_sparks() -> void:
	for spark in sparks:
		if not spark.active:
			continue
		var holder: Node3D = spark.node
		var center: Vector3 = spark.center
		holder.position.y = center.y + sin(visual_clock * 2.4 + float(spark.phase)) * 0.35
		holder.rotation.y = visual_clock * 1.8 + float(spark.phase)
		holder.rotation.z = sin(visual_clock * 1.9 + float(spark.phase)) * 0.18


func _check_sparks(before: Vector3, after: Vector3) -> void:
	for spark in sparks:
		if not spark.active:
			continue
		var holder: Node3D = spark.node
		var center := holder.global_position
		var nearest := Geometry3D.get_closest_point_to_segment(center, before, after)
		if nearest.distance_squared_to(center) > 8.41:
			continue
		spark["active"] = false
		holder.hide()
		spark_count += 1
		charge = minf(1.0, charge + 0.40)
		sound.play_cue("gate")
		hud.flash("ENERJİ KRİSTALİ  ·  +%40", GOLD)
		_burst(center, 1.4, GOLD)


func _make_beacons(index: int, points: Array, parent: Node3D) -> void:
	var previous: Vector3 = points[index - 1]
	var target: Vector3 = points[index]
	var light := _unlit(Color("7cc8c077"))
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	bead.radius = 0.24
	bead.height = 0.48
	for step in [0.24, 0.46, 0.69]:
		var center := previous.lerp(target, step) - Vector3(0.0, 5.1, 0.0)
		for side in [-1.0, 1.0]:
			_mesh(parent, bead, light, center + Vector3(side * 4.2, 0.0, 0.0))


func _burst(center: Vector3, radius: float, hue: Color) -> void:
	var holder := Node3D.new()
	holder.position = center
	course_art.add_child(holder)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.15, 0.15, 0.56)
	if not _burst_materials.has(hue):
		_burst_materials[hue] = []
	var pool: Array = _burst_materials[hue]
	var material: StandardMaterial3D = _unlit(hue) if pool.is_empty() else pool.pop_back()
	material.albedo_color = hue
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if hue.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	for i in 12:
		var angle := TAU * float(i) / 12.0
		var point := Vector3(cos(angle), sin(angle), 0.0) * radius
		_mesh(holder, mesh, material, point).rotation.z = angle
	effects.append({"node": holder, "remaining": 0.65, "material": material, "hue": hue})


func _update_bursts(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		var effect := effects[i]
		var holder: Node3D = effect.node
		var remaining := float(effect.remaining) - delta
		if remaining <= 0.0:
			_release_burst(effect)
			effects.remove_at(i)
			continue
		effect["remaining"] = remaining
		holder.scale = Vector3.ONE * (1.0 + (0.65 - remaining) * 1.8)
		var hue: Color = effect.hue
		hue.a = remaining / 0.65
		var material: StandardMaterial3D = effect.material
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = hue


func _clear_bursts() -> void:
	for effect in effects:
		_release_burst(effect)
	effects.clear()


func _release_burst(effect: Dictionary) -> void:
	var holder: Node3D = effect.node
	holder.hide()
	holder.queue_free()
	var pool: Array = _burst_materials[effect.hue]
	pool.append(effect.material)


func _unlit(hue: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = hue
	if hue.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _mesh(parent: Node3D, geometry: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = geometry
	instance.material_override = material
	instance.position = at
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
