extends Node3D
## Builds the inhabited islands, cliff strata and twilight atmosphere around a flight route.

const SKY_SHADER := preload("res://assets/twilight.gdshader")
const SKY_LITE_SHADER := preload("res://assets/twilight_lite.gdshader")
const SEA_SHADER := preload("res://assets/cloud_sea.gdshader")
const SEA_TEX_SHADER := preload("res://assets/cloud_sea_tex.gdshader")
const CLOUD_TEXTURE := preload("res://assets/cloud_field.png")
const WATER_SHADER := preload("res://assets/waterfall.gdshader")

const THEMES := [
	{
		"zenith": Color("#142243"), "blue": Color("#285877"), "horizon": Color("#ac7e85"),
		"low": Color("#355879"), "moon": Color("#ffe6bd"), "fog": Color("#55718c"),
		"key": Color("#ffd5ad"), "fill": Color("#91ccef"), "sea": Color("#364b66"),
		"mist": Color("#95acbb"), "moon_dir": Vector3(0.36, 0.24, -0.91), "moon_size": 0.064
	},
	{
		"zenith": Color("#191c4a"), "blue": Color("#445480"), "horizon": Color("#d29691"),
		"low": Color("#444f76"), "moon": Color("#ffe1c5"), "fog": Color("#776d91"),
		"key": Color("#ffd0a3"), "fill": Color("#a9b2ff"), "sea": Color("#4b446c"),
		"mist": Color("#bda5bc"), "moon_dir": Vector3(-0.24, 0.26, -0.95), "moon_size": 0.077
	},
	{
		"zenith": Color("#101f42"), "blue": Color("#235d77"), "horizon": Color("#c98e7b"),
		"low": Color("#365a77"), "moon": Color("#fff0cb"), "fog": Color("#537d8e"),
		"key": Color("#ffd3a0"), "fill": Color("#9be6e7"), "sea": Color("#31576b"),
		"mist": Color("#add1ca"), "moon_dir": Vector3(0.045, 0.205, -0.98), "moon_size": 0.084
	}
]
const IVORY := Color("#cfc5b0")
const SHALE := Color("#465365")
const COAL := Color("#232f44")
const ROOF := Color("#31586b")
const TILE := Color("#644e50")
const BRONZE := Color("#96765c")
const WINDOW := Color("#342d3e")
const LAMP := Color("#ffb763")
const MINT := Color("#91e9df")
const TREES := [Color("#28606a"), Color("#3e7472"), Color("#426b69"), Color("#375b60")]
const CLIFF_PALETTE := [
	Color("#51716b"), Color("#776b68"), Color("#5e565b"), Color("#41495c"),
	Color("#54576b"), Color("#344255"), Color("#2b394c"), Color("#28374b")
]
const ENDLESS_STONE := [Color("#5b7180"), Color("#56577e"), Color("#7b666d"), Color("#4d7c75")]
const CLOUD_DENSITY := Vector2(0.012, 0.019)
const CLOUD_PERIOD := 256.0

var _theme := 0
var _rng := RandomNumberGenerator.new()
var _route: Array[Vector3] = []
var _materials: Dictionary = {}
var _batches: Dictionary = {}
var _models: Dictionary = {}
var _terrain_material: StandardMaterial3D
var _water_material: ShaderMaterial
var _cloud_material: ShaderMaterial
var _atmosphere_environment: Environment
var _full_sky: ShaderMaterial
var _simple_sky: ShaderMaterial
var _simple_clouds: ShaderMaterial
var _cloud_sea: MeshInstance3D
var _simple_sky_shader := SKY_LITE_SHADER
var _company_clouds := false
var _geometry_parent: Node3D
var _endless_root: Node3D
var _endless_chunks: Dictionary[int, Node3D] = {}
var _endless_start := Vector3.ZERO
var _endless_seed := 0
var _cliff_tint := Color.TRANSPARENT
var _cloud_phase := Vector2.ZERO


func set_theme(index: int) -> void:
	_theme = posmod(index, THEMES.size())


func build(layout: Array) -> void:
	if _endless_root != null or not _route.is_empty():
		return
	for point in layout:
		if point is Vector3:
			_route.append(point)
	if _route.size() < 2:
		_route.clear()
		return
	_rng.seed = 740511 + _theme * 467
	_make_environment()
	_make_models()
	_make_cloud_sea()
	_setup_atmosphere()

	var start := _route.front() as Vector3
	var finish := _route.back() as Vector3
	_make_station(start, false)
	_make_station(finish, true)

	# Place the first two silhouettes deliberately so the approach has clear depth.
	_make_route_island(Vector3(start.x - 37.0, start.y - 9.5, start.z - 29.0),
		Vector2(18.0, 17.0), 27.0, [1, 0, 2][_theme], true)
	_make_route_island(Vector3(start.x + 54.0, start.y + 1.0, start.z - 89.0),
		Vector2(28.0, 25.0), 43.0, [0, 2, 0][_theme], true)
	_make_route_island(Vector3(start.x - 64.0, start.y + 3.0, start.z - 142.0),
		Vector2(23.0, 20.0), 45.0, [2, 1, 1][_theme], true)

	for index in range(2, _route.size() - 1):
		var point := _route[index]
		var side := -1.0 if index % 2 == 0 else 1.0
		var radius := Vector2(_rng.randf_range(13.0, 24.0), _rng.randf_range(12.0, 23.0))
		var center := Vector3(point.x + side * (radius.x + _rng.randf_range(21.0, 35.0)),
			point.y - _rng.randf_range(8.0, 18.0), point.z + _rng.randf_range(-12.0, 9.0))
		_make_route_island(center, radius, _rng.randf_range(21.0, 42.0), (index + _theme) % 3, index % 3 == 2)

		if index % 2 == 1:
			var lower := Vector3(point.x - side * 24.0, point.y - 32.0, point.z - 11.0)
			_make_cliff(lower, Vector2(12.0, 10.0), 21.0)
			_tree(lower + Vector3(1.5, 0.1, 0.0), 3.2, TREES[0])
			_tree(lower + Vector3(-1.5, 0.1, -1.2), 1.9, TREES[2])

	_make_far_islands(start.z, finish.z)
	_commit_props()


func begin_endless(seed: int, start: Vector3) -> void:
	if _endless_root != null or not _route.is_empty():
		return
	_endless_seed = seed
	_endless_start = start
	_make_environment()
	_make_models()
	_make_cloud_sea(true)
	_setup_atmosphere()
	_endless_root = Node3D.new()
	_endless_root.name = "EndlessIslands"
	add_child(_endless_root)


func add_endless_chunk(chunk_id: int, points: Array) -> void:
	if _endless_root == null or _endless_chunks.has(chunk_id) or points.size() < 2:
		return
	for point in points:
		if not point is Vector3:
			return
	var first: Vector3 = points[0]
	var anchor := Vector3(first.x, 0.0, first.z)
	for point: Vector3 in points:
		_route.append(point - anchor)

	var chunk := Node3D.new()
	chunk.name = "Islands_%d" % chunk_id
	chunk.position = anchor
	_endless_root.add_child(chunk)
	_endless_chunks[chunk_id] = chunk
	_geometry_parent = chunk
	_rng.seed = hash([_endless_seed, chunk_id, 16987])
	var region := posmod(floori(float(chunk_id) / 4.0), ENDLESS_STONE.size())
	_cliff_tint = ENDLESS_STONE[region]
	if chunk_id == 0:
		_make_endless_start(_endless_start - anchor)
	_make_endless_islands(chunk_id, region)
	_commit_props()
	_geometry_parent = null
	_cliff_tint = Color.TRANSPARENT
	_route.clear()


func remove_endless_chunk(chunk_id: int) -> void:
	if not _endless_chunks.has(chunk_id):
		return
	var chunk := _endless_chunks[chunk_id]
	_endless_chunks.erase(chunk_id)
	_endless_root.remove_child(chunk)
	chunk.queue_free()


func shift_endless_origin(offset: Vector3) -> void:
	if _endless_root == null:
		return
	for chunk in _endless_chunks.values():
		chunk.position += offset
	_endless_start += offset
	_cloud_phase -= Vector2(offset.x, offset.z) * CLOUD_DENSITY
	_cloud_phase.x = fposmod(_cloud_phase.x, CLOUD_PERIOD)
	_cloud_phase.y = fposmod(_cloud_phase.y, CLOUD_PERIOD)
	_cloud_material.set_shader_parameter("origin_phase", _cloud_phase)
	if _simple_clouds != null:
		_simple_clouds.set_shader_parameter("origin_phase", _cloud_phase)


func _make_endless_start(start: Vector3) -> void:
	_make_station(start, false)
	_make_route_island(start + Vector3(-37.0, -9.5, -29.0),
		Vector2(18.0, 17.0), 27.0, 1, true, -1.0)
	_make_route_island(start + Vector3(54.0, 1.0, -89.0),
		Vector2(28.0, 25.0), 43.0, 0, true, 1.0)
	_make_route_island(start + Vector3(-68.0, 3.0, -142.0),
		Vector2(23.0, 20.0), 45.0, 2, true, -1.0)


func _make_endless_islands(chunk_id: int, region: int) -> void:
	for index in range(1, _route.size()):
		var route_middle := _route[index - 1].lerp(_route[index], 0.5)
		var side := -1.0 if (index + chunk_id) % 2 == 0 else 1.0
		if chunk_id > 0 or index > 3:
			var radius := Vector2(_rng.randf_range(13.0, 24.0), _rng.randf_range(12.0, 21.0))
			var center := route_middle + Vector3(side * (radius.x + _rng.randf_range(21.0, 34.0)),
				_rng.randf_range(-19.0, -5.0), _rng.randf_range(-5.0, 5.0))
			var kind := posmod(index + chunk_id + region, 4) if index % 2 == 1 else -1
			_make_route_island(center, radius, _rng.randf_range(24.0, 42.0), kind,
				(kind >= 0 and index % 3 == 1), side)

		if index % 2 == 0:
			var further := -side if index % 4 == 0 else side
			var size := Vector2(_rng.randf_range(24.0, 42.0), _rng.randf_range(20.0, 31.0))
			var background := route_middle + Vector3(further * _rng.randf_range(95.0, 162.0),
				_rng.randf_range(-16.0, 7.0), _rng.randf_range(-11.0, 12.0))
			background = _clear_island_center(background, size, 28.0, further)
			_make_cliff(background, size, _rng.randf_range(39.0, 58.0), true)
			_make_cliff(background + Vector3(further * 8.0, _rng.randf_range(13.0, 28.0), -6.0),
				Vector2(7.0, 8.0), 28.0, true)

		if index % 3 == 1:
			var lower := route_middle + Vector3(-side * 26.0, -31.0, -4.0)
			_make_cliff(lower, Vector2(12.0, 10.0), 21.0)
			_tree(lower + Vector3(1.5, 0.1, 0.0), 3.2, TREES[0])


func _make_environment() -> void:
	var palette: Dictionary = THEMES[_theme]
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	sky_material.set_shader_parameter("zenith", palette["zenith"])
	sky_material.set_shader_parameter("blue", palette["blue"])
	sky_material.set_shader_parameter("horizon", palette["horizon"])
	sky_material.set_shader_parameter("low_cloud", palette["low"])
	sky_material.set_shader_parameter("moonlight", palette["moon"])
	sky_material.set_shader_parameter("moon_dir", palette["moon_dir"])
	sky_material.set_shader_parameter("moon_size", palette["moon_size"])
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64

	var env := Environment.new()
	_atmosphere_environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b7c8e4")
	env.ambient_light_energy = 0.77
	env.ambient_light_sky_contribution = 0.0
	env.fog_enabled = true
	env.fog_light_color = palette["fog"]
	env.fog_light_energy = 0.9
	env.fog_density = 0.0020
	env.fog_sky_affect = 0.0
	var world_environment := WorldEnvironment.new()
	world_environment.name = "Twilight"
	world_environment.environment = env
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "WarmKey"
	sun.rotation_degrees = Vector3(-43.0, -28.0, -11.0)
	sun.light_color = palette["key"]
	sun.light_energy = 0.96
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 118.0
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "BlueFill"
	fill.rotation_degrees = Vector3(-18.0, 140.0, 0.0)
	fill.light_color = palette["fill"]
	fill.light_energy = 0.49
	add_child(fill)


func _setup_atmosphere() -> void:
	_full_sky = _atmosphere_environment.sky.sky_material as ShaderMaterial
	add_to_group(&"atmosphere")
	if is_inside_tree():
		var graphics := get_tree().root.get_node_or_null("Graphics")
		if graphics != null:
			apply_atmosphere(graphics.atmosphere == "full")


func apply_atmosphere(full: bool) -> void:
	if _full_sky == null:
		return
	if full:
		_atmosphere_environment.sky.sky_material = _full_sky
		if _cloud_sea != null:
			_cloud_sea.material_override = _cloud_material
		return
	if _simple_sky == null:
		_simple_sky = _alternate_material(_full_sky, _simple_sky_shader)
	_atmosphere_environment.sky.sky_material = _simple_sky
	if _cloud_sea == null:
		return
	if _simple_clouds == null:
		_simple_clouds = _alternate_material(_cloud_material, SEA_TEX_SHADER)
		_simple_clouds.set_shader_parameter(&"cloud_field", CLOUD_TEXTURE)
		_simple_clouds.set_shader_parameter(&"company_clouds", _company_clouds)
	_cloud_sea.material_override = _simple_clouds


func _alternate_material(source: ShaderMaterial, shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for uniform: Dictionary in source.shader.get_shader_uniform_list():
		var key := StringName(uniform.name)
		var value: Variant = source.get_shader_parameter(key)
		if value != null:
			material.set_shader_parameter(key, value)
	return material


func tint_atmosphere(sky_colors: Dictionary, sea_colors: Dictionary) -> void:
	for key in sky_colors:
		_full_sky.set_shader_parameter(key, sky_colors[key])
		if _simple_sky != null:
			_simple_sky.set_shader_parameter(key, sky_colors[key])
	for key in sea_colors:
		_cloud_material.set_shader_parameter(key, sea_colors[key])
		if _simple_clouds != null:
			_simple_clouds.set_shader_parameter(key, sea_colors[key])


func _make_models() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	_models["block"] = cube

	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	_models["roof"] = prism

	_models["round"] = _cylinder(0.5, 0.5, 12)
	_models["hex"] = _cylinder(0.5, 0.5, 6)
	_models["spire"] = _cylinder(0.0, 0.5, 7)
	_models["cypress"] = _cylinder(0.025, 0.5, 6)
	_models["bracket"] = _cylinder(0.32, 0.5, 6)

	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	_models["dome"] = sphere

	var rim := TorusMesh.new()
	rim.inner_radius = 0.464
	rim.outer_radius = 0.5
	rim.rings = 36
	rim.ring_segments = 6
	_models["rim"] = rim

	_terrain_material = StandardMaterial3D.new()
	_terrain_material.vertex_color_use_as_albedo = true
	_terrain_material.vertex_color_is_srgb = true
	_terrain_material.roughness = 0.92
	_water_material = ShaderMaterial.new()
	_water_material.shader = WATER_SHADER


func _cylinder(top: float, bottom: float, sides: int) -> CylinderMesh:
	var model := CylinderMesh.new()
	model.top_radius = top
	model.bottom_radius = bottom
	model.height = 1.0
	model.radial_segments = sides
	model.rings = 0
	return model


func _make_cloud_sea(endless := false) -> void:
	var palette: Dictionary = THEMES[_theme]
	_cloud_material = ShaderMaterial.new()
	_cloud_material.shader = SEA_SHADER
	_cloud_material.set_shader_parameter("shade", palette["sea"])
	_cloud_material.set_shader_parameter("mist", palette["mist"])
	_cloud_material.set_shader_parameter("horizon", palette["low"])
	var plane := PlaneMesh.new()
	plane.size = Vector2(16000.0, 16000.0) if endless else Vector2(3400.0, 3400.0)
	var sea := MeshInstance3D.new()
	sea.name = "CloudSea"
	sea.mesh = plane
	sea.material_override = _cloud_material
	sea.position = Vector3(0.0, -41.0, -370.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	_cloud_sea = sea


func _make_route_island(center: Vector3, radius: Vector2, depth: float, kind: int, waterfall: bool, preferred_side := 0.0) -> void:
	var shifted := _clear_island_center(center, radius, 14.0, preferred_side)
	_make_cliff(shifted, radius, depth)
	match kind:
		0:
			_observatory(shifted, radius)
		1:
			_village(shifted, radius)
		2:
			_ruins(shifted, radius)
		3:
			_signal_garden(shifted, radius)
	_grow_cypresses(shifted, radius, 8 if kind == 1 else 6)
	if waterfall:
		_make_waterfall(shifted, radius, depth)


func _clear_island_center(center: Vector3, radius: Vector2, tallest_feature: float, preferred_side := 0.0) -> Vector3:
	var shifted := center
	var direction := preferred_side
	if direction == 0.0:
		direction = 1.0 if center.x >= _route[0].x else -1.0
	var span := maxf(radius.x, radius.y)
	while not _route_clear(shifted, span, tallest_feature):
		shifted.x += 12.0 * direction
	return shifted


func _route_clear(center: Vector3, radius: float, height: float) -> bool:
	var center_2d := Vector2(center.x, center.z)
	for index in range(1, _route.size()):
		var start := _route[index - 1]
		var end := _route[index]
		var start_2d := Vector2(start.x, start.z)
		var segment := Vector2(end.x, end.z) - start_2d
		var t := clampf(segment.dot(center_2d - start_2d) / maxf(0.001, segment.length_squared()), 0.0, 1.0)
		var flight_height := lerpf(start.y, end.y, t)
		if center.y + height > flight_height - 11.0:
			if center_2d.distance_to(start_2d + t * segment) < radius * 1.15 + 12.0:
				return false
	return true


func _make_far_islands(first_z: float, last_z: float) -> void:
	var z := first_z - 20.0
	while z > last_z - 240.0:
		for side in [-1.0, 1.0]:
			var x: float = side * _rng.randf_range(98.0, 163.0)
			var center := Vector3(x, _rng.randf_range(-4.0, 23.0), z + _rng.randf_range(-36.0, 23.0))
			var size := Vector2(_rng.randf_range(16.0, 38.0), _rng.randf_range(18.0, 35.0))
			center = _clear_island_center(center, size, 26.0)
			_make_cliff(center, size, _rng.randf_range(32.0, 60.0), true)
			var pinnacle_position := center + Vector3(_rng.randf_range(-8.0, 8.0), 0.0, -6.0)
			_make_cliff(pinnacle_position + Vector3(0.0, _rng.randf_range(12.0, 26.0), 0.0),
				Vector2(7.0, 8.0), 28.0, true)
		z -= _rng.randf_range(75.0, 118.0)

	for index in 13:
		var bearing := TAU * float(index) / 13.0
		var center := Vector3(cos(bearing) * _rng.randf_range(250.0, 410.0),
			_rng.randf_range(1.0, 28.0), first_z - 380.0 + sin(bearing) * 520.0)
		var size := Vector2(_rng.randf_range(33.0, 60.0), _rng.randf_range(28.0, 46.0))
		_make_cliff(_clear_island_center(center, size, 0.0), size, _rng.randf_range(44.0, 81.0), true)


func _make_cliff(center: Vector3, radius: Vector2, depth: float, distant := false) -> void:
	var count := 10 if distant else 16
	var widths := [0.77, 1.0, 1.045, 0.91, 0.77, 0.69, 0.45, 0.14]
	var drop := [0.0, 0.026, 0.092, 0.27, 0.47, 0.54, 0.76, 0.97]
	var phase := _rng.randf_range(0.0, TAU)
	var rings: Array[PackedVector3Array] = []
	var edge: Array[float] = []
	for side in count:
		edge.append(_rng.randf_range(0.88, 1.11))
	for tier in widths.size():
		var ring := PackedVector3Array()
		for side in count:
			var angular := TAU * float(side) / float(count) + phase
			var wobble := edge[side] * _rng.randf_range(0.94, 1.06)
			var drift: float = 0.17 * drop[tier] * radius.x
			var lift := _rng.randf_range(-0.4, 0.4) if tier < 2 else _rng.randf_range(-0.9, 0.9)
			ring.append(Vector3(cos(angular) * radius.x * widths[tier] * wobble + drift,
				-drop[tier] * depth + lift, sin(angular) * radius.y * widths[tier] * wobble - drift * 0.6))
		rings.append(ring)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass: Color = CLIFF_PALETTE[0]
	if _cliff_tint.a > 0.0:
		grass = grass.lerp(_cliff_tint, 0.33)
	for side in count:
		var next := (side + 1) % count
		_triangle(surface, rings[0][side], rings[0][next], Vector3(0.0, 0.2, 0.0), grass.lightened(_rng.randf_range(0.0, 0.07)))
		for tier in range(1, rings.size()):
			var shade: Color = CLIFF_PALETTE[tier - 1]
			if _cliff_tint.a > 0.0:
				shade = shade.lerp(_cliff_tint, lerpf(0.5, 0.16, float(tier) / 7.0))
			shade = shade.darkened(_rng.randf_range(0.0, 0.11))
			_triangle(surface, rings[tier - 1][side], rings[tier][side], rings[tier - 1][next], shade)
			_triangle(surface, rings[tier - 1][next], rings[tier][side], rings[tier][next], shade.lightened(_rng.randf_range(0.0, 0.075)))
		_triangle(surface, rings[-1][next], rings[-1][side], Vector3(radius.x * 0.12, -depth, 0.0), CLIFF_PALETTE[-1])
	var cliff := MeshInstance3D.new()
	cliff.mesh = surface.commit()
	cliff.material_override = _terrain_material
	cliff.position = center
	if distant:
		cliff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_geometry(cliff)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, shade: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	surface.set_color(shade)
	surface.set_normal(normal)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _make_station(point: Vector3, arrival: bool) -> void:
	var origin := point - Vector3(0.0, 10.4, 0.0)
	var radius := Vector2(21.0, 18.0) if arrival else Vector2(19.0, 19.0)
	_make_cliff(origin, radius, 31.0)
	_prop("hex", origin + Vector3(0.0, 0.5, 0.0), Vector3(25.8, 1.2, 24.5), SHALE)
	_prop("round", origin + Vector3(0.0, 1.18, 0.0), Vector3(19.6, 0.35, 19.6), BRONZE)
	_prop("round", origin + Vector3(0.0, 1.39, 0.0), Vector3(18.95, 0.17, 18.95), COAL)
	_prop("rim", origin + Vector3(0.0, 1.5, 0.0), Vector3(16.5, 1.0, 16.5), MINT if arrival else LAMP, Vector3.ZERO, true)
	_prop("rim", origin + Vector3(0.0, 1.51, 0.0), Vector3(6.9, 1.0, 6.9), BRONZE)
	for index in 12:
		var angle := TAU * float(index) / 12.0
		var facing := Vector3(sin(angle), 0.0, cos(angle))
		var accent := origin + facing * 10.4
		_prop("block", accent + Vector3(0.0, 1.4, 0.0), Vector3(0.52, 0.18, 1.25), IVORY, Vector3(0.0, angle, 0.0))
		if index % 3 == 0:
			_beacon(accent + Vector3(0.0, 1.25, 0.0), 1.15, MINT if arrival else LAMP)
	for offset in [-12.0, 12.0]:
		_house(origin + Vector3(offset, 0.08, 5.2), Vector3(3.0, 2.3, 4.5), 0.0, ROOF)
		_tree(origin + Vector3(offset * 0.99, 0.06, 8.4), 3.7, TREES[1])
		_tree(origin + Vector3(offset * 1.15, 0.13, -5.0), 4.5, TREES[0])
		if arrival:
			_tower(origin + Vector3(offset, 0.05, -4.2), 1.85, 8.4, true)


func _observatory(center: Vector3, radius: Vector2) -> void:
	var base := center + Vector3(-radius.x * 0.1, 0.08, -radius.y * 0.1)
	_prop("round", base + Vector3(0.0, 0.3, 0.0), Vector3(13.4, 1.2, 13.4), SHALE)
	_prop("round", base + Vector3(0.0, 1.03, 0.0), Vector3(11.9, 0.35, 11.9), IVORY)
	_prop("round", base + Vector3(0.0, 3.25, 0.0), Vector3(8.8, 4.5, 8.8), IVORY)
	_prop("round", base + Vector3(0.0, 5.4, 0.0), Vector3(9.45, 0.36, 9.45), BRONZE)
	_prop("dome", base + Vector3(0.0, 5.31, 0.0), Vector3(8.8, 7.0, 8.8), ROOF)
	_prop("rim", base + Vector3(0.0, 5.68, 0.0), Vector3(8.9, 1.0, 8.9), LAMP, Vector3.ZERO, true)
	_prop("spire", base + Vector3(0.0, 9.52, 0.0), Vector3(1.1, 2.7, 1.1), BRONZE)
	_prop("dome", base + Vector3(0.0, 10.82, 0.0), Vector3(0.51, 0.51, 0.51), LAMP, Vector3.ZERO, true)
	for index in 7:
		var angle := TAU * float(index) / 7.0
		var trim := Vector3(sin(angle), 0.0, cos(angle))
		_prop("block", base + trim * 4.35 + Vector3(0.0, 3.55, 0.0), Vector3(0.78, 1.34, 0.18), WINDOW, Vector3(0.0, angle, 0.0))
		_prop("block", base + trim * 4.47 + Vector3(0.0, 3.53, 0.0), Vector3(0.48, 0.92, 0.13), LAMP, Vector3(0.0, angle, 0.0), true)
	_house(center + Vector3(radius.x * 0.42, 0.1, radius.y * 0.29), Vector3(4.1, 3.25, 5.0), 0.21, TILE)
	_house(center + Vector3(-radius.x * 0.37, 0.15, radius.y * 0.35), Vector3(3.6, 2.8, 4.0), -0.22, ROOF)
	_tower(center + Vector3(radius.x * 0.46, 0.1, -radius.y * 0.28), 1.8, 9.4, false)
	_arch(center + Vector3(0.0, 0.27, radius.y * 0.61), 2.2, 2.45, 0.0)


func _village(center: Vector3, radius: Vector2) -> void:
	var tower_site := center + Vector3(-radius.x * 0.17, 0.1, -radius.y * 0.35)
	_tower(tower_site, 2.0, 10.7, true)
	_house(center + Vector3(radius.x * 0.27, 0.12, radius.y * 0.03), Vector3(4.8, 3.8, 4.1), -0.20, TILE)
	_house(center + Vector3(-radius.x * 0.37, -0.02, radius.y * 0.20), Vector3(4.9, 3.2, 3.8), 0.12, ROOF)
	_house(center + Vector3(radius.x * 0.41, 0.08, -radius.y * 0.42), Vector3(6.15, 4.05, 5.25), -0.12, ROOF)
	_house(center + Vector3(-radius.x * 0.07, 0.19, radius.y * 0.48), Vector3(3.8, 2.8, 3.5), 0.27, TILE)
	for index in 7:
		var fraction := float(index) / 7.0
		var step := center + Vector3(radius.x * (0.13 - fraction * 0.16), 0.16, radius.y * (0.59 - fraction * 0.52))
		_prop("block", step, Vector3(1.9, 0.11, 0.8), SHALE, Vector3(0.0, fraction * 0.4, 0.0))
	_beacon(center + Vector3(radius.x * 0.27, 0.1, radius.y * 0.50), 1.72, LAMP)


func _ruins(center: Vector3, radius: Vector2) -> void:
	var base := center + Vector3(0.0, 0.15, -radius.y * 0.06)
	_prop("round", base + Vector3(0.0, 0.20, 0.0), Vector3(13.0, 0.66, 13.0), SHALE)
	_prop("rim", base + Vector3(0.0, 0.61, 0.0), Vector3(11.3, 0.9, 11.3), BRONZE)
	_arch(base + Vector3(0.0, 0.55, 1.4), 3.4, 3.75, _rng.randf_range(-0.37, 0.37))
	for side in [-1.0, 1.0]:
		var column := center + Vector3(side * radius.x * 0.37, 0.0, -radius.y * 0.21)
		var height := _rng.randf_range(4.4, 7.7)
		_prop("round", column + Vector3(0.0, 0.23, 0.0), Vector3(2.5, 0.53, 2.5), SHALE)
		_prop("round", column + Vector3(0.0, height * 0.5 + 0.44, 0.0), Vector3(1.50, height, 1.5), IVORY)
		_prop("round", column + Vector3(0.0, height + 0.38, 0.0), Vector3(1.92, 0.24, 1.92), BRONZE)
	_tower(center + Vector3(-radius.x * 0.48, 0.03, radius.y * 0.32), 1.4, 7.1, false)


func _signal_garden(center: Vector3, radius: Vector2) -> void:
	_prop("hex", center + Vector3(0.0, 0.28, 0.0), Vector3(14.9, 0.78, 14.9), SHALE)
	_prop("hex", center + Vector3(0.0, 0.72, 0.0), Vector3(12.4, 0.42, 12.4), IVORY)
	_prop("round", center + Vector3(0.0, 1.01, 0.0), Vector3(8.4, 0.18, 8.4), ROOF)
	_prop("rim", center + Vector3(0.0, 1.18, 0.0), Vector3(8.4, 0.8, 8.4), BRONZE)
	for index in 6:
		var angle := TAU * float(index) / 6.0
		var column := center + Vector3(sin(angle) * 4.9, 0.93, cos(angle) * 4.9)
		var height := 1.7 + sin(angle * 2.0) * 0.65
		_prop("hex", column + Vector3(0.0, height * 0.5, 0.0), Vector3(0.71, height, 0.71), SHALE)
		_prop("spire", column + Vector3(0.0, height + 0.28, 0.0), Vector3(0.55, 0.67, 0.55), LAMP, Vector3.ZERO, true)
	_prop("bracket", center + Vector3(0.0, 1.62, 0.0), Vector3(3.24, 1.12, 3.24), SHALE)
	_prop("spire", center + Vector3(0.0, 4.4, 0.0), Vector3(2.32, 4.12, 2.32), ROOF)
	_prop("spire", center + Vector3(0.0, 4.9, 0.0), Vector3(1.19, 3.48, 1.19), BRONZE)
	_prop("dome", center + Vector3(0.0, 6.8, 0.0), Vector3(0.38, 0.38, 0.38), LAMP, Vector3.ZERO, true)
	_house(center + Vector3(-radius.x * 0.42, 0.12, -radius.y * 0.28), Vector3(4.2, 2.75, 3.4), 0.31, TILE)


func _house(base: Vector3, size: Vector3, yaw: float, roof_color: Color) -> void:
	var width := size.x
	var height := size.y
	var length := size.z
	_part(base, "block", Vector3(0.0, height * 0.46, 0.0), Vector3(width, height, length), IVORY, yaw)
	_part(base, "block", Vector3(0.0, 0.19, 0.0), Vector3(width + 0.13, 0.39, length + 0.12), SHALE, yaw)
	_part(base, "block", Vector3(0.0, height * 0.91, 0.0), Vector3(width + 0.24, 0.22, length + 0.22), BRONZE, yaw)
	_part(base, "roof", Vector3(0.0, height + 0.35, 0.0), Vector3(width + 0.36, 0.91, length + 0.49), roof_color, yaw)
	_part(base, "block", Vector3(-width * 0.26, height + 0.95, -length * 0.23), Vector3(0.45, 0.82, 0.45), IVORY, yaw)
	_part(base, "block", Vector3(0.0, 0.66, length * 0.506), Vector3(0.69, 1.33, 0.16), WINDOW, yaw)
	for side in [-1.0, 1.0]:
		var offset := Vector3(side * width * 0.29, height * 0.62, length * 0.51)
		_part(base, "block", offset, Vector3(0.72, 0.82, 0.13), WINDOW, yaw)
		_part(base, "block", offset + Vector3(0.0, 0.0, 0.09), Vector3(0.41, 0.54, 0.06), LAMP, yaw, true)
		_part(base, "block", offset + Vector3(0.0, -0.44, 0.03), Vector3(0.89, 0.1, 0.25), BRONZE, yaw)


func _tower(base: Vector3, radius: float, height: float, lantern: bool) -> void:
	_prop("hex", base + Vector3(0.0, 0.39, 0.0), Vector3(radius * 2.75, 0.8, radius * 2.75), SHALE)
	_prop("round", base + Vector3(0.0, height * 0.45, 0.0), Vector3(radius * 1.93, height * 0.90, radius * 1.93), IVORY)
	for fraction in [0.28, 0.57, 0.81]:
		_prop("round", base + Vector3(0.0, height * fraction, 0.0), Vector3(radius * 2.00, 0.19, radius * 2.00), BRONZE)
	var top := base + Vector3(0.0, height * 0.93, 0.0)
	_prop("bracket", top - Vector3(0.0, 0.35, 0.0), Vector3(radius * 2.45, 0.75, radius * 2.45), SHALE,
		Vector3(0.0, 0.0, PI))
	_prop("round", top, Vector3(radius * 2.66, 0.41, radius * 2.66), BRONZE)
	_prop("round", top + Vector3(0.0, 0.7, 0.0), Vector3(radius * 1.69, 1.14, radius * 1.69), WINDOW)
	for index in 6:
		var angle := TAU * float(index) / 6.0
		var rail := Vector3(sin(angle), 0.0, cos(angle))
		var tint := LAMP if lantern else MINT
		_prop("block", top + rail * radius * 0.81 + Vector3(0.0, 0.7, 0.0), Vector3(0.4, 0.69, 0.2), tint,
			Vector3(0.0, angle, 0.0), true)
	_prop("spire", top + Vector3(0.0, 1.70, 0.0), Vector3(radius * 2.43, 1.26, radius * 2.43), ROOF)
	_prop("dome", top + Vector3(0.0, 2.4, 0.0), Vector3(0.21, 0.21, 0.21), LAMP, Vector3.ZERO, true)
	for index in 2:
		_prop("block", base + Vector3(0.0, height * (0.36 + index * 0.22), radius * 0.96),
			Vector3(0.53, 0.84, 0.11), WINDOW)


func _arch(base: Vector3, radius: float, height: float, yaw: float) -> void:
	for side in [-1.0, 1.0]:
		_part(base, "block", Vector3(side * radius, 0.27, 0.0), Vector3(1.60, 0.57, 1.75), SHALE, yaw)
		for tier in 4:
			var seam := height * (float(tier) + 0.5) / 4.0 + 0.47
			_part(base, "block", Vector3(side * radius, seam, 0.0), Vector3(1.18, height / 4.0 - 0.035, 1.4), IVORY, yaw)
		_part(base, "block", Vector3(side * radius, height + 0.52, 0.0), Vector3(1.47, 0.26, 1.63), BRONZE, yaw)
	for index in 11:
		var angle := PI * float(index) / 10.0
		var stone_position := base + Vector3(cos(angle) * radius, height + 0.62 + sin(angle) * radius, 0.0).rotated(Vector3.UP, yaw)
		_prop("block", stone_position, Vector3(0.82, maxf(0.84, radius * 0.34), 1.48),
			BRONZE if index == 5 else IVORY, Vector3(0.0, yaw, angle))


func _beacon(base: Vector3, height: float, tint: Color) -> void:
	_prop("hex", base + Vector3(0.0, height * 0.23, 0.0), Vector3(0.73, height * 0.46, 0.73), SHALE)
	_prop("hex", base + Vector3(0.0, height * 0.55, 0.0), Vector3(0.49, height * 0.26, 0.49), BRONZE)
	_prop("dome", base + Vector3(0.0, height * 0.83, 0.0), Vector3(0.34, height * 0.4, 0.34), tint, Vector3.ZERO, true)


func _grow_cypresses(center: Vector3, radius: Vector2, count: int) -> void:
	var begin := _rng.randf_range(0.0, TAU)
	for index in count:
		var angle := begin + TAU * float(index) / float(count)
		var r := _rng.randf_range(0.59, 0.81)
		var position_on_island := center + Vector3(cos(angle) * radius.x * r, -0.02, sin(angle) * radius.y * r)
		_tree(position_on_island, _rng.randf_range(2.4, 5.2), TREES[index % TREES.size()])


func _tree(base: Vector3, height: float, tint: Color) -> void:
	var bend := _rng.randf_range(-0.15, 0.15)
	_prop("hex", base + Vector3(0.0, height * 0.24, 0.0), Vector3(height * 0.067, height * 0.62, height * 0.067), BRONZE)
	_prop("dome", base + Vector3(bend, height * 0.63, 0.0), Vector3(height * 0.44, height * 0.78, height * 0.40), tint)
	_prop("cypress", base + Vector3(bend * 1.4, height * 0.88, 0.0), Vector3(height * 0.37, height * 0.72, height * 0.35),
		tint.lightened(0.11), Vector3(0.0, 0.63, bend))


func _make_waterfall(center: Vector3, radius: Vector2, depth: float) -> void:
	var source := center + Vector3(radius.x * 0.22, 0.05, radius.y * 0.95)
	var height := minf(depth + 17.0, source.y + 42.0)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous_a := Vector3.ZERO
	var previous_b := Vector3.ZERO
	for section in 11:
		var t := float(section) / 10.0
		var width := lerpf(1.05, 3.65, pow(t, 1.8))
		var offset := Vector3(t * t * 1.5, -height * t, t * 2.55)
		var left := offset - Vector3(width, 0.0, 0.0)
		var right := offset + Vector3(width, 0.0, 0.0)
		if section > 0:
			var previous_t := t - 0.1
			_water_vertex(surface, previous_a, Vector2(0.0, previous_t))
			_water_vertex(surface, left, Vector2(0.0, t))
			_water_vertex(surface, previous_b, Vector2(1.0, previous_t))
			_water_vertex(surface, previous_b, Vector2(1.0, previous_t))
			_water_vertex(surface, left, Vector2(0.0, t))
			_water_vertex(surface, right, Vector2(1.0, t))
		previous_a = left
		previous_b = right
	var falls := MeshInstance3D.new()
	falls.mesh = surface.commit()
	falls.material_override = _water_material
	falls.position = source
	falls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_geometry(falls)


func _water_vertex(surface: SurfaceTool, vertex: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(vertex)


func _part(base: Vector3, shape: String, offset: Vector3, size: Vector3, color: Color, yaw: float, lit := false) -> void:
	_prop(shape, base + offset.rotated(Vector3.UP, yaw), size, color, Vector3(0.0, yaw, 0.0), lit)


func _prop(shape: String, place: Vector3, size: Vector3, color: Color, euler := Vector3.ZERO, lit := false) -> void:
	var color_key := color.to_html(false) + ("_lit" if lit else "")
	var key := shape + color_key
	if not _materials.has(color_key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.86
		if lit:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[color_key] = material
	if not _batches.has(key):
		_batches[key] = {"shape": shape, "material": _materials[color_key], "lit": lit, "transforms": []}
	var instances: Array = _batches[key]["transforms"]
	instances.append(Transform3D(Basis.from_euler(euler).scaled_local(size), place))


func _commit_props() -> void:
	for key in _batches:
		var batch: Dictionary = _batches[key]
		var instances: Array = batch["transforms"]
		var multi_mesh := MultiMesh.new()
		multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
		multi_mesh.mesh = _models[batch["shape"]]
		multi_mesh.instance_count = instances.size()
		for index in instances.size():
			multi_mesh.set_instance_transform(index, instances[index])
		var props := MultiMeshInstance3D.new()
		props.multimesh = multi_mesh
		props.material_override = batch["material"]
		if batch["lit"]:
			props.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add_geometry(props)
	_batches.clear()


func _add_geometry(node: Node3D) -> void:
	var parent := _geometry_parent if _geometry_parent != null else self
	parent.add_child(node)
