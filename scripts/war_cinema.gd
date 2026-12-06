extends Node3D

signal finished

const Actor := preload("res://scripts/company_actor.gd")
const Aircraft := preload("res://scripts/company_craft.gd")
const Style := preload("res://scripts/hud.gd")
const APRICOT := Color("#f6c17d")
const MINT := Color("#88e9d6")
const STEEL := Color("#465970")
const PLASTER := Color("#bda687")
const GLOW := Color("#ff9456")

# Each beat names its camera subject. The edit cuts as the speaker or the
# subject of their recollection changes.
const REELS := [
	[["wide","Selin","Pazar sabahı sarı torbaya üç sokak sığıyor. En üste çocukların resimlerini koy."],["detail","Pilot","Bir mektubun mührüne kırmızı ip bağlanmış."],["partner","Selin","İskeledeki terzinindir. Her salı o ipi geri gönderir."]],
	[["detail","Mert","Duydun mu? Çark iki kere tıkladı. Eskiden burada suya saat kurardık."],["partner","Mert","Filtreleri bugün götürürsek depoyu gece kapatmaları gerekmez."],["fly","Pilot","Öğlen yemeğinde çeşmenin başında görüşürüz."]],
	[["detail","Narin","Ruloyu kenarından tut. Son şarkıyı büyükannem delmiş."],["pilot","Pilot","Şu kesik kesik ses de müziğin içinde mi?"],["partner","Narin","Korodaki çocuklara sorarsın. Fişi almayı unutma. Geçen sefer sana şarkı söyleyip geçiştirdiler."]],
	[["pass","Selin · telsiz","Merkeze dönme! Külova az önce imdat çağrısı verdi. Bulutun altına in, o sesi bul."],["wide","Suna · yer istasyonu","Külova konuşuyor. Aşağıda pist arama. Kuru meydan bizim limanımız."],["detail","Pilot","Haritamda meydanın yerinde yalnızca bir yanık izi var."]],
	[["tram","Suna","Son tramvay tam durağında kaldı. İnsanlar zili çalıyor. Makinist de içeride mahsur."],["detail","Narin","Pencerede bir el var. Hâlâ sarı biletini tutuyor."],["partner","Suna","İkisini de al. Külova durağında bekliyorum."]],
	[["pass","Narin","Kadran Meclisi'nin jetleri çift uçuyor. Güneş doğunca yerde tek gölge görünüyor."],["radio","Suna · telsiz","Boşaltma pistinin ışıklarını kapatıyorum. Hepimiz içeri girdik."],["fly","Narin","Gölge bizim kanada değdi. Buradan sonrasını biz tutacağız."]],
	[["wide","Suna","Bu tiyatroda en son bir çocuk oyunu oynandı. Perdeyi gece sargı bezi yaptık."],["detail","Mert","Sahnenin altında radyo güç alıyor. Bir, iki..."],["partner","Suna","Bizi duyan bir ev varsa penceresine bir ışık koysun."]],
	[["giant","Narin","Hangarın duvarı yürüyor sandım. Sonra duvar gözünü açtı."],["detail","Suna","Çanboynuz sis çanı çalınca başını çeviriyor. İnsan sesine değil."],["giantclose","Pilot","Ayağını kaldırdı. Evlerin arasından çıkması için ona başka yol gösterelim."]],
	[["table","Suna","Klinikte son fener de titriyor. Hemşireler karanlıkta birbirini ayak sesinden tanıyor."],["partner","Suna","Fenerleri görüş alanına alınca haberi ver. Sabahı bekleyemeyecek bir doğum var."],["fly","Pilot","Pencerede yedek pili tutan eli görene kadar ayrılmam."]],
	[["wide","Mert","Savak kapansa iki mahallenin bodrumu su dolar."],["detail","Suna","Kadran'ın bekçi dronları su yükselirken bile nöbet değiştiriyor."],["pilot","Pilot","Yürüyüş yolunu bana bırak. Sen çarkın başında bekle."]],
	[["table","Suna","Sığınak kayıtlarında kimse numarayla yazılmazdı. Deftere bir bak."],["detail","Pilot","Aynı isim iki kere geçiyor. Birinde ‘döndü’ yazıyor."],["partner","Suna","İşte o yüzden son sayfayı da alacağız."]],
	[["pass","Mert","Şu beyaz kurye, Cam Güneş. Karnında eski savaştan kalma nükleer bir yük taşıyor."],["detail","Narin","Arşivdeki mühür yerinde. Tuz düzlüklerinde hâlâ boş bir iniş işareti yanıyor."],["fly","Pilot","Uçağın burnunu o beyazlığa döndürdüğümüzde herkes görecek."]],
	[["detail","Suna","Tuz taşının arkasında tatlı su var. Bak, toprağın rengi bile değişmiş."],["giantclose","Pilot","Çanboynuz durdu. Başını suyun kokusuna çevirdi."],["giant","Suna","Büyüdüğünde dereyi de adaları da hatırlasın."]],
	[["wide","Narin","Su duvar izlerini yuttu. Şimdi sokakların adları bacalarda yazıyor."],["detail","Suna","Üç fener var. Biri bize doğru sallanıyor, biri çatıya bağlanmış."],["fly","Pilot","Üçüncüsü küçücük. Onu gözden kaybetme."]],
	[["pass","Narin","Kadran jetleri kırmızı şeritlerin arasından çıkıyor. Ray makasını havaya çizmiş gibiler."],["pilot","Pilot","Aşağıda ışıklar birer birer sönüyor. Sığınak kapıları kapanmış."],["fly","Narin","İnsanların üstünden geçip gitmelerine izin vermeyeceğiz."]],
	[["tram","Mert","Rayların sesinden mahalleni bulabilir misin? Bizim istasyonda iki kısa, bir uzun vururdu."],["table","Suna","Öndeki vagon battaniye, arkadaki çocuk dolu. İkisi de aynı yere gidecek."],["convoy","Pilot","Makas döndü. Bu kez trenin arkasında kimse kalmasın."]],
	[["wide","Selin · telsiz","Göğe açılan kapıyı ilk kapatanlardan biriydim. O zaman geri döneceğimize inanmıştım."],["detail","Mert","Üç ışık sırayla yanarsa iskelenin hâlâ bir omurgası var demektir."],["partner","Suna","Bugün kapıyı iki taraftan da tutuyoruz."]],
	[["convoy","Suna","Kafiledeki küçük uçakların burnuna birer çocuk kendi adını yazdı."],["detail","Pilot","En arkadakinin harfleri hâlâ ıslak."],["pass","Narin","İskele Birliği hazır. Her ses burada mı?"],["fly","Selin · telsiz","Sayı tutmuyorum artık. İsimleri tek tek duyana kadar hat açık kalacak."]],
	[["wide","Pilot","İskele böyle kokmazdı. Fesleğenin yerinde erimiş cam var."],["alien","Narin","Gölgeler ayın önünde duruyor. Seslerini radyoda duyuyor musun?"],["detail","Mert","Sönük Koro gemilere inmiş. Yangının arkasında hâlâ bir pencere yanıp sönüyor."]],
	[["wide","Suna","Yeraltında öğrendiğimiz işareti burada da tanıdılar. İki kısa, bir uzun."],["detail","Narin","Kırmızı atkı hangarın çatısında. İnsanları o merdivende toplayabiliriz."],["alien","Pilot","Işıkları kapatmayın. Dumanın içinden geri döneceğiz."]],
	[["detail","Pilot","İlk seferde geri gelen kırmızı ip... Biri hâlâ masaya bağlıyor."],["partner","Selin","Kafileyi gördüm. Boyaların hepsi akmış ama isimler yerinde."],["pilot","Pilot","Sana defterini getireceğim. O son satırı birlikte yazacağız."]],
	[["table","Pilot","Al, posta defterin. Bugünkü seferi nereye yazayım?"],["partner","Selin","Eskiden ilk sayfaya hep kendi adımı yazardım. Çocuklardan birine ver. İlk sayfa onun olsun."],["pilot","Pilot","Peki senin adın?"],["farewell","Selin","Biri o kırmızı ipi düğümlerken beni hatırlarsa yeter."],["still","Pilot","Selin'in eli defterden kaydı. Nefesi durdu. İlk boş sayfaya adını yazdım."]],
]

const OBJECTS := ["mailbag","filter","music","map","ticket","radar","radio","bell","lantern","wheel","ledger","seal","water","lantern","radar","ticket","switch","manifest","ash","lantern","thread","ledger"]
const PARTNERS := ["selin","mert","narin","suna","suna","narin","suna","suna","suna","suna","suna","narin","suna","suna","narin","suna","suna","suna","mert","narin","selin","selin"]
const PLANES := ["marti","kervan","marti","marti","turna","simsek","marti","fener","kervan","marti","marti","simsek","fener","turna","simsek","kervan","marti","kervan","simsek","turna","marti","marti"]

var active := false
var chapter := 0
var shot_index := 0
var _clock := 0.0
var _elapsed := 0.0
var _duration := 0.0
var _stage: Node3D
var _camera: Camera3D
var _return: Camera3D
var _plane: Aircraft
var _pilot: Actor
var _partner: Actor
var _prop: Node3D
var _moving: Node3D
var _column: Node3D
var _beast: Node3D
var _lights: Array[MeshInstance3D] = []
var _signal_lamp: MeshInstance3D
var _ui: CanvasLayer
var _chapter_title: Label
var _speaker: Label
var _line: Label
var _next: Button
var _curtain: ColorRect
var _tone: AudioStreamPlayer
var _readout: Label
var _materials: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	set_process_input(false)
	_build_overlay()
	_tone = AudioStreamPlayer.new()
	add_child(_tone)
	if AudioServer.get_bus_index(&"Mavi Saat Effects") >= 0:
		_tone.bus = &"Mavi Saat Effects"
	_tone.volume_db = -17.0


func play(number: int, title: String, anchor: Vector3, return_camera: Camera3D) -> void:
	stop()
	chapter = clampi(number, 1, REELS.size())
	_return = return_camera
	_stage = Node3D.new()
	add_child(_stage)
	# Film sets are above the playable atmosphere so the montage can cut from a
	# cockpit to a roof without teleporting the pilot or changing world state.
	_stage.global_position = anchor + Vector3.UP * 3400.0
	_camera = Camera3D.new()
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.near = 0.05
	_camera.far = 190.0
	_stage.add_child(_camera)
	_build_set()
	_camera.make_current()
	_chapter_title.text = title if chapter != 22 else "Son posta"
	_clock = 0.0
	active = true
	_ui.show()
	set_process(true)
	set_process_input(true)
	_cut(0)


func stop() -> void:
	active = false
	set_process(false)
	set_process_input(false)
	if is_instance_valid(_ui):
		_ui.hide()
	if is_instance_valid(_return) and _return.is_inside_tree():
		_return.make_current()
	_return = null
	if is_instance_valid(_stage):
		remove_child(_stage)
		_stage.queue_free()
	_stage = null
	_moving = null
	_column = null
	_beast = null
	_signal_lamp = null
	_lights.clear()
	if is_instance_valid(_tone):
		_tone.stop()


func _finish() -> void:
	if active:
		stop()
		finished.emit()


func _advance() -> void:
	if not active:
		return
	if shot_index + 1 >= REELS[chapter - 1].size():
		_finish()
	else:
		_cut(shot_index + 1)


func _input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()


func _cut(index: int) -> void:
	shot_index = index
	_elapsed = 0.0
	var beats: Array = REELS[chapter - 1]
	var beat: Array = beats[index]
	_speaker.text = beat[1]
	_line.text = beat[2]
	_readout.text = "%d / %d" % [index + 1, beats.size()]
	_next.text = "Bitir" if index == beats.size() - 1 else "İlerle"
	_duration = clampf(_line.text.length() / 14.0 + 1.45, 4.4, 9.0)
	if _speaker.text.begins_with("Pilot"):
		_pilot.interact()
	else:
		_partner.interact()
	if index == 0 or beat[0] in ["radio", "alien", "still"]:
		_tone.stream = preload("res://assets/audio/ops-pulse.wav") if beat[0] == "alien" else preload("res://assets/audio/gate.wav")
		_tone.pitch_scale = 0.68 if chapter > 18 else 0.88
		_tone.play()
	_pose(0.0)


func _process(delta: float) -> void:
	if not active:
		return
	_clock += delta
	_elapsed += delta
	if _elapsed >= _duration:
		_advance()
	else:
		_pose(delta)


func _pose(delta: float) -> void:
	var beat: Array = REELS[chapter - 1][shot_index]
	var subject: String = beat[0]
	var t := smoothstep(0.0, 1.0, clampf(_elapsed / _duration, 0.0, 1.0))
	_animate_set(delta, t, subject)
	var target := Vector3(0, 1.5, -1.5)
	var offset := Vector3(10.0, 4.8, 14.0)
	var drift := Vector3(-2.4, -0.7, -2.0)
	var field := 49.0
	match subject:
		"detail", "table", "radio":
			target = _prop.position + Vector3(0, 0.33, 0)
			offset = Vector3(2.3, 1.5 if subject != "table" else 3.2, 2.4)
			drift = Vector3(-0.85, -0.27, -0.5)
			field = 39.0
		"partner", "pilot", "farewell", "still":
			var person: Actor = _pilot if subject == "pilot" else _partner
			target = person.position + Vector3.UP * 1.50
			offset = Vector3(1.9 if subject == "pilot" else -1.85, 0.13, 1.65)
			drift = Vector3(0.24, -0.02, -0.42)
			field = 38.0
			if subject == "farewell" or subject == "still":
				target.y -= 0.34 * (t if subject == "farewell" else 1.0)
				field = 32.0 if subject == "farewell" else 43.0
				if subject == "still":
					drift = Vector3(-0.6, 0.8, 2.5)
		"fly", "pass":
			target = _plane.position
			offset = Vector3(5, 1.4, 5.8) if subject == "pass" else Vector3(-5, 1.7, -5.8)
			drift = Vector3(1.4, 1.0, -1.6)
			field = 46.0
		"giant", "giantclose":
			target = _beast.position + (Vector3(1.7, 4.35, 0) if subject == "giantclose" else Vector3(0, 3.4, 0))
			offset = Vector3(7.0, -2.1, 10.0) if subject == "giant" else Vector3(4.2, 1.25, 7.0)
			drift = Vector3(-1.7, 1.0, -1.5)
		"tram", "convoy", "alien":
			target = _column.position + (Vector3(1.4,0.1,0) if subject == "alien" else Vector3.UP * 1.05)
			offset = Vector3(5, 2.7, 10) if subject != "alien" else Vector3(3, -0.8, 7.2)
			drift = Vector3(-3, -0.5, -1)
	_camera.position = target + offset + drift * t
	_camera.look_at(_stage.to_global(target), Vector3.UP)
	_camera.fov = field
	_curtain.color.a = maxf(0.0, 1.0 - _elapsed / (0.55 if shot_index == 0 else 0.16))


func _animate_set(delta: float, t: float, subject: String) -> void:
	_pilot.animate(delta, Vector3.ZERO, false)
	if chapter != 22 or subject != "still":
		_partner.animate(delta, Vector3.ZERO, false)
	if chapter == 22 and subject in ["farewell", "still"]:
		var slump := t if subject == "farewell" else 1.0
		_partner.rotation.z = slump * 0.39
		_partner.position.y = -slump * 0.30
		for eye in _partner._eye:
			eye.scale.y = lerpf(1.0,0.05,slump)
		if _signal_lamp:
			_signal_lamp.visible = slump < 0.92
	var orbit := _clock * 0.093 + chapter * 0.37
	_plane.position = Vector3(sin(orbit) * 15.0, 4.6 + sin(_clock * 0.4) * 0.4, -10.0 + cos(orbit) * 5.0)
	_plane.rotation = Vector3(-0.03, atan2(-15.0 * cos(orbit),5.0 * sin(orbit)), sin(_clock * 0.66) * 0.12)
	_plane.update_fx(delta, 0.67, false, sin(_clock * 0.53) * 0.26)
	if _moving:
		match OBJECTS[chapter - 1]:
			"filter", "wheel", "music", "radar", "bell", "switch":
				_moving.rotation.z = sin(_clock * 1.4) * 0.20 if OBJECTS[chapter - 1] == "bell" else _clock * 0.57
			"thread", "manifest", "ticket", "ash":
				_moving.rotation.z = sin(_clock * 2.0) * 0.09
			"lantern", "seal", "water":
				_moving.position.y = 0.37 + sin(_clock * 1.8) * 0.055
	if _column:
		_column.position.x = -4.0 + sin(_clock * 0.12) * 5.0
		if chapter >= 19:
			_column.position.y = 6.0 + sin(_clock * 0.63) * 0.45
			_column.rotation.z = sin(_clock * 0.5) * 0.10
	if _beast:
		_beast.position.x = -5.0 + sin(_clock * 0.095) * 3.0
		_beast.rotation.z = sin(_clock * 0.82) * 0.035
	for i in _lights.size():
		_lights[i].scale.y = 0.84 + sin(_clock * 4.2 + i * 1.92) * 0.16


func _build_overlay() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 48
	add_child(_ui)
	var screen := Control.new()
	_ui.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	var top := Style._plate(screen, Color("#101c2aeb"), Color.TRANSPARENT, 0, Vector2(32, 6))
	Style._place(top, 0, 0, 1, 0, 0, 0, 0, 64)
	var row := Style._hbox(top, 18)
	var serif := Style._system_font(["Georgia", "Liberation Serif"], 400)
	var sans := Style._system_font(["Segoe UI", "Liberation Sans"], 600)
	var mono := Style._system_font(["Consolas", "Liberation Mono"], 500)
	_chapter_title = Style._label(row, "", 23, Style.WHITE, serif)
	_chapter_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_readout = Style._label(row, "", 15, Style.MUTED, mono)
	_film_button(row, "Sinematiği atla", _finish, sans)
	var lower := Style._plate(screen, Color("#0a1727f4"), Color.TRANSPARENT, 0, Vector2(34, 12))
	Style._place(lower, 0, 1, 1, 1, 0, -115, 0, 0)
	var contents := Style._hbox(lower, 22)
	var subtitle := Style._vbox(contents, 2)
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle.alignment = BoxContainer.ALIGNMENT_CENTER
	_speaker = Style._label(subtitle, "", 16, MINT, sans)
	_line = Style._label(subtitle, "", 24, Style.WHITE, sans)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next = _film_button(contents, "İlerle", _advance, sans)
	_curtain = ColorRect.new()
	screen.add_child(_curtain)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style._place(_curtain, 0, 0, 1, 1, 0, 64, 0, -115)
	_curtain.color = Color.BLACK
	_ui.hide()


func _film_button(parent: Control, text: String, action: Callable, font: Font) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(144.0, 50.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", Style._style(Color("#22394a"), Color("#526e7c"), 7, Vector2(12, 5)))
	button.add_theme_stylebox_override("hover", Style._style(Color("#325062"), MINT, 7, Vector2(12, 5)))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_set() -> void:
	var earth := chapter >= 4 and chapter <= 18
	var burned := chapter >= 19
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color("#355c7d") if not burned else Color("#443a58")
	gradient.sky_horizon_color = Color("#a3c5cb") if not earth else Color("#ceb59d")
	if burned:
		gradient.sky_horizon_color = Color("#b09191")
	gradient.ground_horizon_color = gradient.sky_horizon_color
	gradient.ground_bottom_color = Color("#514659")
	gradient.sun_angle_max = 7.0
	sky.sky_material = gradient
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a6bdd6")
	env.ambient_light_energy = 0.54
	env.fog_enabled = true
	env.fog_light_color = gradient.sky_horizon_color
	env.fog_density = 0.008 if earth else 0.005
	_camera.environment = env
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-33, -26, 0)
	light.light_color = Color("#ffe3ba") if not burned else Color("#ffd2af")
	light.light_energy = 1.0
	_stage.add_child(light)

	var floor_color := Color("#8b7968") if earth else Color("#83a79a")
	if burned:
		floor_color = Color("#635761")
	if earth:
		_box(_stage, Vector3(0,-0.95,0), Vector3(260,1.9,260), floor_color)
		_box(_stage, Vector3(0,0.005,-8), Vector3(180,0.04,4), Color("#525a60"))
	else:
		_cylinder(_stage, Vector3(0,-2.0,1), 17, 13, 4.0, floor_color, 14)
		_cylinder(_stage, Vector3(0,-6.5,1), 13, 5, 5.0, STEEL, 10)
	# Distant silhouettes are arranged around the set so a reverse shot never
	# falls off the edge of the fabricated town.
	for i in 12:
		var angle := TAU * i / 12.0 + chapter * 0.041
		var at := Vector3(cos(angle) * 47.0, -10.0 if earth else -7.0, sin(angle) * 47.0)
		var height := 18.0 + sin(i * 2.4 + chapter) * 8.0
		_cylinder(_stage, at, 2.5 if earth else 9.0, 22.0 if earth else 3.0, height, Color("#536475"), 7)
		if not earth:
			_cylinder(_stage, at + Vector3.UP * (height * 0.5), 7.0, 9.0, 0.8, Color("#92ac99"), 7)
	for i in 6:
		var x := (i - 2.5) * 4.1
		var z := -17.0 - absf(sin(i + chapter)) * 5.0 if earth else -9.0 - absf(sin(i + chapter)) * 4.0
		var h := 1.8 + fmod(float(chapter + i * 3), 4.0)
		var at := Vector3(x, 0, z)
		_box(_stage, at + Vector3.UP * h * 0.5, Vector3(3.2,h,2.7), Color("#8f7970") if earth or burned else Color("#ccae88"))
		_box(_stage, at + Vector3.UP * h, Vector3(3.4,0.22,2.9), STEEL)
		for w in 3:
			var window := at + Vector3(-1.0 + w, h * 0.63, 1.38)
			_box(_stage, window, Vector3(0.45,0.48,0.08), MINT if not burned else GLOW, true)
		if not earth and not burned:
			var awning := _box(_stage, at + Vector3(0,h*0.43,1.72), Vector3(3.05,0.13,0.88), Color("#537f81") if i%2 else Color("#bd794f"))
			awning.rotation.x = 0.17
			for stripe in 3:
				_box(awning,Vector3(-0.9+stripe*0.91,0.075,0),Vector3(0.24,0.018,0.84),PLASTER)
		elif i % 2 == 0:
			var broken := _box(_stage,at+Vector3(-0.68,h+0.47,0),Vector3(0.19,1.4,0.22),STEEL)
			broken.rotation.z = 0.38
			_box(_stage,at+Vector3(0.22,0.56,1.45),Vector3(0.88,1.13,0.11),Color("#483f47"))
		if burned:
			var ember := _cylinder(_stage, at + Vector3(0,h+0.57,0), 0.06, 0.77, 1.4, GLOW, 5, true)
			_lights.append(ember)
			var smoke := _oval(_stage, at + Vector3(0.5,h+2,0), Vector3(1.8,1.2,1.6), Color("#675d65"))
			smoke.rotation.z = 0.3
	for i in 4:
		var x := -9.0 + 6.0 * i
		_box(_stage, Vector3(x,0.09,-6.1), Vector3(1.75,0.08,0.16), APRICOT)
	_dress_foreground(earth, burned)
	if chapter in [5,16]:
		_railway()
	elif chapter in [7,11]:
		for side in [-1.0,1.0]:
			_box(_stage, Vector3(side*4.8,2,-4.9), Vector3(1.8,4.0,0.3), Color("#874657"))
			_box(_stage, Vector3(side*4.85,0.15,-4.9), Vector3(2.2,0.3,2.0), STEEL)
	elif chapter in [10,13,14]:
		_box(_stage, Vector3(-5.4,0.08,-2.2), Vector3(3.1,0.12,14), Color("#38878c"))
		for i in 5:
			_box(_stage, Vector3(-5.1,0.15,-6.4+i*2.1), Vector3(1.7,0.025,0.10), Color("#9ac7bb"))
	elif chapter in [4,17,18]:
		for side in [-1.0,1.0]:
			_box(_stage, Vector3(side*6,4,-7), Vector3(0.7,8,1.0), STEEL)
			_box(_stage, Vector3(side*6,7.5,-7), Vector3(1.0,0.24,1.2), MINT, true)
		_box(_stage, Vector3(0,7.8,-7), Vector3(12.6,0.6,0.9), STEEL)

	_prop = Node3D.new()
	_stage.add_child(_prop)
	_prop.position = Vector3(0,0.86,-0.6)
	_box(_stage,_prop.position - Vector3.UP * 0.17, Vector3(2.9,0.33,1.9), Color("#605254") if burned else Color("#765844"))
	for x in [-1.1,1.1]:
		for z in [-0.7,0.7]:
			_box(_stage,Vector3(x,0.36,z-0.6),Vector3(0.12,0.72,0.12),STEEL)
	_make_prop(OBJECTS[chapter - 1])
	_pilot = _person("pilot",Vector3(-1.55,0,1.3),-1.9)
	_partner = _person(PARTNERS[chapter - 1],Vector3(1.35,0,0.72),1.84)
	_pilot.look_at_target(_stage.to_global(_partner.position + Vector3.UP * 1.54))
	_partner.look_at_target(_stage.to_global(_pilot.position + Vector3.UP * 1.55))
	if chapter == 22:
		_box(_stage,Vector3(1.7,0.25,0.6),Vector3(0.7,0.5,1.1),STEEL)
		_signal_lamp = _oval(_prop,Vector3(-0.61,0.14,-0.07),Vector3(0.19,0.2,0.19), MINT, true)
	if chapter in [8,13]:
		_make_beast()
	if chapter in [5,16,18,19,20]:
		_make_column()
	_plane = Aircraft.new()
	_plane.configure(PLANES[chapter - 1])
	_stage.add_child(_plane)
	_plane.scale = Vector3.ONE * 1.24
	_plane.set_landing_gear(false)
	_plane.set_mission_rig({"rotor_active": true})
	_plane.visible = chapter != 22


func _dress_foreground(earth: bool, burned: bool) -> void:
	# Contact pools and the apron seams keep the reading of scale in wide shots.
	var shade := Color("#788d85")
	if earth or burned:
		shade = Color("#75635c") if earth else Color("#514d56")
	_cylinder(_stage,Vector3(0,0.014,-0.62),1.71,1.71,0.025,shade,14)
	for spot in [Vector3(-1.55,0.016,1.3),Vector3(1.35,0.016,0.72)]:
		_cylinder(_stage,spot,0.44,0.44,0.025,shade,12)
	for i in 4:
		_box(_stage,Vector3(-2.6+i*2.08,0.018,3.3),Vector3(1.8,0.022,0.075),shade)
	for side in [-1,1]:
		var base := Vector3(side*4.0,0,-2.6)
		_box(_stage,base+Vector3(0,0.30,0),Vector3(1.2,0.61,0.79),Color("#7d6555"))
		for stripe in [-1,1]:
			_box(_stage,base+Vector3(stripe*0.37,0.31,0),Vector3(0.09,0.63,0.81),STEEL)
		if not earth and not burned:
			for leaf in 3:
				var stem := _oval(_stage,base+Vector3(-0.31+leaf*0.30,0.86,0),Vector3(0.41,0.72,0.35),Color("#57816c"))
				stem.rotation.z = (leaf - 1)*0.39
		else:
			var mast := _cylinder(_stage,base+Vector3(0.20,1.45,0),0.045,0.075,2.0,STEEL,7)
			var ribbon := _box(mast,Vector3(0.26,0.69,0),Vector3(0.59,0.27,0.035),Color("#ae605d") if burned else Color("#88ac98"))
			ribbon.rotation.z = -0.15
	# String lamps identify the unburnt upper docks. In the occupied city the
	# broken mast hangs down, leaving only two of the old lights alive.
	if not earth:
		for i in 2:
			var pole := _cylinder(_stage,Vector3(-7.6+i*14.9,2.55,-5.0),0.08,0.13,5.1,STEEL,8)
			if burned:
				pole.rotation.z = -0.12 if i == 0 else 0.09
		for i in 6:
			var u := i / 5.0
			var h := 4.92 - sin(u*PI)*1.00
			var beam := _box(_stage,Vector3(-6.4+i*2.52,h,-5.0),Vector3(2.6,0.045,0.046),STEEL)
			beam.rotation.z = -cos(u*PI)*0.20
			if not burned or i % 3 == 0:
				_oval(_stage,Vector3(-6.4+i*2.52,h-0.15,-5.0),Vector3(0.16,0.23,0.16),APRICOT,true)


func _person(role: String, at: Vector3, yaw: float) -> Actor:
	var actor := Actor.new()
	actor.configure("mert" if role == "suna" else role)
	_stage.add_child(actor)
	actor.position = at
	actor.rotation.y = yaw
	if role == "suna":
		# The refuge lead wears the railway's jade hood and station scarf.
		_oval(actor,Vector3(0,1.69,0.033),Vector3(0.34,0.28,0.31),Color("#307d71"))
		_box(actor,Vector3(0,1.32,-0.132),Vector3(0.27,0.14,0.12), Color("#d6b76f"))
	return actor


func _make_prop(kind: String) -> void:
	var wood := Color("#ae804e")
	var paper := Color("#f0d6a5")
	var red := Color("#d95c57")
	match kind:
		"mailbag":
			_oval(_prop,Vector3(0,0.35,0),Vector3(1.35,0.72,0.82),Color("#dba750"))
			_ring(_prop,Vector3(0,0.6,0),0.44,0.49,wood)
			for i in 3:
				var letter := _box(_prop,Vector3(-0.19 + i * 0.19,0.65,-0.08+i*0.07),Vector3(0.40,0.27,0.035),paper)
				letter.rotation.z = -0.20 + i * 0.12
				_oval(letter,Vector3(0,0,0.025),Vector3(0.083,0.075,0.02),red)
			_box(_prop,Vector3(0.53,0.56,0.10),Vector3(0.10,0.22,0.06),red)
		"filter","wheel","switch":
			_box(_prop,Vector3(0,0.26,0),Vector3(1.05,0.5,0.68),STEEL)
			_moving = _ring(_prop,Vector3(0,0.56,0.38),0.31,0.41,APRICOT)
			for i in 4:
				var spoke := _box(_moving,Vector3.ZERO,Vector3(0.73,0.045,0.035), APRICOT)
				spoke.rotation.z = i * PI/4.0
			if kind == "switch":
				for i in 3:
					_oval(_prop,Vector3(-0.31+i*0.31,0.82,-0.19),Vector3.ONE*0.16,MINT,true)
		"music":
			_box(_prop,Vector3(0,0.17,0),Vector3(1.5,0.34,0.76),wood)
			_moving = _cylinder(_prop,Vector3(0,0.48,0),0.27,0.27,0.96,paper,18)
			_moving.rotation.z = PI/2.0
			for i in 9:
				_box(_prop,Vector3(-0.48+i*0.12,0.55,0.29),Vector3(0.052,0.06,0.12),STEEL)
		"radar","radio":
			_box(_prop,Vector3(0,0.37,0),Vector3(1.33,0.74,0.50),STEEL)
			_box(_prop,Vector3(-0.17,0.42,0.27),Vector3(0.72,0.39,0.03),Color("#72c9b6"),true)
			_moving = _ring(_prop,Vector3(0.42,0.42,0.29),0.08,0.14,APRICOT)
			_box(_moving,Vector3(0,0.075,0.02),Vector3(0.04,0.12,0.02),paper)
			var antenna := _box(_prop,Vector3(0.5,1.0,0),Vector3(0.035,0.84,0.035),APRICOT)
			antenna.rotation.z = -0.27
		"thread","ash":
			_box(_prop,Vector3(-0.15,0.17,0),Vector3(1.09,0.32,0.72),wood.darkened(0.38) if kind == "ash" else wood)
			_moving = _box(_prop,Vector3(0.24,0.29,0.19),Vector3(0.21,0.62,0.15),red)
			_ring(_prop,Vector3(0.24,0.48,0.14),0.11,0.15,red)
			for i in 4:
				_box(_moving,Vector3(-0.08+i*0.05,-0.36,0),Vector3(0.025,0.13,0.03),red)
		"bell":
			var frame := _box(_prop,Vector3(0.40,0.61,0),Vector3(0.09,1.22,0.09),STEEL)
			_box(frame, Vector3(-0.38,0.56,0),Vector3(0.85,0.10,0.09),STEEL)
			_moving = _cylinder(_prop,Vector3(-0.12,0.65,0),0.10,0.42,0.66,APRICOT,14)
			_oval(_moving,Vector3(0,-0.33,0),Vector3.ONE*0.26,wood)
		"lantern","water","seal":
			_box(_prop,Vector3(0,0.11,0),Vector3(1.2,0.22,0.68),STEEL)
			for i in 3:
				var tint := [MINT,APRICOT,red][i] as Color
				var bottle := _cylinder(_prop,Vector3(-0.4+i*0.4,0.40,0),0.14,0.16,0.43,tint,10,kind in ["lantern","seal"])
				_cylinder(bottle,Vector3(0,0.24,0),0.10,0.11,0.09,STEEL,10)
				if i == 1:
					_moving = bottle
		_: # Route chart, ticket punch, manifest and the final open ledger.
			_box(_prop,Vector3(0,0.06,0),Vector3(1.45,0.12,0.88), Color("#80554f"))
			for side in [-1,1]:
				var page := _box(_prop,Vector3(side*0.31,0.17,0),Vector3(0.63,0.13,0.85),paper)
				page.rotation.z = side * -0.07
				for i in 4:
					_box(page,Vector3(0,0.071,-0.23+i*0.14),Vector3(0.48-i*0.035,0.014,0.023),STEEL)
			_moving = _box(_prop,Vector3(0.52,0.25,-0.05),Vector3(0.12,0.023,0.80),red)
			if kind == "map":
				_oval(_prop,Vector3(-0.2,0.29,0.18),Vector3.ONE*0.14,GLOW,true)


func _railway() -> void:
	for i in 14:
		_box(_stage,Vector3(-14+i*2.0,0.06,-4.0),Vector3(0.28,0.12,2.3),Color("#775c4e"))
	for side in [-1,1]:
		_box(_stage, Vector3(0,0.16,-4.0+side*0.7),Vector3(30,0.12,0.12),STEEL)


func _make_column() -> void:
	_column = Node3D.new()
	_stage.add_child(_column)
	_column.position = Vector3(-4.0,0.2,-4.0)
	if chapter in [5,16]:
		for i in (2 if chapter == 16 else 1):
			var car := _box(_column,Vector3(-i*4.9,1.17,0),Vector3(4.5,1.53,1.66),Color("#578582") if i == 0 else Color("#aa7964"))
			_box(car,Vector3(0,0.81,0),Vector3(4.7,0.14,1.85),PLASTER)
			for w in 5:
				_box(car,Vector3(-1.63+w*0.81,0.21,0.838),Vector3(0.62,0.62,0.04),MINT)
			for axle in [-1.55,1.55]:
				var wheel := _cylinder(car,Vector3(axle,-0.88,0),0.32,0.32,1.66,STEEL,10)
				wheel.rotation.x = PI/2.0
		return
	_column.position.y = 4.5
	for i in (3 if chapter == 18 else 4):
		var shape := Node3D.new()
		_column.add_child(shape)
		shape.position = Vector3(i*3.4, sin(i)*1.1,-absf(i-1.5)*1.8)
		if chapter == 18:
			_oval(shape,Vector3.ZERO,Vector3(2.8,0.63,0.86),PLASTER)
			_box(shape,Vector3(0,0,0),Vector3(0.64,0.11,3.4),MINT)
			_box(shape,Vector3(-0.9,0.33,0),Vector3(0.48,0.71,0.12),APRICOT)
		else:
			_oval(shape,Vector3.ZERO,Vector3(1.3,0.66,2.5), Color("#514368"))
			var halo := _ring(shape,Vector3(0,0,0),0.92,1.01,Color("#db9cf5"),true)
			halo.rotation.z = 0.38
			for side in [-1,1]:
				var fin := _cylinder(shape,Vector3(side*0.72,0,0.22),0.04,0.31,1.31,Color("#70587b"),3)
				fin.rotation = Vector3(0.32,0,side * -0.95)
			_oval(shape,Vector3(0,-0.2,0),Vector3(0.50,0.33,0.65),Color("#f1c0f8"),true)


func _make_beast() -> void:
	_beast = Node3D.new()
	_stage.add_child(_beast)
	_beast.position = Vector3(-5,0,-6)
	var hide := Color("#627d62")
	_oval(_beast,Vector3(0,2.9,0),Vector3(5.0,3.0,2.3),hide)
	_oval(_beast,Vector3(2.1,4.0,0),Vector3(1.8,1.65,1.62),hide.lightened(0.13))
	for side in [-1,1]:
		_oval(_beast,Vector3(2.69,4.2,0.65*side),Vector3(0.27,0.25,0.14),MINT,true)
		var horn := _cylinder(_beast,Vector3(2.40,5.14,0.65*side),0.11,0.31,1.65,APRICOT,7)
		horn.rotation.z = -0.50
		horn.rotation.x = side*0.28
		for leg in [-1,1]:
			_oval(_beast,Vector3(leg*1.47,1.24,side*0.72),Vector3(0.88,2.7,0.86),hide.darkened(0.14))
	for i in 5:
		_cylinder(_beast,Vector3(-1.72+i*0.62,4.43,0),0.06,0.38,0.65,Color("#9da588"),6)


func _box(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _mesh(parent,mesh,at,tint,glow)


func _oval(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color, glow := false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 5
	mesh.radius = 0.5
	mesh.height = 1.0
	var placed := _mesh(parent,mesh,at,tint,glow)
	placed.scale = dimensions
	return placed


func _cylinder(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, tint: Color, sides := 12, glow := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return _mesh(parent,mesh,at,tint,glow)


func _ring(parent: Node3D, at: Vector3, inner: float, outer: float, tint: Color, glow := false) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 18
	mesh.ring_segments = 6
	var placed := _mesh(parent,mesh,at,tint,glow)
	placed.rotation.x = PI/2.0
	return placed


func _mesh(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, tint: Color, glow: bool) -> MeshInstance3D:
	var key := tint.to_html() + ("+" if glow else "")
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.86
		material.emission_enabled = glow
		if glow:
			material.emission = tint
			material.emission_energy_multiplier = 0.48
		_materials[key] = material
	var placed := MeshInstance3D.new()
	placed.mesh = mesh
	placed.material_override = _materials[key]
	placed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	placed.position = at
	parent.add_child(placed)
	return placed
