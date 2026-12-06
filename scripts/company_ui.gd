extends CanvasLayer

signal phone_requested
signal pause_requested
signal close_requested
signal menu_requested
signal resume_requested
signal mission_requested(id: String)
signal aircraft_buy_requested(id: String)
signal aircraft_equip_requested(id: String)
signal upgrade_requested(id: String)
signal decision_requested(choice: int)
signal abandon_requested
signal nav_requested(id: String)
signal location_action_requested(index: int)
signal item_equip_requested(id: String)
signal item_use_requested(id: String)
signal item_buy_requested(id: String)
signal control_scheme_selected(scheme: String)
signal graphics_requested
signal controls_requested

const FlightStyle := preload("res://scripts/hud.gd")
const INK := FlightStyle.INK
const WHITE := FlightStyle.WHITE
const MUTED := FlightStyle.MUTED
const GOLD := FlightStyle.GOLD
const TEAL := FlightStyle.TEAL
const RED := FlightStyle.RED
const RULE := FlightStyle.RULE
const PLATE := Color("#112333")
const DEVICE := Color("#0b1826")
const TABS := {
	"messages": "Mesajlar",
	"company": "Şirket",
	"inventory": "Çanta",
	"hangar": "Hangar",
	"map": "Harita",
	"guide": "Rehber",
}
const PHONE_ICONS := {"messages": 0, "company": 3, "inventory": 5, "hangar": 4, "map": 6, "guide": 7}
const INVENTORY_FILTERS := {
	"Tümü": [],
	"Ekipman": ["weapon", "melee", "shield", "armor"],
	"İkmal": ["ammo", "consumable"],
	"Saha aleti": ["gadget"],
}
const ITEM_KINDS := {
	"weapon": "ATEŞLİ SİLAH",
	"melee": "YAKIN DÖVÜŞ",
	"shield": "KALKAN",
	"armor": "ZIRH",
	"consumable": "YİYECEK",
	"gadget": "SAHA ALETİ",
	"ammo": "MÜHİMMAT",
}
const VEHICLE_TYPES := {"plane": "UÇAK", "heli": "HELİKOPTER", "jet": "JET"}
const TOUCH_WALK_HINT := "JOYSTICK Yürü  ·  EKRANI SÜRÜKLE Kamera"
const TOUCH_FOOT_EQUIPMENT_HINT := "SALDIR  ·  SAVUN  ·  ALET  ·  ERZAK"
const TOUCH_FLIGHT_HINTS := {
	"plane": "JOYSTICK Yön  ·  İTKİ  ·  FREN  ·  GAZ +/−  ·  İN  ·  GÖREV",
	"heli": "JOYSTICK Yön  ·  YUKARI / AŞAĞI  ·  HOVER  ·  FREN  ·  İN  ·  GÖREV",
	"jet": "JOYSTICK Yön  ·  İTKİ  ·  FREN  ·  HAVA FRENİ  ·  İN  ·  GÖREV",
}
const TOUCH_FLIGHT_AUX_HINTS := {
	"plane": "GAZ + / − düğmeleriyle ayarlanır",
	"heli": "HOVER asılı kalmayı sabitler",
	"jet": "HAVA FRENİ hızı keser",
}

var _root: Control
var _status: Control
var _phone: Control
var _pause: Control
var _dialog: Control
var _location: Control
var _result: Control
var _sans: SystemFont
var _serif: SystemFont
var _mono: SystemFont
var _button_theme: Theme
var _guide: FlightStyle.Guide
var _district: Label
var _floor_tag: Label
var _task: Label
var _task_detail: Label
var _task_progress: ProgressBar
var _prompt: Label
var _reticle: Label
var _flight_stats: PanelContainer
var _vehicle_tag: Label
var _vehicle_detail: Label
var _speed: Label
var _altitude: Label
var _water: Label
var _charge: ProgressBar
var _charge_label: Label
var _range_meter: ProgressBar
var _range_label: Label
var _range_fill: StyleBoxFlat
var _air_hints: Label
var _walk_hints: Label
var _aux_hints: Label
var _vitals: PanelContainer
var _health_label: Label
var _health_meter: ProgressBar
var _stamina_label: Label
var _stamina_meter: ProgressBar
var _carried_weapon: Label
var _carried_gadget: Label
var _ammo: Label
var _guarding: Label
var _encounter: PanelContainer
var _encounter_status: Label
var _phone_button: Button
var _toast: PanelContainer
var _toast_text: Label
var _toast_tween: Tween
var _phone_data: Dictionary = {}
var _tab := "messages"
var _message := ""
var _unread := 0
var _airborne := false
var _phone_title: Label
var _phone_balance: Label
var _phone_close: Button
var _phone_tip: Label
var _inventory_filter := "Tümü"
var _archive_open := false
var _inventory_filter_button: Button
var _heading_tape: HeadingTape
var _tabs: Dictionary = {}
var _phone_scroll: ScrollContainer
var _page: VBoxContainer
var _dialog_name: Label
var _dialog_title: Label
var _dialog_body: Label
var _dialog_close: Button
var _location_building: Label
var _location_title: Label
var _location_body: Label
var _location_actions: VBoxContainer
var _location_close: Button
var _floor_veil: ColorRect
var _pause_resume: Button
var _pause_pc: Button
var _pause_mobile: Button
var _control_scheme := "pc"
var _result_status: Label
var _result_title: Label
var _result_body: Label
var _result_reward: Label
var _result_choices: Array[Button] = []
var _result_details: Array[Label] = []
var _result_close: Button


class HeadingTape extends Control:
	var heading := -1
	var font: Font

	func update_heading(degrees: float) -> void:
		var next := posmod(roundi(degrees), 360)
		if next == heading:
			return
		heading = next
		queue_redraw()

	func _draw() -> void:
		if heading < 0 or font == null:
			return
		var center := size.x * 0.5
		var first := floori((heading - 46) / 10.0) * 10
		for step in range(first, heading + 47, 10):
			var x := center + (step - heading) * 3.0
			if x < 8.0 or x > size.x - 8.0:
				continue
			var compass := posmod(step, 360)
			var major := compass % 30 == 0
			var tint := Color(0.79, 0.88, 0.88, clampf((center - absf(x - center)) / 45.0, 0.0, 0.9))
			draw_line(Vector2(x, 5), Vector2(x, 12 if major else 9), tint, 1.0)
			if major:
				var cardinal := {0: "K", 90: "D", 180: "G", 270: "B"}
				var label := String(cardinal.get(compass, "%03d" % compass))
				var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				draw_string(font, Vector2(x - width * 0.5, 28), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
		var pointer := PackedVector2Array([Vector2(center - 5, 38), Vector2(center + 5, 38), Vector2(center, 32)])
		draw_colored_polygon(pointer, GOLD)
		draw_string(font, Vector2(center - 15, 52), "%03d°" % heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)


class AirChart extends Control:
	signal point_selected(id: String)

	var places: Dictionary = {}
	var aircraft := Vector3.ZERO
	var active := ""
	var area := Rect2()
	var font: Font
	var _points: Dictionary = {}

	func _draw() -> void:
		var bounds := Rect2(Vector2.ZERO, size)
		draw_rect(bounds, Color("#0b1929"))
		for step in range(1, 8):
			var x := size.x * step / 8.0
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#1a3445"), 1.0)
		for step in range(1, 5):
			var y := size.y * step / 5.0
			draw_line(Vector2(0, y), Vector2(size.x, y), Color("#1a3445"), 1.0)
		draw_rect(bounds.grow(-0.5), FlightStyle.RULE, false, 1.0)
		var local := Vector2(aircraft.x, aircraft.z)
		var low := local.min(area.position) if area.has_area() else local
		var high := local.max(area.end) if area.has_area() else local
		for value in places.values():
			var position_3d: Vector3 = value.get("position", Vector3.ZERO)
			var position_2d := Vector2(position_3d.x, position_3d.z)
			low = low.min(position_2d)
			high = high.max(position_2d)
		var span := (high - low).max(Vector2(40.0, 40.0))
		var padding := Vector2(37.0, 30.0)
		var scale_factor := minf((size.x - padding.x * 2.0) / span.x, (size.y - padding.y * 2.0) / span.y)
		var map_origin := size * 0.5 - (high + low) * 0.5 * scale_factor
		var player := map_origin + local * scale_factor
		_points.clear()
		for key in places:
			var place: Dictionary = places[key]
			var position_3d: Vector3 = place.get("position", Vector3.ZERO)
			var marker := map_origin + Vector2(position_3d.x, position_3d.z) * scale_factor
			_points[key] = marker
			var is_active := String(key) == active
			var radius := clampf(float(place.get("radius", 10.0)) * scale_factor, 6.0, 26.0)
			draw_circle(marker, radius, Color(0.20, 0.46, 0.48, 0.27))
			draw_arc(marker, radius, 0.0, TAU, 28, Color("#355f67"), 1.0, true)
			if is_active:
				draw_dashed_line(player, marker, FlightStyle.GOLD, 1.5, 7.0, true, true)
			var tint := FlightStyle.GOLD if is_active else Color("#a6c6cf")
			if bool(place.get("land", false)):
				draw_rect(Rect2(marker - Vector2(4, 4), Vector2(8, 8)), tint)
			else:
				draw_circle(marker, 3.0, tint, true, -1.0, true)
			if is_active and font:
				var caption := String(place.get("name", key))
				var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				draw_string(font, Vector2(clampf(marker.x - width * 0.5, 8.0, size.x - width - 8.0), marker.y - 11.0),
					caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FlightStyle.GOLD)
		draw_circle(player, 8.0, Color(0.08, 0.16, 0.22, 0.94), true, -1.0, true)
		draw_arc(player, 8.0, 0.0, TAU, 24, FlightStyle.TEAL, 1.0, true)
		draw_circle(player, 3.8, FlightStyle.TEAL, true, -1.0, true)
		if font:
			draw_string(font, Vector2(12, 20), "↑ K", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FlightStyle.MUTED)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var nearest := ""
			var distance := 16.0
			for key in _points:
				var point: Vector2 = _points[key]
				var next_distance := point.distance_to(event.position)
				if next_distance < distance:
					distance = next_distance
					nearest = String(key)
			if not nearest.is_empty():
				point_selected.emit(nearest)
				accept_event()


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sans = FlightStyle._system_font(["Segoe UI", "Liberation Sans", "DejaVu Sans"], 600)
	_serif = FlightStyle._system_font(["Georgia", "Liberation Serif", "DejaVu Serif"], 400)
	_mono = FlightStyle._system_font(["Consolas", "Liberation Mono", "DejaVu Sans Mono"], 500)
	_button_theme = _build_button_theme()
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _button_theme
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_status = _screen("CompanyStatus")
	_phone = _screen("CompanyPhone")
	_pause = _screen("CompanyPause")
	_dialog = _screen("CompanyDialogue")
	_location = _screen("CompanyLocation")
	_result = _screen("CompanyResult")
	_build_status()
	_build_phone()
	_build_pause()
	_build_dialog()
	_build_location()
	_build_result()
	_floor_veil = ColorRect.new()
	_floor_veil.color = Color(0.025, 0.047, 0.075, 0.0)
	_floor_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_floor_veil)
	_floor_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floor_veil.hide()
	_build_feedback()
	_status.show()


func show_phone(data: Dictionary, tab: String = "messages") -> void:
	_tab = tab if TABS.has(tab) else "messages"
	if _unread > 0 and _tab == "messages":
		_message = ""
	_phone_scroll.scroll_vertical = 0
	_phone.show()
	_position_feedback()
	refresh_phone(data)
	(_tabs[_tab] as Button).grab_focus()


func refresh_phone(data: Dictionary) -> void:
	_phone_data = data
	if not _phone.visible:
		return
	var previous_scroll := _phone_scroll.scroll_vertical
	_phone_title.text = String(data.get("company", "Gök Postası"))
	_phone_balance.text = _money(int(data.get("balance", 0)))
	_rebuild_phone()
	_restore_phone_scroll.call_deferred(previous_scroll)


func hide_phone() -> void:
	_phone.hide()
	_position_feedback()


func update_status(data: Dictionary) -> void:
	var flight := bool(data.get("flight", false))
	_airborne = flight
	_district.text = String(data.get("current_district", ""))
	_floor_tag.text = String(data.get("floor", ""))
	_floor_tag.visible = not _floor_tag.text.is_empty()
	_task.text = String(data.get("task", ""))
	_task.visible = not _task.text.is_empty()
	_task_detail.text = String(data.get("detail", ""))
	_task_detail.visible = not _task_detail.text.is_empty()
	var progress := float(data.get("progress", -1.0))
	_task_progress.visible = progress >= 0.0
	_task_progress.value = maxf(0.0, progress)
	_prompt.text = String(data.get("prompt", ""))
	(_prompt.get_parent() as Control).visible = not _prompt.text.is_empty()
	_flight_stats.visible = flight
	(_heading_tape.get_parent() as Control).visible = flight and data.has("heading")
	if _heading_tape.is_visible_in_tree():
		_heading_tape.update_heading(float(data.heading))
	_walk_hints.visible = not flight
	_air_hints.visible = flight
	if not flight:
		_walk_hints.text = TOUCH_WALK_HINT if _control_scheme == "mobile" else "%s Yürü  ·  %s Koş  ·  %s Etkileşim  ·  %s Görev" % [
			Controls.direction_hint(true), Controls.hint(&"walk_sprint"), Controls.hint(&"company_interact"), Controls.hint(&"company_action")]
	if flight:
		_update_flight_panel(data)
	_update_foot_panel(data, flight)
	_unread = int(data.get("phone_unread", 0))
	if _control_scheme == "mobile":
		_phone_button.text = "TELEFON  %d" % _unread if _unread > 0 else "TELEFON"
	else:
		var phone_key := Controls.hint(&"company_phone")
		_phone_button.text = "%s  ·  TELEFON  %d" % [phone_key, _unread] if _unread > 0 else "%s  ·  TELEFON" % phone_key
	if is_instance_valid(_phone_tip):
		_phone_tip.text = "" if _control_scheme == "mobile" else "%s  Telefonu kapat" % Controls.hint(&"company_phone")


func update_guidance(screen: Vector2, has_target: bool, behind: bool, distance: float, title: String, flight: bool) -> void:
	_reticle.visible = not flight
	_guide.target = screen
	_guide.behind = behind
	_guide.has_target = has_target
	_guide.distance = distance
	_guide.target_name = title
	_guide.queue_redraw()


func _update_flight_panel(data: Dictionary) -> void:
	var vehicle := String(data.get("vehicle_type", "plane"))
	if not VEHICLE_TYPES.has(vehicle):
		vehicle = "plane"
	var throttle := clampf(float(data.get("throttle", 0.0)), 0.0, 1.0)
	var vertical := ("%+.1f" % float(data.get("vertical_speed", 0.0))).replace(".", ",")
	_vehicle_tag.text = VEHICLE_TYPES[vehicle]
	_vehicle_detail.text = "GAZ %%%d  ·  DİKEY %s m/s" % [roundi(throttle * 100.0), vertical]
	if vehicle == "heli":
		var hover := bool(data.get("hover_hold", false))
		_vehicle_detail.text = "ASILI KALMA  ·  %s m/s" % vertical if hover else "ROTOR %%%d  ·  DİKEY %s m/s" % [roundi(throttle * 100.0), vertical]
	if _control_scheme == "mobile":
		_air_hints.text = TOUCH_FLIGHT_HINTS[vehicle]
		_aux_hints.text = TOUCH_FLIGHT_AUX_HINTS[vehicle]
	else:
		_air_hints.text = "%s Yön  ·  %s Yavaşla  ·  %s İn  ·  %s Görev" % [
			Controls.direction_hint(), Controls.hint(&"flight_brake"), Controls.hint(&"company_interact"), Controls.hint(&"company_action")]
		if vehicle == "heli":
			_aux_hints.text = "%s / %s İrtifa  ·  %s Asılı kal" % [
				Controls.hint(&"company_heli_up"), Controls.hint(&"company_heli_down"), Controls.hint(&"company_hover_hold")]
		else:
			_aux_hints.text = "%s İtki  ·  %s / %s Gaz" % [
				Controls.hint(&"flight_boost"), Controls.hint(&"company_throttle_up"), Controls.hint(&"company_throttle_down")]
			if vehicle == "jet":
				_aux_hints.text += "  ·  %s Hava freni" % Controls.hint(&"company_airbrake")
	if bool(data.get("dogfight", false)):
		_aux_hints.text = "TOP  ·  Hava hedefini nişangâhta tut" if _control_scheme == "mobile" else "%s Uçak topu  ·  %s Hava freni" % [Controls.hint(&"company_attack"), Controls.hint(&"company_airbrake")]
	_aux_hints.show()
	_speed.text = "%d m/s" % roundi(float(data.get("speed", 0.0)))
	_altitude.text = "%d m" % roundi(float(data.get("altitude", 0.0)))
	var water := int(data.get("water", -1))
	_water.visible = water >= 0
	_water.text = "SU  %d" % water
	var charge := clampf(float(data.get("charge", 0.0)), 0.0, 1.0)
	_charge.value = charge
	_charge_label.text = "İTKİ  %%%d" % roundi(charge * 100.0)
	var maximum := maxi(1, int(data.get("range_max", 660)))
	var remaining := clampf(float(data.get("range_left", maximum)), 0.0, float(maximum))
	var range_ratio := remaining / maximum
	var range_color := RED if range_ratio < 0.2 else GOLD
	_range_meter.value = range_ratio
	_range_label.text = "MENZİL  %d / %d m" % [ceili(remaining), maximum]
	if _range_fill.bg_color != range_color:
		_range_fill.bg_color = range_color
		_range_label.add_theme_color_override("font_color", range_color)


func _update_foot_panel(data: Dictionary, flight: bool) -> void:
	var combat := not flight and bool(data.get("combat", false))
	_encounter.visible = combat
	_vitals.visible = not flight and data.has("health")
	if flight:
		return
	var ammo := int(data.get("ammo", -1))
	var health := clampf(float(data.get("health", 100.0)), 0.0, 100.0)
	var stamina := clampf(float(data.get("stamina", 100.0)), 0.0, 100.0)
	var weapon := String(data.get("equipped_weapon", ""))
	var gadget := String(data.get("equipped_gadget", ""))
	_health_meter.value = health * 0.01
	_health_label.text = "CAN  %d / 100" % ceili(health)
	_stamina_meter.value = stamina * 0.01
	_stamina_label.text = "DAYANIKLILIK  %d / 100" % ceili(stamina)
	_carried_weapon.text = weapon
	_carried_weapon.visible = not weapon.is_empty()
	_carried_gadget.text = gadget if _control_scheme == "mobile" else "%s  ·  %s" % [Controls.hint(&"company_gadget"), gadget]
	_carried_gadget.visible = not gadget.is_empty()
	_ammo.visible = ammo >= 0
	_ammo.text = "MÜHİMMAT  %d" % ammo
	_guarding.visible = bool(data.get("guarding", false))
	_encounter_status.text = "KARŞILAŞMA  ·  %d RAKİP" % maxi(0, int(data.get("hostiles", 0)))
	_aux_hints.visible = combat or not weapon.is_empty() or not gadget.is_empty()
	if _control_scheme == "mobile":
		_aux_hints.text = TOUCH_FOOT_EQUIPMENT_HINT if combat else ""
	else:
		_aux_hints.text = "%s Alet  ·  %s Yiyecek" % [Controls.hint(&"company_gadget"), Controls.hint(&"company_food")]
		if combat:
			_aux_hints.text = "%s Saldır  ·  %s Kalkan  ·  %s" % [Controls.hint(&"company_attack"), Controls.hint(&"company_guard"), _aux_hints.text]


func flash(message: String, color: Color) -> void:
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()
	_toast_text.text = message
	_toast_text.add_theme_color_override("font_color", color)
	_position_feedback()
	_toast.modulate.a = 1.0
	_toast.show()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(_toast.hide)


func _position_feedback() -> void:
	if _phone.visible:
		FlightStyle._place(_toast, 0, 0, 0, 0, 26, 190, 410, 230)
	else:
		FlightStyle._place(_toast, 0.5, 0, 0.5, 0, -213, 91, 213, 124)


func show_pause() -> void:
	_pause.show()
	_pause_resume.grab_focus()


func hide_pause() -> void:
	_pause.hide()


func show_dialog(data: Dictionary) -> void:
	_dialog_name.text = String(data.get("name", ""))
	_dialog_title.text = String(data.get("title", ""))
	_dialog_title.visible = not _dialog_title.text.is_empty()
	_dialog_body.text = String(data.get("body", ""))
	_dialog.show()
	_dialog_close.grab_focus()


func hide_dialog() -> void:
	_dialog.hide()


func show_location(data: Dictionary) -> void:
	_location_building.text = String(data.get("building", "YERLEŞKE"))
	_location_title.text = String(data.get("title", "Keşif"))
	_location_body.text = String(data.get("body", ""))
	for child in _location_actions.get_children():
		_location_actions.remove_child(child)
		child.queue_free()
	var choices: Array = data.get("choices", [])
	var focus := _location_close
	for index in choices.size():
		var option: Dictionary = choices[index]
		var title := String(option.get("title", "Seç"))
		var item := _button(_location_actions, title, location_action_requested.emit.bind(index), true, 42)
		item.disabled = bool(option.get("disabled", false))
		if focus == _location_close and not item.disabled:
			focus = item
	_location.show()
	focus.grab_focus()


func hide_location() -> void:
	_location.hide()


func floor_transition() -> void:
	_floor_veil.show()
	var movement := create_tween().set_trans(Tween.TRANS_SINE)
	movement.tween_property(_floor_veil, "color:a", 0.96, 0.18)
	movement.tween_interval(0.06)
	movement.tween_property(_floor_veil, "color:a", 0.0, 0.19)
	movement.tween_callback(_floor_veil.hide)


func show_mission_result(data: Dictionary) -> void:
	var success := bool(data.get("success", false))
	_result_status.text = "GÖREV TAMAMLANDI" if success else "GÖREV SONUCU"
	_result_status.add_theme_color_override("font_color", TEAL if success else RED)
	_result_title.text = String(data.get("title", "Görev tamamlandı" if success else "Görev yarıda kaldı"))
	_result_body.text = String(data.get("body", ""))
	var reward := int(data.get("reward", 0))
	_result_reward.text = "ÖDÜL  %s" % _money(reward)
	_result_reward.visible = success and reward > 0
	var choices: Array = data.get("choices", [])
	for i in _result_choices.size():
		var button := _result_choices[i]
		(button.get_parent().get_parent() as Control).visible = success and i < choices.size()
		if i < choices.size():
			button.text = String(choices[i].get("title", "Devam et"))
			_result_details[i].text = String(choices[i].get("detail", ""))
	_result_close.visible = not success or choices.is_empty()
	_result.show()
	(_result_close if _result_close.visible else _result_choices[0]).grab_focus()


func hide_mission_result() -> void:
	_result.hide()


func _screen(screen_name: String) -> Control:
	var screen := Control.new()
	screen.name = screen_name
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.hide()
	return screen


func _build_status() -> void:
	_guide = FlightStyle.Guide.new()
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.add_child(_guide)
	_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guide.lettering = _mono
	var navigation := FlightStyle._plate(_status, PLATE, RULE, 8, Vector2(3, 2))
	FlightStyle._place(navigation, 0.5, 0, 0.5, 0, -144, 22, 144, 81)
	_heading_tape = HeadingTape.new()
	_heading_tape.font = _mono
	_heading_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.add_child(_heading_tape)

	var task_panel := FlightStyle._plate(_status, Color("#102233ed"), RULE, 9, Vector2(15, 12))
	var task_style := task_panel.get_theme_stylebox("panel") as StyleBoxFlat
	task_style.border_width_left = 3
	task_style.border_color = Color(TEAL, 0.52)
	FlightStyle._place(task_panel, 0, 0, 0, 0, 26, 22, 408, 100)
	var tasks := FlightStyle._vbox(task_panel, 5)
	_label(tasks, "GÖKYÜZÜ POSTASI", 12, GOLD, _mono)
	_district = _label(tasks, "Kıyı Hangarı", 24, WHITE, _serif)
	_floor_tag = _label(tasks, "", 11, TEAL, _mono)
	_task = _label(tasks, "", 17, TEAL)
	_task_detail = _paragraph(tasks, "", 14, MUTED)
	_task_progress = _meter(tasks, TEAL)

	var upper_right := FlightStyle._hbox(_status, 9)
	upper_right.alignment = BoxContainer.ALIGNMENT_END
	FlightStyle._place(upper_right, 1, 0, 1, 0, -318, 22, -26, 66)
	_phone_button = _button(upper_right, "TELEFON", phone_requested.emit, true, 44)
	_phone_button.custom_minimum_size.x = 156.0
	_phone_button.focus_mode = Control.FOCUS_NONE
	var pause_button := _button(upper_right, "DURAKLAT", pause_requested.emit, false, 44)
	pause_button.custom_minimum_size.x = 108.0
	pause_button.focus_mode = Control.FOCUS_NONE

	_reticle = _label(_status, "·", 26, WHITE, _mono)
	FlightStyle._place(_reticle, 0.5, 0.5, 0.5, 0.5, -16, -19, 16, 19)
	FlightStyle._center(_reticle)
	var prompt_panel := FlightStyle._plate(_status, Color(0.034, 0.079, 0.125, 0.93), RULE, 7, Vector2(13, 9))
	FlightStyle._place(prompt_panel, 0.5, 1, 0.5, 1, -257, -131, 257, -78)
	_prompt = _paragraph(prompt_panel, "", 17, WHITE)
	FlightStyle._center(_prompt)
	_walk_hints = _label(_status, "", 13, WHITE, _mono)
	_air_hints = _label(_status, "", 13, WHITE, _mono)
	for hint in [_walk_hints, _air_hints]:
		hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		FlightStyle._place(hint, 0.5, 1, 0.5, 1, -380, -44, 380, -19)
		FlightStyle._center(hint)
	_aux_hints = _label(_status, "", 13, GOLD, _mono)
	FlightStyle._place(_aux_hints, 0.5, 1, 0.5, 1, -395, -70, 395, -47)
	FlightStyle._center(_aux_hints)

	_build_flight_panel()
	_build_foot_panel()
	update_status({})


func _build_flight_panel() -> void:
	_flight_stats = FlightStyle._plate(_status, Color("#102233ed"), RULE, 9, Vector2(14, 10))
	FlightStyle._place(_flight_stats, 1, 1, 1, 1, -281, -225, -26, -28)
	var flight_content := FlightStyle._vbox(_flight_stats, 4)
	var top := FlightStyle._hbox(flight_content, 8)
	_vehicle_tag = _label(top, "UÇAK", 13, TEAL, _mono)
	_vehicle_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_water = _label(top, "", 12, WHITE, _mono)
	var details := FlightStyle._hbox(flight_content, 10)
	var speed_box := FlightStyle._vbox(details, 0)
	speed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(speed_box, "HIZ", 11, GOLD, _mono)
	_speed = _label(speed_box, "0 m/s", 25, WHITE, _mono)
	var altitude_box := FlightStyle._vbox(details, 0)
	altitude_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(altitude_box, "İRTİFA", 11, GOLD, _mono)
	_altitude = _label(altitude_box, "0 m", 25, WHITE, _mono)
	_vehicle_detail = _label(flight_content, "", 12, MUTED, _mono)
	_charge_label = _label(flight_content, "İTKİ", 11, GOLD, _mono)
	_charge = _meter(flight_content, TEAL)
	_range_label = _label(flight_content, "MENZİL", 11, GOLD, _mono)
	_range_meter = _meter(flight_content, GOLD)
	_range_fill = _range_meter.get_theme_stylebox("fill") as StyleBoxFlat


func _build_foot_panel() -> void:
	_vitals = FlightStyle._plate(_status, Color(0.035, 0.07, 0.11, 0.86), RULE, 7, Vector2(12, 10))
	FlightStyle._place(_vitals, 1, 1, 1, 1, -277, -202, -26, -28)
	var vitals := FlightStyle._vbox(_vitals, 4)
	var header := FlightStyle._hbox(vitals, 10)
	_label(header, "YAYA", 13, TEAL, _mono).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guarding = _label(header, "KALKAN AÇIK", 11, GOLD, _mono)
	_health_label = _label(vitals, "", 12, WHITE, _mono)
	_health_meter = _meter(vitals, RED)
	_stamina_label = _label(vitals, "", 12, WHITE, _mono)
	_stamina_meter = _meter(vitals, TEAL)
	_carried_weapon = _label(vitals, "", 17, WHITE, _sans)
	_carried_weapon.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_carried_gadget = _label(vitals, "", 13, TEAL, _sans)
	_carried_gadget.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_ammo = _label(vitals, "", 11, GOLD, _mono)
	_encounter = FlightStyle._plate(_status, Color(0.12, 0.057, 0.087, 0.91), Color(0.84, 0.44, 0.42, 0.68), 7, Vector2(11, 7))
	FlightStyle._place(_encounter, 0.5, 0, 0.5, 0, -132, 24, 132, 62)
	_encounter_status = _label(_encounter, "", 13, RED, _mono)
	FlightStyle._center(_encounter_status)


func _build_feedback() -> void:
	_toast = FlightStyle._plate(_root, Color(0.035, 0.082, 0.126, 0.97), RULE, 7, Vector2(9, 7))
	FlightStyle._place(_toast, 0.5, 0, 0.5, 0, -213, 91, 213, 124)
	_toast_text = _paragraph(_toast, "", 16, GOLD)
	FlightStyle._center(_toast_text)
	_toast.hide()


func _build_phone() -> void:
	_shade(_phone, Color(0.015, 0.030, 0.049, 0.52))
	var device := FlightStyle._plate(_phone, DEVICE, Color("#526d78"), 16, Vector2(20, 17))
	FlightStyle._place(device, 1, 0, 1, 1, -722, 26, -26, -26)
	var case_style := device.get_theme_stylebox("panel") as StyleBoxFlat
	case_style.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	case_style.shadow_size = 19
	case_style.shadow_offset = Vector2(0, 8)
	var content := FlightStyle._vbox(device, 13)
	var heading := FlightStyle._hbox(content, 10)
	var titles := FlightStyle._vbox(heading, 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(titles, "ŞİRKET TELEFONU", 11, TEAL, _mono)
	_phone_title = _label(titles, "Mavi Hat Havacılık", 27, WHITE, _serif)
	var wallet := FlightStyle._vbox(heading, 0)
	_label(wallet, "BAKİYE", 11, MUTED, _mono)
	_phone_balance = _label(wallet, "", 18, GOLD, _mono)
	_button(heading, "Kontroller", controls_requested.emit, false, 48)
	_button(heading, "Grafik", graphics_requested.emit, false, 48)
	_phone_close = _button(heading, "Kapat", phone_requested.emit, false, 48)
	_phone_close.custom_minimum_size.x = 77.0
	_phone_close.tooltip_text = "Telefonu kapat"
	var divider := ColorRect.new()
	divider.custom_minimum_size.y = 1.0
	divider.color = RULE
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(divider)
	var body := FlightStyle._hbox(content, 15)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var nav := FlightStyle._plate(body, Color("#0e2231"), RULE, 9, Vector2(8, 8))
	var tab_list := FlightStyle._vbox(nav, 7)
	tab_list.custom_minimum_size.x = 119.0
	for id in TABS:
		var tab := _button(tab_list, TABS[id], _show_tab.bind(id), false, 44)
		tab.theme_type_variation = &"CompanyTab"
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.icon = FlightStyle.glyph_texture(PHONE_ICONS[id])
		tab.add_theme_constant_override("icon_max_width", 23)
		tab.add_theme_constant_override("h_separation", 6)
		tab.toggle_mode = true
		_tabs[id] = tab
	_phone_scroll = ScrollContainer.new()
	_phone_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	_phone_scroll.follow_focus = true
	_phone_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_phone_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_phone_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_phone_scroll)
	_page = FlightStyle._vbox(_phone_scroll, 12)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phone_tip = _label(content, "", 11, MUTED, _mono)
	_phone_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _show_tab(id: String) -> void:
	_tab = id
	_phone_scroll.scroll_vertical = 0
	_rebuild_phone()


func _rebuild_phone() -> void:
	var current_focus := get_viewport().gui_get_focus_owner()
	var focus_in_page := is_instance_valid(current_focus) and _page.is_ancestor_of(current_focus)
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	for id in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == _tab)
	match _tab:
		"messages":
			_build_messages_page()
		"company":
			_build_company_page()
		"inventory":
			_build_inventory_page()
		"hangar":
			_build_hangar_page()
		"map":
			_build_map_page()
		"guide":
			_build_guide_page()
	if focus_in_page:
		(_tabs[_tab] as Button).grab_focus()


func _restore_phone_scroll(scroll: int) -> void:
	_phone_scroll.scroll_vertical = scroll


func _build_messages_page() -> void:
	_section(_page, "Gelen kutusu", "EKİP MESAJLARI")
	var messages: Array = _phone_data.get("messages", [])
	if messages.is_empty():
		_paragraph(_page, "Henüz gelen mesaj yok.", 15, MUTED)
	else:
		_add_inbox(messages)
	_section(_page, "Görev panosu", "SÖZLEŞMELER")
	var missions: Array = _phone_data.get("missions", [])
	var active := bool(_phone_data.get("mission_active", false))
	if active:
		_paragraph(_page, "Etkin görevi Şirket sekmesinden yönet.", 14, MUTED)
	for mission: Dictionary in missions:
		if String(mission.get("status", "")) == "available":
			_add_mission(mission, active)
	for mission: Dictionary in missions:
		if String(mission.get("status", "")) == "replay":
			_add_mission(mission, active)
	var archive: Array = _phone_data.get("archive", [])
	if not archive.is_empty():
		_button(_page, "Eski sözleşme arşivini kapat" if _archive_open else "Eski sözleşme arşivini aç", _toggle_archive, false, 44)
		if _archive_open:
			for contract: Dictionary in archive:
				_add_mission(contract, active)


func _toggle_archive() -> void:
	_archive_open = not _archive_open
	_rebuild_phone()


func _add_inbox(messages: Array) -> void:
	var selected := _lookup(messages, _message)
	if selected.is_empty():
		selected = messages.front()
		_message = String(selected.get("id", ""))
	var entry := _card(_page)
	if messages.size() > 1:
		var list := OptionButton.new()
		list.custom_minimum_size.y = 40.0
		list.fit_to_longest_item = false
		list.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var selected_index := 0
		for i in messages.size():
			var record: Dictionary = messages[i]
			var subject := "%s  ·  %s" % [String(record.get("name", "")), String(record.get("title", ""))]
			list.add_item(subject)
			if String(record.get("id", "")) == _message:
				selected_index = i
		list.select(selected_index)
		list.item_selected.connect(_select_message.bind(messages))
		entry.add_child(list)
	else:
		_label(entry, String(selected.get("name", "")), 12, TEAL, _mono)
		_paragraph(entry, String(selected.get("title", "")), 19, WHITE, _serif)
	_paragraph(entry, String(selected.get("body", "")), 15, MUTED)
	if _message.begins_with("emir-") and not bool(_phone_data.get("mission_active", false)):
		_button(entry, "Bu görevi kabul et", mission_requested.emit.bind(_message.trim_prefix("emir-")), true, 46)


func _select_message(index: int, records: Array) -> void:
	var previous_scroll := _phone_scroll.scroll_vertical
	_message = String(records[index].get("id", ""))
	_rebuild_phone()
	_restore_phone_scroll.call_deferred(previous_scroll)


func _add_mission(mission: Dictionary, active: bool) -> void:
	var type_names := {
		"cargo": "KARGO", "pursuit": "TAKİP", "rescue": "KURTARMA",
		"fire_rescue": "YANGINDA KURTARMA", "firefighting": "YANGIN SÖNDÜRME",
		"sealed_delivery": "MÜHÜRLÜ TESLİMAT", "jet_escort": "JET REFAKATİ",
	}
	var id := String(mission.get("id", ""))
	var available := bool(mission.get("available", false))
	var status := String(mission.get("status", "locked"))
	var reward := int(mission.get("next_reward", mission.get("reward", 0)))
	var entry := _card(_page)
	var header := FlightStyle._hbox(entry, 12)
	var summary := String(type_names.get(mission.get("type", ""), "GÖREV"))
	if mission.has("chapter"):
		summary = "BÖLÜM %02d / 21" % int(mission.chapter)
	if status == "replay":
		summary += "  ·  YENİDEN UÇUŞ"
	_label(header, summary, 11, TEAL if available else MUTED, _mono).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(header, _money(reward), 14, GOLD, _mono)
	_paragraph(entry, String(mission.get("title", "Sözleşme")), 23, WHITE, _serif)
	_paragraph(entry, String(mission.get("summary", "")), 15, WHITE)
	var zone := String(mission.get("zone", ""))
	if not zone.is_empty():
		_paragraph(entry, zone, 13, MUTED, _mono)
	var required_vehicle := String(mission.get("vehicle_name", ""))
	var needs_base := (
		not mission.has("chapter") and not required_vehicle.is_empty()
		and required_vehicle != String(_phone_data.get("vehicle_name", ""))
		and not bool(_phone_data.get("vehicle_parked", false))
	)
	if not required_vehicle.is_empty():
		var loaned := bool(mission.get("loaner", false))
		var vehicle_note := "Ödünç araç  ·  %s" % required_vehicle if loaned else "Görev aracı  ·  %s" % required_vehicle
		_paragraph(entry, vehicle_note + ("  ·  Şirket tarafından tahsis edilir." if mission.has("chapter") else "  ·  Değişim ana üste yapılır."), 13, GOLD)
	if available:
		if not active:
			_paragraph(entry, String(mission.get("body", "")), 14, MUTED)
			var accept := _button(entry, "Ana üsse in" if needs_base else "Görevi kabul et  →", mission_requested.emit.bind(id), true, 39)
			accept.disabled = needs_base
	else:
		_paragraph(entry, String(mission.get("reason", "Görev henüz açık değil.")), 13, MUTED)


func _build_company_page() -> void:
	_section(_page, "Şirket özeti", "OPERASYON")
	var summary := _card(_page)
	var figures := FlightStyle._hbox(summary, 9)
	_figure(figures, "BAKİYE", _money(int(_phone_data.get("balance", 0))))
	_figure(figures, "İTİBAR", str(int(_phone_data.get("reputation", 0))))
	_figure(figures, "GÖREVLER", "%d / %d" % [int(_phone_data.get("completed", 0)), int(_phone_data.get("total", 0))])
	var activity := _card(_page)
	_label(activity, "ETKİN GÖREV", 12, TEAL, _mono)
	var task := String(_phone_data.get("active_task", ""))
	_paragraph(activity, task if not task.is_empty() else "Aktif görev yok", 21, WHITE, _serif)
	if bool(_phone_data.get("mission_active", false)):
		_button(activity, "Görevi bırak", abandon_requested.emit, false, 41)
	else:
		_paragraph(activity, "Yeni sözleşmeleri Mesajlar sekmesinden aç.", 14, MUTED)
	var vehicle := _card(_page)
	var rows: Array = _phone_data.get("aircraft", [])
	var aircraft := _lookup(rows, String(_phone_data.get("active_aircraft", "")))
	var loaned := bool(_phone_data.get("vehicle_loan", false))
	_label(vehicle, "GÖREV ARACI" if loaned else "ETKİN ARAÇ", 12, TEAL, _mono)
	_paragraph(vehicle, String(_phone_data.get("vehicle_name", aircraft.get("name", "Uçak"))), 22, WHITE, _serif)
	_label(vehicle, "%s menzil" % FlightStyle._format_distance(float(_phone_data.get("range", 0.0))), 15, GOLD)


func _build_inventory_page() -> void:
	_section(_page, "Saha çantası", "EKİPMAN VE İKMAL")
	var equipment: Array = _phone_data.get("equipment", [])
	if equipment.is_empty():
		_paragraph(_page, "Çanta boş.", 15, MUTED)
		return
	var notice := "Kuşanma ve eşya kullanımı yerde yapılır." if _airborne else "Çantadan ekipman seç ve kuşan."
	if not _airborne and _control_scheme != "mobile":
		notice = "%s Tabanca  ·  %s Kılıç  ·  %s Bıçak  ·  %s Alet  ·  %s Yiyecek" % [
			Controls.hint(&"company_weapon_one"), Controls.hint(&"company_weapon_two"), Controls.hint(&"company_weapon_three"),
			Controls.hint(&"company_gadget"), Controls.hint(&"company_food")]
	_paragraph(_page, notice, 12, MUTED, _mono)
	var equipped := PackedStringArray()
	for item: Dictionary in equipment:
		if bool(item.get("equipped", false)):
			equipped.append(String(item.get("name", "")))
	if not equipped.is_empty():
		var ready := _card(_page)
		_label(ready, "KUŞANILANLAR", 11, TEAL, _mono)
		_paragraph(ready, "  ·  ".join(equipped), 16, WHITE)
	var filters := FlightStyle._hbox(_page, 7)
	for filter: String in INVENTORY_FILTERS:
		var chip := _button(filters, filter, _select_inventory_filter.bind(filter), filter == _inventory_filter, 36)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.toggle_mode = true
		chip.set_pressed_no_signal(filter == _inventory_filter)
		if filter == _inventory_filter:
			_inventory_filter_button = chip
	var kinds: Array = INVENTORY_FILTERS[_inventory_filter]
	for item: Dictionary in equipment:
		if kinds.is_empty() or item.get("kind", "") in kinds:
			_add_inventory_item(item)


func _select_inventory_filter(filter: String) -> void:
	_inventory_filter = filter
	_rebuild_phone()
	_inventory_filter_button.grab_focus()


func _add_inventory_item(item: Dictionary) -> void:
	var id := String(item.get("id", ""))
	var kind := String(item.get("kind", ""))
	var owned := bool(item.get("owned", false))
	var equipped := bool(item.get("equipped", false))
	var quantity := maxi(0, int(item.get("quantity", 0)))
	var price := int(item.get("price", 0))
	var buyable := bool(item.get("can_buy", false))
	var consumable := kind == "consumable"
	var supply := kind in ["consumable", "ammo"] or (kind == "gadget" and int(item.get("pack", 1)) > 1)
	var removable := kind in ["shield", "armor"]
	var entry := _card(_page)
	var type_line := FlightStyle._hbox(entry, 8)
	_label(type_line, String(ITEM_KINDS.get(kind, "EKİPMAN")), 11, TEAL, _mono).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count_text := "×%d" % quantity if supply else ("ÇANTADA" if owned else "EKSİK")
	var state := "KUŞANILDI  ·  %s" % count_text if equipped and supply else ("KUŞANILDI" if equipped else count_text)
	_label(type_line, state, 11, GOLD if owned else MUTED, _mono)
	_paragraph(entry, String(item.get("name", "Ekipman")), 22, WHITE, _serif)
	var summary := String(item.get("summary", ""))
	if not summary.is_empty():
		_paragraph(entry, summary, 15, WHITE)
	var detail := String(item.get("detail", ""))
	if not detail.is_empty() and detail != summary:
		_paragraph(entry, detail, 14, MUTED)
	var actions := FlightStyle._hbox(entry, 8)
	if consumable and quantity > 0:
		var consume := _button(actions, "Kullan", item_use_requested.emit.bind(id), true, 38)
		consume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		consume.disabled = _airborne
	elif owned and (not equipped or removable) and kind not in ["ammo", "consumable"]:
		var caption := "Çıkar" if equipped else ("Alet olarak seç" if kind == "gadget" else "Kuşan")
		var equip := _button(actions, caption, item_equip_requested.emit.bind(id), not equipped, 38)
		equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equip.disabled = _airborne
	if buyable or ((supply or not owned) and price > 0):
		var action := "İkmal et" if supply else "Satın al"
		var caption := "%s  ·  %s" % [action, _money(price)] if price > 0 else "Al"
		var buy := _button(actions, caption, item_buy_requested.emit.bind(id), actions.get_child_count() == 0 and buyable, 38)
		buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy.disabled = not buyable
	actions.visible = actions.get_child_count() > 0


func _build_hangar_page() -> void:
	var parked := bool(_phone_data.get("vehicle_parked", false))
	_section(_page, "Hava filosu", "HANGAR")
	if not parked:
		_paragraph(_page, "Alım, yükseltme ve araç seçimi için Üs Hangarı’na in.", 14, MUTED)
	var aircraft: Array = _phone_data.get("aircraft", [])
	for plane: Dictionary in aircraft:
		_add_aircraft(plane, parked)
	_section(_page, "Yükseltmeler", "FİLO DONANIMI")
	var upgrades: Array = _phone_data.get("upgrades", [])
	for upgrade: Dictionary in upgrades:
		_add_upgrade(upgrade, parked)


func _add_aircraft(plane: Dictionary, parked: bool) -> void:
	var entry := _card(_page)
	var id := String(plane.get("id", ""))
	var state := String(plane.get("status", ""))
	var owned := bool(plane.get("owned", false))
	var cost := int(plane.get("price", 0))
	var heading := FlightStyle._hbox(entry, 8)
	_label(heading, String(plane.get("name", "Uçak")), 22, WHITE, _serif).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(heading, "ETKİN" if state == "active" else ("FİLODA" if owned else _money(cost)), 13, TEAL if owned else GOLD, _mono)
	var stats: Dictionary = plane.get("stats", {})
	var vehicle := String(plane.get("kind", stats.get("kind", "plane")))
	if vehicle == "helicopter":
		vehicle = "heli"
	_label(entry, String(VEHICLE_TYPES.get(vehicle, "HAVA ARACI")), 11, TEAL, _mono)
	_paragraph(entry, String(plane.get("summary", "")), 15, MUTED)
	var primary := FlightStyle._hbox(entry, 8)
	_figure(primary, "MENZİL", FlightStyle._format_distance(float(plane.get("range", 0.0))))
	_figure(primary, "SEYİR / İTKİ", "%d / %d m/s" % [roundi(float(stats.get("cruise", 0))), roundi(float(stats.get("boost_speed", 0)))])
	_figure(primary, "TARAMA", FlightStyle._format_distance(float(stats.get("scan_range", 0.0))))
	var secondary := FlightStyle._hbox(entry, 8)
	_figure(secondary, "ÇEVİKLİK", "%%%d" % roundi(float(stats.get("handling", 1.0)) * 100.0))
	_figure(secondary, "REZERV", "%%%d" % roundi(float(stats.get("capacity", 1.0)) * 100.0))
	_figure(secondary, "FREN", "%%%d" % roundi(float(stats.get("braking", 1.0)) * 100.0))
	if state == "active":
		return
	if owned:
		var equip := _button(entry, "Aracı seç", aircraft_equip_requested.emit.bind(id), true, 39)
		equip.disabled = not parked
		return
	var available := bool(plane.get("available", false))
	var buy := _button(entry, "Satın al  ·  %s" % _money(cost), aircraft_buy_requested.emit.bind(id), available and parked, 39)
	buy.disabled = not available or not parked
	if not available:
		_paragraph(entry, String(plane.get("reason", "Satın alma henüz açık değil.")), 13, MUTED)


func _add_upgrade(upgrade: Dictionary, parked: bool) -> void:
	var entry := _card(_page)
	var header := FlightStyle._hbox(entry, 8)
	var level := int(upgrade.get("level", 0))
	var maximum := int(upgrade.get("max_level", 2))
	_label(header, String(upgrade.get("name", "Yükseltme")), 20, WHITE, _serif).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(header, "SV. %d / %d" % [level, maximum], 13, GOLD, _mono)
	_paragraph(entry, String(upgrade.get("summary", "")), 15, MUTED)
	if level >= maximum:
		return
	var available := bool(upgrade.get("available", false))
	var price := int(upgrade.get("price", 0))
	var button := _button(entry, "Yükselt  ·  %s" % _money(price), upgrade_requested.emit.bind(String(upgrade.get("id", ""))), available and parked, 39)
	button.disabled = not available or not parked
	if not available:
		_paragraph(entry, String(upgrade.get("reason", "Yeterli kredi yok.")), 13, MUTED)


func _build_map_page() -> void:
	_section(_page, str(_phone_data.get("region", "Bölge haritası")), "SEYRÜSEFER")
	var places: Dictionary = _phone_data.get("pois", {})
	var player: Vector3 = _phone_data.get("player_position", Vector3.ZERO)
	var point := String(_phone_data.get("active_nav", ""))
	var map := AirChart.new()
	map.custom_minimum_size.y = 235.0
	map.mouse_filter = Control.MOUSE_FILTER_PASS
	map.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	map.places = places
	map.aircraft = player
	map.active = point
	map.area = _phone_data.get("map_bounds", Rect2())
	map.font = _mono
	map.point_selected.connect(nav_requested.emit)
	_page.add_child(map)
	_label(_page, "●  KONUMUN   ■  İNİŞ ALANI   ·  ROTA NOKTASI", 11, TEAL, _mono)
	for id in places:
		var place: Dictionary = places[id]
		var position: Vector3 = place.get("position", Vector3.ZERO)
		var distance := Vector2(player.x, player.z).distance_to(Vector2(position.x, position.z))
		var prefix := "✓  " if String(id) == point else ""
		var title := "%s%s  ·  %s" % [prefix, String(place.get("name", id)), FlightStyle._format_distance(distance)]
		var item := _button(_page, title, nav_requested.emit.bind(String(id)), String(id) == point, 39)
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _build_guide_page() -> void:
	_section(_page, "Yerleşke rehberi", "KATLAR VE KEŞİF NOTLARI")
	var sites: Dictionary = _phone_data.get("locations", {})
	var visited: Array = _phone_data.get("visited_locations", [])
	var selected := String(_phone_data.get("location_nav", ""))
	if not sites.is_empty():
		_paragraph(_page, "%d / %d yapı ziyaret edildi. Bir yapı seçip girişine rota çiz." % [visited.size(), sites.size()], 14, MUTED)
	for id in sites:
		var site: Dictionary = sites[id]
		var status := "ZİYARET EDİLDİ" if String(id) in visited else "KEŞFEDİLEBİLİR"
		var row := _card(_page)
		_label(row, "%s  ·  %d KAT" % [status, int(site.get("levels", 3))], 11, TEAL, _mono)
		var name := String(site.get("title", id))
		_button(row, name + "  →", nav_requested.emit.bind("site:" + String(id)), String(id) == selected, 39)
	var notes: Array = _phone_data.get("location_notes", [])
	_section(_page, "Keşif notları", "SAHA DEFTERİ")
	if notes.is_empty():
		_paragraph(_page, "Telsizleri, arşivleri ve panoları inceleyince notların burada görünür.", 14, MUTED)
	for note: Dictionary in notes:
		var row := _card(_page)
		_label(row, String(note.get("building", "SAHA")), 11, TEAL, _mono)
		_label(row, String(note.get("title", "")), 20, WHITE, _serif)
		_paragraph(row, String(note.get("body", "")), 14, MUTED)


func _lookup(rows: Array, id: String) -> Dictionary:
	for row: Dictionary in rows:
		if String(row.get("id", "")) == id:
			return row
	return {}


func _build_pause() -> void:
	var body := _modal(_pause, 491)
	FlightStyle._center(_label(body, "MAVİ HAT HAVACILIK", 12, GOLD, _mono))
	FlightStyle._center(_label(body, "Oyun duraklatıldı", 37, WHITE, _serif))
	var notice := _paragraph(body, "Uçuşa veya hangardaki yürüyüşüne kaldığın yerden dön.", 15, MUTED)
	FlightStyle._center(notice)
	_pause_resume = _button(body, "Devam et", resume_requested.emit, true, 49)
	var scheme_row := FlightStyle._hbox(body, 8)
	_label(scheme_row, "KONTROL TÜRÜ", 11, GOLD, _mono).custom_minimum_size.x = 104
	_pause_pc = _button(scheme_row, "BİLGİSAYAR", _choose_control_scheme.bind("pc"), false, 40)
	_pause_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_mobile = _button(scheme_row, "DOKUNMATİK", _choose_control_scheme.bind("mobile"), false, 40)
	_pause_mobile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_scheme_buttons()
	_button(body, "Kontroller", controls_requested.emit, false, 48)
	_button(body, "Grafik", graphics_requested.emit, false, 48)
	_button(body, "Ana menü", menu_requested.emit, false, 47)


func set_control_scheme(scheme: String) -> void:
	if scheme not in ["pc", "mobile"]:
		return
	_control_scheme = scheme
	_refresh_scheme_buttons()


func _choose_control_scheme(scheme: String) -> void:
	set_control_scheme(scheme)
	control_scheme_selected.emit(scheme)


func _refresh_scheme_buttons() -> void:
	if is_instance_valid(_pause_pc):
		_pause_pc.text = "BİLGİSAYAR  ✓" if _control_scheme == "pc" else "BİLGİSAYAR"
	if is_instance_valid(_pause_mobile):
		_pause_mobile.text = "DOKUNMATİK  ✓" if _control_scheme == "mobile" else "DOKUNMATİK"


func _build_dialog() -> void:
	var body := _modal(_dialog, 620)
	_dialog_name = _label(body, "", 14, TEAL, _mono)
	_dialog_title = _paragraph(body, "", 39, WHITE, _serif)
	_dialog_body = _paragraph(body, "", 18, WHITE)
	_dialog_close = _button(body, "Konuşmayı bitir", close_requested.emit, true, 48)


func _build_location() -> void:
	var body := _modal(_location, 575)
	_location_building = _label(body, "", 13, TEAL, _mono)
	_location_title = _paragraph(body, "", 36, WHITE, _serif)
	_location_body = _paragraph(body, "", 17, WHITE)
	_location_actions = FlightStyle._vbox(body, 8)
	_location_close = _button(body, "Geri dön", close_requested.emit, false, 45)


func _build_result() -> void:
	var body := _modal(_result, 692)
	_result_status = _label(body, "", 12, GOLD, _mono)
	_result_title = _paragraph(body, "", 41, WHITE, _serif)
	_result_body = _paragraph(body, "", 18, WHITE)
	_result_reward = _label(body, "", 15, GOLD, _mono)
	var choices := FlightStyle._hbox(body, 11)
	for i in 2:
		var option := _card(choices)
		(option.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var select := _button(option, "", decision_requested.emit.bind(i), false, 47)
		var detail := _paragraph(option, "", 14, MUTED)
		_result_choices.append(select)
		_result_details.append(detail)
	_result_close = _button(body, "Devam et", close_requested.emit, true, 48)


func _modal(parent: Control, width: float) -> VBoxContainer:
	_shade(parent, Color(0.014, 0.026, 0.049, 0.73))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := FlightStyle._plate(center, DEVICE, Color("#5f7c83"), 11, Vector2(27, 23))
	panel.custom_minimum_size.x = width
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	style.shadow_size = 19
	style.shadow_offset = Vector2(0, 8)
	return FlightStyle._vbox(panel, 13)


func _shade(parent: Control, color: Color) -> void:
	var shade := ColorRect.new()
	shade.color = color
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _section(parent: Control, name: String, eyebrow: String) -> void:
	var heading := FlightStyle._vbox(parent, 1)
	_label(heading, eyebrow, 11, TEAL, _mono)
	_label(heading, name, 30, WHITE, _serif)


func _card(parent: Control) -> VBoxContainer:
	return FlightStyle._vbox(FlightStyle._plate(parent, PLATE, RULE, 7, Vector2(13, 10)), 6)


func _figure(parent: Control, caption: String, value: String) -> void:
	var column := FlightStyle._vbox(parent, 1)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(column, caption, 11, MUTED, _mono)
	_label(column, value, 17, WHITE, _mono)


func _label(parent: Control, caption: String, point_size: int, tint: Color, font: Font = null) -> Label:
	return FlightStyle._label(parent, caption, point_size, tint, font if font else _sans)


func _paragraph(parent: Control, caption: String, point_size: int, tint: Color, font: Font = null) -> Label:
	var label := _label(parent, caption, point_size, tint, font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 3)
	return label


func _button(parent: Control, caption: String, action: Callable, primary: bool, height: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = height
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.focus_mode = Control.FOCUS_ALL
	if primary:
		button.theme_type_variation = &"CompanyPrimary"
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_button_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = _sans
	theme.default_font_size = 15
	theme.set_type_variation(&"CompanyPrimary", &"Button")
	theme.set_type_variation(&"CompanyTab", &"Button")
	theme.set_font_size(&"font_size", &"CompanyTab", 14)
	for type in [&"Button", &"CompanyPrimary", &"CompanyTab"]:
		var primary: bool = type == &"CompanyPrimary"
		var fill := GOLD if primary else Color("#11293b")
		var normal_text := INK if primary else WHITE
		var border := GOLD if primary else RULE
		var hover := Color("#ffe3ae") if primary else Color("#244458")
		var pressed := Color("#d9b178") if primary else Color("#22505a")
		for color_key in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
			theme.set_color(color_key, type, normal_text)
		theme.set_color(&"font_disabled_color", type, MUTED)
		var pad := Vector2(5, 6) if type == &"CompanyTab" else Vector2(12, 6)
		theme.set_stylebox(&"normal", type, FlightStyle._style(fill, border, 6, pad))
		theme.set_stylebox(&"hover", type, FlightStyle._style(hover, border, 6, pad))
		theme.set_stylebox(&"pressed", type, FlightStyle._style(pressed, TEAL, 6, pad))
		theme.set_stylebox(&"hover_pressed", type, FlightStyle._style(pressed, TEAL, 6, pad))
		theme.set_stylebox(&"disabled", type, FlightStyle._style(Color("#152337"), RULE, 6, pad))
		var focus := FlightStyle._style(Color.TRANSPARENT, TEAL, 7)
		focus.set_border_width_all(2)
		theme.set_stylebox(&"focus", type, focus)
	return theme


func _meter(parent: Control, color: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.max_value = 1.0
	meter.step = 0.001
	meter.show_percentage = false
	meter.custom_minimum_size.y = 6.0
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background", FlightStyle._style(Color("#0b1826"), RULE, 3))
	meter.add_theme_stylebox_override("fill", FlightStyle._style(color, Color.TRANSPARENT, 3))
	parent.add_child(meter)
	return meter


func _money(amount: int) -> String:
	return "%d kr" % amount
