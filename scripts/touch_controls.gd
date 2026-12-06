extends CanvasLayer

## Dokunmatik oyun katmanı. Menüler normal Control düğmeleriyle çalışır;
## bu katman yalnızca uçuş ve şirket modu sırasında görünür. Her dokunuş
## ayrı takip edilir, böylece joystick ile itki/fren aynı anda kullanılabilir.

const HudStyle := preload("res://scripts/hud.gd")

const WHITE := Color("#f5f2e9")
const MUTED := Color("#b6c8ce")
const GOLD := Color("#f4ce8e")
const TEAL := Color("#8de6d7")
const RED := Color("#ffa994")
const PLATE := Color(0.055, 0.115, 0.17, 0.82)
const RIM := Color(0.65, 0.79, 0.81, 0.42)

const CONTEXTS := ["race", "walk", "plane", "jet", "heli"]
const DEADZONE := 0.16
const TAP_RELEASE := 0.075

var scheme := "pc"
var _context := "race"
var _combat := false
var _root: Surface
var _sans: SystemFont
var _mono: SystemFont
var _buttons: Array[Dictionary] = []
var _pressed: Dictionary = {}
var _tap_releases: Dictionary = {}
var _touch_actions: Dictionary = {}
var _joystick_index := -1000
var _joystick := Vector2.ZERO
var _joystick_center := Vector2.ZERO
var _joystick_radius := 96.0
var _touch_available := false
var _last_size := Vector2.ZERO
var _mouse_drag := false


class Surface extends Control:
	var layer

	func _draw() -> void:
		layer._draw_surface(self)


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_touch_available = OS.has_feature("mobile")
	_sans = HudStyle._system_font(["Segoe UI", "Liberation Sans", "DejaVu Sans"], 700)
	_mono = HudStyle._system_font(["Consolas", "Liberation Mono", "DejaVu Sans Mono"], 700)
	_root = Surface.new()
	_root.name = "DokunmatikKatman"
	_root.layer = self
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	visible = false


func set_scheme(value: String) -> void:
	if value not in ["pc", "mobile"]:
		return
	scheme = value
	if scheme != "mobile":
		_release_all()
		visible = false
		_root.visible = false


func set_runtime(shown: bool, context: String, combat := false) -> void:
	var active := scheme == "mobile" and shown
	if context in CONTEXTS and (context != _context or combat != _combat):
		_release_all()
		_context = context
		_combat = combat
		_layout()
	if visible != active:
		visible = active
		_root.visible = active
		if not active:
			_release_all()
		else:
			_layout()
			_root.queue_redraw()


func _process(_delta: float) -> void:
	if not visible:
		return
	var size := get_viewport().get_visible_rect().size
	if size != _last_size and size.x > 1.0 and size.y > 1.0:
		_layout()
		_root.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or scheme != "mobile":
		return
	if _touch_available:
		if event is InputEventScreenTouch:
			var handled: bool = _joystick_index == event.index or _hit_button(event.position) >= 0 or _joystick_center.distance_to(event.position) <= _joystick_radius * 1.18
			if event.pressed:
				_begin_touch(event.index, event.position)
			else:
				_end_touch(event.index)
			if handled:
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag:
			if event.index == _joystick_index:
				_drag_joystick(event.position)
				get_viewport().set_input_as_handled()
		return
	# Masaüstünde dokunmatik düzeni fareyle denemek için.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var over: bool = _hit_button(event.position) >= 0
		if event.pressed:
			_mouse_drag = true
			_begin_touch(-1, event.position)
		else:
			_mouse_drag = false
			_end_touch(-1)
		if _joystick_index == -1 or over:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_drag and _joystick_index == -1:
		_drag_joystick(event.position)
		get_viewport().set_input_as_handled()


func _begin_touch(index: int, at: Vector2) -> void:
	if _joystick_index == -1000 and _joystick_center.distance_to(at) <= _joystick_radius * 1.18:
		_joystick_index = index
		_drag_joystick(at)
		return
	var hit := _hit_button(at)
	if hit < 0:
		return
	var button: Dictionary = _buttons[hit]
	var action := StringName(button.action)
	if _pressed.has(action):
		return
	_touch_actions[index] = action
	_pressed[action] = true
	_send_action(action, true)
	if not bool(button.hold):
		_schedule_release(action)
	_root.queue_redraw()


func _end_touch(index: int) -> void:
	if index == _joystick_index:
		_joystick_index = -1000
		_joystick = Vector2.ZERO
		_apply_joystick()
		_root.queue_redraw()
		return
	if not _touch_actions.has(index):
		return
	var action := StringName(_touch_actions[index])
	_touch_actions.erase(index)
	if not _tap_releases.has(action):
		_release_held(action)


func _release_held(action: StringName) -> void:
	if _pressed.has(action):
		_pressed.erase(action)
		_send_action(action, false)
		_root.queue_redraw()


func _schedule_release(action: StringName) -> void:
	if _tap_releases.has(action):
		return
	_tap_releases[action] = true
	var timer := get_tree().create_timer(TAP_RELEASE)
	timer.timeout.connect(func() -> void:
		_tap_releases.erase(action)
		_release_held(action)
	)


func _send_action(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0
	Input.parse_input_event(event)


func _drag_joystick(at: Vector2) -> void:
	var offset := (at - _joystick_center) / _joystick_radius
	_joystick = offset.limit_length(1.0)
	if _joystick.length() < DEADZONE:
		_joystick = Vector2.ZERO
	_apply_joystick()
	_root.queue_redraw()


func _apply_joystick() -> void:
	_axis(&"flight_left", &"flight_right", _joystick.x)
	_axis(&"flight_up", &"flight_down", _joystick.y)


func _axis(negative: StringName, positive: StringName, value: float) -> void:
	if value < -0.001:
		Input.action_release(positive)
		Input.action_press(negative, clampf(-value, 0.0, 1.0))
	elif value > 0.001:
		Input.action_release(negative)
		Input.action_press(positive, clampf(value, 0.0, 1.0))
	else:
		Input.action_release(negative)
		Input.action_release(positive)


func _release_all() -> void:
	for action in _pressed.keys():
		_send_action(StringName(action), false)
	_pressed.clear()
	_tap_releases.clear()
	_touch_actions.clear()
	_joystick = Vector2.ZERO
	_joystick_index = -1000
	for action in [&"flight_left", &"flight_right", &"flight_up", &"flight_down"]:
		Input.action_release(action)
	if is_instance_valid(_root):
		_root.queue_redraw()


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	_last_size = size
	if size.x < 2.0 or size.y < 2.0:
		return
	var small := size.y < 600.0
	_joystick_radius = clampf(minf(size.x, size.y) * (0.135 if small else 0.155), 66.0, 118.0)
	# Hız/irtifa göstergelerinin üstünde kal, alt köşedeki HUD ile çakışma.
	_joystick_center = Vector2(26.0 + _joystick_radius * 1.15, size.y - 118.0 - _joystick_radius)
	_buttons.clear()
	var scale := clampf(size.y / 720.0, 0.72, 1.18)
	var gap := 8.0 * scale
	var button_width := 99.0 * scale
	var button_height := 68.0 * scale
	var labels := _labels_for_context()
	if _context == "jet" and _combat:
		labels.push_front({"label": "TOP", "action": "company_attack", "hold": true, "accent": RED})
	if _context == "race":
		var width := 166.0 * scale
		var right := size.x - 26.0 * scale - width
		var bottom := size.y - 93.0 * scale - 12.0 * scale
		var boost_height := 92.0 * scale
		var brake_height := 62.0 * scale
		var pause_height := 46.0 * scale
		_buttons = [
			_button(right, bottom - boost_height,
				width, boost_height, String(labels[0].label), StringName(labels[0].action), true, GOLD, 18),
			_button(right, bottom - boost_height - gap - brake_height,
				width, brake_height, String(labels[1].label), StringName(labels[1].action), true, TEAL, 15),
			_button(right, bottom - boost_height - gap - brake_height - gap - pause_height,
				width, pause_height, String(labels[2].label), StringName(labels[2].action), false, MUTED, 13),
		]
		return
	var right := size.x - 26.0 * scale
	var panel_top := 202.0 if _context == "walk" else 225.0
	var bottom := size.y - panel_top - 12.0 * scale
	var left := right - button_width * 3.0 - gap * 2.0
	if _context == "walk" and _combat:
		var slot_height := 54.0 * scale
		var total := slot_height + gap + 3.0 * button_height + gap * 2.0
		var top := bottom - total
		for i in 3:
			var item: Dictionary = labels[i]
			_buttons.append(_button(
				left + i * (button_width + gap), top, button_width, slot_height,
				String(item.label), StringName(item.action), bool(item.hold), item.accent, 11
			))
		var core_top := top + slot_height + gap
		for i in range(3, mini(labels.size(), 10)):
			var row: int = (i - 3) / 3
			var column: int = (i - 3) % 3
			var item: Dictionary = labels[i]
			_buttons.append(_button(
				left + column * (button_width + gap),
				core_top + row * (button_height + gap),
				button_width, button_height,
				String(item.label), StringName(item.action), bool(item.hold),
				item.accent, 12 if small else 13
			))
		return
	var rows := ceili(float(labels.size()) / 3.0)
	var top := bottom - (rows * button_height + (rows - 1) * gap)
	for i in mini(labels.size(), 9):
		var row: int = i / 3
		var column: int = i % 3
		var item: Dictionary = labels[i]
		_buttons.append(_button(
			left + column * (button_width + gap),
			top + row * (button_height + gap),
			button_width, button_height,
			String(item.label), StringName(item.action), bool(item.hold),
			item.accent, 12 if small else 13
		))


func _button(x: float, y: float, width: float, height: float, label: String, action: StringName,
		hold: bool, accent: Color, font_size: int) -> Dictionary:
	return {
		"rect": Rect2(x, y, width, height),
		"label": label,
		"action": action,
		"hold": hold,
		"accent": accent,
		"font_size": font_size,
	}


func _labels_for_context() -> Array:
	match _context:
		"walk":
			if not _combat:
				return [
					{"label": "ETKİLEŞİM", "action": "company_interact", "hold": false, "accent": GOLD},
					{"label": "GÖREV", "action": "company_action", "hold": true, "accent": TEAL},
					{"label": "KOŞ", "action": "flight_brake", "hold": true, "accent": TEAL},
					{"label": "ALET", "action": "company_gadget", "hold": false, "accent": GOLD},
					{"label": "ERZAK", "action": "company_food", "hold": false, "accent": MUTED},
					{"label": "DURAKLAT", "action": "flight_pause", "hold": false, "accent": MUTED},
				]
			return [
				{"label": "SİLAH 1", "action": "company_weapon_one", "hold": false, "accent": MUTED},
				{"label": "SİLAH 2", "action": "company_weapon_two", "hold": false, "accent": MUTED},
				{"label": "SİLAH 3", "action": "company_weapon_three", "hold": false, "accent": MUTED},
				{"label": "ETKİLEŞİM", "action": "company_interact", "hold": false, "accent": GOLD},
				{"label": "GÖREV", "action": "company_action", "hold": true, "accent": TEAL},
				{"label": "SALDIR", "action": "company_attack", "hold": true, "accent": RED},
				{"label": "SAVUN", "action": "company_guard", "hold": true, "accent": TEAL},
				{"label": "ALET", "action": "company_gadget", "hold": false, "accent": GOLD},
				{"label": "ERZAK", "action": "company_food", "hold": false, "accent": MUTED},
				{"label": "DURAKLAT", "action": "flight_pause", "hold": false, "accent": MUTED},
			]
		"jet":
			return [
				{"label": "İTKİ", "action": "flight_boost", "hold": true, "accent": GOLD},
				{"label": "FREN", "action": "flight_brake", "hold": true, "accent": TEAL},
				{"label": "HAVA FRENİ", "action": "company_airbrake", "hold": true, "accent": TEAL},
				{"label": "GAZ +", "action": "company_throttle_up", "hold": false, "accent": GOLD},
				{"label": "GAZ −", "action": "company_throttle_down", "hold": false, "accent": GOLD},
				{"label": "İN", "action": "company_interact", "hold": false, "accent": GOLD},
				{"label": "GÖREV", "action": "company_action", "hold": true, "accent": TEAL},
				{"label": "DURAKLAT", "action": "flight_pause", "hold": false, "accent": MUTED},
			]
		"heli":
			return [
				{"label": "YUKARI", "action": "company_heli_up", "hold": true, "accent": GOLD},
				{"label": "AŞAĞI", "action": "company_heli_down", "hold": true, "accent": TEAL},
				{"label": "HOVER", "action": "company_hover_hold", "hold": false, "accent": TEAL},
				{"label": "FREN", "action": "flight_brake", "hold": true, "accent": TEAL},
				{"label": "İN", "action": "company_interact", "hold": false, "accent": GOLD},
				{"label": "GÖREV", "action": "company_action", "hold": true, "accent": GOLD},
				{"label": "DURAKLAT", "action": "flight_pause", "hold": false, "accent": MUTED},
			]
		"plane":
			return [
				{"label": "İTKİ", "action": "flight_boost", "hold": true, "accent": GOLD},
				{"label": "FREN", "action": "flight_brake", "hold": true, "accent": TEAL},
				{"label": "GAZ +", "action": "company_throttle_up", "hold": false, "accent": GOLD},
				{"label": "GAZ −", "action": "company_throttle_down", "hold": false, "accent": GOLD},
				{"label": "İN", "action": "company_interact", "hold": false, "accent": GOLD},
				{"label": "GÖREV", "action": "company_action", "hold": true, "accent": TEAL},
				{"label": "DURAKLAT", "action": "flight_pause", "hold": false, "accent": MUTED},
			]
		_:
			return [
				{"label": "İTKİ", "action": "flight_boost", "hold": true, "accent": GOLD},
				{"label": "FREN", "action": "flight_brake", "hold": true, "accent": TEAL},
				{"label": "DURAKLAT", "action": "flight_pause", "hold": false, "accent": MUTED},
			]


func _hit_button(at: Vector2) -> int:
	for i in _buttons.size():
		if (_buttons[i].rect as Rect2).has_point(at):
			return i
	return -1


func is_ui_point(at: Vector2) -> bool:
	return _hit_button(at) >= 0 or _joystick_center.distance_to(at) <= _joystick_radius * 1.18


func owns_touch(index: int) -> bool:
	return index == _joystick_index or _touch_actions.has(index)


func _draw_surface(surface: Control) -> void:
	var size := get_viewport().get_visible_rect().size
	if size.x < 2.0 or size.y < 2.0:
		return
	var scale := clampf(size.y / 720.0, 0.72, 1.18)
	# Joystick tabanı ve yön halkaları.
	surface.draw_circle(_joystick_center, _joystick_radius, Color(0.03, 0.07, 0.11, 0.52), true, -1.0, true)
	surface.draw_arc(_joystick_center, _joystick_radius, 0.0, TAU, 64, Color(RIM, 0.72), 2.0, true)
	surface.draw_arc(_joystick_center, _joystick_radius * 0.52, 0.0, TAU, 48, Color(RIM, 0.34), 1.0, true)
	var knob := _joystick_center + _joystick * _joystick_radius * 0.63
	surface.draw_circle(knob, _joystick_radius * 0.37, Color(0.10, 0.22, 0.27, 0.88), true, -1.0, true)
	surface.draw_arc(knob, _joystick_radius * 0.37, 0.0, TAU, 40, TEAL, 2.0, true)
	surface.draw_circle(knob, 7.0 * scale, Color(TEAL, 0.85), true, -1.0, true)
	_text(surface, _joystick_center + Vector2(-_joystick_radius, -_joystick_radius - 8.0 * scale),
		"YÖN", 12, MUTED, _mono, _joystick_radius * 2.0)
	for button in _buttons:
		var rect: Rect2 = button.rect
		var accent: Color = button.accent
		var pressed := _pressed.has(StringName(button.action))
		var fill := Color(accent, 0.23) if pressed else PLATE
		var border := accent if pressed else Color(RIM, 0.64)
		surface.draw_rect(rect, fill, true)
		surface.draw_rect(rect, border, false, 2.0 if pressed else 1.2)
		surface.draw_rect(rect.grow(-3.0), Color(accent, 0.055), true)
		_text(surface, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(button.font_size) * 0.35),
			String(button.label), int(button.font_size), WHITE if pressed else accent, _mono, rect.size.x)


func _text(surface: Control, at: Vector2, caption: String, font_size: int, tint: Color, font: Font, width: float) -> void:
	surface.draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, tint)
