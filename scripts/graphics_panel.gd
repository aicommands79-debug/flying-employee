extends CanvasLayer
## A shared modal above the title, flight pause, and company phone.

signal closed

const INK := Color("#0c1926")
const WHITE := Color("#f5f2e9")
const MUTED := Color("#b6c8ce")
const GOLD := Color("#f4ce8e")
const TEAL := Color("#8de6d7")
const RULE := Color(0.65, 0.79, 0.81, 0.27)
const QUALITY := {"auto": "Otomatik", "low": "Düşük", "medium": "Orta", "high": "Yüksek", "custom": "Özel"}
const CHECK := preload("res://assets/graphics_check.svg")

var _sans := _font(["Segoe UI", "Liberation Sans", "DejaVu Sans"], 600)
var _serif := _font(["Georgia", "Liberation Serif", "DejaVu Serif"], 400)
var _mono := _font(["Consolas", "Liberation Mono", "DejaVu Sans Mono"], 500)
var _modal: Control
var _card: PanelContainer
var _rows: VBoxContainer
var _responsive_rows: Array[BoxContainer] = []
var _row_labels: Array[Control] = []
var _option_rows: Array[Container] = []
var _focus_rows: Array = []
var _quality_grid: GridContainer
var _choice_buttons := {}
var _current_quality: Label
var _scale_value: Label
var _return_focus: Control
var _return_mouse := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Graphics.changed.connect(_refresh)
	_modal.resized.connect(_layout)
	_modal.hide()


func _build() -> void:
	_modal = Control.new()
	_modal.name = "GraphicsSettings"
	add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.02, 0.04, 0.38)
	_modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_card = PanelContainer.new()
	_card.name = "GraphicsCard"
	_card.theme = _button_theme()
	var frame := _style(Color(0.043, 0.09, 0.14, 0.98), RULE, 12, Vector2(24, 19))
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	frame.shadow_size = 22
	frame.shadow_offset = Vector2(0, 10)
	_card.add_theme_stylebox_override("panel", frame)
	_modal.add_child(_card)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_card.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	_label(header, "Grafik", 38, WHITE, _serif).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_current_quality = _label(header, "", 13, TEAL, _mono)
	_current_quality.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rule(body)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)

	_choice_row("preset", "Kalite", QUALITY)
	var resolution := _row("3D Çözünürlük")
	var minus := _button(resolution, "−", _nudge_scale.bind(-0.05))
	minus.tooltip_text = "3D çözünürlüğü %5 azalt"
	_scale_value = _label(resolution, "", 21, WHITE, _mono)
	_scale_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scale_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plus := _button(resolution, "+", _nudge_scale.bind(0.05))
	plus.tooltip_text = "3D çözünürlüğü %5 artır"
	_focus_rows.append([minus, plus])
	_choice_row("shadows", "Gölgeler", {"off": "Kapalı", "low": "Düşük", "high": "Yüksek"})
	_choice_row("atmosphere", "Atmosfer", {"simple": "Basit", "full": "Tam"})
	_choice_row("fps", "Kare Hızı", {30: "30", 60: "60", 0: "Sınırsız"})
	_choice_row("show_fps", "FPS Göstergesi", {false: "Kapalı", true: "Açık"})

	_rule(body)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	body.add_child(footer)
	var reset := _button(footer, "Varsayılana dön", Graphics.reset_defaults)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := _button(footer, "Geri dön", close)
	back.theme_type_variation = &"GraphicsPrimary"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_focus_rows.append([reset, back])
	_trap_focus()
	_layout()


func _row(caption: String, grid := false) -> Container:
	var row := BoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_rows.add_child(row)
	_responsive_rows.append(row)
	var label := _label(row, caption, 14, GOLD, _mono)
	_row_labels.append(label)
	var options: Container
	if grid:
		_quality_grid = GridContainer.new()
		_quality_grid.columns = QUALITY.size()
		_quality_grid.add_theme_constant_override("h_separation", 6)
		_quality_grid.add_theme_constant_override("v_separation", 6)
		options = _quality_grid
	else:
		options = HBoxContainer.new()
		options.add_theme_constant_override("separation", 6)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(options)
	_option_rows.append(options)
	return options


func _choice_row(key: String, caption: String, options: Dictionary) -> void:
	var container := _row(caption, key == "preset")
	var buttons: Array[Button] = []
	_choice_buttons[key] = {}
	for value: Variant in options:
		var button := _button(container, str(options[value]), _choose.bind(key, value))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_choice_buttons[key][value] = button
		buttons.append(button)
	_focus_rows.append(buttons)


func _label(parent: Control, caption: String, font_size: int, tint: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = RULE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(48, 48)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _trap_focus() -> void:
	var rows := _focus_rows.duplicate()
	if _quality_grid.columns < QUALITY.size():
		var first_row: Array = rows.pop_front()
		rows.push_front(first_row.slice(_quality_grid.columns))
		rows.push_front(first_row.slice(0, _quality_grid.columns))
	var all_buttons: Array[Button] = []
	for y in rows.size():
		var row: Array = rows[y]
		var above: Array = rows[posmod(y - 1, rows.size())]
		var below: Array = rows[(y + 1) % rows.size()]
		for x in row.size():
			var button: Button = row[x]
			button.focus_neighbor_left = button.get_path_to(row[posmod(x - 1, row.size())])
			button.focus_neighbor_right = button.get_path_to(row[(x + 1) % row.size()])
			button.focus_neighbor_top = button.get_path_to(above[mini(x, above.size() - 1)])
			button.focus_neighbor_bottom = button.get_path_to(below[mini(x, below.size() - 1)])
			all_buttons.append(button)
	for i in all_buttons.size():
		var button := all_buttons[i]
		button.focus_previous = button.get_path_to(all_buttons[posmod(i - 1, all_buttons.size())])
		button.focus_next = button.get_path_to(all_buttons[(i + 1) % all_buttons.size()])


func _layout() -> void:
	var available := _modal.size - Vector2(32, 32)
	if available.x < 1.0 or available.y < 1.0:
		return
	var width := minf(770.0, available.x)
	var narrow := width < 675.0
	var columns := 3 if width < 455.0 else QUALITY.size()
	if _quality_grid.columns != columns:
		_quality_grid.columns = columns
		_trap_focus()
	for i in _responsive_rows.size():
		_responsive_rows[i].vertical = narrow
		_row_labels[i].custom_minimum_size = Vector2(0, 24) if narrow else Vector2(166, 48)
		var micro := width < 570.0 and i == 0
		for option: Node in _option_rows[i].get_children():
			if option is Button:
				option.add_theme_font_size_override("font_size", 12 if micro else 15)
	var height := minf(705.0 if narrow else 518.0, available.y)
	_card.size = Vector2(width, height)
	_card.position = (_modal.size - _card.size) * 0.5


func show_panel() -> void:
	_return_focus = get_viewport().gui_get_focus_owner()
	_return_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_modal.show()
	_layout()
	_refresh()
	var selected: Button = _choice_buttons["preset"][Graphics.state.preset]
	selected.grab_focus()


func close() -> void:
	if not is_open():
		return
	_modal.hide()
	Input.mouse_mode = _return_mouse
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	_return_focus = null
	closed.emit()


func is_open() -> bool:
	return is_instance_valid(_modal) and _modal.visible


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"flight_pause"):
		get_viewport().set_input_as_handled()
		close()


func _nudge_scale(step: float) -> void:
	Graphics.set_value("scale", float(Graphics.state.scale) + step)


func _choose(key: String, value: Variant) -> void:
	Graphics.set_value(key, value)
	_refresh()


func _refresh() -> void:
	var settings: Dictionary = Graphics.state
	_current_quality.text = "Otomatik · %s" % QUALITY.get(Graphics.auto_tier, "") if settings.preset == "auto" else ""
	_scale_value.text = "%%%d" % roundi(float(settings.scale) * 100.0)
	for key: String in _choice_buttons:
		for value: Variant in _choice_buttons[key]:
			var selected: bool = settings[key] == value
			var control: Button = _choice_buttons[key][value]
			control.set_pressed_no_signal(selected)
			control.icon = CHECK if selected else null


func _button_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = _sans
	theme.default_font_size = 15
	theme.set_type_variation(&"GraphicsPrimary", &"Button")
	for type: StringName in [&"Button", &"GraphicsPrimary"]:
		var primary := type == &"GraphicsPrimary"
		var normal := GOLD if primary else Color("#11293b")
		var hover := Color("#ffe3ae") if primary else Color("#244458")
		var pressed := Color("#deb778") if primary else Color("#22505a")
		var border := GOLD if primary else RULE
		theme.set_stylebox(&"normal", type, _style(normal, border, 6, Vector2(10, 4)))
		theme.set_stylebox(&"hover", type, _style(hover, border, 6, Vector2(10, 4)))
		for state: StringName in [&"pressed", &"hover_pressed"]:
			theme.set_stylebox(state, type, _style(pressed, TEAL, 6, Vector2(10, 4)))
		var focus := _style(Color.TRANSPARENT, GOLD, 6, Vector2.ZERO)
		focus.set_border_width_all(2)
		theme.set_stylebox(&"focus", type, focus)
		for color: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
			theme.set_color(color, type, INK if primary else WHITE)
	return theme


static func _font(names: PackedStringArray, weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = names
	font.font_weight = weight
	return font


static func _style(fill: Color, border: Color, radius: int, margin: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin.x
	box.content_margin_right = margin.x
	box.content_margin_top = margin.y
	box.content_margin_bottom = margin.y
	return box
