extends Node

signal changed

const PRESETS := {
	"low": {"scale": 0.60, "shadows": "off", "atmosphere": "simple", "fps": 60, "msaa": false},
	"medium": {"scale": 0.75, "shadows": "low", "atmosphere": "simple", "fps": 60, "msaa": false},
	"high": {"scale": 1.0, "shadows": "high", "atmosphere": "full", "fps": 60, "msaa": true},
}
const PANEL_SCRIPT := "res://scripts/graphics_panel.gd"
const CALIBRATION_USEC := 4_000_000
const SLOW_FRAME_USEC := 22_000

var state: Dictionary = {}
var auto_tier := "medium"
var panel_open := false
var atmosphere: String:
	get:
		return str(state.get("atmosphere", "full"))

var _panel: CanvasLayer
var _fps_label: Label
var _fps_clock := 0.2
var _vsync := DisplayServer.VSYNC_ENABLED
var _atlas_size := -1
var _calibrated := false
var _sample_begin := 0
var _sample_frames := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vsync = DisplayServer.window_get_vsync_mode()
	get_tree().node_added.connect(_node_added)
	get_tree().quit_on_go_back = false
	_build_fps_meter()
	set_process(false)


func platform_default() -> String:
	if OS.has_feature("web"):
		return "medium"
	return "auto" if OS.has_feature("mobile") else "high"


func apply_loaded(config: ConfigFile) -> void:
	var selected := str(config.get_value("graphics", "preset", platform_default()))
	if not PRESETS.has(selected) and selected not in ["auto", "custom"]:
		selected = platform_default()
	var memory := float(OS.get_memory_info().get("physical", -1))
	auto_tier = "medium" if OS.get_processor_count() >= 8 and memory >= 5.5 * 1073741824.0 else "low"
	var previous_tier := str(config.get_value("graphics", "auto_tier", ""))
	if previous_tier == "low" or previous_tier == "medium":
		auto_tier = previous_tier
	_calibrated = (previous_tier in ["low", "medium"]) and bool(config.get_value("graphics", "auto_sampled", false))
	var default_tier := auto_tier if platform_default() == "auto" else platform_default()
	var resolved := auto_tier if selected == "auto" else (default_tier if selected == "custom" else selected)
	state = PRESETS[resolved].duplicate()
	state.preset = selected
	state.show_fps = bool(config.get_value("graphics", "show_fps", false))
	if selected == "custom":
		for key: String in ["scale", "shadows", "atmosphere", "fps", "msaa"]:
			state[key] = _validated(key, config.get_value("graphics", key, state[key]))
	_reset_sample()
	_apply()


func write_profile(config: ConfigFile) -> void:
	for key: String in state:
		config.set_value("graphics", key, state[key])
	config.set_value("graphics", "auto_tier", auto_tier)
	config.set_value("graphics", "auto_sampled", _calibrated)


func set_value(key: String, value: Variant) -> void:
	if key == "preset":
		var selected := str(value)
		if selected == "custom":
			state.preset = "custom"
		elif selected == "auto" or PRESETS.has(selected):
			_pick_preset(selected)
		else:
			return
	elif key in ["scale", "shadows", "atmosphere", "fps", "show_fps"]:
		var clean: Variant = _validated(key, value)
		if clean == state[key]:
			return
		state[key] = clean
		state.preset = "custom"
	else:
		return
	_reset_sample()
	_apply()
	changed.emit()


func _validated(key: String, value: Variant) -> Variant:
	match key:
		"scale":
			if (value is float or value is int) and is_finite(float(value)):
				return clampf(snappedf(float(value), 0.05), 0.5, 1.0)
		"shadows":
			if value in ["off", "low", "high"]:
				return value
		"atmosphere":
			if value in ["simple", "full"]:
				return value
		"fps":
			if (value is int or value is float) and value in [0, 30, 60]:
				return int(value)
		_:
			if value is bool:
				return value
	return state[key]


func _pick_preset(selected: String) -> void:
	var show_fps: bool = state.show_fps
	state = PRESETS[auto_tier if selected == "auto" else selected].duplicate()
	state.preset = selected
	state.show_fps = show_fps


func reset_defaults() -> void:
	apply_loaded(ConfigFile.new())
	changed.emit()


func sample_gameplay(active: bool) -> void:
	if not active or _calibrated or state.preset != "auto":
		_reset_sample()
		return
	var now := Time.get_ticks_usec()
	if _sample_begin == 0:
		_sample_begin = now
		return
	_sample_frames += 1
	var elapsed := now - _sample_begin
	if elapsed < CALIBRATION_USEC:
		return
	_calibrated = true
	if auto_tier == "medium" and float(elapsed) / _sample_frames > SLOW_FRAME_USEC:
		auto_tier = "low"
		_pick_preset("auto")
		_apply()
	changed.emit()


func _reset_sample() -> void:
	_sample_begin = 0
	_sample_frames = 0


func _apply() -> void:
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = float(state.scale)
	viewport.msaa_3d = Viewport.MSAA_2X if state.msaa else Viewport.MSAA_DISABLED
	Engine.max_fps = int(state.fps)
	var target_vsync := DisplayServer.VSYNC_DISABLED if state.fps == 0 else _vsync
	if DisplayServer.window_get_vsync_mode() != target_vsync:
		DisplayServer.window_set_vsync_mode(target_vsync)
	get_tree().physics_interpolation = state.fps == 30
	var size := 4096 if state.shadows == "high" else 2048
	if size != _atlas_size and DisplayServer.get_name() != "headless":
		RenderingServer.directional_shadow_atlas_set_size(size, true)
		_atlas_size = size
	for light: Node in get_tree().get_nodes_in_group(&"graphics_lights"):
		_apply_light(light)
	get_tree().call_group(&"atmosphere", &"apply_atmosphere", atmosphere == "full")
	_fps_label.visible = state.show_fps
	_fps_clock = 0.2
	set_process(state.show_fps)


func _node_added(node: Node) -> void:
	if node is DirectionalLight3D:
		_apply_added_light.call_deferred(node.get_instance_id())


func _apply_added_light(instance_id: int) -> void:
	var light := instance_from_id(instance_id) as DirectionalLight3D
	if is_instance_valid(light):
		_apply_light(light)


func _apply_light(light: DirectionalLight3D) -> void:
	if not is_instance_valid(light) or not light.is_inside_tree() or state.is_empty():
		return
	if not light.has_meta(&"graphics_defaults"):
		light.set_meta(&"graphics_defaults", [light.shadow_enabled, light.directional_shadow_max_distance])
		light.add_to_group(&"graphics_lights")
	var original: Array = light.get_meta(&"graphics_defaults")
	light.shadow_enabled = original[0] and state.shadows != "off"
	light.directional_shadow_max_distance = minf(float(original[1]), 60.0) if state.shadows == "low" else float(original[1])


func open_panel() -> void:
	if panel_open or Controls.panel_open:
		return
	if not is_instance_valid(_panel):
		_panel = (load(PANEL_SCRIPT) as Script).new() as CanvasLayer
		add_child(_panel)
		_panel.closed.connect(_panel_closed)
	panel_open = true
	_panel.show_panel()


func close_panel() -> void:
	if panel_open:
		_panel.close()


func _panel_closed() -> void:
	panel_open = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and panel_open:
		close_panel()


func _build_fps_meter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 160
	add_child(layer)
	_fps_label = Label.new()
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_label.add_theme_font_size_override("font_size", 16)
	_fps_label.add_theme_color_override("font_color", Color("ffda9e"))
	_fps_label.add_theme_color_override("font_outline_color", Color("08111a"))
	_fps_label.add_theme_constant_override("outline_size", 7)
	layer.add_child(_fps_label)
	_fps_label.set_anchor(SIDE_LEFT, 0.65)
	_fps_label.set_anchor(SIDE_RIGHT, 0.65)
	_fps_label.offset_left = -45.0
	_fps_label.offset_right = 45.0
	_fps_label.offset_top = 18.0
	_fps_label.hide()


func _process(delta: float) -> void:
	_fps_clock += delta
	if _fps_clock >= 0.2:
		_fps_clock = 0.0
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
