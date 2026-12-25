@tool
class_name CoastScenery
extends TrackScenery
## Paysage d'une route côtière : villages, plages, cultures et pinèdes, bateaux au large.
## Le bord de mer reste dégagé : c'est lui qu'on vient voir.

const HOUSE_COLORS: PackedColorArray = [
	Color(0.96, 0.87, 0.72), Color(0.93, 0.72, 0.52), Color(0.95, 0.94, 0.88),
	Color(0.9, 0.62, 0.5), Color(0.97, 0.8, 0.52), Color(0.86, 0.76, 0.66),
]
const FABRIC_COLORS: PackedColorArray = [
	Color(0.9, 0.25, 0.22), Color(0.16, 0.45, 0.75), Color(0.98, 0.72, 0.18), Color(0.2, 0.65, 0.58),
	Color(0.93, 0.45, 0.6),
]
const PALM_COLORS: PackedColorArray = [Color(0.34, 0.52, 0.2), Color(0.42, 0.56, 0.24)]
const PINE_COLORS: PackedColorArray = [Color(0.2, 0.38, 0.17), Color(0.26, 0.43, 0.18)]
const CYPRESS_COLORS: PackedColorArray = [Color(0.15, 0.3, 0.16), Color(0.19, 0.34, 0.17)]
const OLIVE_COLORS: PackedColorArray = [Color(0.48, 0.55, 0.38), Color(0.55, 0.6, 0.44)]
const LAVENDER_COLORS: PackedColorArray = [Color(0.5, 0.36, 0.76), Color(0.58, 0.42, 0.82)]
const AGAVE_COLORS: PackedColorArray = [Color(0.42, 0.56, 0.46), Color(0.5, 0.62, 0.46)]
const FLOWER_COLORS: PackedColorArray = [
	Color(0.88, 0.2, 0.5), Color(0.75, 0.25, 0.65), Color(0.95, 0.5, 0.25), Color(0.3, 0.48, 0.2)]
const SCRUB_COLORS: PackedColorArray = [
	Color(0.36, 0.45, 0.2), Color(0.5, 0.5, 0.26), Color(0.7, 0.62, 0.34)]
const STONE_COLORS: PackedColorArray = [Color(0.78, 0.62, 0.48), Color(0.66, 0.52, 0.42)]
## Rangées de maisons, en distance au mur (m).
const HOUSE_ROWS: PackedFloat32Array = [13.0, 33.0, 55.0, 80.0]
const HOUSE_SPACING: float = 19.0
## Champs de lavande et oliveraies : place en part du tour.
const LAVENDER_FIELDS: PackedFloat32Array = [0.125, 0.45, 0.8]
const ORCHARDS: PackedFloat32Array = [0.21, 0.54, 0.88]
const LIGHTHOUSE_PLACE: float = 0.262
const WINDMILL_PLACES: PackedFloat32Array = [0.075, 0.41, 0.745]
const PIER_LENGTH: float = 36.0
const WOOD_COUNT: int = 2600
const SCRUB_COUNT: int = 2600
const BOAT_COUNT: int = 22
const FLOCK_SIZE: int = 14

## Donné par le circuit avant la pose du décor.
var terrain: CoastTerrain


func build(line: TrackLine, wall: float, _pit_lane: PitLane) -> void:
	clear()
	_line = line
	_wall = wall
	_taken.clear()
	_random.seed = layout_seed
	for i: int in CoastTerrain.VILLAGES.size():
		_add_village(line.length * CoastTerrain.VILLAGES[i])
	_add_lighthouse()
	_add_windmills()
	_add_fields()
	_add_beaches()
	_add_roadside()
	_add_boats()
	_add_islets()
	_add_gulls()
	var woods: Array[Mesh] = _add_woods()
	woods.append_array(_add_scrub())
	_commit(woods)


## Maisons en rangées qui montent la colline, église, et ponton en face.
func _add_village(middle: float) -> void:
	var church: Mesh = _pair(CoastVillage.church(true), CoastVillage.church(false), 1.6)
	var place: Transform3D = _on_land(middle + 24.0, 36.0)
	_claim(place.origin, 15.0)
	_place(church, place)
	var reach: float = CoastTerrain.VILLAGE_REACH.x + 20.0
	for row: int in HOUSE_ROWS.size():
		var width: float = reach * (1.0 - 0.17 * row)
		var count: int = floori(width * 2.0 / HOUSE_SPACING)
		for i: int in count:
			var offset: float = middle - width + (i + 0.5 * (row % 2)) * HOUSE_SPACING \
					+ _random.randf_range(-2.5, 2.5)
			var style: int = _random.randi_range(0, CoastVillage.HOUSE_STYLES - 1)
			var spot: Transform3D = _on_land(offset, HOUSE_ROWS[row] + _random.randf_range(-1.5, 4.0))
			if not _claim(spot.origin, 7.2):
				continue
			spot.basis = spot.basis.rotated(Vector3.UP, _random.randf_range(-0.16, 0.16))
			_place(_house(style), spot, _pick(HOUSE_COLORS))
			_add_garden(spot, style)
	var way: Vector3 = terrain.seaward(middle - 30.0)
	var shore: Vector3 = terrain.ground(middle - 30.0, CoastTerrain.SEA,
			terrain.shore_distance(middle - 30.0) - 7.0)
	shore.y = 0.25
	_place(CoastVillage.pier(PIER_LENGTH), Transform3D(_facing(way), shore))
	for i: int in 7:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var berth: Vector3 = shore + way * (13.0 + i * 5.0) + way.cross(Vector3.UP) * side * 4.6
		berth.y = 0.0
		_place(CoastVillage.fishing_boat(), Transform3D(
				_facing(way.rotated(Vector3.UP, side * 0.25)), berth), _pick(FABRIC_COLORS))


func _house(style: int) -> Mesh:
	return _pair(CoastVillage.house(style, true), CoastVillage.house(style, false), 1.3)


## Quelques fleurs contre la façade, et un cyprès de temps en temps.
func _add_garden(house: Transform3D, style: int) -> void:
	var size: Vector3 = CoastVillage.HOUSE_SIZES[style]
	var bush: Mesh = _pair(SceneryNature.bush(), null)
	for side: float in [1.0, -1.0] as Array[float]:
		var corner: Vector3 = house * Vector3(side * size.x * 0.42, 0.0, size.z * 0.5 + 0.7)
		_place(bush, Transform3D(_any_turn(0.9), corner), _pick(FLOWER_COLORS))
	if _random.randf() < 0.45:
		_place(_cypress(), Transform3D(_any_turn(_random.randf_range(0.7, 1.0)),
				house * Vector3(size.x * 0.5 + 2.0, -0.4, 1.0)), _pick(CYPRESS_COLORS))


func _add_lighthouse() -> void:
	if not is_inside_tree():
		return
	var offset: float = _line.length * LIGHTHOUSE_PLACE
	var tower: Lighthouse = Lighthouse.new()
	var out: Vector3 = terrain.seaward(offset)
	tower.position = terrain.ground(offset, CoastTerrain.SEA, terrain.shore_distance(offset)) + out * 22.0
	tower.position.y = 4.0
	tower.basis = _facing(-out)
	add_child(tower)
	# Le phare se dresse sur son propre rocher.
	for i: int in 9:
		var around: Vector3 = Vector3.BACK.rotated(Vector3.UP, i * 2.4) * (3.0 + i * 1.5)
		var size: float = 7.0 - 0.4 * i
		_place(SceneryNature.rock(), Transform3D(_any_turn(size),
				tower.position + around + Vector3.DOWN * (4.0 + i * 0.35)), _pick(STONE_COLORS))


func _add_windmills() -> void:
	for part: float in WINDMILL_PLACES:
		var place: Transform3D = _on_land(_line.length * part, 72.0)
		_claim(place.origin, 10.0)
		_place(CoastVillage.windmill(), place)


## Lavande en rangs serrés, et oliviers en quinconce, au bord de la route.
func _add_fields() -> void:
	var lavender: Mesh = _pair(CoastPlants.lavender(true), CoastPlants.lavender(false), 0.5)
	for part: float in LAVENDER_FIELDS:
		for row: int in 13:
			for i: int in 62:
				var spot: Vector3 = terrain.ground(_line.length * part + (i - 31) * 1.15,
						CoastTerrain.LAND, 5.0 + row * 2.1)
				_place(lavender, Transform3D(_any_turn(_random.randf_range(0.9, 1.2)), spot),
						_pick(LAVENDER_COLORS))
		_claim(terrain.ground(_line.length * part, CoastTerrain.LAND, 18.0), 34.0)
	for part: float in ORCHARDS:
		for row: int in 6:
			for i: int in 13:
				var spot: Vector3 = terrain.ground(_line.length * part + (i - 6 + 0.5 * (row % 2)) * 8.5,
						CoastTerrain.LAND, 7.0 + row * 8.0)
				_place(_olive(), Transform3D(_any_turn(_random.randf_range(0.85, 1.25)), spot),
						_pick(OLIVE_COLORS))
		_claim(terrain.ground(_line.length * part, CoastTerrain.LAND, 28.0), 42.0)


## Parasols et cabines sur le sable.
func _add_beaches() -> void:
	var parasol: Mesh = _pair(CoastVillage.parasol(), CoastVillage.parasol())
	var offset: float = 0.0
	while offset < _line.length:
		offset += _random.randf_range(5.0, 11.0) / maxf(0.35, terrain.village_at(offset))
		if terrain.beach_at(offset) < 0.95:
			continue
		var shore: float = terrain.shore_distance(offset)
		var spot: Vector3 = terrain.ground(offset, CoastTerrain.SEA, shore * _random.randf_range(0.42, 0.82))
		var basis_out: Basis = _facing(terrain.seaward(offset)).rotated(
				Vector3.UP, _random.randf_range(-0.4, 0.4))
		_place(parasol, Transform3D(basis_out, spot), _pick(FABRIC_COLORS))
	for village: float in CoastTerrain.VILLAGES:
		for i: int in 11:
			var at: float = village * _line.length + 34.0 + i * 3.4
			var hut: Vector3 = terrain.ground(at, CoastTerrain.SEA, terrain.shore_distance(at) * 0.33)
			_place(CoastVillage.beach_hut(), Transform3D(_facing(terrain.seaward(at)),
					hut + Vector3.UP * 0.3), FABRIC_COLORS[i % FABRIC_COLORS.size()])


## Le long de la route, côté mer : palmiers et bancs près des plages, agaves et quelques pins
## au-dessus des falaises.
func _add_roadside() -> void:
	var palm: Mesh = _pair(CoastPlants.palm(true), CoastPlants.palm(false), 0.9)
	var agave: Mesh = _pair(CoastPlants.agave(true), CoastPlants.agave(false), 0.6)
	var bush: Mesh = _pair(SceneryNature.bush(), null)
	var offset: float = 0.0
	var index: int = 0
	while offset < _line.length - 10.0:
		index += 1
		var is_beach: bool = terrain.beach_at(offset) > 0.6
		offset += _random.randf_range(17.0, 25.0) if is_beach else _random.randf_range(7.0, 16.0)
		if is_beach:
			var foot: Vector3 = terrain.ground(offset, CoastTerrain.SEA, 2.4)
			_place(palm, Transform3D(_any_turn(_random.randf_range(0.85, 1.25)), foot), _pick(PALM_COLORS))
			var across: Vector3 = terrain.ground(offset + 9.0, CoastTerrain.LAND, 2.2)
			_place(palm, Transform3D(_any_turn(_random.randf_range(0.8, 1.1)), across), _pick(PALM_COLORS))
			if index % 3 == 0:
				_place(CoastVillage.bench(), Transform3D(_facing(-terrain.seaward(offset + 6.0)),
						terrain.ground(offset + 6.0, CoastTerrain.SEA, 1.5)))
			continue
		var side: float = CoastTerrain.SEA if index % 3 != 0 else CoastTerrain.LAND
		var spot: Vector3 = terrain.ground(offset, side, _random.randf_range(1.2, 3.2))
		if index % 13 == 0:
			_place(_pine(), Transform3D(_any_turn(_random.randf_range(0.8, 1.1)), spot), _pick(PINE_COLORS))
		elif index % 3 == 1:
			_place(agave, Transform3D(_any_turn(_random.randf_range(0.8, 1.3)), spot), _pick(AGAVE_COLORS))
		else:
			_place(bush, Transform3D(_any_turn(_random.randf_range(0.8, 1.3)), spot), _pick(FLOWER_COLORS))


## Voiliers au large.
func _add_boats() -> void:
	for i: int in BOAT_COUNT:
		var offset: float = _line.length * (i + _random.randf_range(0.1, 0.9)) / BOAT_COUNT
		var spot: Vector3 = terrain.ground(offset, CoastTerrain.SEA, 999.0) \
				+ terrain.seaward(offset) * _random.randf_range(50.0, 380.0)
		spot.y = 0.0
		_place(CoastVillage.sailboat(), Transform3D(_any_turn(_random.randf_range(1.0, 1.7)), spot),
				_pick(FABRIC_COLORS))


## Îlots et écueils, qui donnent de la profondeur à l'horizon.
func _add_islets() -> void:
	for i: int in 26:
		var offset: float = _line.length * (i + _random.randf()) / 26.0
		var is_far: bool = i % 3 == 0
		var spot: Vector3 = terrain.ground(offset, CoastTerrain.SEA, 999.0) + terrain.seaward(offset) \
				* (_random.randf_range(500.0, 950.0) if is_far else _random.randf_range(4.0, 40.0))
		var size: float = _random.randf_range(26.0, 60.0) if is_far else _random.randf_range(1.5, 5.0)
		spot.y = -size * 0.2
		_place(SceneryNature.rock(), Transform3D(_any_turn(size), spot), _pick(STONE_COLORS))


## Goélands au-dessus du rivage. Ils volent tout seuls, dans leur shader.
func _add_gulls() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for side: float in [1.0, -1.0] as Array[float]:
		for corner: Vector3 in [Vector3(0.0, 0.0, 0.3), Vector3(0.75, 0.0, 0.12), Vector3(0.0, 0.0, -0.4),
				Vector3(0.0, 0.0, -0.1), Vector3(0.75, 0.0, 0.12), Vector3(1.25, 0.0, -0.22)] as Array[Vector3]:
			tool.set_uv(Vector2(corner.x / 1.25, 0.0))
			tool.add_vertex(Vector3(corner.x * side, corner.y, corner.z))
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/coast/gull.gdshader")
	tool.set_material(material)
	var gull: ArrayMesh = tool.commit()
	var flocks: int = 9
	for flock: int in flocks:
		var offset: float = _line.length * (flock + 0.35) / flocks
		var middle: Vector3 = terrain.ground(offset, CoastTerrain.SEA, 38.0)
		var birds: MultiMeshInstance3D = MultiMeshInstance3D.new()
		birds.multimesh = MultiMesh.new()
		birds.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		birds.multimesh.mesh = gull
		birds.multimesh.instance_count = FLOCK_SIZE
		for i: int in FLOCK_SIZE:
			birds.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY,
					Vector3(_random.randf_range(-30.0, 30.0), _random.randf_range(0.0, 12.0),
					_random.randf_range(-30.0, 30.0))))
		birds.position = Vector3(middle.x, middle.y + 15.0, middle.z)
		birds.custom_aabb = AABB(Vector3(-70.0, -15.0, -70.0), Vector3(140.0, 45.0, 140.0))
		birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(birds)


## Pins et cyprès sur les collines, plus serrés près de la route.
func _add_woods() -> Array[Mesh]:
	for i: int in WOOD_COUNT:
		var offset: float = _random.randf() * _line.length
		var spread: float = _random.randf()
		var spot: Vector3 = terrain.ground(offset, CoastTerrain.LAND, 9.0 + spread * spread * 300.0)
		# Des clairières, pour que les collines respirent.
		if sin(spot.x * 0.021) + sin(spot.z * 0.017 + 1.0) < -0.6 or not _is_open(spot, 2.5):
			continue
		var size: float = _random.randf_range(0.75, 1.35)
		var place: Transform3D = Transform3D(_any_turn(size), spot + Vector3.DOWN * 0.2)
		match i % 5:
			0:
				_place(_cypress(), place, _pick(CYPRESS_COLORS))
			1:
				_place(_olive(), place, _pick(OLIVE_COLORS))
			_:
				_place(_pine(), place, _pick(PINE_COLORS))
	return [_pine(), _cypress()]


## Herbes sèches, buissons et rochers.
func _add_scrub() -> Array[Mesh]:
	var tuft: Mesh = _pair(SceneryNature.tuft(), null, UNDERGROWTH_REACH)
	var bush: Mesh = _pair(SceneryNature.bush(), null)
	var rock: Mesh = SceneryNature.rock()
	for i: int in SCRUB_COUNT:
		var offset: float = _random.randf() * _line.length
		var is_ashore: bool = i % 4 == 0 and terrain.beach_at(offset) < 0.3
		var side: float = CoastTerrain.SEA if is_ashore else CoastTerrain.LAND
		var spread: float = _random.randf()
		var spot: Vector3 = terrain.ground(offset, side,
				1.0 + spread * (24.0 if is_ashore else 60.0 * spread))
		if not _is_open(spot, 0.5):
			continue
		var place: Transform3D = Transform3D(_any_turn(_random.randf_range(0.7, 1.6)), spot)
		if is_ashore and spread > 0.35 or i % 17 == 0:
			_place(rock, place, _pick(STONE_COLORS))
		else:
			_place(bush if i % 3 == 0 else tuft, place, _pick(SCRUB_COLORS))
	return [tuft]


func _pine() -> Mesh:
	return _pair(CoastPlants.umbrella_pine(true), CoastPlants.umbrella_pine(false), 0.8)


func _cypress() -> Mesh:
	return _pair(CoastPlants.cypress(true), CoastPlants.cypress(false), 0.8)


func _olive() -> Mesh:
	return _pair(CoastPlants.olive_tree(true), CoastPlants.olive_tree(false), 0.7)


## Côté collines, tourné vers la mer.
func _on_land(offset: float, distance: float) -> Transform3D:
	return Transform3D(_facing(terrain.seaward(offset)),
			terrain.ground(offset, CoastTerrain.LAND, distance))


func _any_turn(size: float) -> Basis:
	return Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)


## Réserve un disque pour une construction. Faux s'il est déjà pris.
func _claim(center: Vector3, radius: float) -> bool:
	if not _is_open(center, radius):
		return false
	_taken.append(Vector3(center.x, center.z, radius))
	return true


func _is_open(center: Vector3, radius: float) -> bool:
	var spot: Vector2 = Vector2(center.x, center.z)
	for taken: Vector3 in _taken:
		if spot.distance_squared_to(Vector2(taken.x, taken.y)) < pow(radius + taken.z, 2.0):
			return false
	return true
