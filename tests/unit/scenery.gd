extends "res://tests/test_case.gd"
## Décors : modèles détaillés complets, assez légers, et remplacés par les simples au loin.

## Triangles d'un modèle répété des centaines de fois, puis d'une construction.
const MAX_REPEATED: int = 700
const MAX_BUILT: int = 2500
## Un trio, ou une tablée avec son parasol.
const MAX_GROUP: int = 3000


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
	for mesh: ArrayMesh in [CityBuildings.condo(true), CityBuildings.villa(),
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


## Habitants, voitures garées et mobilier restent légers, pieds au sol.
func test_city_models_stay_light() -> void:
	for kind: int in CityPeople.Walker.values():
		_check_model(CityPeople.walker(kind), MAX_BUILT * 0.5)
	for kind: int in CityPeople.Beach.values():
		_check_model(CityPeople.beachgoer(kind), MAX_BUILT * 0.5)
	for kind: int in CityPeople.Idle.values():
		_check_model(CityPeople.idler(kind), MAX_GROUP)
	for kind: int in CityCars.Kind.values():
		_check_model(CityCars.parked(kind), MAX_BUILT * 0.5)
	for kind: int in CityFurniture.Kind.values():
		_check_model(CityFurniture.item(kind), MAX_BUILT)
	_check_model(CityFurniture.traffic_light(), MAX_REPEATED)


## Le plan des rues : tout se rejoint, et chaque tronçon part bien de ses carrefours.
## L'itinéraire suit les rues sans saut, et les flamants ont toujours les mêmes places.
func test_city_routes() -> void:
	var track: CityTrack = (load("res://scenes/tracks/ocean_drive.tscn") as PackedScene).instantiate()
	track.line = TrackLine.new((track.get_node(^"Centerline") as Path3D).curve, track.segment_length, true)
	var streets: CityStreets = track.streets()
	var navigator: CityNavigator = CityNavigator.new(streets)
	for pair: Array in [[0, 40], [10, 3], [25, 60], [5, 5]] as Array[Array]:
		var from: Vector3 = streets.nodes[(pair[0] as int) % streets.nodes.size()]
		var to: Vector3 = streets.nodes[(pair[1] as int) % streets.nodes.size()]
		var route: PackedVector3Array = navigator.route(from, to)
		check(not route.is_empty() and route[0].distance_to(from) < 8.0 and route[-1].distance_to(to) < 8.0,
				"trajet %s incomplet" % [pair])
		for i: int in route.size() - 1:
			check(route[i].distance_to(route[i + 1]) < CityStreets.STEP * 2.5, "saut dans le trajet %s" % [pair])
		check(CityNavigator.length_of(route) >= from.distance_to(to) - 16.0, "trajet trop court")
	var places: Array[Transform3D] = CityFlamingos._places(streets)
	equal(places.size(), CityFlamingos.COUNT, "flamants")
	equal(CityFlamingos._places(streets), places, "places des flamants")
	check(streets.draw_road >= 0, "pas de pont basculant")
	track.free()


## Deux rues qui se croisent n'ont jamais le vert ensemble.
func test_city_signals_alternate() -> void:
	for i: int in 330:
		CitySignals.set_clock(i * 0.1)
		check(CitySignals.state_of(0) == CitySignals.State.RED or CitySignals.state_of(1) == CitySignals.State.RED,
				"deux feux ouverts à %.1f s" % (i * 0.1))
	CitySignals.set_clock(0.0)


func test_city_streets_connect() -> void:
	var track: CityTrack = (load("res://scenes/tracks/ocean_drive.tscn") as PackedScene).instantiate()
	track.line = TrackLine.new((track.get_node(^"Centerline") as Path3D).curve, track.segment_length, true)
	var streets: CityStreets = track.streets()
	check(streets.roads.size() >= 20, "%d rues" % streets.roads.size())
	var seen: Dictionary[int, bool] = {0: true}
	var waiting: Array[int] = [0]
	while not waiting.is_empty():
		var node: int = waiting.pop_back()
		for exit: int in streets.exits[node]:
			var next: int = streets.links[exit].other(node)
			if not seen.has(next):
				seen[next] = true
				waiting.append(next)
	equal(seen.size(), streets.nodes.size(), "carrefours accessibles")
	for link: CityStreets.Link in streets.links:
		check(link.points[0].distance_to(streets.nodes[link.from]) < 0.1, "début de tronçon décalé")
		check(link.points[-1].distance_to(streets.nodes[link.to]) < 0.1, "fin de tronçon décalée")
		for i: int in link.points.size() - 1:
			check(link.points[i].distance_to(link.points[i + 1]) < CityStreets.STEP * 3.0, "trou dans une rue")
	# Une rue ajoutée dans l'éditeur se raccorde d'elle-même.
	var path: Path3D = Path3D.new()
	path.curve = Curve3D.new()
	path.curve.add_point(Vector3(-826.0, 2.0, 80.0))
	path.curve.add_point(Vector3(-660.0, 2.0, 60.0))
	path.curve.add_point(Vector3(-494.0, 2.0, 80.0))
	var before: int = streets.links.size()
	track.get_node(^"Streets").add_child(path)
	track._streets = null
	check(track.streets().links.size() >= before + 5, "rue ajoutée non raccordée")
	track.free()


## Aucune voiture garée ne touche un poteau, un tronc ou une autre voiture.
func _check_parking(scenery: CityScenery, line: TrackLine, wall: float) -> void:
	var cars: Array[Transform3D] = scenery.parked
	check(cars.size() > 150, "%d voitures garées seulement" % cars.size())
	var posts: PackedVector3Array = []
	for i: int in int(line.length / Weather.LAMP_SPACING):
		posts.append(line.point_beside(i * Weather.LAMP_SPACING, (1.0 if i % 2 == 0 else -1.0) * (wall + Weather.LAMP_GAP)))
	var trunks: PackedVector3Array = scenery.small_solids.build().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# Une boîte solide compte 30 sommets ; les fines sont des troncs et des mâts.
	for i: int in range(0, trunks.size(), 30):
		var low: Vector3 = trunks[i]
		var high: Vector3 = trunks[i]
		for k: int in 30:
			low = low.min(trunks[i + k])
			high = high.max(trunks[i + k])
		if maxf(high.x - low.x, high.z - low.z) < 0.6:
			posts.append((low + high) * 0.5)
	for i: int in cars.size():
		var half: Vector3 = CityCars.SIZES[scenery.parked_kinds[i]] * 0.5
		for post: Vector3 in posts:
			var local: Vector3 = cars[i].affine_inverse() * post
			check(absf(local.x) > half.x + 0.1 or absf(local.z) > half.z + 0.1,
					"poteau dans une voiture garée en %s" % cars[i].origin)
		for j: int in i:
			if cars[i].origin.distance_to(cars[j].origin) > 6.0:
				continue
			var other: Vector3 = CityCars.SIZES[scenery.parked_kinds[j]] * 0.5
			for corner: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)] as Array[Vector3]:
				var local: Vector3 = cars[i].affine_inverse() * (cars[j] * (corner * other))
				check(absf(local.x) > half.x or absf(local.z) > half.z, "voitures garées l'une dans l'autre en %s" % cars[i].origin)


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
	(track as CityTrack).line = line
	var scenery: CityScenery = CityScenery.new()
	scenery.streets = (track as CityTrack).streets()
	scenery.build(line, edge, null)
	_check_parking(scenery, line, track.wall_distance())
	check(scenery._hotel_count > 20, "%d hôtels seulement" % scenery._hotel_count)
	for taken: Vector3 in scenery._taken:
		var place: Vector3 = Vector3(taken.x, 0.0, taken.y)
		var nearest: Vector3 = line.position_at(line.closest_offset(place))
		check(Vector2(nearest.x - taken.x, nearest.z - taken.y).length() > edge, "bâtiment sur la route")
		check(scenery.streets.distance_to(place) > CityStreets.HALF_WIDTH + taken.z, "bâtiment dans une rue")
	scenery.free()
	track.free()
