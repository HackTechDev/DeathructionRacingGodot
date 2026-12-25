extends "res://tests/test_case.gd"
## Décors : modèles détaillés complets, assez légers, et remplacés par les simples au loin.

## Triangles d'un modèle répété des centaines de fois, puis d'une construction.
const MAX_REPEATED: int = 700
const MAX_BUILT: int = 2500


func test_detailed_models_stay_light() -> void:
	for mesh: ArrayMesh in [SceneryNature.conifer(), SceneryNature.leafy_tree(),
			SceneryNature.cactus(), SceneryNature.rock(), SceneryNature.tuft(),
			SceneryNature.bush(), SceneryWorks.spectator(), CoastPlants.palm(true),
			CoastPlants.umbrella_pine(true), CoastPlants.cypress(true), CoastPlants.olive_tree(true),
			CoastPlants.lavender(true), CoastPlants.agave(true)] as Array[ArrayMesh]:
		_check_model(mesh, MAX_REPEATED)
	for mesh: ArrayMesh in [SceneryNature.mesa(), SceneryWorks.grandstand(),
			SceneryWorks.garage(13.4), SceneryWorks.billboard(), SceneryWorks.floodlight(),
			SceneryWorks.rooftop()] as Array[ArrayMesh]:
		_check_model(mesh, MAX_BUILT)
	# Sur une île en pente, les fondations descendent sous le sol.
	for mesh: ArrayMesh in [CoastVillage.house(0, true), CoastVillage.house(1, true),
			CoastVillage.house(2, true), CoastVillage.church(true), CoastVillage.windmill(),
			CoastVillage.lighthouse(), CoastVillage.sailboat(), CoastVillage.pier(36.0)] as Array[ArrayMesh]:
		_check_model(mesh, MAX_BUILT, 5.0)
	for style: int in CityBuildings.HOTEL_SIZES.size():
		_check_model(CityBuildings.hotel(style, true), MAX_BUILT)
	for style: int in CityBuildings.TOWER_SIZES.size():
		_check_model(CityBuildings.tower(style, true), MAX_REPEATED)
	for mesh: ArrayMesh in [CityBuildings.condo(true), CityBuildings.villa(), CityProps.street(),
			CityProps.yacht(), CityProps.speedboat(), CityProps.lifeguard_hut()] as Array[ArrayMesh]:
		_check_model(mesh, MAX_BUILT)
	for mesh: ArrayMesh in [CityProps.walker(), CityProps.parked_car()] as Array[ArrayMesh]:
		_check_model(mesh, MAX_REPEATED)


## `depth` : enfoncement admis sous le sol (m).
func _check_model(mesh: ArrayMesh, limit: int, depth: float = 1.0) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	@warning_ignore("integer_division")
	var count: int = points.size() / 3
	check(count > 20 and count <= limit, "modèle de %d triangles" % count)
	check(points.find(Vector3.INF) < 0 and mesh.get_aabb().position.y > -depth, "modèle sous le sol")


## Le modèle simple prend le relais là où s'arrête le modèle détaillé.
func test_simple_model_takes_over() -> void:
	var quality: Settings.Quality = Settings.quality
	var places: Array[Transform3D] = [Transform3D.IDENTITY]
	var near: SceneryBatch = SceneryBatch.new(
			SceneryNature.rock(), places, [Color.WHITE], false, SceneryBatch.View.NEAR)
	var far: SceneryBatch = SceneryBatch.new(
			SceneryKit.rock(), places, [Color.WHITE], false, SceneryBatch.View.FAR)
	for level: Settings.Quality in [Settings.Quality.LOW, Settings.Quality.HIGH] as Array[Settings.Quality]:
		Settings.quality = level
		near.apply_quality()
		far.apply_quality()
		equal(near.visibility_range_end, far.visibility_range_begin, "relais des modèles")
		equal(near.visible, level != Settings.Quality.LOW, "détails en qualité basse")
	Settings.quality = quality
	near.free()
	far.free()


## Un objet destructible garde sa taille une fois habillé.
func test_props_keep_their_size() -> void:
	for id: String in ["caisse", "pneus", "cone", "barriere", "chevron"]:
		var prop: Breakable = (load("res://scenes/props/%s.tscn" % id) as PackedScene).instantiate()
		check(prop.look != PropLook.Kind.PLAIN, "%s sans détails" % id)
		var before: Array[AABB] = []
		for piece: MeshInstance3D in prop.pieces():
			before.append(piece.get_aabb())
		PropLook.dress(prop.pieces(), prop.look)
		for i: int in before.size():
			var size: Vector3 = prop.pieces()[i].get_aabb().size
			check(size.x < before[i].size.x + 0.2 and size.y < before[i].size.y + 0.1,
					"%s, morceau %d : %s au lieu de %s" % [id, i, size, before[i].size])
		prop.free()


## L'île : la route reste au sec, la mer borde tout le tour, et les collines dominent.
func test_coast_surrounds_the_road() -> void:
	var track: Track = (load("res://scenes/tracks/corniche.tscn") as PackedScene).instantiate()
	var line: TrackLine = TrackLine.new((track.get_node(^"Centerline") as Path3D).curve,
			track.segment_length, true)
	var terrain: CoastTerrain = CoastTerrain.new(line, track.wall_distance() + Track.WALL_THICKNESS)
	for i: int in 200:
		var offset: float = line.length * i / 200.0
		check(line.position_at(offset).y > 2.0, "route trop basse à %d m" % roundi(offset))
		var shore: float = terrain.shore_distance(offset)
		check(shore > 4.0 and shore < 60.0, "rivage à %.0f m, à %d m" % [shore, roundi(offset)])
		check(terrain.ground(offset, CoastTerrain.SEA, 200.0).y < -0.5, "pas de mer à %d m" % roundi(offset))
		check(terrain.ground(offset, CoastTerrain.LAND, 400.0).y > 25.0, "pas de colline à %d m" % roundi(offset))
		# Le relief ne déborde pas sur la route.
		var foot: Vector3 = terrain.ground(offset, CoastTerrain.LAND, 0.0)
		check(absf(foot.y - line.point_beside(offset, 0.0).y) < 1.5, "marche à %d m" % roundi(offset))
	track.free()


## La ville : trottoirs sous la chaussée, deux traversées de la baie, et aucun bâtiment sur
## la route.
func test_city_stays_beside_the_road() -> void:
	var track: Track = (load("res://scenes/tracks/ocean_drive.tscn") as PackedScene).instantiate()
	var line: TrackLine = TrackLine.new((track.get_node(^"Centerline") as Path3D).curve,
			track.segment_length, true)
	var edge: float = track.wall_distance() + Track.WALL_THICKNESS
	var crossings: int = 0
	var was_land: bool = true
	for i: int in line.count:
		var is_land: bool = CityPlan.is_land(line.positions[i])
		if was_land and not is_land:
			crossings += 1
		was_land = is_land
		for side: float in [edge, -edge] as Array[float]:
			check(line.point_beside(i * line.spacing, side).y > CityPlan.GROUND,
					"chaussée sous le trottoir à %d m" % roundi(i * line.spacing))
	equal(crossings, 2, "traversées de la baie")
	var scenery: CityScenery = CityScenery.new()
	scenery.build(line, edge, null)
	check(scenery._hotel_count > 20, "%d hôtels seulement" % scenery._hotel_count)
	for taken: Vector3 in scenery._taken:
		var place: Vector3 = Vector3(taken.x, 0.0, taken.y)
		var nearest: Vector3 = line.position_at(line.closest_offset(place))
		check(Vector2(nearest.x - taken.x, nearest.z - taken.y).length() > edge, "bâtiment sur la route")
	scenery.free()
	track.free()
