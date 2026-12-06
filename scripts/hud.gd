extends CanvasLayer

signal start_requested(mode_name: String)
signal race_requested(course: int)
signal pause_requested
signal restart_requested
signal resume_requested
signal menu_requested
signal mute_requested
signal quit_requested
signal control_scheme_selected(scheme: String)
signal graphics_requested

const COURSE_NAMES := ["Kıyı Feneri", "Rüzgâr Geçidi", "Ay Arşivi"]
const COURSE_NOTES := [
	"Fener adaları arasında geniş geçitler.",
	"Dar geçitler ve hareketli türbülans.",
	"Yüksek harabeler, ustalık isteyen dönüşler.",
]
const INK := Color("#0c1926")
const WHITE := Color("#f5f2e9")
const MUTED := Color("#b6c8ce")
const GOLD := Color("#f4ce8e")
const TEAL := Color("#8de6d7")
const RED := Color("#ffa994")
const RULE := Color(0.65, 0.79, 0.81, 0.27)
const PLATE := Color(0.04, 0.09, 0.15, 0.83)
const GLYPHS := preload("res://assets/ui_glyphs.svg")

var _root: Control
var _title: Control
var _race_selector: Control
var _flight: Control
var _paused: Control
var _results: Control
var _controls: Control
var _controls_origin: Control
var _controls_return_focus: Control
var _control_prompt: Control
var _prompt_pc: Button
var _prompt_mobile: Button
var _scheme_pc: Button
var _scheme_mobile: Button
var _pc_footer: Control
var _touch_footer: Control
var _control_scheme := "pc"
var _sans: SystemFont
var _book: SystemFont
var _italic: SystemFont
var _mono: SystemFont
var _sound_buttons: Array[Button] = []
var _muted := false
var _endless := false
var _start_button: Button
var _resume_button: Button
var _pause_exit_button: Button
var _retry_button: Button
var _close_controls_button: Button
var _story_progress: Label
var _race_summary: Label
var _endless_record: Label
var _race_buttons: Array[Button] = []
var _race_times: Array[Label] = []
var _flight_tag: Label
var _flight_course: Label
var _flight_mark: Label
var _flight_segments: HBoxContainer
var _flight_extra: Label
var _clock_tag: Label
var _clock: Label
var _status_tag: Label
var _status_value: Label
var _speed: Label
var _altitude: Label
var _charge: Label
var _charge_bar: ProgressBar
var _charge_fill: StyleBoxFlat
var _ship_cells: Array[Label] = []
var _last_integrity := -1
var _guide: Guide
var _flash_label: Label
var _flash_tween: Tween
var _count_label: Label
var _count_value := 0
var _combo_label: Label
var _result_tag: Label
var _result_title: Label
var _result_subtitle: Label
var _result_captions: Array[Label] = []
var _result_values: Array[Label] = []


class Seal extends Control:
	func _draw() -> void:
		var p := size * 0.5
		var warm := Color("#f4ce8e")
		draw_arc(p, 13.0, -2.7, 1.1, 36, warm, 1.15, true)
		draw_arc(p, 13.0, 1.6, 2.7, 12, warm, 1.15, true)
		draw_line(p + Vector2(-8, 4), p + Vector2(7, 4), warm, 1.15, true)
		draw_line(p + Vector2(-5, 7), p + Vector2(3, 7), warm, 1.15, true)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(3, -11), p + Vector2(5, -5), p + Vector2(11, -3),
			p + Vector2(5, -1), p + Vector2(3, 5), p + Vector2(1, -1),
			p + Vector2(-5, -3), p + Vector2(1, -5)
		]), warm)


class Guide extends Control:
	var target := Vector2.ZERO
	var has_target := false
	var behind := false
	var distance := 0.0
	var target_name := ""
	var lettering: Font
	var _meter_plate := StyleBoxFlat.new()

	func _init() -> void:
		_meter_plate.bg_color = Color(0.03, 0.06, 0.10, 0.8)
		_meter_plate.set_corner_radius_all(4)

	func _draw() -> void:
		if not has_target:
			return
		var center := size * 0.5
		var limit := Rect2(Vector2(74.0, 104.0), size - Vector2(148.0, 218.0))
		var anchor := target
		var tint := Color("#f8d99a")
		if behind or not limit.has_point(target):
			var direction := center.direction_to(target)
			if behind:
				direction = -direction
			if direction.length_squared() < 0.01:
				direction = Vector2.DOWN
			var extent := limit.size * 0.5
			var edge := minf(
				extent.x / maxf(absf(direction.x), 0.001),
				extent.y / maxf(absf(direction.y), 0.001)
			)
			anchor = limit.get_center() + direction * edge
			var normal := direction.orthogonal()
			_marker_line(anchor - direction * 7 + normal * 8, anchor + direction * 7, tint)
			_marker_line(anchor + direction * 7, anchor - direction * 7 - normal * 8, tint)
		else:
			for quadrant in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var corner: Vector2 = anchor + quadrant * 21.0
				_marker_line(corner, corner - Vector2(quadrant.x * 8.0, 0.0), tint)
				_marker_line(corner, corner - Vector2(0.0, quadrant.y * 8.0), tint)
		if lettering:
			var meter := "%d m" % maxi(0, roundi(distance))
			if not target_name.is_empty():
				meter = "%s  ·  %s" % [target_name, meter]
			var width := lettering.get_string_size(meter, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var label_at := Vector2(clampf(anchor.x - width * 0.5, 16.0, maxf(16.0, size.x - width - 16.0)), anchor.y + 43.0)
			draw_style_box(_meter_plate, Rect2(label_at + Vector2(-8, -15), Vector2(width + 16, 22)))
			draw_string(lettering, label_at, meter, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tint)

	func _marker_line(a: Vector2, b: Vector2, tint: Color) -> void:
		draw_line(a, b, Color(0.04, 0.08, 0.11, 0.85), 5.0, true)
		draw_line(a, b, tint, 1.8, true)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sans = _system_font(["Segoe UI", "Liberation Sans", "DejaVu Sans"], 600)
	_book = _system_font(["Georgia", "Liberation Serif", "DejaVu Serif"], 400)
	_italic = _system_font(["Georgia", "Liberation Serif", "DejaVu Serif"], 400, true)
	_mono = _system_font(["Consolas", "Liberation Mono", "DejaVu Sans Mono"], 500)
	_root = Control.new()
	_root.name = "FlightInterface"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var interface_theme := Theme.new()
	interface_theme.default_font = _sans
	interface_theme.default_font_size = 17
	_root.theme = interface_theme
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title = _screen("Title")
	_race_selector = _screen("RaceSelector")
	_flight = _screen("Flight")
	_paused = _screen("Pause")
	_results = _screen("Results")
	_controls = _screen("Controls")
	_control_prompt = Control.new()
	_control_prompt.name = "ControlPrompt"
	_control_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_control_prompt)
	_control_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_control_prompt.hide()
	_build_title()
	_build_race_selector()
	_build_flight()
	_build_pause()
	_build_results()
	_build_controls()
	_build_control_prompt()
	set_muted(_muted)


func _input(event: InputEvent) -> void:
	if Graphics.panel_open:
		return
	if is_instance_valid(_control_prompt) and _control_prompt.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_controls) and _controls.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_controls()
	elif is_instance_valid(_race_selector) and _race_selector.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		menu_requested.emit()


func set_control_scheme(scheme: String) -> void:
	if scheme not in ["pc", "mobile"]:
		return
	_control_scheme = scheme
	_refresh_scheme_buttons()


func show_control_prompt() -> void:
	if not is_instance_valid(_control_prompt):
		return
	_control_prompt.show()
	if DisplayServer.is_touchscreen_available():
		_prompt_mobile.grab_focus()
	else:
		_prompt_pc.grab_focus()


func _choose_control_scheme(scheme: String) -> void:
	set_control_scheme(scheme)
	control_scheme_selected.emit(scheme)
	if _control_prompt.visible:
		_control_prompt.hide()
		_show(_title)
		_start_button.grab_focus()


func _refresh_scheme_buttons() -> void:
	if is_instance_valid(_scheme_pc):
		_scheme_pc.text = "BİLGİSAYAR  ✓" if _control_scheme == "pc" else "BİLGİSAYAR"
	if is_instance_valid(_scheme_mobile):
		_scheme_mobile.text = "DOKUNMATİK  ✓" if _control_scheme == "mobile" else "DOKUNMATİK"
	_refresh_title_hints()


func _refresh_title_hints() -> void:
	if is_instance_valid(_pc_footer):
		_pc_footer.visible = _control_scheme != "mobile"
	if is_instance_valid(_touch_footer):
		_touch_footer.visible = _control_scheme == "mobile"


func show_menu(data: Dictionary) -> void:
	var best := float(data.get("endless_best", -1.0))
	_story_progress.text = "Gök Adaları ve Külova  ·  21 görev"
	_endless_record.text = "Rekor  %s" % _format_distance(best) if best >= 0.0 else "Uçuşun sınırını sen belirle"
	var records: Array = data.get("race_records", [])
	var recorded := 0
	for time: float in records:
		recorded += int(time >= 0.0)
	_race_summary.text = "%d / %d rotada derece" % [recorded, COURSE_NAMES.size()] if recorded > 0 else "3 parkur  ·  2 rakip pilot"
	_show(_title)
	_start_button.grab_focus()


func show_race_selector(records: Array) -> void:
	for i in _race_times.size():
		var best := float(records[i]) if i < records.size() else -1.0
		_race_times[i].text = "EN İYİ  %s" % _format_time(best) if best >= 0.0 else "EN İYİ  —"
	_show(_race_selector)
	_race_buttons[0].grab_focus()


func hide_ui() -> void:
	_show(null)


func show_run(course: int, mode_name: String) -> void:
	_endless = mode_name == "endless"
	_show(_flight)
	_flight_course.text = "Bölge 1" if _endless else COURSE_NAMES[clampi(course, 0, COURSE_NAMES.size() - 1)]
	_flight_tag.text = "SONSUZ UÇUŞ" if _endless else "YARIŞ"
	_flight_segments.visible = not _endless
	_flight_extra.visible = _endless
	_clock_tag.text = "TOPLAM MESAFE" if _endless else "YARIŞ SÜRESİ"
	_clock.text = "0 m" if _endless else "00:00.00"
	_status_tag.text = "KESİNTİSİZ" if _endless else "YARIŞ SIRASI"
	_status_value.text = "—"
	_speed.text = "0"
	_charge.text = "%100"
	_charge_bar.value = 1.0
	_count_label.hide()
	_count_value = 0
	_combo_label.hide()
	_guide.has_target = false
	_guide.queue_redraw()
	_flash_label.hide()
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()


func show_pause(mode_name: String = "race") -> void:
	_show(_paused)
	_pause_exit_button.text = "Uçuşu bitir" if mode_name == "endless" else "Ana menü"
	_resume_button.grab_focus()


func show_results(result: Dictionary) -> void:
	_show(_results)
	var mode_name := String(result.get("mode_name", "race"))
	if mode_name == "endless":
		_show_endless_result(result)
		_retry_button.grab_focus()
		return
	_show_arcade_result(result)
	_retry_button.grab_focus()


func _show_arcade_result(result: Dictionary) -> void:
	var course := clampi(int(result.get("course", 0)), 0, COURSE_NAMES.size() - 1)
	var success := bool(result.get("success", false))
	var best := float(result.get("best", -1.0))
	var rank := int(result.get("rank", 0))
	_result_tag.text = _upper_tr(COURSE_NAMES[course])
	_result_tag.add_theme_color_override("font_color", GOLD if success else RED)
	_result_title.text = "Yarış tamamlandı" if success else "Yarış yarıda kaldı"
	if success:
		_result_subtitle.text = "%s madalya" % String(result.get("medal", ""))
		if bool(result.get("new_best", false)):
			_result_subtitle.text += "  ·  Yeni rota rekoru"
	else:
		_result_subtitle.text = String(result.get("reason", "Rotayı tekrar deneyebilirsin."))
	_result_captions[0].text = "YARIŞ SIRASI"
	_result_captions[1].text = "SÜRE"
	_result_captions[2].text = "EN İYİ SÜRE"
	_result_values[0].text = "%d / %d" % [rank, int(result.get("racers", 3))] if rank > 0 and success else "—"
	_result_values[1].text = _format_time(float(result.get("time", 0.0)))
	_result_values[2].text = _format_time(best) if best >= 0.0 else "—"


func _show_endless_result(result: Dictionary) -> void:
	var record := bool(result.get("new_best", false))
	_result_tag.text = "SONSUZ UÇUŞ"
	_result_tag.add_theme_color_override("font_color", GOLD)
	_result_title.text = "Yeni mesafe rekoru" if record else "Uçuş sona erdi"
	_result_subtitle.text = "Bölge %d  ·  %d kurtarma" % [
		maxi(1, int(result.get("sector", 1))), maxi(0, int(result.get("rescues", 0)))
	]
	_result_captions[0].text = "TOPLAM MESAFE"
	_result_captions[1].text = "EN UZUN SERİ"
	_result_captions[2].text = "KESİNTİSİZ REKOR"
	_result_values[0].text = _format_distance(float(result.get("distance", 0.0)))
	_result_values[1].text = _format_distance(float(result.get("streak_distance", 0.0)))
	var best := float(result.get("best_distance", -1.0))
	_result_values[2].text = _format_distance(best) if best >= 0.0 else "—"


func set_muted(value: bool) -> void:
	_muted = value
	for button in _sound_buttons:
		button.text = "SES KAPALI" if value else "SES AÇIK"
		button.tooltip_text = "Sesi aç" if value else "Sesi kapat"


func update_run(data: Dictionary) -> void:
	if not _flight.visible:
		return
	_update_flight_status(data)
	_speed.text = "%d" % maxi(0, roundi(float(data.get("speed", 0.0))))
	_altitude.text = "%d m" % maxi(0, roundi(float(data.get("altitude", 0.0))))
	var charge := clampf(float(data.get("charge", 0.0)), 0.0, 1.0)
	_charge.text = "%%%d" % roundi(charge * 100.0)
	_charge_bar.value = charge
	var charge_tint := GOLD if bool(data.get("boost_active", false)) else TEAL
	if _charge_fill.bg_color != charge_tint:
		_charge_fill.bg_color = charge_tint
	var integrity := clampi(int(data.get("integrity", 3)), 0, 3)
	if _last_integrity != integrity:
		_last_integrity = integrity
		for i in _ship_cells.size():
			var intact := i < integrity
			_ship_cells[i].text = "◆" if intact else "◇"
			var cell_color := RED if integrity == 1 else GOLD
			_ship_cells[i].add_theme_color_override("font_color", cell_color if intact else MUTED)
	var countdown := int(data.get("countdown", 0))
	if _count_value != countdown:
		_count_value = countdown
		_count_label.text = str(countdown)
		_count_label.visible = countdown > 0
	_guide.has_target = (bool(data.get("target_visible", false)) or bool(data.get("target_behind", false))) and countdown == 0
	_guide.target = data.get("target_screen", Vector2.ZERO)
	_guide.behind = bool(data.get("target_behind", false))
	_guide.distance = float(data.get("target_distance", 0.0))
	_guide.queue_redraw()
	var combo := int(data.get("combo", 0))
	_combo_label.visible = combo >= 3 and countdown == 0
	if _combo_label.visible:
		_combo_label.text = "%d GEÇİT SERİSİ" % combo


func _update_flight_status(data: Dictionary) -> void:
	if _endless:
		_clock.text = _format_distance(float(data.get("distance", 0.0)))
		_status_value.text = _format_distance(float(data.get("streak_distance", 0.0)))
		_flight_course.text = "Bölge %d" % maxi(1, int(data.get("sector", 1)))
		_flight_mark.text = "%d kristal  ·  %d kurtarma" % [
			int(data.get("spark_count", 0)), int(data.get("rescues", 0))
		]
		var best := float(data.get("best_distance", -1.0))
		_flight_extra.text = "KESİNTİSİZ REKOR  %s" % _format_distance(best) if best >= 0.0 else ""
		return
	_clock.text = _format_time(float(data.get("time", 0.0)))
	var rank := int(data.get("rank", 0))
	_status_value.text = "%d / %d" % [rank, int(data.get("racers", 3))] if rank > 0 else "—"
	var gate := int(data.get("gate", 0))
	var total := int(data.get("total", 0))
	if _flight_mark.text != "%d / %d" % [gate, total]:
		_update_segments(gate, total)


func flash(message: String, tint: Color) -> void:
	if not _flight.visible:
		return
	if is_instance_valid(_flash_tween):
		_flash_tween.kill()
	_flash_label.text = message
	_flash_label.add_theme_color_override("font_color", tint)
	_flash_label.modulate.a = 1.0
	_flash_label.show()
	_flash_tween = create_tween()
	_flash_tween.tween_interval(1.1)
	_flash_tween.tween_property(_flash_label, "modulate:a", 0.0, 0.4)
	_flash_tween.tween_callback(_flash_label.hide)


func _build_title() -> void:
	_gradient(_title, Vector2(0, 0.5), Vector2(1, 0.5),
		PackedFloat32Array([0.0, 0.31, 0.67, 1.0]),
		PackedColorArray([Color(0.02, 0.05, 0.09, 0.94), Color(0.03, 0.07, 0.11, 0.70),
			Color(0.04, 0.08, 0.13, 0.05), Color(0.03, 0.06, 0.11, 0.0)]))
	_gradient(_title, Vector2(0.5, 0), Vector2(0.5, 1),
		PackedFloat32Array([0.0, 0.16, 0.48, 1.0]),
		PackedColorArray([Color(0.02, 0.05, 0.09, 0.67), Color(0.02, 0.05, 0.09, 0.0),
			Color(0.02, 0.05, 0.09, 0.0), Color(0.02, 0.05, 0.09, 0.98)]))

	var brand := _hbox(_title, 12)
	_place(brand, 0, 0, 0, 0, 53, 34, 430, 69)
	var seal := Seal.new()
	seal.custom_minimum_size = Vector2(30, 32)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(seal)
	_label(brand, "GÖKYÜZÜ POSTASI", 14, GOLD, _mono)
	var header := _hbox(_title, 10)
	header.alignment = BoxContainer.ALIGNMENT_END
	_place(header, 1, 0, 1, 0, -520, 31, -53, 74)
	_button(header, "GRAFİK", graphics_requested.emit, false, Vector2(105, 42), true)
	_button(header, "KONTROLLER", _open_controls.bind(_title), false, Vector2(135, 42), true)
	_sound_buttons.append(_button(header, "", mute_requested.emit, false, Vector2(113, 42), true))
	_button(header, "Çıkış", quit_requested.emit, false, Vector2(73, 42))

	var hero := _vbox(_title, 12)
	_place(hero, 0, 0, 0, 0, 54, 143, 660, 390)
	var heading := _hbox(hero, 9)
	_label(heading, "Mavi", 118, WHITE, _book)
	_label(heading, "Saat", 118, GOLD, _italic)
	_label(hero, "Alacakaranlıkta yüzen adaların üzerinden uç.", 23, WHITE, _sans)

	var deck := _vbox(_title, 12)
	_place(deck, 0, 1, 1, 1, 54, -250, -54, -55)
	_label(deck, "UÇUŞ MODU", 12, GOLD, _mono)
	var modes := _hbox(deck, 14)
	var story := _mode_card(modes, "Hikâye", "story", 0, GOLD)
	_start_button = story.button
	_story_progress = story.detail
	var race := _mode_card(modes, "Botlarla Yarış", "race", 1, Color("#f0ab91"))
	_race_summary = race.detail
	var endless := _mode_card(modes, "Sonsuz Uçuş", "endless", 2, TEAL)
	_endless_record = endless.detail

	var footer := _hbox(_title, 10)
	_place(footer, 0, 1, 0, 1, 54, -48, 850, -18)
	_pc_footer = _hbox(footer, 10)
	_keyboard(_pc_footer, "WASD")
	_label(_pc_footer, "Yön", 14, MUTED, _sans)
	_gap(_pc_footer, 4, true)
	_keyboard(_pc_footer, "SPACE")
	_label(_pc_footer, "İtki", 14, MUTED, _sans)
	_gap(_pc_footer, 4, true)
	_keyboard(_pc_footer, "SHIFT")
	_label(_pc_footer, "Fren", 14, MUTED, _sans)
	_touch_footer = _hbox(footer, 9)
	_label(_touch_footer, "DOKUNMATİK", 13, GOLD, _mono)
	_label(_touch_footer, "Sol joystick yön verir  ·  sağdaki düğmeler eylemleri yönetir", 14, MUTED, _sans)
	_refresh_title_hints()


func _mode_card(parent: Control, caption: String, mode: String, glyph: int, accent: Color) -> Dictionary:
	var button := _button(parent, caption, start_requested.emit.bind(mode), false, Vector2(0, 150))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var fill := Color("#132433") if state == "normal" else Color("#213c4d")
		if mode == "story":
			fill = Color("#2f302e") if state == "normal" else Color("#494136")
		var border := Color(accent, 0.40) if state == "normal" else accent
		var card := _style(fill, border, 10)
		card.border_width_top = 3
		button.add_theme_stylebox_override(state, card)
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	var content := _vbox(button, 3)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(content, 0, 0, 1, 1, 18, 11, -18, -14)
	var row := _hbox(content, 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := TextureRect.new()
	mark.texture = glyph_texture(glyph)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(39, 39)
	mark.modulate = accent
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_label(row, "→", 22, accent, _mono)
	_label(content, caption, 31, WHITE, _book)
	var detail := _label(content, "", 15, MUTED, _sans)
	return {"button": button, "detail": detail}


static func glyph_texture(index: int) -> AtlasTexture:
	var glyph := AtlasTexture.new()
	glyph.atlas = GLYPHS
	glyph.region = Rect2(index * 48, 0, 48, 48)
	return glyph


func _build_race_selector() -> void:
	var content := _dialog(_race_selector, 720)
	_center(_label(content, "BOTLARLA YARIŞ", 13, GOLD, _mono))
	_center(_label(content, "Rotanı seç", 43, WHITE, _book))
	_line(content, 0)
	var difficulty := ["BAŞLANGIÇ", "ORTA", "İLERİ"]
	var tints := [TEAL, GOLD, RED]
	for i in COURSE_NAMES.size():
		var route := _plate(content, Color("#152a39"), RULE, 8, Vector2(14, 10))
		var row := _hbox(route, 14)
		var main_route := _vbox(row, 2)
		main_route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(main_route, difficulty[i], 11, tints[i], _mono)
		_label(main_route, COURSE_NAMES[i], 22, WHITE, _book)
		_label(main_route, COURSE_NOTES[i], 14, MUTED, _sans)
		var action := _vbox(row, 3)
		action.custom_minimum_size.x = 167.0
		_race_times.append(_label(action, "", 12, GOLD, _mono))
		_center(_race_times.back())
		var button := _button(action, "Yarışa başla  →", race_requested.emit.bind(i), false, Vector2(0, 38))
		button.tooltip_text = COURSE_NAMES[i]
		_race_buttons.append(button)
	_button(content, "Ana menü", menu_requested.emit, false, Vector2(0, 45))


func _build_flight() -> void:
	_gradient(_flight, Vector2(0.5, 0), Vector2(0.5, 1),
		PackedFloat32Array([0.0, 0.17, 0.75, 1.0]),
		PackedColorArray([Color(0.015, 0.035, 0.07, 0.52), Color(0.02, 0.04, 0.08, 0.0),
			Color(0.02, 0.04, 0.08, 0.0), Color(0.015, 0.035, 0.07, 0.56)]))
	_guide = Guide.new()
	_flight.add_child(_guide)
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guide.lettering = _mono

	var route_panel := _plate(_flight, PLATE, RULE, 9, Vector2(14, 10))
	_place(route_panel, 0, 0, 0, 0, 26, 19, 329, 110)
	var route := _vbox(route_panel, 3)
	_flight_tag = _label(route, "", 12, GOLD, _mono)
	_flight_course = _label(route, "Kıyı Feneri", 25, WHITE, _book)
	var route_state := _hbox(route, 9)
	_flight_segments = _hbox(route_state, 4)
	_flight_segments.custom_minimum_size.x = 120.0
	_flight_mark = _label(route_state, "", 13, MUTED, _mono)
	_update_segments(0, 0)
	_flight_extra = _label(route, "", 11, TEAL, _mono)

	var clock_panel := _plate(_flight, Color(0.035, 0.075, 0.12, 0.79), RULE, 7, Vector2(10, 6))
	_place(clock_panel, 0.5, 0, 0.5, 0, -93, 19, 93, 93)
	var clock_stack := _vbox(clock_panel, 0)
	_clock_tag = _label(clock_stack, "", 12, GOLD, _mono)
	_center(_clock_tag)
	_clock = _label(clock_stack, "00:00.00", 29, WHITE, _mono)
	_center(_clock)
	var status_panel := _plate(_flight, Color(0.035, 0.075, 0.12, 0.79), RULE, 7, Vector2(10, 6))
	_place(status_panel, 0.5, 0, 0.5, 0, 105, 19, 247, 93)
	var status_stack := _vbox(status_panel, 0)
	_status_tag = _label(status_stack, "", 12, GOLD, _mono)
	_center(_status_tag)
	_status_value = _label(status_stack, "—", 23, WHITE, _mono)
	_center(_status_value)
	_combo_label = _label(_flight, "", 12, TEAL, _mono)
	_place(_combo_label, 0.5, 0, 0.5, 0, -106, 99, 106, 123)
	_center(_combo_label)

	var flight_header := _hbox(_flight, 14)
	flight_header.alignment = BoxContainer.ALIGNMENT_END
	_place(flight_header, 1, 0, 1, 0, -313, 23, -31, 73)
	var ship_state := _vbox(flight_header, 0)
	ship_state.alignment = BoxContainer.ALIGNMENT_CENTER
	_label(ship_state, "GÖVDE", 12, GOLD, _mono)
	var cells := _hbox(ship_state, 4)
	for i in 3:
		_ship_cells.append(_label(cells, "◆", 16, GOLD, _sans))
	_gap(flight_header, 5, true)
	var pause_button := _button(flight_header, "Ⅱ  DURAKLAT", pause_requested.emit, false, Vector2(127, 46), true)
	pause_button.focus_mode = Control.FOCUS_NONE

	var instruments := _plate(_flight, PLATE, RULE, 9, Vector2(13, 8))
	_place(instruments, 0, 1, 0, 1, 26, -111, 258, -25)
	var instrument_row := _hbox(instruments, 24)
	var speed_panel := _vbox(instrument_row, 1)
	speed_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(speed_panel, "HIZ  M/S", 12, TEAL, _mono)
	_speed = _label(speed_panel, "0", 33, WHITE, _mono)
	var altitude_panel := _vbox(instrument_row, 1)
	altitude_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(altitude_panel, "İRTİFA", 12, TEAL, _mono)
	_altitude = _label(altitude_panel, "0 m", 29, WHITE, _mono)

	var power_plate := _plate(_flight, PLATE, RULE, 9, Vector2(12, 11))
	_place(power_plate, 1, 1, 1, 1, -274, -93, -26, -25)
	var power := _vbox(power_plate, 6)
	var power_row := _hbox(power, 6)
	_label(power_row, "İTKİ REZERVİ", 13, GOLD, _mono).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_charge = _label(power_row, "%100", 14, WHITE, _mono)
	_charge_bar = ProgressBar.new()
	_charge_bar.max_value = 1.0
	_charge_bar.step = 0.001
	_charge_bar.value = 1.0
	_charge_bar.show_percentage = false
	_charge_bar.custom_minimum_size.y = 8.0
	_charge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charge_bar.add_theme_stylebox_override("background", _style(Color(0.02, 0.05, 0.1, 0.86), RULE, 3))
	_charge_fill = _style(TEAL, Color.TRANSPARENT, 3)
	_charge_bar.add_theme_stylebox_override("fill", _charge_fill)
	power.add_child(_charge_bar)

	_flash_label = _label(_flight, "", 22, WHITE, _sans)
	_place(_flash_label, 0.5, 0, 0.5, 0, -275, 132, 275, 170)
	_center(_flash_label)
	_count_label = _label(_flight, "", 116, GOLD, _book)
	_place(_count_label, 0.5, 0.5, 0.5, 0.5, -140, -135, 140, 94)
	_center(_count_label)


func _build_pause() -> void:
	var content := _dialog(_paused, 470)
	_center(_label(content, "MAVİ SAAT", 13, GOLD, _mono))
	_center(_label(content, "Uçuş duraklatıldı", 42, WHITE, _book))
	_line(content, 0)
	_gap(content, 3)
	_resume_button = _button(content, "UÇUŞA DÖN", resume_requested.emit, true, Vector2(0, 53))
	_button(content, "Rotayı yeniden uç", restart_requested.emit, false, Vector2(0, 47))
	var tools_row := _hbox(content, 10)
	_button(tools_row, "Kontroller", _open_controls.bind(_paused), false, Vector2(0, 44)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(tools_row, "Grafik", graphics_requested.emit, false, Vector2(0, 48)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sound := _button(tools_row, "", mute_requested.emit, false, Vector2(0, 44), true)
	sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_buttons.append(sound)
	_pause_exit_button = _button(content, "Ana menü", menu_requested.emit, false, Vector2(0, 47))


func _build_results() -> void:
	var content := _dialog(_results, 694)
	_result_tag = _label(content, "", 13, GOLD, _mono)
	_center(_result_tag)
	_result_title = _label(content, "", 43, WHITE, _book)
	_result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_center(_result_title)
	_result_subtitle = _label(content, "", 17, MUTED, _sans)
	_result_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_subtitle.add_theme_constant_override("line_spacing", 4)
	_center(_result_subtitle)
	_gap(content, 7)
	_line(content, 0)
	var stats := _hbox(content, 12)
	for i in 3:
		_stat(stats)
	_line(content, 0)
	_gap(content, 6)
	var actions := _hbox(content, 10)
	_retry_button = _button(actions, "YENİDEN UÇ", restart_requested.emit, true, Vector2(0, 54))
	_retry_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var menu_button := _button(actions, "Ana menü", menu_requested.emit, false, Vector2(0, 54))
	menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _build_controls() -> void:
	var content := _dialog(_controls, 900)
	_center(_label(content, "UÇUŞ REHBERİ", 13, GOLD, _mono))
	_center(_label(content, "Kontroller", 44, WHITE, _book))
	_line(content, 0)
	var columns := _hbox(content, 18)
	var arcade := _control_column(columns, "YARIŞ VE SONSUZ UÇUŞ")
	_control_row(arcade, "WASD / OKLAR", "Yön ve irtifa")
	_control_row(arcade, "SPACE", "İtki")
	_control_row(arcade, "SHIFT", "Fren")
	_control_row(arcade, "R", "Rotayı yeniden uç")
	_control_row(arcade, "ESC", "Duraklat")
	var story := _control_column(columns, "HİKÂYE")
	_control_row(story, "TAB", "Şirket telefonu")
	_control_row(story, "E / F", "Etkileşim / görev")
	_control_row(story, "R / C / Z", "Helikopter irtifa ve sabitleme")
	_control_row(story, "TEKERLEK / X", "Gaz / jet hava freni")
	_control_row(story, "G / H", "Saha aleti / erzak")
	_line(content, 0)
	var scheme_row := _hbox(content, 10)
	_label(scheme_row, "KONTROL TÜRÜ", 12, GOLD, _mono).custom_minimum_size.x = 118
	_scheme_pc = _button(scheme_row, "BİLGİSAYAR", _choose_control_scheme.bind("pc"), false, Vector2(0, 42))
	_scheme_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scheme_mobile = _button(scheme_row, "DOKUNMATİK", _choose_control_scheme.bind("mobile"), false, Vector2(0, 42))
	_scheme_mobile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_scheme_buttons()
	_center(_label(content, "Dokunmatik düzende sol joystick yönü, sağdaki düğmeler eylemleri yönetir.", 14, MUTED, _mono))
	_center(_label(content, "F11  Tam ekran     ·     M  Sesi aç / kapat", 14, MUTED, _mono))
	_gap(content, 6)
	_close_controls_button = _button(content, "GERİ DÖN", _close_controls, true, Vector2(0, 50))


func _build_control_prompt() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.028, 0.052, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_control_prompt.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_control_prompt.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := _plate(center, Color(0.043, 0.09, 0.14, 0.98), RULE, 12, Vector2(36, 30))
	card.custom_minimum_size.x = 680
	var outline := card.get_theme_stylebox("panel") as StyleBoxFlat
	outline.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	outline.shadow_size = 22
	outline.shadow_offset = Vector2(0, 10)
	var body := _vbox(card, 13)
	_center(_label(body, "GÖKYÜZÜ POSTASI", 13, GOLD, _mono))
	_center(_label(body, "Nasıl oynamak istersin?", 44, WHITE, _book))
	var intro := _label(body, "Bu seçimi oyunun başında bir kez yaparsın. Daha sonra Kontroller ekranından dilediğin an değiştirebilirsin.", 16, MUTED, _sans)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line(body, 0)
	var choices := _hbox(body, 14)
	var pc_column := _vbox(choices, 5)
	pc_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(pc_column, "KLAVYE + FARE", 11, TEAL, _mono)
	_prompt_pc = _button(pc_column, "Bilgisayar", _choose_control_scheme.bind("pc"), false, Vector2(0, 74))
	_center(_label(pc_column, "WASD · Space · Shift · Esc", 13, MUTED, _mono))
	var mobile_column := _vbox(choices, 5)
	mobile_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(mobile_column, "DOKUNMATİK EKRAN", 11, GOLD, _mono)
	_prompt_mobile = _button(mobile_column, "Dokunmatik", _choose_control_scheme.bind("mobile"), true, Vector2(0, 74))
	_center(_label(mobile_column, "Sol joystick · sağ eylem düğmeleri", 13, MUTED, _mono))
	_center(_label(body, "Mobil cihazda dokunmatik, bilgisayarda klavye seçeneğini öneririz.", 14, MUTED, _sans))


func _show(screen: Control) -> void:
	for view in [_title, _race_selector, _flight, _paused, _results, _controls]:
		view.visible = view == screen


func _screen(screen_name: String) -> Control:
	var control := Control.new()
	control.name = screen_name
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.hide()
	return control


func _open_controls(origin: Control) -> void:
	_controls_origin = origin
	_controls_return_focus = get_viewport().gui_get_focus_owner()
	_show(_controls)
	_close_controls_button.grab_focus()


func _close_controls() -> void:
	_show(_controls_origin)
	if is_instance_valid(_controls_return_focus) and _controls_return_focus.is_visible_in_tree():
		_controls_return_focus.grab_focus()
	elif _controls_origin == _title:
		_start_button.grab_focus()
	else:
		_resume_button.grab_focus()


func _update_segments(gate: int, total: int) -> void:
	_flight_mark.text = "%d / %d" % [gate, total]
	if _flight_segments.get_child_count() != total:
		for child in _flight_segments.get_children():
			_flight_segments.remove_child(child)
			child.queue_free()
		for i in maxi(0, total):
			var segment := ColorRect.new()
			segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
			segment.custom_minimum_size = Vector2(6, 3)
			segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			segment.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_flight_segments.add_child(segment)
	for i in _flight_segments.get_child_count():
		var segment := _flight_segments.get_child(i) as ColorRect
		segment.color = GOLD if i < gate else RULE


func _dialog(parent: Control, width: int) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.018, 0.043, 0.082, 0.60)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := _plate(center, Color(0.043, 0.09, 0.14, 0.97), RULE, 10, Vector2(29, 25))
	card.custom_minimum_size.x = width
	var outline := card.get_theme_stylebox("panel") as StyleBoxFlat
	outline.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	outline.shadow_size = 18
	outline.shadow_offset = Vector2(0, 9)
	return _vbox(card, 11)


func _stat(parent: HBoxContainer) -> void:
	var column := _vbox(parent, 4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _label(column, "", 12, MUTED, _mono)
	_center(title)
	_result_captions.append(title)
	var value := _label(column, "—", 26, WHITE, _mono)
	_center(value)
	_result_values.append(value)


func _control_row(parent: Control, key: String, title: String) -> void:
	var row := _hbox(parent, 12)
	_keyboard(row, key, 120)
	_label(row, title, 15, WHITE, _sans)


func _control_column(parent: Control, heading: String) -> VBoxContainer:
	var plate := _plate(parent, Color("#142938"), RULE, 8, Vector2(14, 12))
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack := _vbox(plate, 9)
	_label(stack, heading, 13, TEAL, _mono)
	return stack


func _keyboard(parent: Control, key: String, min_width: int = 0) -> void:
	var chip := _plate(parent, PLATE, RULE, 4, Vector2(8, 3))
	chip.custom_minimum_size.x = min_width
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_center(_label(chip, key, 13, GOLD, _mono))


func _button(parent: Control, caption: String, action: Callable, primary: bool,
		min_size: Vector2, compact: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = min_size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", _mono if compact else _sans)
	button.add_theme_font_size_override("font_size", 13 if compact else 16)
	var base := GOLD if primary else PLATE
	var hover := Color("#ffe1a9") if primary else Color("#213544")
	var active := Color("#dab477") if primary else Color("#2b3d44")
	var rim := GOLD if primary else RULE
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var fill := base
		var border := rim
		if state == "hover":
			fill = hover
		elif state in ["pressed", "hover_pressed"]:
			fill = active
			border = GOLD
		button.add_theme_stylebox_override(state, _style(fill, border, 6, Vector2(12, 5)))
	var focus := _style(Color.TRANSPARENT, Color("#f8d99a"), 7)
	focus.set_border_width_all(2)
	focus.expand_margin_left = 2
	focus.expand_margin_right = 2
	focus.expand_margin_top = 2
	focus.expand_margin_bottom = 2
	button.add_theme_stylebox_override("focus", focus)
	var text_tint := INK if primary else WHITE
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, text_tint)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _gradient(parent: Control, from: Vector2, to: Vector2, stops: PackedFloat32Array,
		colors: PackedColorArray) -> void:
	var ramp := Gradient.new()
	ramp.offsets = stops
	ramp.colors = colors
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.height = 32
	texture.gradient = ramp
	texture.fill_from = from
	texture.fill_to = to
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _line(parent: Control, width: int) -> void:
	var line := ColorRect.new()
	line.color = RULE
	line.custom_minimum_size = Vector2(width, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _gap(parent: Control, extent: float, horizontal: bool = false) -> void:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(extent, 0) if horizontal else Vector2(0, extent)
	parent.add_child(gap)


static func _style(fill: Color, border: Color, radius: int, pad := Vector2.ZERO) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0.0 else 0)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	return box


static func _plate(parent: Control, fill: Color, border: Color, radius: int, pad: Vector2) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", _style(fill, border, radius, pad))
	parent.add_child(plate)
	return plate


static func _label(parent: Control, caption: String, point_size: int, tint: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_shadow_color", Color(0.015, 0.035, 0.075, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label


static func _center(label: Label) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _vbox(parent: Control, spacing: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", spacing)
	parent.add_child(box)
	return box


static func _hbox(parent: Control, spacing: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", spacing)
	parent.add_child(box)
	return box


static func _place(control: Control, left: float, top: float, right: float, bottom: float,
		x1: float, y1: float, x2: float, y2: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = x1
	control.offset_top = y1
	control.offset_right = x2
	control.offset_bottom = y2


static func _system_font(names: PackedStringArray, weight: int, italic := false) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = names
	font.font_weight = weight
	font.font_italic = italic
	return font


func _format_time(seconds: float) -> String:
	var centiseconds := maxi(0, int(floor(seconds * 100.0)))
	@warning_ignore("integer_division")
	var minutes := centiseconds / 6000
	@warning_ignore("integer_division")
	var whole_seconds := (centiseconds / 100) % 60
	return "%02d:%02d.%02d" % [minutes, whole_seconds, centiseconds % 100]


static func _format_distance(meters: float) -> String:
	if meters >= 1000.0:
		return ("%.2f km" % (meters / 1000.0)).replace(".", ",")
	return "%d m" % maxi(0, roundi(meters))


static func _upper_tr(value: String) -> String:
	return value.replace("i", "İ").to_upper()
