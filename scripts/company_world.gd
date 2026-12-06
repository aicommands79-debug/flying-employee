extends "res://scripts/world.gd"
## Walkable ports, ruins and workshops of the courier company.

const NAVY := Color("#23384b")
const STONE := Color("#9a9290")
const PORCELAIN := Color("#ece0c8")
const VERDIGRIS := Color("#51958b")
const RUST := Color("#a66e5b")
const TANGERINE := Color("#eaa475")
const INK := Color("#181f30")
const COMPANY_TERRAIN := preload("res://assets/company_terrain.gdshader")
const COMPANY_CLOUDS := preload("res://assets/company_clouds.gdshader")
const CompanyActor := preload("res://scripts/company_actor.gd")
const FLIGHT_BOUNDS := Rect2(-410.0, -585.0, 860.0, 710.0)
const COLLIDER_CELL := 14.0

var _company_built := false
var _company_font: Font
var _company_collision: StaticBody3D
var _surface_material: ShaderMaterial
var _district_materials: Dictionary[bool, StandardMaterial3D] = {}
var _moving_materials: Dictionary[Color, StandardMaterial3D] = {}
var _height_frame := -1
var _height_cache: Dictionary[Vector2, float] = {}


func make_character(role: String) -> Node3D:
	var actor := CompanyActor.new()
	var alias: String = {"player": "pilot", "dispatch": "selin", "mechanic": "mert", "cargo": "narin"}.get(role, role)
	actor.configure(alias)
	return actor


func _pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	parent.add_child(pivot)
	return pivot


func _moving_piece(parent: Node3D, shape: String, at: Vector3, size: Vector3, color: Color, euler := Vector3.ZERO) -> void:
	if not _moving_materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.78
		_moving_materials[color] = material
	var piece := MeshInstance3D.new()
	piece.mesh = _models[shape]
	piece.material_override = _moving_materials[color]
	piece.transform = Transform3D(Basis.from_euler(euler).scaled_local(size), at)
	parent.add_child(piece)

const POIS := {
	"base": {"name": "Üs Hangarı", "position": Vector3(0, 7, 0), "land": true, "radius": 22.0},
	"liman": {"name": "Kıyı Limanı", "position": Vector3(-247, 10, -201), "land": true, "radius": 15.0},
	"gozlemevi": {"name": "Yelken Gözlemevi", "position": Vector3(173, 22, -340), "land": true, "radius": 15.0},
	"iskele": {"name": "Doğu İskelesi", "position": Vector3(333, 10, -74), "land": true, "radius": 15.0},
	"sinyal": {"name": "Sinyal Adası", "position": Vector3(-149, 12, -456), "land": true, "radius": 14.0},
	"ruzgar": {"name": "Rüzgâr Sırtı", "position": Vector3(73, 13, -227), "land": false, "radius": 24.0},
	"ruzgar_pisti": {"name": "Rüzgâr Pisti", "position": Vector3(28, 13, -246), "land": true, "radius": 14.0},
	"enkaz": {"name": "Enkaz Burnu", "position": Vector3(274, 6, -500), "land": true, "radius": 15.0}
}
const INTERIOR_SITES := {
	"hub_hangar": {"position": Vector3(31, 7, -16), "size": Vector2(30, 32), "title": "Kurye Atölyesi", "poi": "base"},
	"hub_ops": {"position": Vector3(-24, 7, -9), "size": Vector2(28, 30), "title": "Operasyon Binası", "poi": "base"},
	"liman": {"position": Vector3(-226, 10, -215), "size": Vector2(22, 24), "title": "Kargo Terminali", "poi": "liman"},
	"gozlemevi": {"position": Vector3(194, 22, -354), "size": Vector2(22, 24), "title": "Yelken Gözlemevi", "poi": "gozlemevi", "roof_height": 17.0},
	"iskele": {"position": Vector3(353, 10, -87), "size": Vector2(22, 24), "title": "İskele İstasyonu", "poi": "iskele"},
	"sinyal": {"position": Vector3(-129, 12, -468), "size": Vector2(22, 24), "title": "Sinyal İstasyonu", "poi": "sinyal"},
	"enkaz": {"position": Vector3(294, 6, -512), "size": Vector2(22, 24), "title": "Kurtarma Hangarı", "poi": "enkaz"},
	"ruzgar_pisti": {"position": Vector3(7, 13, -261), "size": Vector2(22, 24), "title": "Rüzgâr Rasathanesi", "poi": "ruzgar_pisti"}
}
const HUB_SPAWN := Vector3(0, 7, 16)
const HUB_CRAFT := Vector3(13, 7, 10)

var _land_surfaces: Array[Dictionary] = []
var _obstacle_cells: Dictionary[Vector2i, Array] = {}
var _landmarks: Array[Dictionary] = []
var _npcs: Array[Dictionary] = []
var _windmills: Array[Node3D] = []


func build(_layout: Array = []) -> void:
	if _company_built:
		return
	_company_built = true
	_rng.seed = 845491
	set_theme(2)
	_make_environment()
	_make_models()
	_make_company_atmosphere()
	_setup_atmosphere()
	_company_collision = StaticBody3D.new()
	_company_collision.name = "IslandCollision"
	add_child(_company_collision)
	var signage_font := SystemFont.new()
	signage_font.font_names = PackedStringArray(["Segoe UI", "Liberation Sans", "DejaVu Sans"])
	signage_font.font_weight = 700
	_company_font = signage_font

	_build_district("HangarIsland", _build_hub, "base")
	_build_district("CoastPort", _build_port, "liman")
	_build_district("ObservatoryRidge", _build_ridge, "gozlemevi")
	_build_district("EastPier", _build_pier, "iskele")
	_build_district("SignalIsland", _build_beacon, "sinyal")
	_build_district("WindArchipelago", _build_wind_pass, "ruzgar")
	_build_district("WindStation", _build_wind_station, "ruzgar_pisti")
	_build_district("WreckPoint", _build_wreck, "enkaz")
	_build_horizon()
	_build_landmarks()
	_commit_props()
	_add_crew("selin", "Selin", Vector3(-8.5, 7, 3), -2.62)
	_add_crew("mert", "Mert", Vector3(5.0, 7, 4.5), -1.67)
	_add_crew("narin", "Narin", Vector3(6, 7, -16), 2.65)


func _build_district(label: String, builder: Callable, poi: String) -> void:
	var district := Node3D.new()
	district.name = label
	add_child(district)
	_geometry_parent = district
	builder.call(_poi(poi))
	_commit_props()
	_geometry_parent = null


func _prop(shape: String, place: Vector3, size: Vector3, color: Color, euler := Vector3.ZERO, lit := false) -> void:
	var key := shape + ("_lit" if lit else "")
	if not _batches.has(key):
		_batches[key] = {"shape": shape, "lit": lit, "transforms": [], "colors": []}
	var batch: Dictionary = _batches[key]
	batch["transforms"].append(Transform3D(Basis.from_euler(euler).scaled_local(size), place))
	batch["colors"].append(color)


func _commit_props() -> void:
	for batch: Dictionary in _batches.values():
		var transforms: Array = batch["transforms"]
		var colors: Array = batch["colors"]
		var lit: bool = batch["lit"]
		if not _district_materials.has(lit):
			var material := StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			material.vertex_color_is_srgb = true
			material.roughness = 0.86
			if lit:
				material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_district_materials[lit] = material
		var multi_mesh := MultiMesh.new()
		multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
		multi_mesh.use_colors = true
		multi_mesh.mesh = _models[batch["shape"]]
		multi_mesh.instance_count = transforms.size()
		for index in transforms.size():
			multi_mesh.set_instance_transform(index, transforms[index])
			multi_mesh.set_instance_color(index, colors[index])
		var props := MultiMeshInstance3D.new()
		props.multimesh = multi_mesh
		props.material_override = _district_materials[lit]
		if lit:
			props.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add_geometry(props)
	_batches.clear()


func get_pois() -> Dictionary:
	return POIS.duplicate(true)


func get_interior_sites() -> Dictionary:
	return INTERIOR_SITES.duplicate(true)


func get_map_bounds() -> Rect2:
	return FLIGHT_BOUNDS


func get_landmark_interactions() -> Array[Dictionary]:
	return _landmarks


func get_hub_spawn() -> Vector3:
	return HUB_SPAWN


func get_hub_craft() -> Vector3:
	return HUB_CRAFT


func get_npcs() -> Array[Dictionary]:
	return _npcs


func ground_height(at: Vector3) -> float:
	var frame := Engine.get_process_frames()
	if frame != _height_frame:
		_height_frame = frame
		_height_cache.clear()
	var point := Vector2(at.x, at.z)
	if _height_cache.has(point):
		return _height_cache[point]
	var height := _height_at(point)
	if _height_cache.size() < 64:
		_height_cache[point] = height
	return height


func _height_at(point: Vector2) -> float:
	for surface in _land_surfaces:
		if (surface["bounds"] as Rect2).has_point(point) and Geometry2D.is_point_in_polygon(point, surface["outline"]):
			return surface["height"]
	return NAN


func blocks_walking(at: Vector3) -> bool:
	var cell := _obstacle_cell(Vector2(at.x, at.z))
	for obstacle in _obstacle_cells.get(cell, []):
		var center: Vector3 = obstacle["position"]
		var half_extents: Vector3 = obstacle["half"]
		var offset := at - center
		if offset.y + 0.23 > half_extents.y or offset.y + 1.52 < -half_extents.y:
			continue
		var local := offset.rotated(Vector3.UP, obstacle["inverse_yaw"])
		if absf(local.x) < half_extents.x + 0.21 and absf(local.z) < half_extents.z + 0.21:
			return true
	return false


func _make_company_atmosphere() -> void:
	var twilight := get_node("Twilight") as WorldEnvironment
	twilight.environment.fog_density = 0.00162
	twilight.environment.fog_light_color = Color("#617f9d")
	twilight.environment.ambient_light_color = Color("#b8cce8")
	twilight.environment.ambient_light_energy = 0.70
	twilight.environment.sky.sky_material.set_shader_parameter("moon_dir", Vector3(0.28, 0.235, -0.93))
	twilight.environment.sky.sky_material.set_shader_parameter("moon_size", 0.075)
	twilight.environment.sky.sky_material.set_shader_parameter("horizon", Color("#be8b86"))
	var sunlight := get_node("WarmKey") as DirectionalLight3D
	sunlight.rotation_degrees = Vector3(-37.0, -31.0, -11.0)
	sunlight.light_energy = 1.04
	sunlight.directional_shadow_max_distance = 145.0
	var fill := get_node("BlueFill") as DirectionalLight3D
	fill.light_energy = 0.55

	_surface_material = ShaderMaterial.new()
	_surface_material.shader = COMPANY_TERRAIN
	var cloud_material := ShaderMaterial.new()
	cloud_material.shader = COMPANY_CLOUDS
	cloud_material.set_shader_parameter("shade", Color("#37576d"))
	cloud_material.set_shader_parameter("sunlit", Color("#a4bec3"))
	cloud_material.set_shader_parameter("horizon", Color("#647e99"))
	cloud_material.set_shader_parameter("afterglow", Color("#b88176"))
	var plane := PlaneMesh.new()
	plane.size = Vector2(4400, 4400)
	var clouds := MeshInstance3D.new()
	clouds.name = "CloudSea"
	clouds.mesh = plane
	clouds.material_override = cloud_material
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.position = Vector3(0, -46.0, -280.0)
	add_child(clouds)
	_cloud_material = cloud_material
	_cloud_sea = clouds
	_company_clouds = true


func _process(delta: float) -> void:
	for index in _windmills.size():
		_windmills[index].rotate_z(delta * (0.76 + float(index % 3) * 0.19))
	for contact in _npcs:
		var actor := contact["node"] as CompanyActor
		actor.animate(delta, Vector3.ZERO, false)


func _poi(key: String) -> Vector3:
	return POIS[key]["position"]


func _add_crew(id: String, label: String, at: Vector3, yaw: float) -> void:
	var actor := CompanyActor.new()
	actor.configure(id)
	actor.name = label
	actor.position = at
	actor.rotation.y = yaw
	add_child(actor)
	_npcs.append({"id": id, "name": label, "position": at, "node": actor})


func _build_hub(center: Vector3) -> void:
	_island_floor(center, Vector2(61.0, 65.0), 78.0, Color("#607b70"))
	_surface_tile(center + Vector3(12.0, 0.009, -10.0), Vector2(12.7, 80), COAL)
	_surface_tile(center + Vector3(25, 0.013, 4.6), Vector2(37.1, 10.2), SHALE)
	_surface_tile(center + Vector3(-4.8, 0.016, 4.0), Vector2(15, 5.1), STONE)
	_surface_tile(center + Vector3(-3.6, 0.013, 12.0), Vector2(3.0, 13.5), STONE)
	_surface_tile(center + Vector3(-3.5, 0.012, -8.0), Vector2(3.5, 27), STONE)
	_surface_tile(center + Vector3(-23.0, 0.018, 8.85), Vector2(24.5, 5.7), STONE)
	_street(center + Vector3(-24, 0.014, 11.2), center + Vector3(-34, 0.014, 36), 4.8, SHALE)
	_street(center + Vector3(-36, 0.015, 36), center + Vector3(-7, 0.015, 46), 3.1, STONE)
	for index in 18:
		var z := -47.0 + index * 4.1
		_surface_tile(center + Vector3(13.0, 0.042, z), Vector2(0.16, 1.82), TANGERINE)
	for side in [-1.0, 1.0]:
		_surface_tile(center + Vector3(12 + side * 5.8, 0.031, -10.0), Vector2(0.13, 78.0), BRONZE)
		for index in 9:
			var marker := center + Vector3(12 + side * 6.3, 0.02, -46 + index * 8.7)
			_strip_lamp(marker, LAMP)
	for z in [-49.0, 27.0]:
		for index in 4:
			_surface_tile(center + Vector3(9.3 + index * 1.9, 0.045, z), Vector2(0.63, 1.8), IVORY)
	_pad_markings(HUB_CRAFT, 4.2, MINT)
	_settlement_house(center + Vector3(-42, 0, 15), Vector3(7.2, 3.8, 6), -0.15, TILE)
	_settlement_house(center + Vector3(-21, 0, 27), Vector3(6.1, 3.5, 6.2), 0.17, ROOF)
	_settlement_house(center + Vector3(39, 0, 17.5), Vector3(5.6, 3.3, 5.3), -0.17, TILE)
	_settlement_house(center + Vector3(33, 0, 27), Vector3(5.5, 3.6, 4.9), 0.12, ROOF)
	_warning_mast(center + Vector3(-4.4, 0, -34.0), 9.6, LAMP)
	_warning_mast(center + Vector3(19.8, 0, -44.0), 5.6, MINT)
	_sign_post(center + Vector3(-3.45, 0, 9), "ANA ÜS", PORCELAIN)
	_sign_post(center + Vector3(25.8, 0, 4.75), "ATÖLYE", LAMP)
	_crate_group(center + Vector3(36.6, 0.0, 3.8), 5, false)
	_crate_group(center + Vector3(-45, 0.0, 20), 5, false)
	_shrub_line(center, [Vector2(-49, -8), Vector2(-43, -20), Vector2(-42, 3), Vector2(-16, -34), Vector2(-37, 27), Vector2(47, -13), Vector2(47, 11), Vector2(-4, 43)])
	_grove(center + Vector3(-39, 0, 32), 15, Vector2(12, 8), Color("#547c6a"), 3.8)
	_grove(center + Vector3(30, 0, 41), 11, Vector2(10, 7), Color("#3f746f"), 4.3)
	_grove(center + Vector3(-28, 0, -41), 12, Vector2(12, 7), Color("#4a6d65"), 4.7)
	_make_waterfall(center - Vector3(0, 1.0, 0), Vector2(41.0, 66.0), 66.0)
	_rail(center + Vector3(-17.0, 0, -48.0), center + Vector3(0.0, 0, -54.0))
	_rail(center + Vector3(-49.0, 0, 23.0), center + Vector3(-36.8, 0, 40.8))
	_lookout(center + Vector3(-35, 0, 34.0), Color("#83988a"), 0.19)
	_omni(center + Vector3(-3.5, 2.6, 7), Color("#ffc78a"), 7.4, 1.05)
	_omni(center + Vector3(32, 2.5, 3.4), Color("#ffa85e"), 9.4, 0.95)


func _build_port(center: Vector3) -> void:
	_island_floor(center, Vector2(46.0, 43.0), 83.0, Color("#998779"))
	_surface_tile(center + Vector3(0, 0.012, 0), Vector2(18, 16), SHALE)
	_pad_markings(center, 6.7, LAMP)
	_street(center + Vector3(5.5, 0.014, 4), center + Vector3(25, 0.014, 4), 5.2, STONE)
	_street(center + Vector3(-37, 0.014, 9), center + Vector3(-8, 0.014, 9), 5.4, STONE)
	_street(center + Vector3(-26, 0.012, 12.5), center + Vector3(-14, 0.012, 31), 3.8, SHALE)
	_gantry(center + Vector3(-13.5, 0, -4.2))
	_gantry(center + Vector3(-28.0, 0, -10.5))
	_crate_group(center + Vector3(-16.9, 0, 3.6), 11, true)
	_crate_group(center + Vector3(-12, 0, -9.3), 7, true)
	_crate_group(center + Vector3(28, 0, 8.2), 7, true)
	var cottages := [Vector3(-30, 0, 14), Vector3(-20, 0, 19), Vector3(-12, 0, 26), Vector3(-25, 0, 25)]
	for index in cottages.size():
		_settlement_house(center + cottages[index], Vector3(6.5 - index * 0.39, 3.4, 5.4),
			0.14 + index * 0.07, TILE if index % 2 == 0 else ROOF)
	_market_canopy(center + Vector3(-9, 0, 16), 0.13, RUST)
	_market_canopy(center + Vector3(-4, 0, 25), 0.27, ROOF)
	_sign_post(center + Vector3(12.9, 0, 8.5), "KIYI LİMANI", PORCELAIN)
	_warning_mast(center + Vector3(26, 0, 14), 6.2, LAMP)
	_warning_mast(center + Vector3(-10, 0, -24), 6.4, MINT)
	_rail(center + Vector3(12, 0, 34), center + Vector3(23, 0, 25))
	_shrub_line(center, [Vector2(-20, -14), Vector2(3, -28), Vector2(32, -1), Vector2(17, 25)])
	_grove(center + Vector3(-21, 0, -27.5), 11, Vector2(13, 6), Color("#627961"), 4.8)
	_make_waterfall(center - Vector3(0, 1.0, 0), Vector2(38.0, 45.9), 71.0)
	var west := center + Vector3(-65, 0, 9)
	_island_floor(west, Vector2(14, 12), 44.0, Color("#877a73"))
	_bridge(center + Vector3(-40, 0, 9), west + Vector3(8, 0, 0), 4.2, STONE)
	_lookout(west + Vector3(-1, 0, 2), Color("#9f8d82"), -0.25)
	_warning_mast(west + Vector3(-5, 0, -4), 6.2, LAMP)


func _gantry(center: Vector3) -> void:
	for x in [-3.2, 3.2]:
		var leg := center + Vector3(x, 0, 0)
		_building_block(leg + Vector3(0, 3.4, 0), Vector3(0.45, 6.8, 0.47), RUST)
		_building_block(leg + Vector3(0, 0.4, 0), Vector3(1.05, 0.8, 0.8), STONE)
		_beam(leg + Vector3(0, 3.6, 0), leg + Vector3(-signf(x) * 1.6, 6.45, 0), 0.21, 0.24, BRONZE)
	_prop("block", center + Vector3(0, 6.66, 0), Vector3(8.3, 0.55, 0.8), RUST)
	_prop("block", center + Vector3(0, 7.01, 0), Vector3(8.5, 0.13, 0.65), BRONZE)
	_prop("round", center + Vector3(0.6, 4.65, 0), Vector3(0.085, 3.5, 0.085), INK)
	_prop("hex", center + Vector3(0.6, 2.75, 0), Vector3(0.6, 0.41, 0.6), BRONZE)
	_prop("block", center + Vector3(0.6, 1.92, 0), Vector3(2.0, 1.16, 1.38), ROOF)
	_prop("block", center + Vector3(0.6, 2.49, 0), Vector3(2.02, 0.11, 1.48), BRONZE)


func _build_ridge(center: Vector3) -> void:
	_island_floor(center, Vector2(47.0, 43.0), 91.0, Color("#72868d"))
	_surface_tile(center + Vector3(0, 0.014, 0), Vector2(18, 14), SHALE)
	_pad_markings(center, 5.8, MINT)
	_street(center + Vector3(4, 0.015, 4.2), center + Vector3(24, 0.015, 4.2), 4.7, STONE)
	_street(center + Vector3(-6, 0.017, 8), center + Vector3(-42, 0.017, 8), 3.8, SHALE)
	var dome := center + Vector3(-21, 0.08, -13)
	_observatory(dome, Vector2(13.5, 10.6))
	_box_collider(dome + Vector3(-1.35, 2.74, -1.06), Vector3(9, 5.6, 9))
	_sign_post(center + Vector3(12.9, 0, 7.7), "GÖZLEMEVİ", MINT)
	_make_cliff(center + Vector3(-31, 10.0, -26), Vector2(10.8, 11.5), 37)
	_tower(center + Vector3(-31, 10.0, -26), 1.6, 8.1, false)
	_make_cliff(center + Vector3(-29, 20.0, -34), Vector2(7.0, 7.2), 34)
	_warning_mast(center + Vector3(-13, 0, 12.5), 6.2, MINT)
	_rail(center + Vector3(-18, 0, 28), center + Vector3(-3, 0, 33))
	_rail(center + Vector3(12, 0, 31), center + Vector3(25, 0, 24))
	_shrub_line(center, [Vector2(-17, -23), Vector2(-28, 5), Vector2(36, -2), Vector2(20, 13), Vector2(12, 26)])
	_grove(center + Vector3(-17, 0, 25), 12, Vector2(13, 6), Color("#536f79"), 5.1)
	_make_waterfall(center - Vector3(0, 0.7, 0), Vector2(42.5, 46.4), 66.0)
	var watch := center + Vector3(-67, 0, 8)
	_island_floor(watch, Vector2(14, 12), 55.0, Color("#758c90"))
	_bridge(center + Vector3(-41, 0, 8), watch + Vector3(8, 0, 0), 3.6, STONE)
	_lookout(watch, Color("#a1aeb0"), 0.35)
	_signal_mast(watch + Vector3(-4.2, 0, -4.1))


func _build_pier(center: Vector3) -> void:
	_island_floor(center, Vector2(45, 40), 77.0, Color("#917c68"))
	_surface_tile(center + Vector3(0, 0.014, 0), Vector2(19, 15), RUST)
	_pad_markings(center, 6.4, LAMP)
	_street(center + Vector3(-7, 0.014, 5), center + Vector3(24, 0.014, 5), 4.8, STONE)
	_street(center + Vector3(-41, 0.015, 4), center + Vector3(-8, 0.015, 4), 4.9, RUST)
	_bridge(center + Vector3(-40, 0, 4), center + Vector3(-61, 0.0, 4), 5.2, STONE)
	_rect_deck(center + Vector3(-61, 0, 4), Vector2(13.1, 10.2), STONE)
	_warning_mast(center + Vector3(-65, 0, 4), 7.4, LAMP)
	_rail(center + Vector3(-66.7, 0, -0.8), center + Vector3(-66.7, 0, 8.8))
	_sign_post(center + Vector3(13, 0, 10), "DOĞU İSKELESİ", PORCELAIN)
	_crate_group(center + Vector3(25, 0, 11), 7, true)
	_crate_group(center + Vector3(-7, 0, -7), 4, false)
	_settlement_house(center + Vector3(-13, 0, 17.5), Vector3(6.8, 3.9, 5.3), 0.15, TILE)
	_settlement_house(center + Vector3(-24, 0, 16.0), Vector3(5.9, 3.5, 5.4), 0.23, ROOF)
	_settlement_house(center + Vector3(-32, 0, 12.0), Vector3(5.5, 3.2, 5.2), -0.2, TILE)
	_market_canopy(center + Vector3(-5, 0, 25), -0.37, ROOF)
	_gantry(center + Vector3(-31, 0, -9))
	_shrub_line(center, [Vector2(-22, -13), Vector2(-8, -29), Vector2(15, 24), Vector2(34, 7)])
	_grove(center + Vector3(24, 0, 24), 10, Vector2(10, 7), Color("#517b70"), 4.1)
	_lookout(center + Vector3(1, 0, 31), Color("#96826e"), 0.0)


func _build_beacon(center: Vector3) -> void:
	_island_floor(center, Vector2(44, 41), 87.0, Color("#797c96"))
	_surface_tile(center + Vector3(0, 0.014, 0), Vector2(16, 14), SHALE)
	_pad_markings(center, 5.7, MINT)
	_street(center + Vector3(5.1, 0.015, 5), center + Vector3(23, 0.015, 5), 4.8, STONE)
	_street(center + Vector3(-6, 0.016, 4), center + Vector3(-22, 0.016, 28), 4.7, SHALE)
	_ruins(center + Vector3(-16.4, 0.0, -11), Vector2(17.0, 12.0))
	_signal_mast(center + Vector3(-25, 0.0, -21))
	_sign_post(center + Vector3(12, 0, 9), "SİNYAL ADASI", MINT)
	for point in [Vector2(-15, 5), Vector2(-11, -5), Vector2(-8, -13), Vector2(14, 9), Vector2(-30, 10), Vector2(-22, 25)]:
		var column := center + Vector3(point.x, 0, point.y)
		var height := _rng.randf_range(1.65, 3.7)
		_prop("hex", column + Vector3(0, height / 2, 0), Vector3(1.10, height, 1.05), STONE)
		_prop("block", column + Vector3(0, height, 0), Vector3(1.21, 0.18, 1.07), BRONZE, Vector3(0, 0.09, 0))
		_box_collider(column + Vector3(0, height / 2, 0), Vector3(1.0, height, 1.0))
	_rail(center + Vector3(-3, 0, 36.6), center + Vector3(11, 0, 33.8))
	_shrub_line(center, [Vector2(-29, -5), Vector2(-21, 9), Vector2(33, 8), Vector2(23, 21)])
	_grove(center + Vector3(-20, 0, -30), 7, Vector2(9, 4.7), Color("#536783"), 4.1)
	_make_waterfall(center - Vector3(0, 1.0, 0), Vector2(30, 43.7), 72.0)
	var archive := center + Vector3(-20, 0, 59)
	_island_floor(archive, Vector2(12, 11), 54.0, Color("#796b81"))
	_bridge(center + Vector3(-20, 0, 30), archive + Vector3(0, 0, -5), 3.9, STONE)
	_arch(archive + Vector3(0, 0.05, -1.3), 2.6, 2.7, 0.19)
	_lookout(archive + Vector3(0, 0, 3.5), Color("#8e8094"), 0.0)


func _signal_mast(center: Vector3) -> void:
	_warning_mast(center, 9.5, MINT)
	var dish := center + Vector3(0.0, 6.1, 0.0)
	_prop("rim", dish, Vector3(4.4, 0.32, 4.4), IVORY, Vector3(PI * 0.35, 0, -0.21))
	_prop("round", dish, Vector3(3.6, 0.07, 3.6), STONE, Vector3(PI * 0.35, 0, -0.21))
	_prop("block", dish + Vector3(0.0, 0.3, 0.62), Vector3(0.09, 2.65, 0.12), BRONZE, Vector3(PI * 0.3, 0.0, 0.56))
	_prop("dome", dish + Vector3(0.15, 1.08, 1.19), Vector3(0.26, 0.41, 0.26), LAMP, Vector3.ZERO, true)


func _build_wind_pass(center: Vector3) -> void:
	var east := center + Vector3(65, -4.5, 17)
	var west := center + Vector3(-78, -11.0, -65)
	_make_cliff(east, Vector2(25, 28), 73.0)
	_make_cliff(west, Vector2(19, 22), 58.0)
	_windmill(east + Vector3(6, 0.22, -7), 1.72, 0.1)
	_windmill(east + Vector3(-9, 0.22, 7), 1.30, -0.15)
	_windmill(west + Vector3(5, 0.18, 6), 1.54, 0.26)
	_warning_mast(east + Vector3(-12, 0.2, 0.5), 4.1, MINT)
	_shrub_line(east, [Vector2(7, 16), Vector2(14, 9), Vector2(-7, -13)])
	_shrub_line(west, [Vector2(6, 8), Vector2(-12, 7), Vector2(-7, -6)])
	for stack in [Vector3(83, 10, -23), Vector3(53, 5, -38), Vector3(-89, 3, -45), Vector3(8, -30, -24)]:
		var point: Vector3 = center + stack
		_make_cliff(point, Vector2(_rng.randf_range(8, 16), _rng.randf_range(8, 15)), _rng.randf_range(34, 58))
		_tree(point + Vector3(0, 0.15, 0), 3.2, TREES[1])
	_make_waterfall(east, Vector2(25, 28.3), 56)


func _build_wind_station(pad: Vector3) -> void:
	var center := pad + Vector3(-10, 0, -6)
	_island_floor(center, Vector2(37, 36), 63.0, Color("#7b8e79"))
	_surface_tile(pad + Vector3(0, 0.012, 0), Vector2(15.0, 13.0), SHALE)
	_pad_markings(pad, 5.2, MINT)
	_street(pad + Vector3(-4, 0.016, 3.4), center + Vector3(-10, 0.016, 11), 4.4, STONE)
	_street(center + Vector3(-12, 0.014, 11), center + Vector3(-24, 0.014, 17), 3.6, SHALE)
	_windmill(center + Vector3(22, 0.03, -16), 1.45, 0.4)
	_windmill(center + Vector3(7, 0.03, 23), 1.21, 0.18)
	_box_collider(center + Vector3(22, 2.3, -16), Vector3(4.4, 4.6, 4.4))
	_box_collider(center + Vector3(7, 2.3, 23), Vector3(3.7, 4.6, 3.7))
	_lookout(center + Vector3(-24, 0, 16), Color("#80978a"), -0.23)
	_sign_post(pad + Vector3(-8, 0, 8.5), "RÜZGÂR PİSTİ", MINT)
	_grove(center + Vector3(14.0, 0, -22), 9, Vector2(6.5, 4.2), Color("#568473"), 3.7)
	_shrub_line(center, [Vector2(23, -4), Vector2(-21, 11), Vector2(13, 25), Vector2(-27, -3)])


func _windmill(center: Vector3, size: float, yaw: float) -> void:
	_prop("bracket", center + Vector3(0, 2.5, 0) * size, Vector3(3.2, 5.1, 3.2) * size, PORCELAIN)
	_prop("spire", center + Vector3(0, 5.55, 0) * size, Vector3(3.5, 1.6, 3.5) * size, TILE)
	_prop("round", center + Vector3(0, 0.32, 0) * size, Vector3(3.35, 0.59, 3.35) * size, STONE)
	_prop("block", center + Vector3(0, 0.72, 1.37) * size, Vector3(0.62, 1.38, 0.13) * size, NAVY)
	_prop("block", center + Vector3(0, 2.41, 1.14) * size, Vector3(0.62, 0.54, 0.13) * size, BRONZE)
	_prop("block", center + Vector3(0, 2.41, 1.22) * size, Vector3(0.43, 0.38, 0.065) * size, LAMP, Vector3.ZERO, true)
	var rotor_yaw := _pivot(self, "RotorSupport", center + Vector3(0, 3.56, 1.56) * size)
	rotor_yaw.rotation.y = yaw
	var rotor := _pivot(rotor_yaw, "Sails", Vector3.ZERO)
	_windmills.append(rotor)
	_moving_piece(rotor, "dome", Vector3.ZERO, Vector3(0.31, 0.31, 0.31) * size, BRONZE)
	for index in 4:
		var blade := _pivot(rotor, "Sail%d" % index, Vector3.ZERO)
		blade.rotation.z = TAU * float(index) / 4.0
		_moving_piece(blade, "block", Vector3(0.0, 1.61, 0.0) * size, Vector3(0.089, 3.34, 0.11) * size, BRONZE)
		_moving_piece(blade, "block", Vector3(0.25, 2.24, 0.014) * size, Vector3(0.52, 1.82, 0.055) * size, PORCELAIN, Vector3(0.03, 0.05, 0.09))
		_moving_piece(blade, "block", Vector3(0.25, 2.89, 0.021) * size, Vector3(0.51, 0.18, 0.074) * size, RUST, Vector3(0.03, 0.05, 0.09))


func _build_wreck(center: Vector3) -> void:
	_island_floor(center, Vector2(45, 42), 83, Color("#896e77"))
	_surface_tile(center + Vector3(0.0, 0.014, 0.0), Vector2(17, 13.6), COAL)
	_pad_markings(center, 6.1, TANGERINE)
	_street(center + Vector3(4.6, 0.015, 5.3), center + Vector3(24, 0.015, 5.3), 4.8, STONE)
	_street(center + Vector3(-5.8, 0.012, 4.5), center + Vector3(-30, 0.012, 19), 4.8, SHALE)
	var wreck := center + Vector3(-20.0, 0.54, 9.2)
	_prop("dome", wreck, Vector3(3.9, 2.34, 8.3), NAVY, Vector3(0.33, -0.55, 0.08))
	_prop("dome", wreck + Vector3(0.66, 0.93, -0.92), Vector3(2.5, 1.12, 4.3), ROOF, Vector3(0.27, -0.55, 0.08))
	_prop("block", wreck + Vector3(-2.5, 0.22, -0.62), Vector3(6.1, 0.34, 1.51), STONE, Vector3(0.02, -0.3, 0.19))
	_prop("block", wreck + Vector3(-4.82, -0.21, -1.43), Vector3(1.27, 0.14, 1.46), RUST, Vector3(0.03, -0.3, 0.13))
	_prop("block", wreck + Vector3(4.6, 0.4, 0.7), Vector3(3.9, 0.23, 1.4), ROOF, Vector3(0.23, 0.36, 0.45))
	_prop("hex", wreck + Vector3(-0.9, 0.38, 2.3), Vector3(1.31, 1.42, 1.31), STONE, Vector3(PI * 0.5, -0.48, 0.16))
	_prop("hex", wreck + Vector3(-0.7, 0.47, 2.77), Vector3(0.73, 0.37, 0.73), LAMP, Vector3(PI * 0.5, -0.48, 0.16), true)
	_box_collider(wreck + Vector3(0.0, 0.55, 0.0), Vector3(3.8, 2.1, 7.3), -0.55)
	_sign_post(center + Vector3(-13.7, 0, 15.6), "AY KIRIĞI", TANGERINE)
	_warning_mast(center + Vector3(-29, 0, 14.8), 6.5, TANGERINE)
	_crate_group(center + Vector3(-25.3, 0, 19.5), 10, true)
	_market_canopy(center + Vector3(-23.8, 0, 18), 0.23, RUST)
	_shrub_line(center, [Vector2(-33, -9), Vector2(-24, -18), Vector2(27, 14), Vector2(25, 24)])
	_grove(center + Vector3(-18, 0, -27), 10, Vector2(13, 6), Color("#695f74"), 4.1)
	_make_cliff(center + Vector3(39, -1.4, -18), Vector2(9.5, 15.4), 54.0)
	_make_cliff(center + Vector3(45.5, 9.7, -25.2), Vector2(6.0, 7.6), 43.0)
	_make_cliff(center + Vector3(-45, 4.1, 8.9), Vector2(11.5, 9.6), 58.0)
	_lookout(center + Vector3(-7, 0, 32.7), Color("#967f87"), 0.15)


func _build_horizon() -> void:
	var stacks := [
		[Vector3(-78, 9, -65), Vector2(22, 24), 62.0],
		[Vector3(85, 19, -81), Vector2(24, 22), 70.0],
		[Vector3(-134, 5, -214), Vector2(20, 17), 49.0],
		[Vector3(235, 23, -235), Vector2(30, 24), 69.0],
		[Vector3(318, 15, -158), Vector2(31, 30), 74.0],
		[Vector3(-244, 9, -301), Vector2(32, 34), 70.0],
		[Vector3(-24, 26, -451), Vector2(23, 19), 65.0],
		[Vector3(95, 14, -451), Vector2(22, 18), 62.0]
	]
	for index in stacks.size():
		var center: Vector3 = stacks[index][0]
		if index >= 2:
			center *= Vector3(1.28, 1.0, 1.29)
		var radius: Vector2 = stacks[index][1]
		_make_cliff(center, radius, stacks[index][2], true)
		var high := center + Vector3(-7.5, 9.2 + index % 3 * 5.0, -10)
		_make_cliff(high, Vector2(8.3, 8.3), 26.0, true)
		if index < 2:
			if index == 0:
				_village(center, radius)
			else:
				_ruins(center, radius)
			_grow_cypresses(center, radius, 7)
			_make_waterfall(center, radius, 44.0)
	for index in 20:
		var angle := TAU * float(index) / 20.0
		var distance := _rng.randf_range(500.0, 780.0)
		var point := Vector3(sin(angle) * distance, _rng.randf_range(-1.0, 31.0), cos(angle) * distance - 215.0)
		_make_cliff(point, Vector2(_rng.randf_range(33.0, 71.0), _rng.randf_range(30.0, 58.0)),
			_rng.randf_range(68.0, 110.0), true)


func _build_landmarks() -> void:
	_landmark("us_programi", "Uçuş panosu",
		"Pist ışıkları sabit. Kıyı Limanı ve Doğu İskelesi açık. Rüzgâr Sırtı'nda alçak bulut bekleniyor.",
		Vector3(-3.45, 7, 7), "terminal")
	_landmark("us_seyir", "Hangar seyir terası",
		"Bu terastan batı kulelerini, rıhtıma giden hava yolunu ve son ışığa kalan çamları izleyebilirsin.",
		Vector3(-35, 7, 35.2), "bench")
	_landmark("liman_defteri", "Kıyı feneri defteri",
		"Vinçler gece son yükü bekliyor. Fener ışığı köprüden gelen yolculara iniş yönünü gösteriyor.",
		_poi("liman") + Vector3(-66, 0, 11), "log")
	_landmark("gozlemevi_seyir", "Rasat terası",
		"Yelken Gözlemevi alacakaranlıkta doğu akıntısını ölçer. Açık havada üç rüzgâr adası buradan görülür.",
		_poi("gozlemevi") + Vector3(-67, 0, 9), "view")
	_landmark("iskele_iskandil", "İskele seyir bankı",
		"Bakır lambaları takip eden pilot, rüzgâr yan taraftan esse bile platformun ön kenarını görebilir.",
		_poi("iskele") + Vector3(-63, 0, 4), "bench")
	_landmark("sinyal_tasi", "Eski işaret taşı",
		"Taşta üç çentik var. Ada bekçileri acil durumlarda aynı işareti telsizde üç kısa çağrıyla tekrarlardı.",
		_poi("sinyal") + Vector3(-20, 0, 62.3), "log")
	_landmark("ruzgar_gostergesi", "Rüzgâr ölçümü",
		"Yel değirmenleri güneydoğudan esen akıntıya dönük. Pistin karşısındaki hava koridoru açık.",
		_poi("ruzgar_pisti") + Vector3(-21, 0, 7), "terminal")
	_landmark("enkaz_nobeti", "Burun seyir noktası",
		"Uçak kalıntısı burada kalıyor. Onarılan istasyonun çağrısı karşı adadan duyulmaya başladı.",
		_poi("enkaz") + Vector3(-7, 0, 32.7), "view")


func _landmark(id: String, title: String, body: String, at: Vector3, kind: String) -> void:
	_landmarks.append({"id": id, "title": title, "body": body, "position": at, "kind": kind})
	if kind != "terminal" and kind != "log":
		return
	var case_at := at + Vector3(0.0, 0.0, -0.85)
	_prop("hex", case_at + Vector3(0, 0.14, 0), Vector3(0.73, 0.28, 0.73), STONE)
	_prop("block", case_at + Vector3(0, 0.51, 0), Vector3(0.19, 0.85, 0.19), NAVY)
	_prop("block", case_at + Vector3(0, 1.0, 0), Vector3(0.69, 0.25, 0.44), BRONZE, Vector3(0.27, 0, 0))
	_prop("block", case_at + Vector3(0, 1.10, 0.036), Vector3(0.49, 0.055, 0.27),
		MINT if kind == "terminal" else LAMP, Vector3(0.27, 0, 0), true)


func _street(first: Vector3, last: Vector3, width: float, tint: Color) -> void:
	var offset := last - first
	var length := offset.length()
	var angle := atan2(-offset.z, offset.x)
	var side := Vector3(0, 0, 1).rotated(Vector3.UP, angle)
	var at := first.lerp(last, 0.5) - Vector3(0, 0.017, 0)
	_prop("block", at, Vector3(length, 0.035, width), tint, Vector3(0, angle, 0))
	for direction in [-1.0, 1.0]:
		_prop("block", at + side * direction * (width * 0.5 - 0.12) + Vector3.UP * 0.033,
			Vector3(length, 0.032, 0.22), PORCELAIN.darkened(0.16), Vector3(0, angle, 0))
	var seams := floori(length / 2.1)
	for index in range(1, seams):
		_prop("block", first.lerp(last, float(index) / float(seams)) + Vector3.UP * 0.004,
			Vector3(0.032, 0.026, width - 0.44), tint.darkened(0.23), Vector3(0, angle, 0))


func _bridge(first: Vector3, last: Vector3, width: float, tint: Color) -> void:
	var axis := last - first
	var span := axis.length()
	var angle := atan2(-axis.z, axis.x)
	var side := Vector3(0, 0, 1).rotated(Vector3.UP, angle)
	var deck := first.lerp(last, 0.5) - Vector3.UP * 0.24
	_building_block_rotated(deck, Vector3(span, 0.48, width), tint, angle)
	var half := side * width * 0.5
	var corners := [first - half, last - half, last + half, first + half]
	var outline := PackedVector2Array()
	for point: Vector3 in corners:
		outline.append(Vector2(point.x, point.z))
	_register_surface(outline, first.y)
	for direction in [-1.0, 1.0]:
		var edge: Vector3 = side * direction * (width / 2.0 - 0.16)
		_rail(first + edge, last + edge)
		for index in 3:
			var column := first.lerp(last, (0.5 + index) / 3.0) + edge - Vector3(0, 3.6, 0)
			_prop("round", column, Vector3(0.30, 7.2, 0.30), NAVY)
	var boards := floori(span / 0.72)
	for index in range(1, boards):
		_prop("block", first.lerp(last, float(index) / float(boards)) + Vector3.UP * 0.009,
			Vector3(0.031, 0.025, width - 0.29), tint.darkened(0.23), Vector3(0, angle, 0))


func _settlement_house(at: Vector3, size: Vector3, yaw: float, roof_color: Color) -> void:
	_house(at - Vector3.UP * 0.08, size, yaw, roof_color)
	_box_collider(at + Vector3.UP * size.y * 0.42, size, yaw)


func _market_canopy(at: Vector3, yaw: float, awning: Color) -> void:
	for x in [-2.29, 2.29]:
		for z in [-1.45, 1.45]:
			_part(at, "block", Vector3(x, 1.27, z), Vector3(0.15, 2.57, 0.15), BRONZE, yaw)
	_part(at, "roof", Vector3(0, 2.80, 0), Vector3(5.2, 0.76, 3.42), awning, yaw)
	_part(at, "block", Vector3(0, 2.50, 1.72), Vector3(5.15, 0.083, 0.11), TANGERINE, yaw)
	_part(at, "block", Vector3(0, 0.62, -0.42), Vector3(3.34, 0.85, 0.86), NAVY, yaw)
	_part(at, "block", Vector3(0, 1.10, -0.42), Vector3(3.52, 0.13, 0.98), BRONZE, yaw)


func _sign_post(at: Vector3, text: String, tint: Color) -> void:
	_prop("round", at + Vector3(0, 0.73, 0), Vector3(0.14, 1.47, 0.14), BRONZE)
	_prop("block", at + Vector3(0, 1.42, 0), Vector3(2.95, 0.55, 0.13), NAVY)
	_prop("block", at + Vector3(0, 1.12, 0.077), Vector3(2.95, 0.065, 0.065), tint, Vector3.ZERO, true)
	_world_label(text, at + Vector3(0, 1.44, 0.084), 0.0067, tint)


func _lookout(at: Vector3, color: Color, yaw: float) -> void:
	_prop("hex", at + Vector3(0, 0.022, 0), Vector3(10.1, 0.095, 8.3), color, Vector3(0, yaw, 0))
	_prop("rim", at + Vector3(0, 0.102, 0), Vector3(6.8, 0.52, 6.8), BRONZE)
	for side in [-1.0, 1.0]:
		var seat := Vector3(side * 2.7, 0.0, 1.76)
		_part(at, "block", seat + Vector3(0, 0.39, 0), Vector3(1.68, 0.13, 0.52), BRONZE, yaw)
		_part(at, "block", seat + Vector3(0, 0.58, -0.26), Vector3(1.68, 0.36, 0.11), RUST, yaw)
		for edge in [-1.0, 1.0]:
			_part(at, "block", seat + Vector3(edge * 0.60, 0.18, 0), Vector3(0.112, 0.36, 0.37), NAVY, yaw)


func _grove(center: Vector3, count: int, area: Vector2, color: Color, average_height: float) -> void:
	for index in count:
		var angle := _rng.randf_range(0.0, TAU)
		var reach := sqrt(_rng.randf())
		var spot := center + Vector3(cos(angle) * reach * area.x, 0, sin(angle) * reach * area.y)
		if not is_finite(ground_height(spot)) or blocks_walking(spot):
			continue
		var tree_color := color.lightened(0.08) if index % 2 == 0 else color
		var height := average_height * _rng.randf_range(0.62, 1.21)
		if index % 3 == 0:
			_prop("hex", spot + Vector3(0, height * 0.36, 0), Vector3(0.24, height * 0.73, 0.24), BRONZE)
			_prop("dome", spot + Vector3(0.31, height * 0.76, 0), Vector3(height * 0.76, height * 0.50, height * 0.66), tree_color)
			_prop("dome", spot + Vector3(-0.41, height * 0.66, -0.16), Vector3(height * 0.63, height * 0.48, height * 0.56), tree_color.darkened(0.08))
		else:
			_tree(spot, height, tree_color)
		if index % 2 == 0:
			_prop("dome", spot + Vector3(0.84, 0.08, -0.69), Vector3(0.92, 0.36, 0.70), tree_color.darkened(0.09))


func _island_floor(center: Vector3, radius: Vector2, depth: float, color: Color) -> void:
	_cliff_tint = color
	_make_cliff(center - Vector3(0, 1.3, 0), radius * 1.08, depth)
	_cliff_tint = Color.TRANSPARENT
	var perimeter := PackedVector3Array()
	var lower_perimeter := PackedVector3Array()
	var outline := PackedVector2Array()
	var faces := PackedVector3Array()
	var rows := 38
	var phase := _rng.randf_range(0.0, TAU)
	for index in rows:
		var angle := float(index) * TAU / float(rows)
		var irregularity := 1.0 + sin(angle * 3.0 + phase) * 0.061 + cos(angle * 7.0 - phase) * 0.023
		var edge := Vector3(cos(angle) * radius.x * irregularity, 0.0, sin(angle) * radius.y * irregularity)
		perimeter.append(edge)
		lower_perimeter.append(edge * 1.02 - Vector3(0, _rng.randf_range(1.15, 2.5), 0))
		outline.append(Vector2(center.x + edge.x, center.z + edge.z))
	_register_surface(outline, center.y)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in rows:
		var first := perimeter[index]
		var second := perimeter[(index + 1) % rows]
		var nearer_first := first * 0.71
		var nearer_second := second * 0.71
		_triangle(mesh, nearer_first, nearer_second, Vector3.ZERO, color.lightened(_rng.randf_range(0.0, 0.028)))
		_triangle(mesh, first, second, nearer_first, color.darkened(_rng.randf_range(0.012, 0.08)))
		_triangle(mesh, nearer_first, second, nearer_second, color.darkened(_rng.randf_range(0.02, 0.06)))
		var lower_first := lower_perimeter[index]
		var lower_second := lower_perimeter[(index + 1) % rows]
		_triangle(mesh, first, lower_first, second, color.darkened(0.29))
		_triangle(mesh, second, lower_first, lower_second, color.darkened(0.36))
		faces.append_array(PackedVector3Array([center + first, center + second, center]))
	var platform := MeshInstance3D.new()
	platform.position = center
	platform.mesh = mesh.commit()
	platform.material_override = _surface_material
	_add_geometry(platform)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	_company_collision.add_child(collision)


func _rect_deck(center: Vector3, size: Vector2, color: Color) -> void:
	_prop("block", center - Vector3(0, 0.25, 0), Vector3(size.x, 0.5, size.y), color)
	_box_collider(center - Vector3(0, 0.21, 0), Vector3(size.x, 0.42, size.y))
	var half := size * 0.5
	var xz := Vector2(center.x, center.z)
	var outline := PackedVector2Array([
		xz + Vector2(-half.x, -half.y), xz + Vector2(half.x, -half.y),
		xz + Vector2(half.x, half.y), xz + Vector2(-half.x, half.y)
	])
	_register_surface(outline, center.y)


func _register_surface(outline: PackedVector2Array, top_y: float) -> void:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for edge in outline:
		bounds = bounds.expand(edge)
	_land_surfaces.append({"outline": outline, "height": top_y, "bounds": bounds.grow(0.02)})
	_height_cache.clear()


func _surface_tile(at: Vector3, size: Vector2, color: Color) -> void:
	_prop("block", at - Vector3(0, 0.028, 0), Vector3(size.x, 0.055, size.y), color)


func _pad_markings(center: Vector3, radius: float, tint: Color) -> void:
	_prop("rim", center + Vector3(0, 0.043, 0), Vector3(radius * 2.0, 0.85, radius * 2.0), tint, Vector3.ZERO, true)
	_prop("rim", center + Vector3(0, 0.047, 0), Vector3(radius * 1.68, 0.65, radius * 1.68), BRONZE)
	for side in [-1.0, 1.0]:
		_surface_tile(center + Vector3(side * 1.39, 0.041, 0), Vector2(0.17, 2.65), IVORY)
		_surface_tile(center + Vector3(0, 0.041, side * 1.1), Vector2(2.4, 0.12), IVORY)
		for direction in [-1.0, 1.0]:
			_strip_lamp(center + Vector3(side * (radius + 0.6), 0, direction * radius * 0.64), tint)


func _strip_lamp(at: Vector3, tint: Color) -> void:
	_prop("block", at + Vector3(0, 0.085, 0), Vector3(0.45, 0.16, 0.38), COAL)
	_prop("block", at + Vector3(0, 0.173, 0), Vector3(0.31, 0.09, 0.27), tint, Vector3.ZERO, true)


func _beam(first: Vector3, second: Vector3, thickness: float, depth: float, color: Color) -> void:
	var separation := second - first
	var angle := atan2(separation.y, separation.x)
	_prop("block", first.lerp(second, 0.5), Vector3(separation.length() + thickness * 0.25, thickness, depth), color,
		Vector3(0.0, 0.0, angle))


func _rail(first: Vector3, second: Vector3) -> void:
	var difference := second - first
	var spans := maxi(2, roundi(difference.length() / 2.4))
	var angle := atan2(-difference.z, difference.x)
	for index in spans + 1:
		var post := first.lerp(second, float(index) / float(spans))
		_prop("round", post + Vector3(0, 0.54, 0), Vector3(0.14, 1.08, 0.14), COAL)
		_prop("dome", post + Vector3(0, 1.11, 0), Vector3(0.17, 0.14, 0.17), BRONZE)
	for height in [0.36, 0.93]:
		_prop("block", first.lerp(second, 0.5) + Vector3(0, height, 0), Vector3(difference.length(), 0.06, 0.09), BRONZE,
			Vector3(0, angle, 0))
	_box_collider(first.lerp(second, 0.5) + Vector3(0, 0.5, 0), Vector3(difference.length(), 1.0, 0.13), angle)


func _warning_mast(at: Vector3, height: float, tint: Color) -> void:
	_prop("hex", at + Vector3(0, 0.24, 0), Vector3(0.92, 0.49, 0.92), STONE)
	_prop("round", at + Vector3(0, height * 0.48, 0), Vector3(0.24, height * 0.96, 0.24), NAVY)
	_prop("round", at + Vector3(0, height * 0.82, 0), Vector3(0.37, 0.11, 0.37), BRONZE)
	_prop("round", at + Vector3(0, height * 0.53, 0), Vector3(0.29, 0.12, 0.29), BRONZE)
	_prop("dome", at + Vector3(0, height, 0), Vector3(0.46, 0.54, 0.46), tint, Vector3.ZERO, true)
	_prop("hex", at + Vector3(0, height + 0.23, 0), Vector3(0.51, 0.12, 0.51), NAVY)


func _world_label(text: String, at: Vector3, pixel: float, tint: Color) -> void:
	var sign_3d := Label3D.new()
	sign_3d.text = text
	sign_3d.position = at
	sign_3d.font = _company_font
	sign_3d.font_size = 58
	sign_3d.pixel_size = pixel
	sign_3d.modulate = tint
	sign_3d.outline_size = 0
	sign_3d.shaded = false
	add_child(sign_3d)


func _omni(at: Vector3, tint: Color, radius: float, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.5
	add_child(lamp)


func _crate_group(origin: Vector3, count: int, freight: bool) -> void:
	for index in count:
		var row := floori(float(index) / 4.0)
		var column := index % 4
		var location := origin + Vector3(column * 1.47, 0, row * 1.56)
		var size := Vector3(_rng.randf_range(0.76, 1.23), _rng.randf_range(0.65, 1.18), _rng.randf_range(0.76, 1.21))
		var yaw := _rng.randf_range(-0.13, 0.13)
		var tint := [RUST, STONE, ROOF][index % 3] as Color
		_prop("block", location + Vector3(0, size.y * 0.5, 0), size, tint, Vector3(0, yaw, 0))
		for side in [-1.0, 1.0]:
			var strip := location + Vector3(side * size.x * 0.31, size.y * 0.51, size.z * 0.51).rotated(Vector3.UP, yaw)
			_prop("block", strip, Vector3(0.07, size.y * 0.87, 0.042), BRONZE, Vector3(0, yaw, 0))
		if freight:
			_box_collider(location + Vector3(0, size.y * 0.5, 0), size, yaw)
		if index % 5 == 1:
			_prop("block", location + Vector3(0.02, size.y + size.y * 0.26, 0), size * 0.56, NAVY, Vector3(0, -0.12, 0))


func _shrub_line(center: Vector3, positions: Array) -> void:
	for index in positions.size():
		var location: Vector2 = positions[index]
		var at := center + Vector3(location.x, -0.03, location.y)
		_tree(at, _rng.randf_range(2.85, 5.6), TREES[index % TREES.size()])
		for plant in 3:
			var offset := Vector3(_rng.randf_range(-0.8, 0.8), 0.11, _rng.randf_range(-0.72, 0.72))
			_prop("dome", at + offset, Vector3(0.48, _rng.randf_range(0.27, 0.46), 0.53), VERDIGRIS)


func _building_block(at: Vector3, size: Vector3, color: Color) -> void:
	_prop("block", at, size, color)
	_box_collider(at, size)


func _building_block_rotated(at: Vector3, size: Vector3, color: Color, yaw: float) -> void:
	_prop("block", at, size, color, Vector3(0, yaw, 0))
	_box_collider(at, size, yaw)


func _box_collider(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var half := size * 0.5
	var extent := Vector2(absf(cos(yaw)) * half.x + absf(sin(yaw)) * half.z,
		absf(sin(yaw)) * half.x + absf(cos(yaw)) * half.z) + Vector2(0.32, 0.32)
	var center := Vector2(at.x, at.z)
	var first_cell := _obstacle_cell(center - extent)
	var last_cell := _obstacle_cell(center + extent)
	var obstacle := {"position": at, "half": half, "inverse_yaw": -yaw}
	for x in range(first_cell.x, last_cell.x + 1):
		for z in range(first_cell.y, last_cell.y + 1):
			var cell := Vector2i(x, z)
			if not _obstacle_cells.has(cell):
				_obstacle_cells[cell] = []
			_obstacle_cells[cell].append(obstacle)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	collision.rotation.y = yaw
	_company_collision.add_child(collision)


func _obstacle_cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / COLLIDER_CELL), floori(point.y / COLLIDER_CELL))
