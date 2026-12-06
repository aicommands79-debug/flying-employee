extends Node

signal changed
signal device_changed
signal scheme_requested(value: String)

const ARCADE := 1
const WALK := 2
const PLANE := 4
const JET := 8
const HELI := 16
const COMPANY := WALK | PLANE | JET | HELI
const AIR := ARCADE | PLANE | JET | HELI
const FIXED_WING := ARCADE | PLANE | JET
const ANYWHERE := AIR | WALK

# Label, contexts, keyboard/mouse defaults, gamepad defaults.
const ACTIONS := {
	&"flight_left": ["Sola dön / kay", AIR, [["key", KEY_A], ["key", KEY_LEFT]], [["axis", JOY_AXIS_LEFT_X, -1], ["pad", JOY_BUTTON_DPAD_LEFT]]],
	&"flight_right": ["Sağa dön / kay", AIR, [["key", KEY_D], ["key", KEY_RIGHT]], [["axis", JOY_AXIS_LEFT_X, 1], ["pad", JOY_BUTTON_DPAD_RIGHT]]],
	&"flight_up": ["Yüksel / helikopteri ilerlet", AIR, [["key", KEY_W], ["key", KEY_UP]], [["axis", JOY_AXIS_LEFT_Y, -1], ["pad", JOY_BUTTON_DPAD_UP]]],
	&"flight_down": ["Alçal / helikopteri geri al", AIR, [["key", KEY_S], ["key", KEY_DOWN]], [["axis", JOY_AXIS_LEFT_Y, 1], ["pad", JOY_BUTTON_DPAD_DOWN]]],
	&"flight_boost": ["İtki", FIXED_WING, [["key", KEY_SPACE]], [["pad", JOY_BUTTON_A]]],
	&"flight_brake": ["Fren / hassas uçuş", AIR, [["key", KEY_SHIFT]], [["pad", JOY_BUTTON_B]]],
	&"flight_restart": ["Yeniden başlat", ARCADE, [["key", KEY_R]], [["pad", JOY_BUTTON_Y]]],
	&"company_airbrake": ["Jet hava freni", JET, [["key", KEY_X]], [["pad", JOY_BUTTON_Y]]],
	&"company_throttle_up": ["Gazı artır", PLANE | JET, [["key", KEY_EQUAL], ["key", KEY_KP_ADD], ["mouse", MOUSE_BUTTON_WHEEL_UP]], [["axis", JOY_AXIS_TRIGGER_RIGHT, 1]]],
	&"company_throttle_down": ["Gazı azalt", PLANE | JET, [["key", KEY_MINUS], ["key", KEY_KP_SUBTRACT], ["mouse", MOUSE_BUTTON_WHEEL_DOWN]], [["axis", JOY_AXIS_TRIGGER_LEFT, 1]]],
	&"company_heli_up": ["Helikopteri yükselt", HELI, [["key", KEY_R], ["key", KEY_SPACE]], [["axis", JOY_AXIS_TRIGGER_RIGHT, 1], ["pad", JOY_BUTTON_A]]],
	&"company_heli_down": ["Helikopteri alçalt", HELI, [["key", KEY_C]], [["axis", JOY_AXIS_TRIGGER_LEFT, 1]]],
	&"company_hover_hold": ["Sabit uçuşu aç / kapat", HELI, [["key", KEY_Z]], [["pad", JOY_BUTTON_Y]]],
	&"walk_left": ["Sola yürü", WALK, [["key", KEY_A], ["key", KEY_LEFT]], [["axis", JOY_AXIS_LEFT_X, -1], ["pad", JOY_BUTTON_DPAD_LEFT]]],
	&"walk_right": ["Sağa yürü", WALK, [["key", KEY_D], ["key", KEY_RIGHT]], [["axis", JOY_AXIS_LEFT_X, 1], ["pad", JOY_BUTTON_DPAD_RIGHT]]],
	&"walk_up": ["İleri yürü", WALK, [["key", KEY_W], ["key", KEY_UP]], [["axis", JOY_AXIS_LEFT_Y, -1], ["pad", JOY_BUTTON_DPAD_UP]]],
	&"walk_down": ["Geri yürü", WALK, [["key", KEY_S], ["key", KEY_DOWN]], [["axis", JOY_AXIS_LEFT_Y, 1], ["pad", JOY_BUTTON_DPAD_DOWN]]],
	&"walk_sprint": ["Koş", WALK, [["key", KEY_SHIFT]], [["pad", JOY_BUTTON_B]]],
	&"company_orbit_left": ["Kamerayı sola çevir", WALK, [["key", KEY_Q]], [["axis", JOY_AXIS_RIGHT_X, -1]]],
	&"company_orbit_right": ["Kamerayı sağa çevir", WALK, [["key", KEY_R]], [["axis", JOY_AXIS_RIGHT_X, 1]]],
	&"company_orbit_up": ["Kamerayı yukarı çevir", WALK, [], [["axis", JOY_AXIS_RIGHT_Y, -1]]],
	&"company_orbit_down": ["Kamerayı aşağı çevir", WALK, [], [["axis", JOY_AXIS_RIGHT_Y, 1]]],
	&"company_phone": ["Şirket telefonunu aç / kapat", COMPANY, [["key", KEY_TAB]], [["pad", JOY_BUTTON_BACK]]],
	&"company_interact": ["Etkileşim / araca bin / in", COMPANY, [["key", KEY_E]], [["pad", JOY_BUTTON_X]]],
	&"company_action": ["Görev eylemi", COMPANY, [["key", KEY_F]], [["pad", JOY_BUTTON_RIGHT_SHOULDER]]],
	&"company_attack": ["Saldırı / jet topu", WALK | JET, [["key", KEY_K], ["mouse", MOUSE_BUTTON_LEFT]], [["pad", JOY_BUTTON_RIGHT_STICK]]],
	&"company_guard": ["Kalkanla savun", WALK, [["key", KEY_J], ["mouse", MOUSE_BUTTON_RIGHT]], [["pad", JOY_BUTTON_LEFT_STICK]]],
	&"company_gadget": ["Seçili aleti kullan", COMPANY, [["key", KEY_G]], [["pad", JOY_BUTTON_LEFT_SHOULDER]]],
	&"company_food": ["Erzak kullan", WALK, [["key", KEY_H]], [["pad", JOY_BUTTON_Y]]],
	&"company_weapon_one": ["1. ekipman · Tabanca", WALK, [["key", KEY_1]], []],
	&"company_weapon_two": ["2. ekipman · Kılıç", WALK, [["key", KEY_2]], []],
	&"company_weapon_three": ["3. ekipman · Bıçak", WALK, [["key", KEY_3]], []],
	&"flight_pause": ["Duraklat / geri dön", ANYWHERE, [["key", KEY_ESCAPE]], [["pad", JOY_BUTTON_START]]],
	&"flight_mute": ["Sesi aç / kapat", ANYWHERE, [["key", KEY_M]], []],
	&"flight_fullscreen": ["Tam ekranı aç / kapat", ANYWHERE, [["key", KEY_F11]], []],
}
const ACTION_GROUPS := {
	"Uçuş ve yarış": [&"flight_left", &"flight_right", &"flight_up", &"flight_down", &"flight_boost", &"flight_brake", &"flight_restart"],
	"Şirket araçları": [&"company_airbrake", &"company_throttle_up", &"company_throttle_down", &"company_heli_up", &"company_heli_down", &"company_hover_hold"],
	"Yürüyüş ve kamera": [&"walk_left", &"walk_right", &"walk_up", &"walk_down", &"walk_sprint", &"company_orbit_left", &"company_orbit_right", &"company_orbit_up", &"company_orbit_down"],
	"Şirket ve ekipman": [&"company_phone", &"company_interact", &"company_action", &"company_attack", &"company_guard", &"company_gadget", &"company_food", &"company_weapon_one", &"company_weapon_two", &"company_weapon_three"],
	"Genel": [&"flight_pause", &"flight_mute", &"flight_fullscreen"],
}
const TOUCH_CONTEXTS := {"race": "Yarış / sonsuz", "walk": "Yürüyüş", "combat": "Çatışma", "plane": "Uçak", "jet": "Jet", "dogfight": "Jet düellosu", "heli": "Helikopter"}
const OPTIONS := {
	"yaw_gain": [1.0, 0.50, 1.50, 0.05],
	"pitch_gain": [1.0, 0.50, 1.50, 0.05],
	"mouse_gain": [1.0, 0.30, 2.50, 0.05],
	"pad_camera_gain": [1.0, 0.35, 2.20, 0.05],
	"pad_deadzone": [0.24, 0.05, 0.45, 0.01],
	"pad_look_deadzone": [0.20, 0.05, 0.45, 0.01],
	"pad_curve": "linear",
	"invert_flight_x": false,
	"invert_flight_y": false,
	"invert_heli_y": false,
	"invert_camera_x": false,
	"invert_camera_y": false,
	"throttle_step": [0.10, 0.05, 0.25, 0.05],
	"toggle_boost": false,
	"toggle_brake": false,
	"toggle_sprint": false,
	"toggle_guard": false,
	"toggle_airbrake": false,
	"touch_left_handed": false,
	"touch_stick_size": [1.0, 0.70, 1.40, 0.05],
	"touch_button_size": [1.0, 0.80, 1.30, 0.05],
	"touch_opacity": [1.0, 0.30, 1.00, 0.05],
	"touch_deadzone": [0.16, 0.0, 0.40, 0.01],
	"touch_camera_gain": [1.0, 0.30, 2.50, 0.05],
	"touch_curve": "linear",
}
const TOGGLES := {
	&"flight_boost": "toggle_boost", &"flight_brake": "toggle_brake", &"walk_sprint": "toggle_sprint",
	&"company_guard": "toggle_guard", &"company_airbrake": "toggle_airbrake",
}
const CURVES := {"linear": 1.0, "precision": 1.55, "quick": 0.68}
const WHEEL_HOLD_ACTIONS := [
	&"flight_left", &"flight_right", &"flight_up", &"flight_down", &"walk_left", &"walk_right", &"walk_up", &"walk_down",
	&"flight_boost", &"flight_brake", &"walk_sprint", &"company_airbrake", &"company_heli_up", &"company_heli_down",
	&"company_orbit_left", &"company_orbit_right", &"company_orbit_up", &"company_orbit_down", &"company_action",
	&"company_attack", &"company_guard",
]

var scheme := "pc"
var last_device := "keyboard"
var panel_open := false
var touch_direction := Vector2.ZERO
var _panel: CanvasLayer
var _bindings: Dictionary = {}
var _options: Dictionary = {}
var _touch_order: Dictionary = {}
var _latches: Dictionary = {}
var _latch_frame: Dictionary = {}
var _display_labels: Dictionary = {}


func _ready() -> void:
	apply_loaded(ConfigFile.new())


func apply_loaded(config: ConfigFile) -> void:
	_options.clear()
	for key: String in OPTIONS:
		_options[key] = _valid_option(key, config.get_value("controls", key, _valid_option(key, null)))
	_bindings.clear()
	for action: StringName in ACTIONS:
		_bindings[action] = {}
		for device: String in ["keyboard", "gamepad"]:
			_bindings[action][device] = _load_slots(config, action, device)
	_touch_order.clear()
	for context: String in TOUCH_CONTEXTS:
		var saved: Variant = config.get_value("touch_layout", context, [])
		if saved is Array:
			var order: Array[String] = []
			for action: Variant in saved:
				if action is String and ACTIONS.has(StringName(action)) and not order.has(action):
					order.append(action)
				if order.size() >= 12:
					break
			if not order.is_empty():
				_touch_order[context] = order
	reset_held()
	_apply_map()


func write_profile(config: ConfigFile) -> void:
	for key: String in _options:
		config.set_value("controls", key, _options[key])
	for action: StringName in ACTIONS:
		for device: String in ["keyboard", "gamepad"]:
			var slots := binding_slots(action, device)
			if slots != _default_slots(action, device):
				config.set_value("control_bindings", "%s/%s" % [device, action], slots)
	for context: String in _touch_order:
		config.set_value("touch_layout", context, _touch_order[context])


func option(key: String) -> Variant:
	return _options[key]


func number(key: String) -> float:
	return float(_options[key])


func set_option(key: String, value: Variant) -> void:
	if not OPTIONS.has(key):
		return
	var clean: Variant = _valid_option(key, value)
	if clean == _options[key]:
		return
	_options[key] = clean
	if key in ["pad_deadzone", "pad_look_deadzone"]:
		_apply_deadzones()
	if key.begins_with("toggle_"):
		reset_held()
	changed.emit()


func _valid_option(key: String, value: Variant) -> Variant:
	var rule: Variant = OPTIONS[key]
	if rule is Array:
		return clampf(snappedf(float(value), rule[3]), rule[1], rule[2]) if (value is float or value is int) and is_finite(float(value)) else rule[0]
	if rule is bool:
		return value if value is bool else rule
	return value if value is String and CURVES.has(value) else rule


func binding_slots(action: StringName, device: String) -> Array:
	return _bindings[action][device]


func _default_slots(action: StringName, device: String) -> Array:
	var slots: Array = ACTIONS[action][2 if device == "keyboard" else 3].duplicate(true)
	while slots.size() < (3 if device == "keyboard" else 2):
		slots.append([])
	return slots


func _load_slots(config: ConfigFile, action: StringName, device: String) -> Array:
	var slots := _default_slots(action, device)
	var stored: Variant = config.get_value("control_bindings", "%s/%s" % [device, action], [])
	if not stored is Array:
		return slots
	for i in mini(slots.size(), stored.size()):
		var code: Variant = stored[i]
		if code is Array and (code.is_empty() or _valid_code(code, device, action)):
			slots[i] = code
	return slots


func capture_code(event: InputEvent, device: String) -> Array:
	if device == "keyboard":
		if event is InputEventKey and event.pressed and not event.echo:
			return ["key", int(event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)]
		if event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
			return ["mouse", int(event.button_index)]
	elif device == "gamepad":
		if event is InputEventJoypadButton and event.pressed:
			return ["pad", int(event.button_index)]
		if event is InputEventJoypadMotion and absf(event.axis_value) >= 0.66:
			return ["axis", int(event.axis), 1 if event.axis_value > 0.0 else -1]
	return []


func _valid_code(code: Array, device: String, action: StringName) -> bool:
	if code.size() < 2 or not code[0] is String or not code[1] is int:
		return false
	match code[0]:
		"key":
			return device == "keyboard" and code.size() == 2 and code[1] > KEY_NONE and code[1] < KEY_UNKNOWN and (code[1] != KEY_ESCAPE or action == &"flight_pause")
		"mouse":
			return device == "keyboard" and code.size() == 2 and code[1] >= MOUSE_BUTTON_LEFT and code[1] <= MOUSE_BUTTON_XBUTTON2 and (code[1] not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT] or action not in WHEEL_HOLD_ACTIONS)
		"pad":
			return device == "gamepad" and code.size() == 2 and code[1] >= 0 and code[1] < JOY_BUTTON_MAX
		"axis":
			return device == "gamepad" and code.size() == 3 and code[1] >= 0 and code[1] < JOY_AXIS_MAX and code[2] is int and code[2] in [-1, 1]
	return false


func bind(action: StringName, device: String, slot: int, code: Array, trade: bool = false) -> Dictionary:
	var slots := binding_slots(action, device)
	if not code.is_empty() and not _valid_code(code, device, action):
		return {"error": "Bu giriş bu eyleme atanamaz."}
	if code == slots[slot]:
		return {}
	var conflicts := _conflicts(action, device, slot, code)
	if not conflicts.is_empty():
		var other: Dictionary = conflicts.front()
		var previous: Array = slots[slot]
		var can_trade := conflicts.size() == 1 and (previous.is_empty() or (
			_valid_code(previous, device, other.action) and _conflicts(other.action, device, other.slot, previous, action, slot).is_empty()))
		if not trade or not can_trade:
			var verb := "Silip buraya ata" if previous.is_empty() else "Yer değiştir"
			return {"error": "%s zaten %s için kullanılıyor." % [code_label(code), action_label(other.action)],
				"trade": can_trade, "verb": verb}
		binding_slots(other.action, device)[other.slot] = previous
		_apply_action(other.action)
	slots[slot] = code
	_apply_action(action)
	changed.emit()
	return {}


func _conflicts(action: StringName, device: String, slot: int, code: Array, ignore_action: StringName = &"", ignore_slot: int = -1) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if code.is_empty():
		return result
	for other: StringName in ACTIONS:
		if not (int(ACTIONS[action][1]) & int(ACTIONS[other][1])):
			continue
		var slots := binding_slots(other, device)
		for i in slots.size():
			if (other == action and i == slot) or (other == ignore_action and i == ignore_slot):
				continue
			if slots[i] == code:
				result.append({"action": other, "slot": i})
	return result


func reset_section(section: String) -> void:
	match section:
		"keyboard", "gamepad":
			for action: StringName in ACTIONS:
				_bindings[action][section] = _default_slots(action, section)
			if section == "gamepad":
				_reset_options(["pad_deadzone", "pad_look_deadzone", "pad_curve", "pad_camera_gain"])
		"touch":
			_reset_options(OPTIONS.keys().filter(func(key: String) -> bool: return key.begins_with("touch_")))
			_touch_order.clear()
		"handling":
			_reset_options(OPTIONS.keys().filter(func(key: String) -> bool: return not key.begins_with("touch_") and not key.begins_with("pad_")))
		_:
			return
	reset_held()
	_apply_map()
	changed.emit()


func _reset_options(keys: Array) -> void:
	for key: String in keys:
		_options[key] = _valid_option(key, null)


func _apply_map() -> void:
	for action: StringName in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		_apply_action(action)
	_apply_deadzones()


func _apply_action(action: StringName) -> void:
	Input.action_release(action)
	InputMap.action_erase_events(action)
	for device: String in ["keyboard", "gamepad"]:
		for code: Array in binding_slots(action, device):
			if not code.is_empty():
				InputMap.action_add_event(action, _make_event(code))
	_display_labels.erase(action)
	_latches.erase(action)
	_latch_frame.erase(action)


func _make_event(code: Array) -> InputEvent:
	match code[0]:
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(code[1]) as Key
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(code[1]) as MouseButton
			return mouse
		"pad":
			var button := InputEventJoypadButton.new()
			button.button_index = int(code[1]) as JoyButton
			button.device = -1
			return button
		_:
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(code[1]) as JoyAxis
			motion.axis_value = float(code[2])
			motion.device = -1
			return motion


func _apply_deadzones() -> void:
	for action: StringName in ACTIONS:
		InputMap.action_set_deadzone(action, number("pad_look_deadzone") if String(action).begins_with("company_orbit_") else number("pad_deadzone"))


func action_label(action: StringName) -> String:
	return str(ACTIONS[action][0])


func hint(action: StringName) -> String:
	if not _display_labels.has(action):
		var labels := {}
		for device: String in ["keyboard", "gamepad"]:
			for code: Array in binding_slots(action, device):
				if not code.is_empty():
					labels[device] = code_label(code)
					break
		_display_labels[action] = labels
	var labels: Dictionary = _display_labels[action]
	return str(labels.get(last_device, labels.get("keyboard", labels.get("gamepad", "—"))))


func direction_hint(walking: bool = false) -> String:
	var prefix := "walk_" if walking else "flight_"
	var labels := PackedStringArray()
	for suffix in ["up", "left", "down", "right"]:
		labels.append(hint(StringName(prefix + suffix)))
	if labels == PackedStringArray(["Sol çubuk ↑", "Sol çubuk ←", "Sol çubuk ↓", "Sol çubuk →"]):
		return "Sol çubuk"
	if labels == PackedStringArray(["W", "A", "S", "D"]):
		return "WASD"
	return " / ".join(labels)


func code_label(code: Array) -> String:
	if code.is_empty():
		return "Ata"
	match code[0]:
		"key":
			var physical := int(code[1]) as Key
			match physical:
				KEY_SPACE: return "Boşluk"
				KEY_SHIFT: return "Shift"
				KEY_ESCAPE: return "Esc"
				KEY_ENTER: return "Enter"
				KEY_UP: return "↑"
				KEY_DOWN: return "↓"
				KEY_LEFT: return "←"
				KEY_RIGHT: return "→"
			var key := physical
			if DisplayServer.get_name() != "headless" and (OS.has_feature("windows") or OS.has_feature("macos") or OS.has_feature("linux")):
				key = DisplayServer.keyboard_get_label_from_physical(physical)
			return OS.get_keycode_string(physical if key == KEY_NONE else key)
		"mouse":
			return str({1: "Sol tık", 2: "Sağ tık", 3: "Orta tık", 4: "Teker ↑", 5: "Teker ↓",
				6: "Teker ←", 7: "Teker →", 8: "Fare 4", 9: "Fare 5"}.get(code[1], "Fare"))
		"pad":
			return str({JOY_BUTTON_A: "A / ×", JOY_BUTTON_B: "B / ○", JOY_BUTTON_X: "X / □", JOY_BUTTON_Y: "Y / △",
				JOY_BUTTON_BACK: "Geri", JOY_BUTTON_START: "Başlat", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
				JOY_BUTTON_LEFT_SHOULDER: "LB / L1", JOY_BUTTON_RIGHT_SHOULDER: "RB / R1", JOY_BUTTON_DPAD_UP: "D-Pad ↑",
				JOY_BUTTON_DPAD_DOWN: "D-Pad ↓", JOY_BUTTON_DPAD_LEFT: "D-Pad ←", JOY_BUTTON_DPAD_RIGHT: "D-Pad →"}.get(code[1], "Tuş %d" % code[1]))
		_:
			match code[1]:
				JOY_AXIS_LEFT_X: return "Sol çubuk " + ("←" if code[2] < 0 else "→")
				JOY_AXIS_LEFT_Y: return "Sol çubuk " + ("↑" if code[2] < 0 else "↓")
				JOY_AXIS_RIGHT_X: return "Sağ çubuk " + ("←" if code[2] < 0 else "→")
				JOY_AXIS_RIGHT_Y: return "Sağ çubuk " + ("↑" if code[2] < 0 else "↓")
				JOY_AXIS_TRIGGER_LEFT: return "LT / L2"
				JOY_AXIS_TRIGGER_RIGHT: return "RT / R2"
			return "Eksen %d %s" % [code[1], "−" if code[2] < 0 else "+"]


func _input(event: InputEvent) -> void:
	var device := last_device
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.38):
		device = "gamepad"
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION):
		device = "keyboard"
	if device != last_device:
		last_device = device
		device_changed.emit()


func pause_pressed(event: InputEvent) -> bool:
	return pressed(event, &"flight_pause") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE))


func pressed(event: InputEvent, action: StringName) -> bool:
	if event is InputEventJoypadMotion:
		return Input.is_action_just_pressed_by_event(action, event)
	return event.is_action_pressed(action)


func held(action: StringName) -> bool:
	if not bool(_options[TOGGLES[action]]):
		return Input.is_action_pressed(action)
	var frame := Engine.get_physics_frames()
	if Input.is_action_just_pressed(action) and int(_latch_frame.get(action, -1)) != frame:
		_latch_frame[action] = frame
		_latches[action] = not bool(_latches.get(action, false))
	return bool(_latches.get(action, false))


func reset_held() -> void:
	_latches.clear()
	_latch_frame.clear()


func curve(value: Vector2, preset: String) -> Vector2:
	var magnitude := minf(value.length(), 1.0)
	return value.normalized() * pow(magnitude, float(CURVES[preset]))


func movement(walking: bool = false, helicopter: bool = false) -> Vector2:
	var prefix := "walk_" if walking else "flight_"
	var left := StringName(prefix + "left")
	var right := StringName(prefix + "right")
	var up := StringName(prefix + "up")
	var down := StringName(prefix + "down")
	var physical := Vector2(Input.get_axis(left, right), Input.get_axis(up, down)).limit_length()
	if walking or last_device == "gamepad":
		physical = Input.get_vector(left, right, up, down, number("pad_deadzone"))
	if last_device == "gamepad":
		physical = curve(physical, str(_options.pad_curve))
	var direction := touch_direction if touch_direction.length_squared() > physical.length_squared() else physical
	if not walking:
		if _options.invert_flight_x:
			direction.x *= -1.0
		if _options.invert_heli_y if helicopter else _options.invert_flight_y:
			direction.y *= -1.0
		direction *= Vector2(number("yaw_gain"), number("pitch_gain"))
	return direction


func camera_axes() -> Vector2:
	var axes := Input.get_vector(&"company_orbit_left", &"company_orbit_right", &"company_orbit_up", &"company_orbit_down", number("pad_look_deadzone"))
	if last_device == "gamepad":
		return curve(axes, str(_options.pad_curve)) * number("pad_camera_gain")
	return axes


func camera_direction(relative: Vector2) -> Vector2:
	return relative * Vector2(-1.0 if _options.invert_camera_x else 1.0, -1.0 if _options.invert_camera_y else 1.0)


func ordered_touch_ids(context: String, defaults: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for action: String in _touch_order.get(context, []):
		if defaults.has(action):
			result.append(action)
	for action: String in defaults:
		if not result.has(action):
			result.append(action)
	return result


func move_touch_button(context: String, defaults: Array[String], action: String, offset: int) -> void:
	var ids := ordered_touch_ids(context, defaults)
	var index := ids.find(action)
	if index < 0 or index + offset < 0 or index + offset >= ids.size():
		return
	var neighbor := ids[index + offset]
	ids[index + offset] = action
	ids[index] = neighbor
	_touch_order[context] = ids
	changed.emit()


func open_panel() -> void:
	if panel_open or Graphics.panel_open:
		return
	if not is_instance_valid(_panel):
		_panel = (load("res://scripts/controls_panel.gd") as Script).new() as CanvasLayer
		add_child(_panel)
		_panel.closed.connect(_on_panel_closed)
	panel_open = true
	reset_held()
	_panel.open()


func _on_panel_closed() -> void:
	panel_open = false
	reset_held()
