extends Node3D

const DECK := 4.1
const LEVEL_COUNT := 3
const RUN := 7.35
const STAIR_WIDTH := 2.56

const BUILDINGS := {
	"hub_ops": {"title": "Mavi Hat Operasyon", "type": "ops", "size": Vector2(28, 30), "accent": "357779", "door": 3.3},
	"hub_hangar": {"title": "Uçuş Bakım Hangarı", "type": "hangar", "size": Vector2(30, 32), "accent": "48677e", "door": 6.8},
	"liman": {"title": "Kıyı Yük Terminali", "type": "port", "size": Vector2(22, 24), "accent": "486f78", "door": 3.4},
	"gozlemevi": {"title": "Yelken Gözlemevi", "type": "observatory", "size": Vector2(22, 24), "accent": "3f6283", "door": 3.2},
	"iskele": {"title": "Doğu İskele İstasyonu", "type": "pier", "size": Vector2(22, 24), "accent": "4b7374", "door": 3.4},
	"sinyal": {"title": "Ada Sinyal Dairesi", "type": "signal", "size": Vector2(22, 24), "accent": "5f687e", "door": 3.2},
	"ruzgar_pisti": {"title": "Rüzgâr Ölçüm Evi", "type": "wind", "size": Vector2(22, 24), "accent": "4d7b76", "door": 3.2},
	"enkaz": {"title": "Burun Kurtarma İstasyonu", "type": "rescue", "size": Vector2(22, 24), "accent": "a16855", "door": 3.4},
}

const CONTENT := {
	"ops": [
		[["Görev masası", "terminal", "Ada sözleşmeleri, teslimat rotaları ve filo erişimi bu masadan açılır."], ["Yolcu defteri", "log", "Narin bu sabah Doğu İskelesi’ne giden ekiplerin isimlerini kaydetti."]],
		[["Bölge planlama", "console", "Kıyı ve geçit rotalarının iniş alanları haritada sarıyla gösteriliyor."], ["Rüzgâr penceresi", "window", "Bu kat, pistteki kalkışları ve karşı sırttan gelen bulutları görebilecek konumda."]],
		[["Gece frekansı", "radio", "Selin yedek telsizi gece nöbetine ayırmış. Cihazın başında üs ve limanın çağrı ışıkları yanıyor."], ["Kule panoraması", "view", "Üs hangarından gözlemevine uzanan rotanın aydınlık noktalarını buradan seçebilirsin."]],
	],
	"hangar": [
		[["Bakım tezgâhı", "workbench", "Mert’in anahtarları ve yedek gösterge camları iniş denetimleri için hazır."], ["Filo terminali", "terminal", "Uçak alabilir, aktif uçağı değiştirebilir ve filoyu yükseltebilirsin."]],
		[["Yedek parçalar", "locker", "Raflarda Martı ve Kervan için pervane pabuçları ile değişim bataryaları var."], ["Bakım günlüğü", "log", "Martı’nın sağ freni ayarlandı. Şahin için ikinci bir pervane dengesi testi bekliyor."]],
		[["Test konsolu", "console", "Ekranda itki rezervi, fren gecikmesi ve kısa pist denemelerinin kayıtları var."], ["Pist gözetleme", "view", "Kapı önündeki taksi çizgisi, pistin güney ucuna kadar burada görünüyor."]],
	],
	"port": [
		[["Kargo teslim masası", "terminal", "Soğuk zincir ve bakım kutularının teslim belgeleri burada tutuluyor."], ["Isı dolabı", "locker", "Aşı kasaları kalkışa kadar sabit sıcaklıkta saklanıyor."]],
		[["Yük cetveli", "log", "Gözcüler kasa ağırlığını ve uçağa bağlanan kancaları teslimattan önce kaydediyor."], ["Depo tezgâhı", "workbench", "Üç ayrı yük ağı ve nemden korunmuş bir takım bağlantı kayışı hazır."]],
		[["Liman frekansı", "radio", "İniş uyarılarını pistonlu bir yedek vericiyle üs hangarına aktarıyorlar."], ["Rıhtım seyri", "view", "Depolardan yaklaşma şamandıralarına kadar bütün kıyı hattı camın önünde açılıyor."]],
	],
	"observatory": [
		[["Gözlemevi arşivi", "log", "Ada’nın işaretlediği eski bakım dosyaları ve iki istasyonun ortak imzası burada saklanıyor."], ["İstasyon terminali", "terminal", "Gözlemevi uçuş alanının ve açık rotaların bilgileri burada tutuluyor."]],
		[["Anten masası", "workbench", "Yedek vericinin frekans kadranı test kablosuna bağlı. Geceden kalan parazit çizgisi ekranda duruyor."], ["Ölçüm konsolu", "console", "Gözlemevi, geçit ve sinyal adasından gelen darbeleri bu ekranda karşılaştırıyor."]],
		[["Kubbeli optik", "view", "Optik sehpa dar bulut geçitlerini ve limanın yön ışıklarını izlemek için kullanılıyor."], ["Rasat günlüğü", "log", "Tarih sıralı gözlemlerde geçit üstünde peş peşe iki uzun ışık kaydı var."]],
	],
	"pier": [
		[["İskele kabul noktası", "terminal", "Buraya getirilen kargolar ve beklenen uçaklar istasyon ekranında görünüyor."], ["Yedek fener dolabı", "locker", "İniş çizgisi kesilirse kullanılmak üzere taşınabilir işaret lambaları bekliyor."]],
		[["Nöbet çizelgesi", "log", "Gece nöbeti iki vardiya. Rüzgâr sırtından geç gelen her uçak için pist ışığı açık bırakılıyor."], ["Doğu görüş hattı", "window", "İskele yelken direkleri ve doğu yaklaşması camın hemen altında."]],
		[["İskele teleskobu", "view", "Açık havada Enkaz Burnu’na kadar küçük fenerlerin sırası izlenebiliyor."], ["Yer haberleşmesi", "radio", "Bu set iskele gözcülerini kıyı limanına bağlıyor."]],
	],
	"signal": [
		[["Bakım konsolu", "console", "Ada, sahra anteninin güç değişimlerini kalkış günlüğüne işliyor."], ["Sahra takımı", "locker", "Su geçirmez işaret çantası, battaniye ve yaka feneri burada duruyor."]],
		[["Ada’nın defteri", "log", "Bakım notlarında telsiz parazitinin gece vardiyasının başında yoğunlaştığı yazıyor."], ["Güç tezgâhı", "workbench", "Antenin yedek pil yuvası ve ikinci frekans düğmesi sökülmüş durumda."]],
		[["Sinyal kule seti", "radio", "Fenerin yardım sinyali burada kaydedilen üç kısa darbeden oluşuyor."], ["Ada panoraması", "view", "Yüksek cepheden en yakın iki fenerin ışıkları aynı anda görünüyor."]],
	],
	"wind": [
		[["Ölçüm evi terminali", "terminal", "Rüzgâr sırtındaki açık koridordan geçen ekipler burada kaydediliyor."], ["Saha ünitesi", "locker", "Yedek rüzgâr ölçeği ve koruyucu başlıklar iç rafta asılı."]],
		[["Gövde titreşimi", "console", "Grafikte kuzey yamaçtan esen rüzgârın şiddeti ve güvenli irtifa aralığı gösteriliyor."], ["Kanat ucu notları", "log", "Narin bu noktadan önce yönünü sabitlemeyi ve görüşü kaybedince acele etmemeyi not etmiş."]],
		[["Geçit görüşü", "view", "Tepedeki çizgiler kestirme hava koridorunu ve yan rüzgârı anlamak için konmuş."], ["Rüzgâr seti", "radio", "Ölçüm verileri düşük güçte bile limana ve gözlemevine aktarılabiliyor."]],
	],
	"rescue": [
		[["Kurtarma dolabı", "locker", "İlk yardım takımı, iki yedek kafa lambası ve bir saha battaniyesi raflarda duruyor."], ["Saha defteri", "log", "Burnun ekibi acil çağrıların zamanını ve güvenli yaklaşma noktasını işaretliyor."]],
		[["Tarayıcı tezgâhı", "workbench", "Yedek yardım vericisinin sinyalini bu masada denetliyorlar."], ["Nöbet konsolu", "console", "Sığınak ekibinin vardiyası ve en yakın iniş alanındaki ışıkların durumu açık."]],
		[["Kurtarma frekansı", "radio", "Zayıf vericileri duyabilmek için iki yamaç anteni sırayla dinleniyor."], ["Burun panoraması", "view", "Kule, fenerin ötesindeki sığınağı ve açık kurtarma rotasını tepeden görüyor."]],
	],
}

var interactions: Array[Dictionary] = []
var _sites: Dictionary = {}
var _doors: Dictionary = {}
var _fixtures: Dictionary = {}
var _palette: Dictionary = {}
var _font: SystemFont
var _cube_mesh := BoxMesh.new()


static func sites_for_pois(pois: Dictionary) -> Dictionary:
	var sites := {
		"hub_ops": {"origin": Vector3(-24.0, 7.0, -9.0)},
		"hub_hangar": {"origin": Vector3(31.0, 7.0, -16.0)},
	}
	var offsets := {
		"liman": Vector3(21.0, 0.0, -14.0), "gozlemevi": Vector3(21.0, 0.0, -14.0),
		"iskele": Vector3(20.0, 0.0, -13.0), "sinyal": Vector3(20.0, 0.0, -12.0),
		"enkaz": Vector3(20.0, 0.0, -12.0), "ruzgar_pisti": Vector3(-21.0, 0.0, -15.0),
	}
	for id in offsets:
		if pois.has(id) and bool(pois[id].get("land", false)):
			sites[id] = {"origin": (pois[id].position as Vector3) + (offsets[id] as Vector3)}
	return sites


func build(sites: Dictionary) -> void:
	if not _sites.is_empty():
		return
	_make_materials()
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Segoe UI", "Liberation Sans", "DejaVu Sans"])
	_font.font_weight = 650
	for id: String in sites:
		if BUILDINGS.has(id):
			_build_site(id, sites[id])


func get_building(at: Vector3) -> String:
	for id: String in _sites:
		var site: Dictionary = _sites[id]
		var inside := (site.node as Node3D).to_local(at)
		if _footprint(site).has_point(Vector2(inside.x, inside.z)) and inside.y >= -0.35 and inside.y < DECK * LEVEL_COUNT:
			return id
	return ""


func floor_height_at(at: Vector3, fallback: float) -> float:
	for site: Dictionary in _sites.values():
		var point := (site.node as Node3D).to_local(at)
		var flat := Vector2(point.x, point.z)
		if not _footprint(site).has_point(flat):
			continue
		var candidates: Array[float] = [0.0]
		for level in range(1, LEVEL_COUNT):
			var hole := _stair_hole(site, level)
			if not hole.has_point(flat):
				candidates.append(level * DECK)
			else:
				var ascent := inverse_lerp(RUN, -RUN, point.z) if level == 1 else inverse_lerp(-RUN, RUN, point.z)
				candidates.append(DECK * (level - 1 + ascent))
		var highest := -INF
		var surface := fallback
		for floor_y in candidates:
			if floor_y > highest and absf(floor_y - point.y) <= 0.53:
				highest = floor_y
				surface = (site.node as Node3D).to_global(Vector3(point.x, floor_y, point.z)).y
		return surface
	return fallback


func floor_info(at: Vector3) -> Dictionary:
	var id := get_building(at)
	if id.is_empty():
		return {}
	var site: Dictionary = _sites[id]
	var point := (site.node as Node3D).to_local(at)
	var level := clampi(roundi(point.y / DECK), 0, LEVEL_COUNT - 1)
	return {"building": id, "title": site.title, "level": level, "floor_y": (site.node as Node3D).global_position.y + level * DECK}


func constrain_walk(before: Vector3, after: Vector3, radius: float = 0.23) -> Vector3:
	if not _blocked(after, radius):
		return after
	var along_x := Vector3(after.x, after.y, before.z)
	if absf(after.x - before.x) > 0.001 and not _blocked(along_x, radius):
		return along_x
	var along_z := Vector3(before.x, after.y, after.z)
	return along_z if not _blocked(along_z, radius) else before


func nearby_interaction(at: Vector3, distance: float = 2.2) -> Dictionary:
	var closest := distance * distance
	var result: Dictionary = {}
	for item in interactions:
		var position_at: Vector3 = item.position
		if absf(position_at.y - at.y) > 0.95:
			continue
		var gap := at.distance_squared_to(position_at)
		if gap < closest:
			closest = gap
			result = item
	return result.duplicate(true)


func nearest_interaction(at: Vector3, distance: float = 2.2) -> Dictionary:
	return nearby_interaction(at, distance)


func toggle_door(id: String) -> bool:
	if not _doors.has(id):
		return false
	var door: Dictionary = _doors[id]
	door["open"] = not door.open
	var previous: Tween = door.get("motion")
	if is_instance_valid(previous):
		previous.kill()
	var motion := create_tween().set_parallel(true)
	door["motion"] = motion
	if not door.open:
		_set_passable(door, false)
	for panel in door.panels:
		var moving: Node3D = panel.node
		var target: float = panel.open_x if door.open else panel.closed_x
		motion.tween_property(moving, "position:x", target, 0.28).set_trans(Tween.TRANS_SINE)
	if door.open:
		motion.chain().tween_callback(_set_passable.bind(door, true))
	return door.open


func _set_passable(door: Dictionary, passable: bool) -> void:
	door["passable"] = passable
	(door.collider as CollisionShape3D).set_deferred("disabled", passable)


func activate_fixture(id: String) -> bool:
	if not _fixtures.has(id):
		return false
	var fixture: Dictionary = _fixtures[id]
	fixture["active"] = not fixture.active
	(fixture.indicator as MeshInstance3D).material_override = _palette.mint if fixture.active else _palette.amber
	if fixture.has("hinge"):
		(fixture.hinge as Node3D).rotation.y = -1.08 if fixture.active else 0.0
	return fixture.active


func debug_sites() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: String in _sites:
		var site: Dictionary = _sites[id]
		var node: Node3D = site.node
		var a: float = site.a
		var b: float = site.b
		var stairs: Array[Vector3] = []
		for point: Vector3 in [Vector3(a, 0, RUN + 1.3), Vector3(a, 0, RUN), Vector3(a, DECK, -RUN),
			Vector3(a, DECK, -RUN - 1.3), Vector3(b, DECK, -RUN - 1.3), Vector3(b, DECK, -RUN),
			Vector3(b, 2.0 * DECK, RUN), Vector3(b, 2.0 * DECK, RUN + 1.3)]:
			stairs.append(node.to_global(point))
		var half: Vector2 = site.half
		result.append({"id": id, "origin": node.global_position, "approach": node.to_global(Vector3(0, 0, half.y + 2)),
			"inside": node.to_global(Vector3(0, 0, half.y - 2)), "stairs": stairs,
			"levels": [node.global_position.y, node.global_position.y + DECK, node.global_position.y + 2 * DECK],
			"door_id": id + "_door"})
	return result


func _blocked(at: Vector3, radius: float) -> bool:
	for site: Dictionary in _sites.values():
		var point := (site.node as Node3D).to_local(at)
		var flat := Vector2(point.x, point.z)
		if not _footprint(site).grow(1.0).has_point(flat):
			continue
		for wall: Dictionary in site.walls:
			if point.y + 1.57 < float(wall.bottom) or point.y + 0.13 >= float(wall.top):
				continue
			if wall.has("door") and _doors[wall.door].passable:
				continue
			if (wall.rect as Rect2).grow(radius).has_point(flat):
				return true
	return false


func _footprint(site: Dictionary) -> Rect2:
	var half: Vector2 = site.half
	return Rect2(-half, half * 2.0)


func _stair_hole(site: Dictionary, level: int) -> Rect2:
	var lane: float = site.a if level == 1 else site.b
	return Rect2(lane - STAIR_WIDTH * 0.5 - 0.03, -RUN, STAIR_WIDTH + 0.06, RUN * 2.0)


func _make_materials() -> void:
	_palette = {
		"stucco": _material(Color("c9b99b"), 0.0), "plaster": _material(Color("b3aa96"), 0.0),
		"linen": _material(Color("e7d5ad"), 0.012), "wood": _material(Color("8c6650"), 0.015),
		"deck": _material(Color("496168"), 0.018), "deck_alt": _material(Color("658083"), 0.015),
		"steel": _material(Color("293e4b"), 0.024), "brass": _material(Color("b98a53"), 0.08),
		"glass": _material(Color("71aeac68"), 0.025), "screen": _material(Color("347871"), 0.31),
		"mint": _material(Color("a1e6c3"), 0.57), "amber": _material(Color("ffba73"), 0.58),
		"mat": _material(Color("3a696c"), 0.022), "plan": _material(Color("c7b491"), 0.045),
		"joint": _material(Color("394b51"), 0.012), "ceiling": _material(Color("c8b79d"), 0.02),
		"lamp": _material(Color("f5d6a1"), 0.50), "fabric": _material(Color("7e9a8e"), 0.006),
		"redwood": _material(Color("815346"), 0.015),
	}


func _material(hue: Color, emission: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = hue
	paint.roughness = 0.78
	if emission > 0.0:
		paint.emission_enabled = true
		paint.emission = Color(hue, 1.0)
		paint.emission_energy_multiplier = emission
	if hue.a < 1.0:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func _build_site(id: String, instance: Dictionary) -> void:
	var design: Dictionary = BUILDINGS[id]
	var building := Node3D.new()
	building.name = id.capitalize().replace(" ", "")
	building.position = instance.get("position", instance.get("origin", Vector3.ZERO))
	building.rotation.y = float(instance.get("heading", 0.0))
	add_child(building)
	var collider := StaticBody3D.new()
	collider.name = "BuildingCollision"
	collider.collision_layer = 1
	collider.collision_mask = 0
	building.add_child(collider)
	var size: Vector2 = instance.get("size", design.size)
	var half := size * 0.5
	var title: String = instance.get("title", design.title)
	var site := {"id": id, "node": building, "body": collider, "half": half, "title": title,
		"type": design.type, "accent": _material(Color(design.accent), 0.030),
		"a": half.x - 1.87, "b": half.x - 5.16, "door": design.door, "walls": []}
	_sites[id] = site
	_build_decks(site)
	_build_shell(site)
	_build_stair(site, 1)
	_build_stair(site, 2)
	_build_door(site)
	_build_indoor_content(site)
	_build_roof(site)
	_batch_architecture(site)


func _build_decks(site: Dictionary) -> void:
	var half: Vector2 = site.half
	var all := _footprint(site)
	_deck_piece(site, all, 0.0, _palette.deck_alt)
	for level in range(1, LEVEL_COUNT):
		var gap := _stair_hole(site, level)
		var y := level * DECK
		_deck_piece(site, Rect2(all.position.x, all.position.y, gap.position.x - all.position.x, all.size.y), y, _palette.deck)
		_deck_piece(site, Rect2(gap.end.x, all.position.y, all.end.x - gap.end.x, all.size.y), y, _palette.deck)
		_deck_piece(site, Rect2(gap.position.x, all.position.y, gap.size.x, gap.position.y - all.position.y), y, _palette.deck)
		_deck_piece(site, Rect2(gap.position.x, gap.end.y, gap.size.x, all.end.y - gap.end.y), y, _palette.deck)
	_deck_piece(site, all.grow(0.28), DECK * LEVEL_COUNT, _palette.steel)
	var apron := Rect2(-float(site.door) * 0.5 - 0.68, half.y - 0.12, float(site.door) + 1.36, 3.6)
	_deck_piece(site, apron, -0.022, _palette.steel)
	_cube(site.node, Vector3(0.0, -0.007, half.y + 2.7), Vector3(float(site.door) + 0.7, 0.024, 0.12), _palette.brass)


func _deck_piece(site: Dictionary, plane: Rect2, y: float, paint: Material) -> void:
	var center := plane.get_center()
	var at := Vector3(center.x, y - 0.154, center.y)
	var size := Vector3(plane.size.x, 0.31, plane.size.y)
	_cube(site.node, at, size, paint)
	_box_shape(site.body, at, size)


func _build_shell(site: Dictionary) -> void:
	var half: Vector2 = site.half
	var height := DECK * LEVEL_COUNT
	var door_width: float = site.door
	# Three rounded bands frame windows across each floor.
	for level in LEVEL_COUNT:
		var y := level * DECK
		var front_gap := door_width if level == 0 else 0.54
		var front_width := half.x - front_gap * 0.5
		for side: float in [-1.0, 1.0]:
			var front_x := side * (front_gap + front_width) * 0.5
			_fenestrated(site, Vector3(front_x, y, half.y - 0.13), Vector3(front_width, 0.0, 0.28), 3)
			_fenestrated(site, Vector3(side * (half.x - 0.13), y, 0), Vector3(0.28, 0.0, half.y * 2.0), 5)
		_fenestrated(site, Vector3(0, y, -half.y + 0.13), Vector3(half.x * 2.0, 0.0, 0.28), 5)
		if level == 0:
			_wall(site, Vector3(0, y + 3.79, half.y - 0.13), Vector3(door_width, 0.62, 0.28), _palette.stucco)
		else:
			_wall(site, Vector3(0, y + DECK * 0.5, half.y - 0.13), Vector3(0.57, DECK, 0.28), site.accent)
		var ribbon_y := y + DECK - 0.18
		for side: float in [-1.0, 1.0]:
			_cube(site.node, Vector3(0, ribbon_y, side * half.y), Vector3(half.x * 2.0 + 0.20, 0.28, 0.17), site.accent)
			_cube(site.node, Vector3(side * half.x, ribbon_y, 0), Vector3(0.17, 0.28, half.y * 2.0 + 0.24), site.accent)
	for x: float in [-half.x + 0.25, half.x - 0.25]:
		for z: float in [-half.y + 0.25, half.y - 0.25]:
			_cube(site.node, Vector3(x, height * 0.5, z), Vector3(0.56, height, 0.56), _palette.stucco)
	_cube(site.node, Vector3(0, 3.67, half.y + 0.107), Vector3(minf(half.x * 1.4, 10.8), 0.82, 0.16), _palette.steel)
	_label(site.node, site.title, Vector3(0, 3.67, half.y + 0.20), 57, 0.010, Color("fff0cd"))
	for side: float in [-1.0, 1.0]:
		var x := side * (door_width * 0.5 + 0.42)
		_cube(site.node, Vector3(x, 2.46, half.y + 0.12), Vector3(0.16, 0.96, 0.26), _palette.steel)
		_cube(site.node, Vector3(x, 2.38, half.y + 0.265), Vector3(0.08, 0.62, 0.08), _palette.amber)


func _fenestrated(site: Dictionary, base: Vector3, extent: Vector3, divisions: int) -> void:
	var horizontal := extent.x > extent.z
	var length := extent.x if horizontal else extent.z
	var axis := Vector3.RIGHT if horizontal else Vector3.BACK
	# A single collision plane per wall strip still allows the scenery to show through real glass.
	_store_wall(site, base + Vector3.UP * DECK * 0.5, extent + Vector3.UP * DECK)
	_cube(site.node, base + Vector3.UP * 0.48, extent + Vector3.UP * 0.96, _palette.stucco)
	_cube(site.node, base + Vector3.UP * 3.58, extent + Vector3.UP * 1.04, _palette.stucco)
	var glass_extent := extent - axis * 0.10
	_cube(site.node, base + Vector3.UP * 2.02, glass_extent - (Vector3.BACK if horizontal else Vector3.RIGHT) * 0.18 + Vector3.UP * 2.16, _palette.glass)
	for index in range(divisions + 1):
		var position_on_wall := (float(index) / divisions - 0.5) * (length - 0.17)
		var bar_size := Vector3(0.17, 2.22, 0.32) if horizontal else Vector3(0.32, 2.22, 0.17)
		_cube(site.node, base + axis * position_on_wall + Vector3.UP * 2.01, bar_size, site.accent)


func _build_door(site: Dictionary) -> void:
	var node: Node3D = site.node
	var half: Vector2 = site.half
	var width: float = site.door
	var id: String = site.id + "_door"
	var panels: Array[Dictionary] = []
	for side: float in [-1.0, 1.0]:
		var panel := Node3D.new()
		panel.name = "SlidingDoor"
		var open_x := side * (width * 0.76 + 0.16)
		panel.position = Vector3(open_x, 0, half.y + 0.11)
		node.add_child(panel)
		_cube(panel, Vector3(0, 1.7, 0), Vector3(width * 0.5 - 0.035, 3.4, 0.14), site.accent)
		_cube(panel, Vector3(0, 2.25, 0.08), Vector3(width * 0.35, 0.56, 0.046), _palette.glass)
		_cube(panel, Vector3(-side * width * 0.16, 1.38, 0.13), Vector3(0.07, 0.43, 0.06), _palette.brass)
		panels.append({"node": panel, "open_x": open_x, "closed_x": side * width * 0.25})
	var pos := Vector3(0, 1.72, half.y - 0.105)
	var size := Vector3(width, 3.44, 0.26)
	var coll := _store_wall(site, pos, size, id)
	coll.disabled = true
	_doors[id] = {"open": true, "passable": true, "panels": panels, "collider": coll}
	_interaction(site, id, "Giriş kapısı", "Kapı ray boyunca kayar. Bu düğmeyle açıp kapatabilirsin.", "door", Vector3(width * 0.30, 0, half.y + 0.68), 0)


func _build_stair(site: Dictionary, level: int) -> void:
	var hole := _stair_hole(site, level)
	var x := hole.get_center().x
	var heading := -1.0 if level == 1 else 1.0
	var bottom := float(level - 1) * DECK
	var top := float(level) * DECK
	var start := Vector3(x, bottom, -heading * RUN)
	var finish := Vector3(x, top, heading * RUN)
	var basis := Basis.looking_at(finish - start)
	_box_shape(site.body, (start + finish) * 0.5 - basis.y * 0.16, Vector3(STAIR_WIDTH, 0.32, start.distance_to(finish)), basis)
	var count := 21
	for index in count:
		var t := (float(index) + 0.5) / count
		var pos := start.lerp(finish, t)
		_cube(site.node, pos - Vector3.UP * 0.09, Vector3(STAIR_WIDTH, 0.18, RUN * 2.0 / count + 0.065), _palette.wood)
		_cube(site.node, pos + Vector3(0.0, 0.007, -heading * RUN / count * 0.82), Vector3(STAIR_WIDTH, 0.025, 0.07), _palette.brass)
	for side: float in [-1.0, 1.0]:
		var inset := side * (STAIR_WIDTH * 0.5 - 0.08)
		var rail_pos := Vector3(inset, 0.94, 0.0)
		_beam(site.node, start + rail_pos, finish + rail_pos, 0.095, _palette.steel)
		for index in 4:
			var post := start.lerp(finish, (float(index) + 0.5) / 4.0)
			_cube(site.node, post + Vector3(inset, 0.47, 0), Vector3(0.095, 0.95, 0.095), _palette.steel)
		var edge_x := x + side * (STAIR_WIDTH * 0.5 + 0.10)
		_guard(site, Vector3(edge_x, top, -RUN), Vector3(edge_x, top, RUN))
	_guard(site, Vector3(hole.position.x, top, -heading * RUN), Vector3(hole.end.x, top, -heading * RUN))
	var base_pad := start - Vector3(0, 0, heading * 1.1)
	var key := "%s_stair_%d" % [site.id, level]
	var caption := "%d. kata çıkan merdiven" % level
	_interaction(site, key, caption, "Bu merdiven bir üst kata çıkar. Basamaklarda yürüyerek ilerleyebilirsin.", "stair", base_pad, level - 1)
	_label(site.node, "%02d  ↑" % level, base_pad + Vector3(-1.05, 1.55, 0.14), 44, 0.012, Color("f2c98b"))


func _guard(site: Dictionary, begin: Vector3, end: Vector3) -> void:
	var center := (begin + end) * 0.5
	var size := Vector3(absf(end.x - begin.x) + 0.10, 1.03, absf(end.z - begin.z) + 0.10)
	_store_wall(site, center + Vector3.UP * 0.52, size)
	_beam(site.node, begin + Vector3.UP, end + Vector3.UP, 0.095, _palette.steel)
	_beam(site.node, begin + Vector3.UP * 0.52, end + Vector3.UP * 0.52, 0.067, _palette.brass)
	var count := ceili(begin.distance_to(end) / 2.2) + 1
	for index in count:
		var post := begin.lerp(end, float(index) / maxi(1, count - 1))
		_cube(site.node, post + Vector3.UP * 0.51, Vector3(0.085, 1.02, 0.085), _palette.steel)


func _wall(site: Dictionary, at: Vector3, size: Vector3, paint: Material) -> void:
	_cube(site.node, at, size, paint)
	_store_wall(site, at, size)


func _store_wall(site: Dictionary, at: Vector3, size: Vector3, door: String = "") -> CollisionShape3D:
	var rect := Rect2(Vector2(at.x - size.x * 0.5, at.z - size.z * 0.5), Vector2(size.x, size.z))
	var bounds := {"rect": rect, "bottom": at.y - size.y * 0.5, "top": at.y + size.y * 0.5}
	if not door.is_empty():
		bounds["door"] = door
	site.walls.append(bounds)
	return _box_shape(site.body, at, size)


func _box_shape(body: StaticBody3D, at: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(basis, at)
	body.add_child(shape)
	return shape


func _cube(parent: Node3D, at: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _cube_mesh
	mesh.material_override = paint
	mesh.transform = Transform3D(Basis.from_scale(size), at)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


func _beam(parent: Node3D, begin: Vector3, end: Vector3, width: float, paint: Material) -> void:
	var at := (begin + end) * 0.5
	var size := Vector3(width, width, begin.distance_to(end))
	var mesh := _cube(parent, at, size, paint)
	mesh.transform = Transform3D(Basis.looking_at(end - begin).scaled_local(size), at)


func _label(parent: Node3D, title: String, position_at: Vector3, font_size: int, pixels: float, hue: Color) -> void:
	var label := Label3D.new()
	label.font = _font
	label.text = title
	label.font_size = font_size
	label.pixel_size = pixels
	label.modulate = hue
	label.outline_modulate = Color("233641")
	label.outline_size = 5
	label.position = position_at
	parent.add_child(label)


func _interaction(site: Dictionary, id: String, title: String, body: String, kind: String, at: Vector3, level: int) -> Dictionary:
	var item := {"id": id, "building": site.id, "title": title, "body": body, "kind": kind,
		"position": (site.node as Node3D).to_global(at), "level": level}
	interactions.append(item)
	return item


func _build_indoor_content(site: Dictionary) -> void:
	var half: Vector2 = site.half
	var rooms: Array = CONTENT[site.type]
	var node: Node3D = site.node
	for level in LEVEL_COUNT:
		var y := level * DECK
		var room_id := str(site.id) + "_room_" + str(level)
		_cube(node, Vector3(-half.x * 0.19, y + 0.021, half.y * 0.04), Vector3(half.x * 0.97, 0.045, half.y * 1.20), _palette.mat)
		for side: float in [-1.0, 1.0]:
			var stripe_x := -half.x * 0.19 + side * half.x * 0.46
			_cube(node, Vector3(stripe_x, y + 0.047, half.y * 0.04), Vector3(0.055, 0.021, half.y * 1.20), _palette.brass)
			var light_center := Vector3(-half.x * 0.14 + side * 2.9, y + DECK - 0.24, -0.8)
			_cube(node, light_center, Vector3(1.85, 0.09, 0.42), _palette.steel)
			_cube(node, light_center - Vector3.UP * 0.057, Vector3(1.58, 0.052, 0.20), _palette.linen)
		_room_light(node, Vector3(-2.4, y + 3.33, 0.4), maxf(11.0, half.x), level)
		_label(node, "KAT %02d" % level, Vector3(half.x - 3.9, y + 2.4, -half.y + 0.38), 58, 0.010, Color("ffe4ae"))
		_side_bench(site, Vector3(-half.x + 0.72, y, -half.y * 0.50))
		_side_bench(site, Vector3(-half.x + 0.72, y, half.y * 0.52))
		for i in 2:
			var feature: Array = rooms[level][i]
			var at := Vector3(-half.x * (0.33 if i == 0 else 0.59), y, -half.y * 0.25 if i == 0 else half.y * 0.19)
			if feature[1] in ["view", "window"]:
				at = Vector3(-half.x * (0.26 if i == 0 else 0.56), y, -half.y + 1.55)
			_build_fixture(site, room_id + "_" + str(i), feature, at, level)
		if site.type in ["ops", "hangar"]:
			_build_lift(site, level)
		_dress_room(site, level)
	if site.type in ["hangar", "port", "rescue"]:
		for index in 4:
			var spot := Vector3(-half.x * 0.58 + index * 1.14, 0, -half.y + 1.36)
			_pallet(site, spot, index)
	if site.type == "hangar":
		for side: float in [-1.0, 1.0]:
			_cube(node, Vector3(side * 2.65, 0.018, half.y * 0.71), Vector3(0.095, 0.036, half.y * 0.58), _palette.brass)
		_label(node, "BAKIM HATTI", Vector3(1.85, 2.48, -half.y + 0.36), 64, 0.009, Color("f9d69e"))


func _room_light(parent: Node3D, at: Vector3, reach: float, level: int) -> void:
	var room := OmniLight3D.new()
	room.name = "RoomLight_%d" % level
	room.position = at
	room.light_color = Color("ffe1b7")
	room.light_energy = 0.85
	room.omni_range = reach
	room.omni_attenuation = 1.2
	room.shadow_enabled = false
	parent.add_child(room)


func _dress_room(site: Dictionary, level: int) -> void:
	var node: Node3D = site.node
	var half: Vector2 = site.half
	var y := level * DECK
	var plaster_width := half.x + 3.52
	var plaster_x := -half.x + plaster_width * 0.5 + 0.12
	var beam_y := y + DECK - 0.23
	_cube(node, Vector3(plaster_x, beam_y + 0.039, 0), Vector3(plaster_width, 0.11, half.y * 1.8), _palette.ceiling)
	for i in 5:
		var z := lerpf(-half.y * 0.74, half.y * 0.74, float(i) / 4.0)
		_cube(node, Vector3(plaster_x, beam_y - 0.07, z), Vector3(plaster_width + 0.16, 0.21, 0.19), _palette.wood)
		_cube(node, Vector3(plaster_x, beam_y - 0.183, z), Vector3(plaster_width + 0.12, 0.022, 0.078), _palette.brass)
		if i % 2 == 1:
			for side: float in [-1.0, 1.0]:
				var lamp := Vector3(plaster_x + side * plaster_width * 0.26, beam_y - 0.195, z)
				_cube(node, lamp, Vector3(2.8, 0.127, 0.54), _palette.steel)
				_cube(node, lamp - Vector3.UP * 0.074, Vector3(2.57, 0.055, 0.37), _palette.lamp)
	for i in 9:
		var z := lerpf(-half.y + 0.46, half.y - 0.46, float(i) / 8.0)
		_cube(node, Vector3(plaster_x, y + 0.006, z), Vector3(plaster_width, 0.009, 0.040), _palette.joint)
	for i in 7:
		var x := -half.x + 0.42 + (plaster_width - 0.44) / 6.0 * i
		_cube(node, Vector3(x, y + 0.006, 0), Vector3(0.034, 0.009, half.y * 1.92), _palette.joint)
	for i in 14:
		var z := lerpf(-half.y + 1.2, half.y - 1.2, float(i) / 13.0)
		var x := -half.x * 0.19 + (-1.0 if i % 2 == 0 else 1.0) * half.x * 0.43
		_cube(node, Vector3(x, y + 0.051, z), Vector3(0.062, 0.009, 0.27), _palette.brass)
	for side: float in [-1.0, 1.0]:
		var x := side * (half.x - 0.34)
		_cube(node, Vector3(x, y + 0.22, 0), Vector3(0.082, 0.27, half.y * 1.90), site.accent)
	var west_corner := Vector3(-half.x + 2.28, y, -half.y + 2.43)
	var rear_bay := Vector3(0.87, y, -half.y + 1.21)
	match site.type:
		"ops":
			if level == 0:
				_lounge(site, west_corner)
				_route_wall(site, rear_bay, "ADA AĞI")
			elif level == 1:
				_crew_cabinet(site, west_corner)
				_route_wall(site, rear_bay, "UÇUŞ BÖLGELERİ")
			else:
				_lounge(site, west_corner)
				_crew_cabinet(site, rear_bay)
		"hangar":
			if level == 0:
				_component_stand(site, west_corner)
				_crew_cabinet(site, rear_bay)
			elif level == 1:
				_storage_frame(site, west_corner)
				_storage_frame(site, rear_bay)
			else:
				_crew_cabinet(site, west_corner)
				_route_wall(site, rear_bay, "TEST PARKURU")
		"port", "pier":
			if level < 2:
				_storage_frame(site, west_corner)
			else:
				_lounge(site, west_corner)
			_route_wall(site, rear_bay, "KARŞI KIYI")
		"observatory":
			if level == 2:
				_component_stand(site, west_corner)
			else:
				_crew_cabinet(site, west_corner)
			_route_wall(site, rear_bay, "RASAT HATTI")
		"signal", "wind", "rescue":
			if level == 0:
				_storage_frame(site, west_corner)
			elif level == 1:
				_component_stand(site, west_corner)
			else:
				_crew_cabinet(site, west_corner)
			_route_wall(site, rear_bay, "ARAMA SEKTÖRÜ" if site.type == "rescue" else "İSTASYON HATTI")


func _lounge(site: Dictionary, at: Vector3) -> void:
	var node: Node3D = site.node
	_wall(site, at + Vector3(0, 0.29, 0), Vector3(2.93, 0.57, 0.79), _palette.steel)
	_cube(node, at + Vector3(0, 0.51, 0), Vector3(3.00, 0.21, 0.87), _palette.fabric)
	_cube(node, at + Vector3(0, 0.83, -0.37), Vector3(3.00, 0.53, 0.19), _palette.fabric)
	for side: float in [-1.0, 1.0]:
		_cube(node, at + Vector3(side * 1.42, 0.64, 0), Vector3(0.23, 0.28, 0.87), _palette.wood)
		_cube(node, at + Vector3(side * 0.58, 0.85, -0.24), Vector3(0.57, 0.26, 0.18), site.accent)
	var table := at + Vector3(2.24, 0, 0.21)
	_cylinder(node, table + Vector3(0, 0.23, 0), 0.11, 0.45, _palette.steel)
	_cylinder(node, table + Vector3(0, 0.48, 0), 0.39, 0.08, _palette.redwood)
	_cylinder(node, table + Vector3(0, 0.78, 0), 0.062, 0.49, _palette.brass)
	_cylinder(node, table + Vector3(0, 1.04, 0), 0.21, 0.11, _palette.lamp)


func _crew_cabinet(site: Dictionary, at: Vector3) -> void:
	var node: Node3D = site.node
	for i in 3:
		var x := float(i - 1) * 0.90
		var place := at + Vector3(x, 0, 0)
		_wall(site, place + Vector3.UP * 0.89, Vector3(0.82, 1.77, 0.63), _palette.steel)
		_cube(node, place + Vector3(0, 1.12, 0.334), Vector3(0.62, 0.92, 0.047), site.accent)
		_cube(node, place + Vector3(0, 1.36, 0.363), Vector3(0.47, 0.29, 0.02), _palette.screen)
		for slit in 4:
			_cube(node, place + Vector3(0, 0.45 + 0.11 * slit, 0.355), Vector3(0.53, 0.03, 0.028), _palette.brass)
		_cube(node, place + Vector3(0.16, 1.49, 0.378), Vector3(0.067, 0.059, 0.026), _palette.mint if i != 1 else _palette.amber)


func _storage_frame(site: Dictionary, at: Vector3) -> void:
	var node: Node3D = site.node
	_store_wall(site, at + Vector3(0, 1.00, 0), Vector3(2.89, 2.0, 0.65))
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.32, 0.32]:
			_cube(node, at + Vector3(side * 1.39, 1.04, z), Vector3(0.089, 2.08, 0.089), _palette.steel)
	for level in 3:
		var y := 0.16 + level * 0.68
		_cube(node, at + Vector3(0, y, 0), Vector3(2.85, 0.085, 0.75), _palette.wood)
		for box in 3:
			var spot := at + Vector3(float(box - 1) * 0.83, y + 0.235, 0.06)
			_cube(node, spot, Vector3(0.70, 0.39, 0.61), _palette.deck if (box + level) % 2 == 0 else _palette.redwood)
			_cube(node, spot + Vector3(0, 0.019, 0.32), Vector3(0.18, 0.074, 0.027), _palette.plan)


func _component_stand(site: Dictionary, at: Vector3) -> void:
	var node: Node3D = site.node
	_wall(site, at + Vector3.UP * 0.46, Vector3(3.25, 0.91, 1.08), site.accent)
	_cube(node, at + Vector3.UP * 0.95, Vector3(3.36, 0.12, 1.13), _palette.steel)
	for x: float in [-0.65, 0.69]:
		_cube(node, at + Vector3(x, 1.13, -0.11), Vector3(0.22, 0.29, 0.69), _palette.brass)
	var across := Vector3(0, 0, PI * 0.5)
	_cylinder(node, at + Vector3(0, 1.45, -0.12), 0.365, 2.51, _palette.deck_alt, across)
	_cylinder(node, at + Vector3(0.67, 1.45, -0.12), 0.426, 0.36, _palette.wood, across)
	_cylinder(node, at + Vector3(1.22, 1.45, -0.12), 0.40, 0.12, _palette.brass, across)
	_cylinder(node, at + Vector3(1.30, 1.45, -0.12), 0.26, 0.09, _palette.steel, across)
	for i in 6:
		var x := -1.40 + float(i) * 0.56
		_cube(node, at + Vector3(x, 0.93, 0.56), Vector3(0.21, 0.054, 0.022), _palette.lamp if i % 2 == 0 else _palette.steel)


func _route_wall(site: Dictionary, at: Vector3, title: String) -> void:
	var node: Node3D = site.node
	_wall(site, at + Vector3(0, 1.44, -0.12), Vector3(3.86, 2.45, 0.29), _palette.steel)
	_cube(node, at + Vector3(0, 1.39, 0.052), Vector3(3.63, 2.02, 0.055), _palette.mat)
	for i in 6:
		var x := (float(i) - 2.5) * 0.54
		var y := 0.91 + sin(float(i) * 1.1 + float(title.length())) * 0.37 + float(i) * 0.075
		_cube(node, at + Vector3(x, y, 0.111), Vector3(0.115, 0.11, 0.028), _palette.lamp)
		_cube(node, at + Vector3(x, 1.62, 0.091), Vector3(0.024, 1.04, 0.012), _palette.deck_alt)
	_label(node, title, at + Vector3(0, 2.16, 0.112), 45, 0.006, Color("fae0ad"))


func _side_bench(site: Dictionary, at: Vector3) -> void:
	_cube(site.node, at + Vector3(0, 0.43, 0), Vector3(0.65, 0.12, 2.85), _palette.wood)
	_cube(site.node, at + Vector3(-0.31, 0.78, 0), Vector3(0.11, 0.56, 2.85), _palette.wood)
	for side: float in [-1.0, 1.0]:
		_cube(site.node, at + Vector3(0, 0.21, side * 0.94), Vector3(0.50, 0.41, 0.11), _palette.steel)


func _pallet(site: Dictionary, at: Vector3, index: int) -> void:
	var body_size := Vector3(0.88, 0.72 + float(index % 2) * 0.32, 0.90)
	_wall(site, at + Vector3.UP * (body_size.y * 0.5 + 0.12), body_size, _palette.wood)
	_cube(site.node, at + Vector3.UP * 0.07, Vector3(0.98, 0.14, 0.99), _palette.steel)
	for side: float in [-1.0, 1.0]:
		_cube(site.node, at + Vector3(side * 0.29, body_size.y * 0.5 + 0.12, 0.463), Vector3(0.058, body_size.y, 0.04), _palette.brass)
	_label(site.node, "%02d" % (index + 12), at + Vector3(0.0, 0.53, 0.492), 39, 0.004, Color("e2e3c3"))


func _build_fixture(site: Dictionary, id: String, feature: Array, at: Vector3, level: int) -> void:
	var kind: String = feature[1]
	var item_at := at + Vector3(0, 0, 1.45)
	var indicator_at := at + Vector3(0.62, 1.18, 0.35)
	var node: Node3D = site.node
	var hinge: Node3D
	if kind == "locker":
		hinge = _locker(site, at)
		indicator_at = at + Vector3(0.68, 1.72, 0.50)
	elif kind in ["view", "window"]:
		_build_optics(site, at, kind == "view")
		indicator_at = at + Vector3(0.45, 0.70, 0.48)
	elif kind == "log":
		_desk(site, at, 1.78, _palette.wood)
		_build_log(site, at)
	elif kind == "workbench":
		_desk(site, at, 2.40, site.accent)
		_build_tools(site, at)
	else:
		_desk(site, at, 2.08, site.accent)
		_build_electronics(site, at, kind)
	var indicator := _cube(node, indicator_at, Vector3(0.068, 0.077, 0.089), _palette.amber)
	indicator.set_meta("interactive", true)
	var fixture := {"indicator": indicator, "active": false}
	if is_instance_valid(hinge):
		fixture["hinge"] = hinge
	_fixtures[id] = fixture
	_label(node, str(feature[0]), at + Vector3(0, 2.35 if kind == "locker" else 1.79, 0.50), 41, 0.007, Color("dce9ce"))
	var item := _interaction(site, id, feature[0], feature[2], kind, item_at, level)
	if kind in ["view", "window"]:
		item["focus"] = node.to_global(at + Vector3(0, 1.48, -9.5))
		item["view_position"] = node.to_global(at + Vector3(0, 1.57, 0.80))


func _locker(site: Dictionary, at: Vector3) -> Node3D:
	var node: Node3D = site.node
	_wall(site, at + Vector3(0, 1.10, -0.07), Vector3(1.80, 2.20, 0.76), site.accent)
	_cube(node, at + Vector3(0, 1.10, 0.37), Vector3(1.59, 1.96, 0.065), _palette.steel)
	for y: float in [0.52, 1.10, 1.69]:
		_cube(node, at + Vector3(0, y, 0.475), Vector3(1.55, 0.075, 0.22), _palette.wood)
		for side: float in [-1.0, 1.0]:
			_cube(node, at + Vector3(side * 0.40, y + 0.14, 0.452), Vector3(0.35, 0.22, 0.18), _palette.plan)
	var hinge := Node3D.new()
	hinge.position = at + Vector3(-0.86, 0, 0.53)
	node.add_child(hinge)
	_cube(hinge, Vector3(0.84, 1.10, 0), Vector3(1.68, 2.11, 0.10), _palette.deck)
	_cube(hinge, Vector3(1.46, 1.04, 0.063), Vector3(0.066, 0.36, 0.11), _palette.brass)
	return hinge


func _desk(site: Dictionary, at: Vector3, width: float, paint: Material) -> void:
	var node: Node3D = site.node
	_wall(site, at + Vector3(0, 0.44, 0), Vector3(width - 0.10, 0.87, 0.80), paint)
	_cube(node, at + Vector3(0, 0.89, 0), Vector3(width, 0.10, 0.88), _palette.wood)
	_cube(node, at + Vector3(0, 0.55, 0.429), Vector3(width - 0.25, 0.08, 0.046), _palette.brass)


func _build_log(site: Dictionary, at: Vector3) -> void:
	var node: Node3D = site.node
	_cube(node, at + Vector3(0, 0.953, 0.17), Vector3(0.61, 0.027, 0.37), _palette.plan)
	_cube(node, at + Vector3(0, 0.971, 0.17), Vector3(0.032, 0.016, 0.37), _palette.wood)
	for i in 5:
		var z := 0.07 + float(i) * 0.052
		_cube(node, at + Vector3(-0.15, 0.975, z), Vector3(0.20, 0.007, 0.012), _palette.steel)
		_cube(node, at + Vector3(0.15, 0.975, z), Vector3(0.20, 0.007, 0.012), _palette.steel)
	_cube(node, at + Vector3(0.51, 1.010, 0.21), Vector3(0.19, 0.13, 0.15), _palette.brass)
	_cube(node, at + Vector3(0.52, 1.18, 0.21), Vector3(0.025, 0.25, 0.025), _palette.steel)


func _build_tools(site: Dictionary, at: Vector3) -> void:
	var node: Node3D = site.node
	_cube(node, at + Vector3(-0.35, 0.978, 0), Vector3(0.79, 0.08, 0.51), _palette.steel)
	for i in 4:
		var x := -0.58 + float(i) * 0.13
		_beam(node, at + Vector3(x, 1.036, -0.15), at + Vector3(x + 0.06, 1.036, 0.16), 0.038, _palette.brass)
		_cube(node, at + Vector3(x + 0.08, 1.04, 0.18), Vector3(0.09, 0.041, 0.10), _palette.deck_alt)
	_cube(node, at + Vector3(0.46, 1.105, 0.01), Vector3(0.70, 0.31, 0.41), _palette.deck)
	_cube(node, at + Vector3(0.46, 1.13, 0.226), Vector3(0.47, 0.17, 0.042), _palette.screen)
	_cube(node, at + Vector3(0.45, 1.29, 0.01), Vector3(0.44, 0.052, 0.06), _palette.brass)


func _build_electronics(site: Dictionary, at: Vector3, kind: String) -> void:
	var node: Node3D = site.node
	var width := 0.92 if kind == "terminal" else 1.36
	_cube(node, at + Vector3(0, 1.25, -0.24), Vector3(width, 0.53, 0.17), _palette.steel)
	_cube(node, at + Vector3(0, 1.25, -0.145), Vector3(width - 0.16, 0.38, 0.021), _palette.screen)
	for i in 5:
		var h := 0.06 + float((i * 7 + kind.length()) % 5) * 0.046
		_cube(node, at + Vector3(-0.29 + 0.12 * i, 1.09 + h * 0.53, -0.125), Vector3(0.071, h, 0.018), _palette.mint)
	_cube(node, at + Vector3(0, 0.990, 0.23), Vector3(0.82, 0.05, 0.25), _palette.steel)
	for i in 8:
		_cube(node, at + Vector3(-0.32 + float(i) * 0.091, 1.023, 0.23), Vector3(0.054, 0.027, 0.11), _palette.deck_alt)
	if kind == "radio":
		_cube(node, at + Vector3(-0.78, 1.15, 0), Vector3(0.24, 0.41, 0.28), _palette.steel)
		_beam(node, at + Vector3(-0.78, 1.30, 0), at + Vector3(-0.90, 1.92, 0), 0.04, _palette.brass)
		_cube(node, at + Vector3(-0.78, 1.26, 0.146), Vector3(0.12, 0.045, 0.042), _palette.amber)


func _build_optics(site: Dictionary, at: Vector3, telescope: bool) -> void:
	if not telescope:
		_cube(site.node, at + Vector3(0, 0.37, 0), Vector3(1.57, 0.68, 0.38), _palette.wood)
		_cube(site.node, at + Vector3(0, 0.73, 0), Vector3(1.67, 0.10, 0.60), _palette.steel)
		return
	_cylinder(site.node, at + Vector3(0, 0.50, 0), 0.15, 1.0, _palette.steel)
	_cylinder(site.node, at + Vector3(0, 0.09, 0), 0.31, 0.16, _palette.wood)
	_cylinder(site.node, at + Vector3(0, 1.14, -0.12), 0.18, 0.94, site.accent, Vector3(1.29, 0, 0))
	_cylinder(site.node, at + Vector3(0, 1.26, -0.60), 0.245, 0.17, _palette.brass, Vector3(1.29, 0, 0))
	_cylinder(site.node, at + Vector3(0, 1.28, -0.67), 0.188, 0.047, _palette.glass, Vector3(1.29, 0, 0))


func _build_lift(site: Dictionary, level: int) -> void:
	var node: Node3D = site.node
	var half: Vector2 = site.half
	var at := Vector3(-half.x + 2.26, float(level) * DECK, half.y * 0.32)
	_wall(site, at + Vector3(0, 1.42, -0.39), Vector3(1.98, 2.84, 0.52), _palette.steel)
	_cube(node, at + Vector3(0, 1.21, -0.082), Vector3(1.54, 2.42, 0.10), site.accent)
	_cube(node, at + Vector3(0, 1.21, -0.018), Vector3(0.036, 2.42, 0.04), _palette.brass)
	_cube(node, at + Vector3(0.88, 1.30, 0.015), Vector3(0.12, 0.22, 0.12), _palette.mint)
	_label(node, "ASANSÖR  ·  %02d" % level, at + Vector3(0, 2.62, 0.025), 50, 0.007, Color("fff0d5"))
	var id := "%s_lift_%d" % [site.id, level]
	var spot := at + Vector3(0, 0, 1.15)
	var item := _interaction(site, id, "Asansör", "Aynı binadaki katlardan birini seç.", "lift", spot, level)
	var destinations: Array[Dictionary] = []
	for other in LEVEL_COUNT:
		if other != level:
			var position_at := node.to_global(Vector3(spot.x, other * DECK, spot.z))
			destinations.append({"title": "Zemin kat" if other == 0 else "%d. kat" % other, "position": position_at, "level": other})
	item["destinations"] = destinations


func _build_roof(site: Dictionary) -> void:
	var node: Node3D = site.node
	var half: Vector2 = site.half
	var height := DECK * LEVEL_COUNT
	for side: float in [-1.0, 1.0]:
		_cube(node, Vector3(0, height + 0.17, side * half.y), Vector3(half.x * 2.0 + 0.35, 0.37, 0.21), site.accent)
		_cube(node, Vector3(side * half.x, height + 0.17, 0), Vector3(0.21, 0.37, half.y * 2.0 + 0.35), site.accent)
		for fore: float in [-1.0, 1.0]:
			_cube(node, Vector3(side * (half.x - 0.33), height + 0.40, fore * (half.y - 0.33)), Vector3(0.20, 0.15, 0.20), _palette.amber)
	if site.type == "observatory":
		_cylinder(node, Vector3(-2.5, height + 0.34, -2.4), 3.53, 0.67, _palette.stucco)
		var sphere := SphereMesh.new()
		sphere.radius = 3.6
		sphere.height = 3.6
		sphere.is_hemisphere = true
		sphere.radial_segments = 28
		sphere.rings = 12
		var dome := MeshInstance3D.new()
		dome.mesh = sphere
		dome.material_override = site.accent
		dome.position = Vector3(-2.5, height + 0.66, -2.4)
		node.add_child(dome)
	elif site.type in ["wind", "signal", "ops", "rescue"]:
		var aerial := Vector3(half.x * 0.53, height, -half.y * 0.53)
		_cube(node, aerial + Vector3(0, 1.40, 0), Vector3(0.091, 2.80, 0.091), _palette.steel)
		_cube(node, aerial + Vector3(0, 2.34, 0), Vector3(1.45, 0.064, 0.087), _palette.brass)
		_cube(node, aerial + Vector3(0, 2.81, 0), Vector3(0.18, 0.16, 0.18), _palette.amber)
	else:
		var ventilator := Vector3(0.25, height + 0.26, -2.4)
		_cube(node, ventilator, Vector3(3.65, 0.53, 1.41), site.accent)
		for i in 5:
			_cube(node, ventilator + Vector3(-1.1 + float(i) * 0.55, 0.29, 0), Vector3(0.19, 0.085, 1.15), _palette.steel)


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, paint: Material, angle: Vector3 = Vector3.ZERO) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 16
	shape.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = paint
	instance.position = at
	instance.rotation = angle
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


func _batch_architecture(site: Dictionary) -> void:
	var node: Node3D = site.node
	var batches: Dictionary = {}
	for child in node.get_children():
		if not child is MeshInstance3D or child.mesh != _cube_mesh or child.has_meta("interactive"):
			continue
		var material: Material = child.material_override
		# Keep glazing as separately sorted surfaces in Compatibility.
		if material == _palette.glass:
			continue
		if not batches.has(material):
			batches[material] = []
		batches[material].append(child.transform)
		child.queue_free()
	for paint: Material in batches:
		var transforms: Array = batches[paint]
		var packed := MultiMesh.new()
		packed.transform_format = MultiMesh.TRANSFORM_3D
		packed.mesh = _cube_mesh
		packed.instance_count = transforms.size()
		for i in transforms.size():
			packed.set_instance_transform(i, transforms[i])
		var group := MultiMeshInstance3D.new()
		group.multimesh = packed
		group.material_override = paint
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(group)
