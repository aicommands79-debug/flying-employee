extends CanvasLayer

signal closed

const Style := preload("res://scripts/hud.gd")
const TouchLayout := preload("res://scripts/touch_controls.gd")
const CHECK := preload("res://assets/graphics_check.svg")
const SECTIONS := {"keyboard": "Klavye / fare", "gamepad": "Gamepad", "handling": "Uçuş / kamera", "touch": "Dokunmatik"}
const CURVE_NAMES := {"linear": "Doğrusal", "precision": "Hassas", "quick": "Hızlı"}
const INK := Color("#0c1926")
const TEXT := Color("#f5f2e9")
const MUTED := Color("#b6c8ce")
const GOLD := Color("#f4ce8e")
const TEAL := Color("#8de6d7")
const RULE := Color(0.65, 0.79, 0.81, 0.29)

enum Prompt { NONE, CAPTURE, CONFLICT, RESET }

var _sans := Style._system_font(["Segoe UI", "Liberation Sans", "DejaVu Sans"], 600)
var _serif := Style._system_font(["Georgia", "Liberation Serif", "DejaVu Serif"], 500)
var _mono := Style._system_font(["Consolas", "Liberation Mono", "DejaVu Sans Mono"], 500)
var _root: Control
var _card: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _status: Label
var _mode_note: Label
var _back: Button
var _tab_buttons := {}
var _scheme_buttons := {}
var _binding_buttons := {}
var _option_values := {}
var _option_buttons := {}
var _section := "keyboard"
var _groups := {"keyboard": 0, "gamepad": 0}
var _touch_context := "race"
var _touch_page := 0
var _pad_status: Label
var _pad_views: Array[AnalogView] = []
var _return_focus: Control
var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _first_open := true

var _shade: ColorRect
var _dialog_title: Label
var _dialog_message: Label
var _dialog_count: Label
var _confirm: Button
var _remove: Button
var _cancel: Button
var _prompt := Prompt.NONE
var _action: StringName
var _slot := 0
var _proposal: Array = []
var _capture_focus: Control
var _blocked_axes := {}
var _deadline := 0


class AnalogView extends Control:
	var position_value := Vector2.ZERO
	var deadzone := 0.24

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(center.x, center.y) - 9.0
		draw_circle(center, radius, Color("#172e40"), true, -1.0, true)
		draw_arc(center, radius, 0.0, TAU, 48, RULE, 2.0, true)
		draw_arc(center, deadzone * radius, 0.0, TAU, 32, GOLD, 1.0, true)
		draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), RULE)
		draw_line(center - Vector2(0, radius), center + Vector2(0, radius), RULE)
		draw_circle(center + position_value.limit_length() * radius, 5.0, TEAL, true, -1.0, true)


func _ready() -> void:
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Controls.changed.connect(_refresh_values)
	_root.hide()
	set_process(false)


func _build() -> void:
	_root = Control.new()
	_root.name = "ControlCustomization"
	_root.theme = _theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color(0.012, 0.026, 0.044, 0.70)
	_root.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = Style._plate(_root, INK, RULE, 15, Vector2(24, 17))
	var layout := Style._vbox(_card, 9)
	var header := Style._hbox(layout, 12)
	var title := _label(header, "Kontroller", 39, TEXT, _serif)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_note = _label(header, "", 14, MUTED, _mono)
	var scheme := Style._hbox(header, 6)
	_scheme_buttons.pc = _button(scheme, "Bilgisayar", _choose_scheme.bind("pc"), 120)
	_scheme_buttons.mobile = _button(scheme, "Dokunmatik", _choose_scheme.bind("mobile"), 132)
	for button: Button in _scheme_buttons.values():
		button.toggle_mode = true
	var tabs := Style._hbox(layout, 7)
	for id: String in SECTIONS:
		var tab := _button(tabs, SECTIONS[id], _choose_tab.bind(id))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		_tab_buttons[id] = tab
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	layout.add_child(_scroll)
	_body = Style._vbox(_scroll, 8)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status = _label(layout, "", 14, TEAL)
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var footer := Style._hbox(layout, 8)
	_button(footer, "Bu sekmeyi sıfırla", _confirm_reset, 179)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_back = _button(footer, "Geri dön", close, 126, true)
	_build_prompt()
	_root.resized.connect(_layout_card)
	_layout_card()


func _layout_card() -> void:
	var area := _root.size
	var width := minf(1040.0, area.x - 26.0)
	var height := minf(662.0, area.y - 20.0)
	_card.position = Vector2((area.x - width) * 0.5, (area.y - height) * 0.5)
	_card.size = Vector2(width, height)
	_mode_note.visible = width >= 845.0


func open() -> void:
	_return_focus = get_viewport().gui_get_focus_owner()
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _first_open and Controls.scheme == "mobile":
		_section = "touch"
	_first_open = false
	_root.show()
	_show_page()
	_tab_buttons[_section].grab_focus()
	set_process(true)


func close() -> void:
	if not _root.visible:
		return
	if _prompt != Prompt.NONE:
		_dismiss_prompt()
	_root.hide()
	set_process(false)
	Input.mouse_mode = _mouse_mode
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	closed.emit()


func _choose_tab(value: String) -> void:
	if _section != value:
		_section = value
		_status.text = ""
		_show_page()
	_tab_buttons[value].set_pressed_no_signal(true)
	_tab_buttons[value].grab_focus()


func _choose_scheme(value: String) -> void:
	Controls.scheme_requested.emit(value)
	_refresh_values()


func _show_page(scroll_position := 0) -> void:
	_pad_status = null
	_pad_views.clear()
	_binding_buttons.clear()
	_option_values.clear()
	_option_buttons.clear()
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	for id: String in SECTIONS:
		_tab_buttons[id].set_pressed_no_signal(id == _section)
	match _section:
		"keyboard", "gamepad": _build_bindings()
		"handling": _build_handling()
		"touch": _build_touch()
	_refresh_values()
	_set_scroll.call_deferred(scroll_position)
	_trap_focus()


func _set_scroll(value: int) -> void:
	_scroll.scroll_vertical = value


func _build_bindings() -> void:
	var filter := Style._hbox(_body, 10)
	var group_names := Controls.ACTION_GROUPS.keys()
	if _section == "gamepad":
		group_names.append("Çubuk ayarı ve giriş testi")
	var groups := _dropdown(filter, group_names, int(_groups[_section]), _select_group)
	groups.name = "BindingGroup"
	groups.custom_minimum_size.x = 230
	if _section == "gamepad" and _groups.gamepad == Controls.ACTION_GROUPS.size():
		_build_pad_tuning()
		return
	var hint := "Bir kutuya dokunup tuşa veya fare düğmesine bas." if _section == "keyboard" else "Bir kutu seçip düğmeye bas veya çubuğu hareket ettir."
	var message := _label(filter, hint, 14, MUTED)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var actions: Array = Controls.ACTION_GROUPS[group_names[_groups[_section]]]
	var card := _section_box("Eylem atamaları  ·  Birincil ve alternatif")
	for action: StringName in actions:
		var row := _setting_row(card, Controls.action_label(action))
		var slots: Array[Button] = []
		for index in Controls.binding_slots(action, _section).size():
			var button := _button(row, "", _start_capture.bind(action, index), 116)
			button.name = "%s_%d" % [action, index]
			button.tooltip_text = "%s · %d. atama" % [Controls.action_label(action), index + 1]
			slots.append(button)
		_binding_buttons[action] = slots
	_label(_body, "Esc menülerde geri dönmek için her zaman kullanılabilir.", 13, MUTED)


func _select_group(index: int) -> void:
	_groups[_section] = index
	_show_page()
	_body.find_child("BindingGroup", true, false).grab_focus()


func _build_pad_tuning() -> void:
	var response := _section_box("Çubuk tepkisi")
	_number_row(response, "pad_deadzone", "Hareket ölü bölgesi")
	_number_row(response, "pad_look_deadzone", "Kamera ölü bölgesi")
	_number_row(response, "pad_camera_gain", "Kamera hassasiyeti")
	_choice_row(response, "pad_curve", "Tepki eğrisi", CURVE_NAMES)
	var meter := _section_box("Canlı giriş testi")
	_pad_status = _label(meter, "", 14, MUTED)
	var row := Style._hbox(meter, 18)
	for caption in ["Sol çubuk", "Sağ çubuk"]:
		var box := Style._vbox(row, 2)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(box, caption, 14, TEXT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var diagram := AnalogView.new()
		diagram.custom_minimum_size.y = 116
		box.add_child(diagram)
		_pad_views.append(diagram)


func _build_handling() -> void:
	var flight := _section_box("Uçuş")
	_number_row(flight, "yaw_gain", "Yatay yön hassasiyeti")
	_number_row(flight, "pitch_gain", "Dikey yön hassasiyeti")
	_number_row(flight, "throttle_step", "Gaz ayarı adımı")
	_switch_row(flight, "invert_flight_x", "Uçuşta sağ / sol yönü ters çevir")
	_switch_row(flight, "invert_flight_y", "Uçak ve yarışta yüksel / alçal yönünü ters çevir")
	_switch_row(flight, "invert_heli_y", "Helikopterde ileri / geri yönünü ters çevir")
	var camera := _section_box("Yaya kamerası")
	_number_row(camera, "mouse_gain", "Fare hassasiyeti")
	_switch_row(camera, "invert_camera_x", "Yatay bakışı ters çevir")
	_switch_row(camera, "invert_camera_y", "Dikey bakışı ters çevir")
	var access := _section_box("Basılı tut veya aç / kapat")
	for row in [
		["toggle_boost", "İtki"], ["toggle_brake", "Fren / hassas uçuş"], ["toggle_sprint", "Koşma"],
		["toggle_guard", "Kalkan"], ["toggle_airbrake", "Jet hava freni"],
	]:
		_choice_row(access, row[0], row[1], {false: "Basılı tut", true: "Aç / kapat"})


func _build_touch() -> void:
	var tabs := Style._hbox(_body, 7)
	var controls := _button(tabs, "Boyut ve tepki", _select_touch_page.bind(0), 159)
	var layout := _button(tabs, "Düğme yerleşimi", _select_touch_page.bind(1), 159)
	for button in [controls, layout]:
		button.toggle_mode = true
	controls.set_pressed_no_signal(_touch_page == 0)
	layout.set_pressed_no_signal(_touch_page == 1)
	controls.name = "TouchSizeTab"
	layout.name = "TouchLayoutTab"
	if _touch_page == 0:
		var columns := _touch_columns(_section_box("Dokunmatik kontroller"))
		var touch := columns[0]
		_choice_row(touch, "touch_left_handed", "Joystick tarafı", {false: "Sol", true: "Sağ"})
		_number_row(touch, "touch_stick_size", "Joystick boyutu")
		_number_row(touch, "touch_button_size", "Düğme boyutu")
		_number_row(touch, "touch_opacity", "Kontrollerin opaklığı")
		_number_row(touch, "touch_deadzone", "Joystick ölü bölgesi")
		_choice_row(touch, "touch_curve", "Tepki eğrisi", CURVE_NAMES)
		_number_row(touch, "touch_camera_gain", "Yaya kamerası hassasiyeti")
		_preview(columns[1])
		return
	var header := _section_box("Düğme sırasını değiştir")
	var filter := _setting_row(header, "Oyun durumu")
	var context_list := Controls.TOUCH_CONTEXTS.keys()
	var contexts := _dropdown(filter, Controls.TOUCH_CONTEXTS.values(), context_list.find(_touch_context), _select_touch_context)
	contexts.custom_minimum_size.x = 175
	contexts.name = "TouchContext"
	var columns := _touch_columns(header)
	_preview(columns[0])
	var items := TouchLayout.ordered_items(_touch_context)
	var ids: Array[String] = []
	for item: Dictionary in items:
		ids.append(str(item.action))
	for i in items.size():
		var row := _setting_row(columns[1], "%02d   %s" % [i + 1, items[i].label])
		var up := _button(row, "Öne al", _shift_touch.bind(ids, ids[i], -1), 90)
		var down := _button(row, "Arkaya al", _shift_touch.bind(ids, ids[i], 1), 90)
		up.disabled = i == 0
		down.disabled = i == items.size() - 1
		up.name = "%sEarlier" % ids[i]
		down.name = "%sLater" % ids[i]


func _select_touch_page(index: int) -> void:
	_touch_page = index
	_show_page()
	_body.find_child("TouchSizeTab" if index == 0 else "TouchLayoutTab", true, false).grab_focus()


func _select_touch_context(index: int) -> void:
	_touch_context = str(Controls.TOUCH_CONTEXTS.keys()[index])
	_show_page(_scroll.scroll_vertical)
	_body.find_child("TouchContext", true, false).grab_focus()


func _shift_touch(ids: Array[String], id: String, direction: int) -> void:
	Controls.move_touch_button(_touch_context, ids, id, direction)
	_show_page(_scroll.scroll_vertical)
	var button := _body.find_child(id + ("Earlier" if direction < 0 else "Later"), true, false) as Button
	if button.disabled:
		button = _body.find_child(id + ("Later" if direction < 0 else "Earlier"), true, false) as Button
	button.grab_focus()


func _touch_columns(parent: Control) -> Array[VBoxContainer]:
	var deck := BoxContainer.new()
	deck.vertical = _root.size.x < 950.0
	deck.add_theme_constant_override("separation", 14)
	parent.add_child(deck)
	var columns: Array[VBoxContainer] = []
	for i in 2:
		var column := Style._vbox(deck, 6)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.append(column)
	return columns


func _preview(parent: Control) -> void:
	_label(parent, "Yerleşim önizlemesi", 14, MUTED, _mono)
	var image := TextureRect.new()
	image.custom_minimum_size.y = 251
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.disable_3d = true
	viewport.handle_input_locally = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	image.add_child(viewport)
	var preview := TouchLayout.new()
	viewport.add_child(preview)
	preview.show_preview(_touch_context)
	image.texture = viewport.get_texture()


func _section_box(caption: String) -> VBoxContainer:
	var plate := Style._plate(_body, Color("#101f2e"), RULE, 9, Vector2(13, 11))
	var list := Style._vbox(plate, 6)
	_label(list, caption, 15, GOLD, _mono)
	return list


func _setting_row(parent: Control, caption: String) -> HBoxContainer:
	var row := Style._hbox(parent, 7)
	var label := _label(row, caption, 16, TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return row


func _number_row(parent: Control, key: String, caption: String) -> void:
	var row := _setting_row(parent, caption)
	_button(row, "−", _change_number.bind(key, -1), 50).tooltip_text = caption + " azalt"
	var value := _label(row, "", 19, TEAL, _mono)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.custom_minimum_size.x = 83.0
	_button(row, "+", _change_number.bind(key, 1), 50).tooltip_text = caption + " artır"
	_option_values[key] = value


func _change_number(key: String, direction: int) -> void:
	Controls.set_option(key, Controls.number(key) + float(Controls.OPTIONS[key][3]) * direction)


func _switch_row(parent: Control, key: String, caption: String) -> void:
	_choice_row(parent, key, caption, {false: "Kapalı", true: "Açık"})


func _choice_row(parent: Control, key: String, caption: String, choices: Dictionary) -> void:
	var row := _setting_row(parent, caption)
	_option_buttons[key] = {}
	for value: Variant in choices:
		var button := _button(row, str(choices[value]), _choose_option.bind(key, value), 103)
		button.toggle_mode = true
		_option_buttons[key][value] = button


func _choose_option(key: String, value: Variant) -> void:
	Controls.set_option(key, value)
	_refresh_values()


func _refresh_values() -> void:
	_mode_note.text = "ETKİN DÜZEN"
	for id: String in _scheme_buttons:
		_scheme_buttons[id].icon = CHECK if Controls.scheme == id else null
		_scheme_buttons[id].set_pressed_no_signal(Controls.scheme == id)
	for action: StringName in _binding_buttons:
		var codes := Controls.binding_slots(action, _section)
		for i in codes.size():
			_binding_buttons[action][i].text = Controls.code_label(codes[i])
	for key: String in _option_values:
		_option_values[key].text = "%%%d" % roundi(Controls.number(key) * 100.0)
	for key: String in _option_buttons:
		for value: Variant in _option_buttons[key]:
			var selected: bool = Controls.option(key) == value
			var button: Button = _option_buttons[key][value]
			button.set_pressed_no_signal(selected)
			button.icon = CHECK if selected else null


func _build_prompt() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.015, 0.025, 0.038, 0.86)
	_root.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Style._plate(center, Color("#102236"), TEAL, 13, Vector2(22, 16))
	panel.custom_minimum_size.x = 518
	var content := Style._vbox(panel, 12)
	_dialog_title = _label(content, "", 29, TEXT, _serif)
	_dialog_message = _label(content, "", 16, TEXT)
	_dialog_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_count = _label(content, "", 14, GOLD, _mono)
	var row := Style._hbox(content, 8)
	_remove = _button(row, "Atamayı sil", _clear_binding, 116)
	_confirm = _button(row, "", _accept_prompt, 135, true)
	_cancel = _button(row, "Vazgeç", _dismiss_prompt, 106)
	_shade.hide()


func _start_capture(action: StringName, slot: int) -> void:
	_action = action
	_slot = slot
	_proposal = []
	_blocked_axes.clear()
	for pad: int in Input.get_connected_joypads():
		for axis in JOY_AXIS_MAX:
			if absf(Input.get_joy_axis(pad, axis as JoyAxis)) > 0.40:
				_blocked_axes[Vector2i(pad, axis)] = true
	_deadline = Time.get_ticks_msec() + 12000
	var text := "Bir klavye tuşuna veya fare düğmesine bas." if _section == "keyboard" else "Gamepad düğmesine bas veya bir ekseni hareket ettir."
	_show_prompt(Prompt.CAPTURE, "%s · %d. atama" % [Controls.action_label(action), slot + 1], text)


func _confirm_reset() -> void:
	_show_prompt(Prompt.RESET, "%s ayarlarını sıfırla" % SECTIONS[_section],
		"Bu sekmedeki seçimler varsayılan değerlere dönecek.", "Sıfırla")


func _show_prompt(kind: Prompt, title: String, message: String, confirm := "") -> void:
	if _prompt == Prompt.NONE:
		_capture_focus = get_viewport().gui_get_focus_owner()
	_prompt = kind
	_dialog_title.text = title
	_dialog_message.text = message
	_dialog_count.visible = kind == Prompt.CAPTURE
	_dialog_count.text = "12 sn · Esc ile vazgeç"
	_confirm.text = confirm
	_confirm.visible = not confirm.is_empty()
	_remove.visible = kind == Prompt.CAPTURE and not Controls.binding_slots(_action, _section)[_slot].is_empty()
	_card.process_mode = Node.PROCESS_MODE_DISABLED
	_shade.show()
	_cancel.grab_focus()
	_trap_focus()


func _dismiss_prompt() -> void:
	_prompt = Prompt.NONE
	_shade.hide()
	_card.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(_capture_focus) and _capture_focus.is_visible_in_tree():
		_capture_focus.grab_focus()
	_trap_focus()


func _clear_binding() -> void:
	Controls.bind(_action, _section, _slot, [])
	_status.text = "%s ataması silindi." % Controls.action_label(_action)
	_dismiss_prompt()


func _accept_prompt() -> void:
	if _prompt == Prompt.RESET:
		Controls.reset_section(_section)
		_dismiss_prompt()
		_show_page(_scroll.scroll_vertical)
		_tab_buttons[_section].grab_focus()
		_status.text = "Sekmenin varsayılanları geri yüklendi."
	elif _prompt == Prompt.CONFLICT:
		_commit_binding(_proposal, true)


func _commit_binding(code: Array, trade := false) -> void:
	var result := Controls.bind(_action, _section, _slot, code, trade)
	if result.has("error"):
		_proposal = code
		_show_prompt(Prompt.CONFLICT, "Atamayı kontrol et", str(result.error), str(result.get("verb", "")) if result.get("trade", false) else "")
		return
	_status.text = "%s · %s" % [Controls.action_label(_action), Controls.code_label(code)]
	_dismiss_prompt()


func _input(event: InputEvent) -> void:
	if not _root.visible:
		return
	if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_back_or_cancel()
		return
	if _prompt == Prompt.CAPTURE:
		if event is InputEventMouseButton and (_clicked(_cancel, event.position) or _clicked(_remove, event.position)):
			return
		if event is InputEventJoypadMotion:
			var axis := Vector2i(event.device, event.axis)
			if absf(event.axis_value) < 0.40:
				_blocked_axes.erase(axis)
			elif _blocked_axes.has(axis):
				get_viewport().set_input_as_handled()
				return
		var code := Controls.capture_code(event, _section)
		if not code.is_empty():
			get_viewport().set_input_as_handled()
			_commit_binding(code)
		elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel") or (_prompt == Prompt.NONE and Controls.pause_pressed(event)):
		get_viewport().set_input_as_handled()
		_back_or_cancel()
	elif _move_focus(event):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(_root) and _root.visible:
		_back_or_cancel()


func _back_or_cancel() -> void:
	if _prompt == Prompt.NONE:
		close()
	else:
		_dismiss_prompt()


func _clicked(button: Button, point: Vector2) -> bool:
	return button.visible and button.get_global_rect().has_point(point)


func _process(_delta: float) -> void:
	if _prompt == Prompt.CAPTURE:
		var remaining := _deadline - Time.get_ticks_msec()
		if remaining <= 0:
			_dismiss_prompt()
		else:
			_dialog_count.text = "%d sn · Esc ile vazgeç" % ceili(remaining / 1000.0)
	if not is_instance_valid(_pad_status):
		return
	var pads := Input.get_connected_joypads()
	_pad_status.text = "Gamepad bağlı değil." if pads.is_empty() else Input.get_joy_name(pads[0])
	_pad_views[0].deadzone = Controls.number("pad_deadzone")
	_pad_views[1].deadzone = Controls.number("pad_look_deadzone")
	for i in _pad_views.size():
		_pad_views[i].position_value = Vector2.ZERO if pads.is_empty() else Vector2(Input.get_joy_axis(pads[0], (i * 2) as JoyAxis), Input.get_joy_axis(pads[0], (i * 2 + 1) as JoyAxis))
		_pad_views[i].queue_redraw()


func _trap_focus() -> void:
	var controls := _focusables()
	for index in controls.size():
		var current := controls[index]
		current.focus_next = current.get_path_to(controls[(index + 1) % controls.size()])
		current.focus_previous = current.get_path_to(controls[posmod(index - 1, controls.size())])


func _focusables() -> Array[Control]:
	var controls: Array[Control] = []
	var container: Control = _card if _prompt == Prompt.NONE else _shade
	for widget: Button in container.find_children("*", "Button", true, false):
		if widget.is_visible_in_tree() and not widget.disabled and widget.focus_mode != Control.FOCUS_NONE:
			controls.append(widget)
	return controls


func _move_focus(event: InputEvent) -> bool:
	var direction := Vector2.ZERO
	for action: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
		if event.is_action_pressed(action, true):
			direction = {&"ui_left": Vector2.LEFT, &"ui_right": Vector2.RIGHT, &"ui_up": Vector2.UP, &"ui_down": Vector2.DOWN}[action]
			break
	if direction.is_zero_approx():
		return false
	var current := get_viewport().gui_get_focus_owner()
	if current is OptionButton and current.get_popup().visible:
		return false
	var choices := _focusables()
	if not choices.has(current):
		choices[0].grab_focus()
		return true
	var best: Control
	var best_score := INF
	var origin := current.get_global_rect().get_center()
	for candidate: Control in choices:
		var delta := candidate.get_global_rect().get_center() - origin
		var advance := delta.dot(direction)
		if advance <= 2.0:
			continue
		var score := advance + absf(delta.cross(direction)) * 2.8
		if score < best_score:
			best = candidate
			best_score = score
	if is_instance_valid(best):
		best.grab_focus()
	return true


func _dropdown(parent: Control, labels: Array, selected: int, callback: Callable) -> OptionButton:
	var list := OptionButton.new()
	list.custom_minimum_size.y = 48
	for label: String in labels:
		list.add_item(label)
	list.select(selected)
	list.item_selected.connect(callback)
	parent.add_child(list)
	return list


func _button(parent: Control, caption: String, action: Callable, width := 0, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(width, 48)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.theme_type_variation = &"ControlsPrimary" if primary else &"Button"
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _label(parent: Control, caption: String, point: int, tint: Color, face: Font = null) -> Label:
	return Style._label(parent, caption, point, tint, _sans if face == null else face)


func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = _sans
	theme.default_font_size = 15
	theme.set_type_variation(&"ControlsPrimary", &"Button")
	for type: StringName in [&"Button", &"OptionButton", &"ControlsPrimary"]:
		var primary := type == &"ControlsPrimary"
		theme.set_stylebox(&"normal", type, Style._style(GOLD if primary else Color("#152c40"), RULE, 6, Vector2(10, 5)))
		theme.set_stylebox(&"hover", type, Style._style(Color("#ffe2ae") if primary else Color("#24475c"), TEAL, 6, Vector2(10, 5)))
		theme.set_stylebox(&"pressed", type, Style._style(Color("#d8b782") if primary else Color("#21505a"), TEAL, 6, Vector2(10, 5)))
		theme.set_stylebox(&"disabled", type, Style._style(Color("#132431"), Color(RULE, 0.48), 6, Vector2(10, 5)))
		var focus := Style._style(Color.TRANSPARENT, GOLD, 6)
		focus.set_border_width_all(2)
		theme.set_stylebox(&"focus", type, focus)
		for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
			theme.set_color(state, type, INK if primary else TEXT)
		theme.set_constant(&"icon_max_width", type, 14)
	return theme
