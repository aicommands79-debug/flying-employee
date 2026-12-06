extends "res://scripts/company_world.gd"
## A continuous river valley. Flight, walking and the terrain mesh sample the same height field.

const BASIN := Rect2(-450, -570, 900, 720)
const ORIGIN := Vector2(-720, -832)
const CELL := 8.0
const COLS := 181
const ROWS := 153
const ASH := Color("#625750")
const GRASS := Color("#75816a")
const EARTH_SHADER := preload("res://assets/basin_earth.gdshader")
const GROUND_SKY := preload("res://assets/basin_sky.gdshader")
const GROUND_SKY_LITE := preload("res://assets/basin_sky_lite.gdshader")
const QUARTZ := Color("#a99484")
const RIVER := Color("#3b7b80")
const MILK := Color("#e4d5ae")
const SAFFRON := Color("#f0ab5d")
const LICHEN := Color("#62cfb5")
const BLOOM := Color("#bc85a7")
const BASIN_POIS := {
	"base": {"name": "Külova Sığınağı", "position": Vector3(0,7,0), "land": true, "radius": 21.0},
	"liman": {"name": "Turna Barajı", "position": Vector3(-240,9,-160), "land": true, "radius": 16.0},
	"gozlemevi": {"name": "Camova Rasathanesi", "position": Vector3(210,17,-305), "land": true, "radius": 16.0},
	"iskele": {"name": "Bakır Garı", "position": Vector3(292,8,-65), "land": true, "radius": 16.0},
	"sinyal": {"name": "Kırık Anten", "position": Vector3(-145,15,-402), "land": true, "radius": 16.0},
	"ruzgar": {"name": "Kehribar Çanağı", "position": Vector3(39,10,-175), "land": true, "radius": 15.0},
	"ruzgar_pisti": {"name": "Kavak Şeridi", "position": Vector3(89,9,-206), "land": true, "radius": 15.0},
	"enkaz": {"name": "Fosil Ovası", "position": Vector3(295,7,-427), "land": true, "radius": 16.0},
}
const SITE_NAMES := {"hub_hangar": "Vagon Bakım Evi", "hub_ops": "Sığınak Karargâhı", "liman": "Baraj Kumanda Evi",
	"gozlemevi":"Camova Gözetim Evi", "iskele":"Aktarma İstasyonu", "sinyal":"Röle Hizmet Binası",
	"enkaz":"Göç İzleme Evi", "ruzgar_pisti":"Kavak Hava İstasyonu"}
const DISTRICT_LOGS := {
	"base": ["İsim çanları", "Aileler, kayıp yakınlarının dönüşünü bu çanlardan duyuyor. Üst adalara çıkan ilk gemide her çanın tekini geride bırakmışlar."],
	"liman": ["Su çizgisi", "İşçi barakalarının duvarlarında sel gününün izleri var. Bir çocuk her bahar suyun geri çekildiği taşı maviye boyuyor."],
	"iskele": ["Kayıp bagaj", "Son trenin bagaj vagonunda bir keman kutusu bulundu. Kutu boştu, ama sapına bağlı iki kişilik dönüş bileti hâlâ okunuyor."],
	"gozlemevi": ["Sessiz mercek", "Gökyüzüne çevrilmiş üç mercek aynı karanlık noktayı izliyor. Gözlemci bugün defterine ilk kez bir gölge çizmiş."],
	"sinyal": ["Bant döngüsü", "Kule saatinin bozuk zili her gün aynı saatte hatta sızıyor. Uzak kamplar öğle yemeğine bu sesle oturuyor."],
	"ruzgar": ["Camlaşmış durak", "Eski patlamadan sonra durak camı kumla kaynaşmış. Sığınaktan gelenler vitrindeki gölgeleri insan isimleriyle anıyor."],
	"ruzgar_pisti": ["Kavak nöbeti", "Her inişten sonra bir kavak dalına kumaş bağlanıyor. Piste en yakın dal artık yere değiyor."],
	"enkaz": ["Göç defteri", "Avuç içi kadar eski bir not defterinde dev canlının ayak izleri kayıtlı. Bu kış ilk kez sürüsünün yanından ayrılmış."],
}
var _heights := PackedFloat32Array()
var _crossings: Array[Dictionary] = []
var _creature: Node3D
var _neck: Node3D
var _tail: Node3D
var _clock := 0.0


func get_pois() -> Dictionary:
	return BASIN_POIS.duplicate(true)


func get_map_bounds() -> Rect2:
	return BASIN


func get_interior_sites() -> Dictionary:
	var sites := INTERIOR_SITES.duplicate(true)
	for id: String in sites:
		var site: Dictionary = sites[id]
		var key: String = site.poi
		var offset: Vector3 = site.position - POIS[key].position
		site.position = BASIN_POIS[key].position + offset
		site.title = SITE_NAMES[id]
	return sites


func build(_layout: Array = []) -> void:
	if _company_built:
		return
	_company_built = true
	_rng.seed = 902174
	_make_models()
	_make_environment()
	_set_weather()
	_simple_sky_shader = GROUND_SKY_LITE
	_setup_atmosphere()
	_company_collision = StaticBody3D.new()
	_company_collision.name = "ValleyCollision"
	add_child(_company_collision)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Liberation Sans", "DejaVu Sans"])
	font.font_weight = 700
	_company_font = font
	_build_ground()
	_build_water()
	_transport_network()
	for key: String in BASIN_POIS:
		_district(key, BASIN_POIS[key].position)
	_build_backcountry()
	_build_giant()
	_commit_props()
	_add_crew("mert", "Mert", Vector3(8,7,4), -1.7)
	_add_crew("narin", "Narin", Vector3(-7,7,2), 2.5)


func _set_weather() -> void:
	var env := (get_node("Twilight") as WorldEnvironment).environment
	env.fog_light_color = Color("#b99c8b")
	env.fog_density = 0.00165
	env.ambient_light_color = Color("#d5d3c5")
	env.ambient_light_energy = 0.78
	var sky := ShaderMaterial.new()
	sky.shader = GROUND_SKY
	env.sky.sky_material = sky
	var sun := get_node("WarmKey") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-34, 28, -11)
	sun.light_energy = 0.87
	sun.directional_shadow_max_distance = 105


func _river_x(z: float) -> float:
	return -185.0 + sin(z * 0.009) * 39.0 + sin(z * 0.022) * 12.0


func _elevation(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var base := 15.0 + 6.5 * sin(x * 0.022 + z * 0.011) + 6.0 * cos(z * 0.028) + 2.2 * cos((x-z) * 0.054)
	var outer := smoothstep(0.82, 1.52, Vector2(x/365.0, (z+220.0)/289.0).length())
	base += outer * (26.0 + 18.0 * sin(x * 0.018 + z * 0.025) + 24.0 * absf(cos(z * 0.034)))
	var river_dist := absf(x - _river_x(z))
	base = lerpf(-1.0, base, smoothstep(8.0, 31.0, river_dist))
	var bowl := p.distance_to(Vector2(-12,-218))
	base -= 13.0 * (1.0 - smoothstep(8, 32, bowl))
	var nearest := 76.0
	var terrace := base
	for poi: Dictionary in BASIN_POIS.values():
		var anchor: Vector3 = poi.position
		var d := p.distance_to(Vector2(anchor.x, anchor.z))
		if d < nearest:
			terrace = anchor.y
			nearest = d
	return lerpf(terrace,base,smoothstep(40,76,nearest))


func _height_at(point: Vector2) -> float:
	var p := (point - ORIGIN) / CELL
	var x := floori(p.x)
	var z := floori(p.y)
	if x < 0 or z < 0 or x >= COLS-1 or z >= ROWS-1 or _heights.is_empty():
		return NAN
	var i := z * COLS + x
	var u := p.x - x
	var v := p.y - z
	var h: float
	if u + v <= 1.0:
		h = _heights[i] + u * (_heights[i+1]-_heights[i]) + v * (_heights[i+COLS]-_heights[i])
	else:
		h = _heights[i+COLS+1] + (1.0-u)*(_heights[i+COLS]-_heights[i+COLS+1]) + (1.0-v)*(_heights[i+1]-_heights[i+COLS+1])
	for crossing in _crossings:
		var a: Vector3 = crossing.a
		var b: Vector3 = crossing.b
		if absf(point.y - a.z) <= 4.5 and point.x >= a.x and point.x <= b.x:
			return maxf(h, lerpf(a.y, b.y, inverse_lerp(a.x, b.x, point.x)))
	return h


func blocks_walking(at: Vector3) -> bool:
	if not BASIN.has_point(Vector2(at.x,at.z)):
		return true
	if absf(at.x-_river_x(at.z)) < 18.0 and ground_height(at) < 2.4:
		return true
	return super.blocks_walking(at)


func _on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, ground_height(Vector3(x,0,z)), z)


func _build_ground() -> void:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	_heights.resize(COLS * ROWS)
	for row in ROWS:
		for col in COLS:
			var x := ORIGIN.x + col * CELL
			var z := ORIGIN.y + row * CELL
			var h := _elevation(x,z)
			_heights[row * COLS + col] = h
			vertices.append(Vector3(x,h,z))
			var varied := GRASS.lerp(ASH, 0.42 + 0.24*sin(x*0.038 + sin(z*0.033)) + 0.16*cos(z*0.059))
			var basin_dist := Vector2(x+12,z+218).length()
			if basin_dist < 47:
				varied = Color("#494f59").lerp(QUARTZ, smoothstep(12,47,basin_dist))
			varied = varied.lerp(Color("#a89374"), 1.0 - smoothstep(5,22,absf(x-_river_x(z))))
			colors.append(varied.lerp(QUARTZ, smoothstep(30,80,h)).lightened(_rng.randf_range(0.0,0.055)))
			if row < ROWS-1 and col < COLS-1:
				var i := row * COLS + col
				indices.append_array(PackedInt32Array([i,i+1,i+COLS, i+1,i+COLS+1,i+COLS]))
	for row in ROWS:
		for col in COLS:
			var dx := _heights[row*COLS+maxi(0,col-1)]-_heights[row*COLS+mini(COLS-1,col+1)]
			var dz := _heights[maxi(0,row-1)*COLS+col]-_heights[mini(ROWS-1,row+1)*COLS+col]
			normals.append(Vector3(dx,2.0*CELL,dz).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "KizilVadi"
	ground.mesh = model
	var earth := ShaderMaterial.new()
	earth.shader = EARTH_SHADER
	ground.material_override = earth
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _build_water() -> void:
	# The ribbon is below the raised village terraces and rises into the dam lake.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-800,360,6):
		var a := Vector3(_river_x(z), 2.7, z)
		var b := Vector3(_river_x(z+6), 2.7, z+6)
		for vertex: Vector3 in [a-Vector3.RIGHT*18,a+Vector3.RIGHT*18,b-Vector3.RIGHT*18,
				a+Vector3.RIGHT*18,b+Vector3.RIGHT*18,b-Vector3.RIGHT*18]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	var river := MeshInstance3D.new()
	river.name = "TurnaNehri"
	river.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = RIVER
	mat.roughness = 0.30
	river.material_override = mat
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)


func _transport_network() -> void:
	for crossing_z: float in [-66.0, -309.0]:
		var x := _river_x(crossing_z)
		var a := _on_ground(x-37, crossing_z) + Vector3.UP*0.12
		var b := _on_ground(x+37, crossing_z) + Vector3.UP*0.12
		_crossings.append({"a":a, "b":b})
		_height_cache.clear()
		_span(a-Vector3.UP*0.35,b-Vector3.UP*0.35,9.0,0.7,QUARTZ)
		for side: float in [-1,1]:
			var offset := Vector3(0,1.2,side*4.22)
			_span(a+offset,b+offset,0.22,0.22,ROOF)
			for index in range(1,10):
				var post := a.lerp(b,index/10.0) + Vector3(0,0,side*4.22)
				_prop("block",post+Vector3.UP*0.6,Vector3(.25,1.25,.25),ROOF)
		for t: float in [0.27,0.73]:
			var at := a.lerp(b,t)
			_prop("block", Vector3(at.x,(at.y-2)*0.5,at.z),Vector3(2.3,at.y+2,8.9),QUARTZ)
	_road([Vector2(0,16), Vector2(-80,3),Vector2(_river_x(-66)+37,-66)])
	_road([Vector2(_river_x(-66)-37,-66),Vector2(-275,-83),Vector2(-250,-147)])
	_road([Vector2(-250,-150),Vector2(-278,-231),Vector2(_river_x(-309)-37,-309)])
	_road([Vector2(_river_x(-309)+37,-309),Vector2(-125,-350),Vector2(-145,-390)])
	_road([Vector2(-129,-310),Vector2(-67,-268),Vector2(18,-212),Vector2(38,-160)])
	_road([Vector2(0,16),Vector2(38,-59),Vector2(46,-112),Vector2(38,-160)])
	_road([Vector2(38,-160),Vector2(90,-188),Vector2(143,-223),Vector2(205,-289)])
	_road([Vector2(1,16),Vector2(104,25),Vector2(187,-18),Vector2(291,-51)])
	_road([Vector2(291,-51),Vector2(324,-158),Vector2(301,-240),Vector2(205,-289)])
	_road([Vector2(205,-289),Vector2(257,-341),Vector2(292,-411)])
	for i in 42:
		var z := 66.0-i*13.0
		var a := _on_ground(333+sin(z*.011)*15,z)
		var b := _on_ground(333+sin((z-13)*.011)*15,z-13)
		for s: float in [-1,1]:
			var off := Vector3(s*1.12,0.35,0)
			_span(a+off,b+off,0.20,0.26,SHALE)
		for s in 4:
			var sleeper := a.lerp(b,s*0.25)
			_prop("block",sleeper+Vector3.UP*0.12,Vector3(3.2,.2,.44),BRONZE)


func _road(points: Array) -> void:
	# Terrain drapes the shoulders separately so roads remain legible on the valley slopes.
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section in range(1,points.size()):
		var a: Vector2 = points[section-1]
		var b: Vector2 = points[section]
		var side := (b-a).normalized().orthogonal() * 3.6
		var steps := ceili(a.distance_to(b)/3.0)
		for i in steps:
			var p := a.lerp(b,float(i)/steps)
			var q := a.lerp(b,float(i+1)/steps)
			for v: Vector2 in [p+side,p-side,q+side,p-side,q-side,q+side]:
				strip.set_normal(Vector3.UP)
				strip.add_vertex(_on_ground(v.x,v.y)+Vector3.UP*0.15)
			if i % 4 == 0:
				_span(_on_ground(p.x,p.y)+Vector3.UP*.23,_on_ground(q.x,q.y)+Vector3.UP*.23,.22,.04,MILK)
			if i % 12 == 0:
				var pos := p + side*1.36
				var stake := _on_ground(pos.x,pos.y)
				_prop("block",stake+Vector3.UP*.65,Vector3(.21,1.3,.21),SHALE)
				_prop("block",stake+Vector3.UP*1.2,Vector3(.24,.20,.24),SAFFRON,Vector3.ZERO,true)
	var mesh := MeshInstance3D.new()
	mesh.mesh = strip.commit()
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color("#59595a")
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = asphalt
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _span(a: Vector3, b: Vector3, width: float, height: float, color: Color) -> void:
	var d := b-a
	if d.length_squared() < 0.001:
		return
	var rot := Vector3(-atan2(d.y,Vector2(d.x,d.z).length()),atan2(d.x,d.z),0)
	_prop("block",a.lerp(b,.5),Vector3(width,height,d.length()),color,rot)


func _district(key: String, at: Vector3) -> void:
	var pad := get_hub_craft() if key == "base" else at
	_surface_tile(pad + Vector3.UP*.13, Vector2(18,23), Color("#545a58"))
	_pad_markings(pad+Vector3.UP*.18,7.3,LICHEN)
	var note: Array = DISTRICT_LOGS[key]
	var reader := at+Vector3(-11,0,5)
	_landmark("vadi_"+key, note[0],note[1],reader,"log")
	_sign_post(reader+Vector3(-1,0,-1.5), BASIN_POIS[key].name, MILK)
	match key:
		"base":
			for i in 5:
				var tent := at+Vector3(-35+i*8,0,25)
				_relief_tent(tent, i%2 == 0)
			for i in 3:
				_market_canopy(at+Vector3(-23+9*i,0,34),0,SAFFRON)
			_crate_group(at+Vector3(20,0,28),11,true)
		"liman": _dam(at)
		"sinyal":
			_radio_tower(at+Vector3(-24,0,-15),22)
			_radio_tower(at+Vector3(-24,0,21),13)
			_linked_cable(at+Vector3(-24,22,-15), at+Vector3(-24,13,21))
		"gozlemevi":
			for i in 3:
				var p := at+Vector3(-22,0,-24+i*21)
				_prop("bracket",p+Vector3.UP*2.2,Vector3(5,4.4,5),STONE)
				_prop("dome",p+Vector3.UP*5.9,Vector3(10,2,10),MILK,Vector3(.64,i*.4,0))
				_span(p+Vector3.UP*5.9,p+Vector3(0,9,3),.3,.3,BRONZE)
				_prop("dome",p+Vector3(0,9,3),Vector3(.9,.9,.9),LICHEN)
		"iskele":
			for i in 3:
				var coach := at+Vector3(37,0,-17+i*12)
				_railcar(coach, i==0)
			for i in 4:
				_market_canopy(at+Vector3(-22,0,-16+i*9),0,TILE)
		"ruzgar":
			_build_crater()
			_lookout(at+Vector3(-18,0,12),SHALE,-0.4)
		"ruzgar_pisti":
			_surface_tile(at+Vector3(9,.08,1),Vector2(7,58),ASH)
			for i in 10:
				_surface_tile(at+Vector3(9,.14,-24+i*5),Vector2(.3,2.5),MILK)
			for i in 3:
				_relief_tent(at+Vector3(23,0,-14+i*13),false)
		"enkaz":
			for i in 7:
				var p := at+Vector3(-19+i*3.5,0,27+sin(i*.45)*4)
				_prop("rim",p+Vector3.UP*1.0,Vector3(9-i*.68,0.9,10-i*.65),MILK,Vector3(0,0,1.4))
			_crate_group(at+Vector3(21,0,12),8,true)


func _relief_tent(at: Vector3, medical: bool) -> void:
	var color := Color("#88aca1") if medical else Color("#d6b68a")
	_prop("roof",at+Vector3.UP*2.3,Vector3(6.3,3.4,8),color)
	_prop("block",at+Vector3.UP*.61,Vector3(6,1.22,7.8),color.darkened(.16))
	_prop("block",at+Vector3(0,1.2,3.95),Vector3(1.8,2.3,.08),COAL)
	if medical:
		_prop("block",at+Vector3(1.9,1.57,3.96),Vector3(.55,.21,.12),MILK)
		_prop("block",at+Vector3(1.9,1.57,3.97),Vector3(.2,.61,.12),MILK)
	_box_collider(at+Vector3.UP*1.05,Vector3(5.6,2.1,7))


func _dam(at: Vector3) -> void:
	var z := at.z-33
	var x := _river_x(z)
	for i in 9:
		var p := Vector3(x-25+i*6,7,z)
		_prop("block",p,Vector3(5.9,14,5.4),QUARTZ)
		_prop("block",p+Vector3.UP*7.2,Vector3(6.3,.5,6.3),STONE)
		if i%2==0:
			_prop("block",p+Vector3(0,-1.5,2.8),Vector3(3.6,11,.6),ROOF)
			_prop("block",p+Vector3(0,2,3.25),Vector3(3.1,8,.9),Color("#7da7a0"))
	_box_collider(Vector3(x,7,z),Vector3(54,14,5.4))
	_prop("block",Vector3(x,16.2,z),Vector3(56,.9,2.3),ROOF)
	for i in 4:
		_prop("hex",Vector3(x-24+i*16,14.8,z),Vector3(1.1,3,1.1),TANGERINE)


func _radio_tower(at: Vector3, height: float) -> void:
	for s: float in [-1,1]:
		for t: float in [-1,1]:
			_span(at+Vector3(s*2.6,0,t*2.6),at+Vector3(s*.35,height,t*.35),.46,.46,RUST)
	for i in 5:
		var y := height*i*.19
		var w := 2.6*(1.0-i*.15)
		_span(at+Vector3(-w,y,w),at+Vector3(w*.85,y+height*.19,w*.85),.23,.23,MILK)
		_prop("block",at+Vector3(0,y,0),Vector3(w*2,.18,w*2),ROOF)
	_prop("round",at+Vector3.UP*(height+1.4),Vector3(.22,2.8,.22),MILK)
	_prop("dome",at+Vector3.UP*(height+2.9),Vector3(.6,.6,.6),SAFFRON,Vector3.ZERO,true)


func _linked_cable(a: Vector3, b: Vector3) -> void:
	var mid := a.lerp(b,.5)-Vector3.UP*2.1
	_span(a,mid,.08,.08,COAL)
	_span(mid,b,.08,.08,COAL)


func _railcar(at: Vector3, engine: bool) -> void:
	for d: float in [-3.7,3.7]:
		for s: float in [-1.15,1.15]:
			_prop("round",at+Vector3(s,.7,d),Vector3(1.2,.32,1.2),COAL,Vector3(0,0,PI*.5))
	_building_block(at+Vector3.UP*1.9,Vector3(3.3,2.7,10.3),RUST if engine else VERDIGRIS)
	_prop("roof",at+Vector3.UP*3.5,Vector3(3.6,.7,10.65),NAVY)
	for side: float in [-1,1]:
		for i in 5:
			_prop("block",at+Vector3(side*1.68,2.55,-4+i*2),Vector3(.08,.72,1.13),MILK)


func _build_crater() -> void:
	for i in 43:
		var angle := TAU*i/43.0
		var r := _rng.randf_range(21,34)
		var p := _on_ground(-12+cos(angle)*r,-218+sin(angle)*r)
		var height := _rng.randf_range(1.8,6.4)
		var tint := Color("#668e8c").lerp(Color("#a293a4"),_rng.randf())
		_prop("spire",p+Vector3.UP*height*.42,Vector3(1.9,height,1.3),tint,Vector3(.22*cos(angle),angle,.2*sin(angle)))


func _build_backcountry() -> void:
	# A civilian landscape changes from orchards and wheat to glass, then living coral.
	for cluster in 95:
		var x := _rng.randf_range(-422,421)
		var z := _rng.randf_range(-553,129)
		var blocked := absf(x-_river_x(z)) < 29
		for poi: Dictionary in BASIN_POIS.values():
			var p: Vector3 = poi.position
			if Vector2(x-p.x,z-p.z).length() < 57:
				blocked = true
		if blocked:
			continue
		for j in 6:
			var spot := _on_ground(x+_rng.randf_range(-13,13),z+_rng.randf_range(-13,13))
			if z < -310 and x > 70:
				_fungus(spot,_rng.randf_range(2.8,8.0))
			elif z < -250 and x < 0:
				var h := _rng.randf_range(2.2,6.0)
				_prop("hex",spot+Vector3.UP*h*.43,Vector3(.53,h,.62),ASH,Vector3(.08,0,-.12))
				_prop("spire",spot+Vector3(.6,h*.65,0),Vector3(.35,h*.52,.37),COAL,Vector3(0,0,-.65))
			else:
				_tree(spot,_rng.randf_range(3.8,9.0),GRASS.darkened(_rng.randf_range(.12,.35)))
	for k in 6:
		var p := _on_ground(-44+k*11,59)
		for n in 8:
			var a := _on_ground(p.x+n*.91,p.z)
			var b := _on_ground(p.x+n*.91,p.z+15)
			_span(a+Vector3.UP*.28,b+Vector3.UP*.28,.6,.45,Color("#ba9a62") if k%2==0 else Color("#819066"))
	for location: Vector2 in [Vector2(156,-57),Vector2(-69,-265),Vector2(-282,-344),Vector2(345,-248)]:
		for j in 6:
			var p := _on_ground(location.x+(j%3)*12,location.y+floori(j/3.0)*17)
			if j%3==0:
				_building_block(p+Vector3(-2,2,0),Vector3(.8,4,6),STONE)
				_building_block(p+Vector3(0,1.2,-2.6),Vector3(5,2.4,.7),STONE)
				_prop("roof",p+Vector3(1,.7,1),Vector3(4,.6,5),RUST,Vector3(.36,0,.3))
			else:
				_settlement_house(p,Vector3(5.6,3.8+j%3,7.2),0,RUST if j%2==0 else ROOF)
	for e in [[-69,-268,"goc","Göç duvarı","Duvara bırakılan zeytin dallarında eski dünyanın sokak adları yazılı."],
		[157,-62,"okul","Yarım ders","Sınıf tahtasındaki son soru duruyor. Biri yıllar sonra tebeşirle cevabını yazmış."],
		[336,-244,"posta","Mektup kutusu","Üst adalara teslim edilemeyen mektuplar küçük kapının ardında kuru kalmış."],
		[-278,-348,"ocak","Yemek ocağı","Nöbet sırası tabelasına dönüşümlü olarak iki farklı bayrak çizilmiş. Çorba her iki tarafa da yetmiş."]]:
		var p := _on_ground(e[0]-4,e[1]+5)
		_landmark("vadi_"+str(e[2]), e[3],e[4],p,"log")
		_sign_post(p+Vector3(-1.4,0,-.7),e[3],MILK)
	for i in 48:
		var angle := TAU*i/48.0
		var p := Vector3(cos(angle)*_rng.randf_range(620,760),10,sin(angle)*_rng.randf_range(520,650)-212)
		var h := _rng.randf_range(48,120)
		_prop("spire",p+Vector3.UP*h*.43,Vector3(127,h,167),ASH.lerp(QUARTZ,_rng.randf()),Vector3(0,angle,0))


func _fungus(p: Vector3, h: float) -> void:
	_prop("bracket",p+Vector3.UP*h*.5,Vector3(h*.21,h,h*.3),MILK,Vector3(.12,0,-.13))
	_prop("bracket",p+Vector3(.4,h,0),Vector3(h*.85,h*.25,h*.68),BLOOM,Vector3(0,0,PI))
	_prop("dome",p+Vector3(.4,h*1.11,0),Vector3(h*.85,h*.28,h*.68),LICHEN)
	_prop("dome",p+Vector3(.45,h*1.24,.1),Vector3(h*.23,h*.05,h*.24),MILK,Vector3.ZERO,true)


func _build_giant() -> void:
	var p := _on_ground(259,-461)
	_creature = _pivot(self,"Canboynuz",p)
	var hide_color := Color("#495e61")
	var scute := Color("#a6b18d")
	_moving_piece(_creature,"dome",Vector3(0,11,0),Vector3(13,12,27),hide_color)
	for side: float in [-1,1]:
		for fore: float in [-1,1]:
			var foot := Vector3(side*4.4,0,fore*7.1)
			_moving_piece(_creature,"bracket",foot+Vector3(0,5.9,0),Vector3(3.1,11.8,4.1),hide_color)
			_moving_piece(_creature,"dome",foot+Vector3(0,0.8,-1),Vector3(4.4,2.2,5.2),QUARTZ)
		for i in 7:
			_moving_piece(_creature,"dome",Vector3(side*4.5,14.9,-9+i*3),Vector3(4.7,3.1,4.5),scute)
	for i in 6:
		_moving_piece(_creature,"spire",Vector3(0,17.4,-8+i*3.3),Vector3(2.1,5+i%2,2.7),LICHEN,Vector3(.29,0,0))
	_neck = _pivot(_creature,"Boyun",Vector3(0,13,-9))
	_moving_piece(_neck,"dome",Vector3(0,3,-2),Vector3(5.5,12,6),hide_color,Vector3(-.39,0,0))
	_moving_piece(_neck,"dome",Vector3(0,8,-5),Vector3(5.5,4,8),scute)
	for side: float in [-1,1]:
		_moving_piece(_neck,"rim",Vector3(side*2.2,10.6,-4.2),Vector3(7,.85,7),MILK,Vector3(1.2,side*.15,side*.37))
		_moving_piece(_neck,"dome",Vector3(side*2.15,8.6,-6.3),Vector3(.9,.6,1.15),SAFFRON)
	_tail = _pivot(_creature,"Kuyruk",Vector3(0,11,10))
	for i in 5:
		_moving_piece(_tail,"dome",Vector3(.35*i,-i*.56,2.7*i),Vector3(5-i*.78,4-i*.56,6-i*.63),hide_color)
	_box_collider(p+Vector3(0,6,0),Vector3(9,12,19))


func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta
	if is_instance_valid(_neck):
		_neck.rotation.x = sin(_clock*.56)*.065
		_neck.rotation.y = cos(_clock*.27)*.15
		_tail.rotation.y = sin(_clock*.85)*.24
