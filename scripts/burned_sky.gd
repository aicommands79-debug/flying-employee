extends Node3D
## The islands seen from the returning convoy retain their familiar landing approaches.

const IslandWorld := preload("res://scripts/company_world.gd")
const CHAR := Color("#322b34")
const CINDER := Color("#79544f")
const HOT := Color("#ff7542")
const CORE := Color("#ffcf74")
const VEIL := Color("#644e61")
const CHOIR := Color("#372f49")
const SIGNAL := Color("#b2f1d4")
var _flames: Array[Node3D] = []
var _visitors: Array[Node3D] = []
var _clock := 0.0
var _fire_material := StandardMaterial3D.new()


func build(world: IslandWorld) -> void:
	if not _flames.is_empty():
		return
	name = "SonukKoroKusatmasi"
	_fire_material.vertex_color_use_as_albedo = true
	_fire_material.vertex_color_is_srgb = true
	_fire_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var env := (world.get_node("Twilight") as WorldEnvironment).environment
	env.fog_light_color = Color("#9c726e")
	env.fog_density = 0.0019
	env.ambient_light_color = Color("#c9b0b7")
	env.ambient_light_energy = 0.63
	var sky := env.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("zenith", Color("#29243b"))
	sky.set_shader_parameter("blue", Color("#774f64"))
	sky.set_shader_parameter("horizon", Color("#e39b65"))
	var sun := world.get_node("WarmKey") as DirectionalLight3D
	sun.light_color = Color("#ffba85")
	sun.rotation_degrees.x = -18.0
	var clouds := world.get_node("CloudSea") as MeshInstance3D
	var cloud_shader := clouds.material_override as ShaderMaterial
	cloud_shader.set_shader_parameter("shade",Color("#4c4358"))
	cloud_shader.set_shader_parameter("afterglow",Color("#e9855e"))
	var fields := world.get_pois()
	var district_count := 0
	for id: String in fields:
		var entry: Dictionary = fields[id]
		var at: Vector3 = entry.position
		# Seed multiple local fires in the open verges. Keep the centre free for the mission pads.
		for cluster in 3:
			var angle := district_count*.71 + cluster*2.1
			var spot := at + Vector3(cos(angle)*24,0,sin(angle)*20)
			var h := world.ground_height(spot)
			if not is_finite(h):
				continue
			spot.y = h
			_make_fire(world,spot,cluster+district_count)
		district_count += 1
	for key: String in ["base","sinyal","iskele"]:
		var pad: Vector3 = fields[key].position
		var site := pad + Vector3(-12,0,9)
		var h := world.ground_height(site)
		if not is_finite(h):
			continue
		site.y = h
		for i in 5:
			world._prop("bracket",site+Vector3(-4+i*1.7,.44,-2),Vector3(1.8,.88,.85),CINDER)
		world._warning_mast(site + Vector3(-4,0,-1.7),3.6,SIGNAL)
		world._landmark("koro_"+key,"Direniş alıcısı",
			{"base":"Kırmızı çatılara beyaz çarşaf serdik. Yukarıdan görünce iniş alanı olduğunu anlayacaksınız.",
			"sinyal":"Nöbetçilerin listesi üç duvara sığdı. Bu sabah ilk kez beş saat boyunca yardım çağrısı kesilmedi.",
			"iskele":"İskele sis içinde. Herkes kapısını açık bıraksın. Kayıp kafile kıyıya gelirse üşümesin."}[key],
			site,"log")
	world._commit_props()
	for i in 3:
		var ship := world._pivot(self,"KoroGemisi%d"%i,Vector3(-192+i*157,88+i%2*28,-330-i*55))
		_visitors.append(ship)
		ship.rotation.y = i*.82
		world._moving_piece(ship,"dome",Vector3.ZERO,Vector3(37,7,12),CHOIR)
		world._moving_piece(ship,"rim",Vector3(0,-.5,0),Vector3(36,1.6,16),SIGNAL)
		world._moving_piece(ship,"spire",Vector3(0,-5.8,0),Vector3(5,10,5),VEIL,Vector3(PI,0,0))
		for side: float in [-1,1]:
			world._moving_piece(ship,"spire",Vector3(side*13,1,-4),Vector3(4.5,18,5.2),CHOIR,Vector3(-1.04,0,side*.45))


func _make_fire(world: IslandWorld, at: Vector3, seed_value: int) -> void:
	var base := at + Vector3(0,.03,0)
	world._prop("hex",base,Vector3(9.4,.13,8.5),CHAR,Vector3(0,seed_value*.7,0))
	for i in 3:
		world._prop("block",base+Vector3(i*1.2-1,1.8,1.6),Vector3(.53,3.8,.55),CHAR,Vector3(i*.19,0,.25))
		world._prop("dome",base+Vector3(i-1,.22,-.7),Vector3(2.2,.45,1.3),CINDER)
	var flicker := world._pivot(self,"Koz%d"%_flames.size(),base)
	_flames.append(flicker)
	var tongues := MultiMesh.new()
	tongues.transform_format = MultiMesh.TRANSFORM_3D
	tongues.use_colors = true
	tongues.mesh = world._models.spire
	tongues.instance_count = 8
	for i in 4:
		var angle := i*2.3+seed_value
		var h := 2.7+fmod(angle,2.5)
		var offset := Vector3(cos(angle)*1.5,h*.47,sin(angle)*1.3)
		tongues.set_instance_transform(i*2,Transform3D(Basis.from_euler(Vector3(.22,angle,-.2)).scaled_local(Vector3(2.2,h,2.1)),offset))
		tongues.set_instance_color(i*2,HOT)
		tongues.set_instance_transform(i*2+1,Transform3D(Basis.from_euler(Vector3(0,angle,-.14)).scaled_local(Vector3(1.2,h*.63,1.2)),offset-Vector3(0,.7,.52)))
		tongues.set_instance_color(i*2+1,CORE)
	var cluster := MultiMeshInstance3D.new()
	cluster.multimesh = tongues
	cluster.material_override = _fire_material
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flicker.add_child(cluster)
	# Two-sided polygonal smoke silhouettes are sparse enough to read through on mobile.
	for i in 4:
		var drift := Vector3(i*1.65,5.2+i*2.8,i*.51)
		var d := 2.6+i*.87
		world._prop("dome",base+drift,Vector3(d*1.45,d,d),VEIL.lerp(CINDER,.15*i))


func _process(delta: float) -> void:
	_clock += delta
	for i in _flames.size():
		_flames[i].scale.y = 0.86+sin(_clock*4.1+i*3.7)*.19+cos(_clock*7.7+i)*.065
	for i in _visitors.size():
		var ship := _visitors[i]
		ship.position.y = 88.0+i%2*28.0+sin(_clock*.38+i)*2.5
		ship.rotation.y = i*.82+_clock*.045
