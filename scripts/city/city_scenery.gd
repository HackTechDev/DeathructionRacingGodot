@tool
class_name CityScenery
extends TrackScenery
## Pose la ville le long de la route : front de mer, centre-ville, marina et ponts.

const PASTELS: PackedColorArray = [
	Color(0.98, 0.74, 0.76), Color(0.64, 0.88, 0.85), Color(0.99, 0.88, 0.66), Color(0.8, 0.77, 0.94),
	Color(0.97, 0.94, 0.9), Color(0.99, 0.78, 0.62), Color(0.68, 0.83, 0.95)]
const GLASSES: PackedColorArray = [
	Color(0.35, 0.5, 0.6), Color(0.28, 0.42, 0.5), Color(0.5, 0.42, 0.4), Color(0.25, 0.32, 0.48),
	Color(0.5, 0.55, 0.6)]
const CAR_COLORS: PackedColorArray = [
	Color(0.8, 0.15, 0.15), Color(0.92, 0.92, 0.9), Color(0.12, 0.13, 0.16), Color(0.3, 0.6, 0.68),
	Color(0.93, 0.78, 0.45), Color(0.6, 0.62, 0.66)]
const CLOTHES: PackedColorArray = [
	Color(1.0, 0.45, 0.65), Color(0.3, 0.8, 0.8), Color(0.98, 0.95, 0.9), Color(1.0, 0.75, 0.3),
	Color(0.55, 0.45, 0.85)]
const FABRICS: PackedColorArray = [
	Color(0.98, 0.4, 0.55), Color(0.2, 0.72, 0.75), Color(0.99, 0.8, 0.3), Color(0.95, 0.95, 0.92)]
const PALM_COLORS: PackedColorArray = [Color(0.32, 0.5, 0.22), Color(0.4, 0.55, 0.26)]
const HEDGE_COLORS: PackedColorArray = [Color(0.25, 0.45, 0.22), Color(0.85, 0.3, 0.55)]
const NAMES: PackedStringArray = [
	"FLAMINGO", "MIRAGE", "NEPTUNE", "TROPIC", "CORAIL", "LAGUNE", "SOLEIL", "PALMIER", "MARLIN",
	"AZUR", "RIVAGE", "PELICAN"]
## Une rue transversale tous les tant de mètres, et la largeur laissée libre (m).
const BLOCK: float = 118.0
const STREET_GAP: float = 17.0
const PALM_SPACING: float = 17.0
## Rangées de bâtiments, en distance au mur (m).
const ISLAND_ROWS: PackedFloat32Array = [15.0, 44.0, 72.0, 104.0, 136.0]
const TOWN_ROWS: PackedFloat32Array = [21.0, 62.0, 104.0, 150.0, 205.0, 265.0]
const LABEL_RANGE: float = 170.0
const GLIMMER_RANGE: float = 150.0

## Lumières à refléter : sur le bitume, puis sur l'eau de la baie.
var _road_lights: Array[Transform3D] = []
var _road_colors: PackedColorArray = []
var _bay_lights: Array[Transform3D] = []
var _bay_colors: PackedColorArray = []
var _hotel_count: int = 0


func build(line: TrackLine, wall: float, _pit_lane: PitLane) -> void:
	clear()
	_line = line
	_wall = wall
	_taken.clear()
	_road_lights.clear()
	_road_colors.clear()
	_bay_lights.clear()
	_bay_colors.clear()
	_hotel_count = 0
	_random.seed = layout_seed
	_add_streets()
	_add_hotels()
	_add_towers()
	_add_marina()
	_add_beach()
	_add_roadside()
	_add_islets()
	_commit([])
	var bridge: MeshInstance3D = MeshInstance3D.new()
	bridge.mesh = CityBridge.build(line, wall)
	bridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bridge)
	for i: int in int(line.length / Weather.LAMP_SPACING):
		var place: Vector3 = line.position_at(i * Weather.LAMP_SPACING)
		if CityPlan.is_land(place):
			_reflect(i * Weather.LAMP_SPACING, line.point_beside(i * Weather.LAMP_SPACING,
					(1.0 if i % 2 == 0 else -1.0) * (wall - 2.4)), 7.2, 1.3, LampPost.COLOR * 0.8)
	_add_glimmers()


func _district(offset: float) -> CityPlan.District:
	return CityPlan.district_at(_line.position_at(offset))


## Au niveau du trottoir, tourné vers la route.
func _spot(offset: float, side: float, distance: float) -> Transform3D:
	var outward: Vector3 = _line.left_at(offset) * side
	var place: Vector3 = _line.position_at(offset) + outward * (_wall + distance)
	place.y = CityPlan.GROUND
	return Transform3D(_facing(-outward), place)


## Vrai si toute l'emprise est sur la terre ferme, hors de la route et des voisins.
func _is_buildable(center: Vector3, radius: float) -> bool:
	for turn: int in 8:
		if not CityPlan.is_land(center + Vector3.BACK.rotated(Vector3.UP, turn * PI * 0.25) * radius * 1.1):
			return false
	return _is_clear(center, radius)


func _is_street(offset: float) -> bool:
	return absf(wrapf(offset, -BLOCK * 0.5, BLOCK * 0.5)) < STREET_GAP * 0.5


func _add_streets() -> void:
	for i: int in int(_line.length / BLOCK):
		var offset: float = i * BLOCK
		var district: CityPlan.District = _district(offset)
		if district == CityPlan.District.BAY or not _is_straight(offset):
			continue
		var sides: Array[float] = [1.0]
		if district == CityPlan.District.DOWNTOWN:
			sides.append(-1.0)
		elif district == CityPlan.District.MARINA:
			sides = [-1.0]
		for side: float in sides:
			var place: Transform3D = _spot(offset, side, 0.0)
			if not CityPlan.is_land(place * Vector3(0.0, 0.0, -CityProps.STREET_LENGTH - 6.0)):
				continue
			_place(CityProps.street(), place)
			for step: int in 9:
				var spot: Vector3 = place * Vector3(0.0, 0.0, -10.0 - step * 15.0)
				_taken.append(Vector3(spot.x, spot.z, 6.0))
				if step % 2 == 1:
					_place(CityProps.parked_car(), place * Transform3D(Basis.IDENTITY,
							Vector3(3.2, 0.05, -12.0 - step * 13.0)), _pick(CAR_COLORS))


## Front de mer : hôtels à néons, puis immeubles jusqu'à la baie.
func _add_hotels() -> void:
	var offset: float = 0.0
	while offset < _line.length:
		var style: int = _random.randi_range(0, CityBuildings.HOTEL_SIZES.size() - 1)
		var size: Vector3 = CityBuildings.HOTEL_SIZES[style]
		var middle: float = offset + size.x * 0.5
		offset += size.x + _random.randf_range(3.0, 7.0)
		if _district(middle) != CityPlan.District.BEACH or _is_street(middle - size.x * 0.4) \
				or _is_street(middle + size.x * 0.4):
			continue
		var place: Transform3D = _spot(middle, 1.0, ISLAND_ROWS[0])
		if not _is_buildable(place.origin, size.x * 0.48):
			continue
		_place(_hotel(style), place, _pick(PASTELS))
		_add_name(place, style)
		_reflect(middle, place * Vector3(0.0, 0.0, size.z * 0.5 + 2.0), 6.0, 5.5, CityBuildings.HOTEL_NEONS[style])
		_hotel_count += 1
	for row: int in range(1, ISLAND_ROWS.size()):
		var condo: Mesh = _backdrop(CityBuildings.condo(false))
		if row == 1:
			condo = _pair(CityBuildings.condo(true), CityBuildings.condo(false), 0.8)
		offset = _random.randf_range(0.0, 20.0)
		while offset < _line.length:
			offset += _random.randf_range(27.0, 38.0)
			if _district(offset) != CityPlan.District.BEACH:
				continue
			var place: Transform3D = _spot(offset, 1.0, ISLAND_ROWS[row])
			if _is_buildable(place.origin, 13.0):
				place.basis = place.basis.scaled_local(Vector3(1.0, _random.randf_range(0.6, 1.5), 1.0))
				_place(condo, place, _pick(PASTELS))


func _hotel(style: int) -> Mesh:
	return _pair(CityBuildings.hotel(style, true), CityBuildings.hotel(style, false), 0.9)


## Lettres au néon, l'une sous l'autre, sur le fronton.
func _add_name(hotel: Transform3D, style: int) -> void:
	var size: Vector3 = CityBuildings.HOTEL_SIZES[style]
	var text: String = NAMES[_hotel_count % NAMES.size()]
	var label: Label3D = Label3D.new()
	label.text = "\n".join(text.split(""))
	label.font_size = 96
	label.outline_size = 14
	label.line_spacing = -34.0
	label.pixel_size = minf((size.y - 1.5) / (text.length() * 100.0), 0.0135)
	label.modulate = CityBuildings.HOTEL_NEONS[style].lightened(0.35)
	label.outline_modulate = CityBuildings.HOTEL_NEONS[style].darkened(0.35)
	label.visibility_range_end = LABEL_RANGE
	label.transform = hotel * Transform3D(Basis.IDENTITY, Vector3(CityBuildings.SIGN_SIDES[style],
			size.y * 0.5 + 4.0, size.z * 0.5 + 0.35 + CityBuildings.SIGN_DEPTH * 0.5 + 0.06))
	add_child(label)


## Tours des deux côtés de l'avenue, plus hautes vers le milieu du quartier.
func _add_towers() -> void:
	for row: int in TOWN_ROWS.size():
		for side: float in [1.0, -1.0] as Array[float]:
			var offset: float = 12.0 * row
			while offset < _line.length:
				offset += _random.randf_range(33.0, 42.0) + row * 2.0
				var place: Transform3D = _spot(offset, side, TOWN_ROWS[row])
				var is_marina: bool = _district(offset) == CityPlan.District.MARINA
				if _district(offset) != CityPlan.District.DOWNTOWN and not (is_marina and side < 0.0 and row > 1):
					continue
				if row == 0 and _is_street(offset):
					continue
				var style: int = _random.randi_range(0, CityBuildings.TOWER_SIZES.size() - 1)
				if not _is_buildable(place.origin, 22.0 if style == 4 else 17.5):
					continue
				var center: float = 1.0 - minf(absf(place.origin.z + 260.0) / 700.0, 1.0)
				var rise: float = _random.randf_range(0.45, 0.8) + center * 0.6
				if style == 4:
					rise = _random.randf_range(0.8, 1.1)
				place.basis = place.basis.scaled_local(Vector3(1.0, rise, 1.0))
				_place(_tower(style, row == 0), place, _pick(GLASSES))
				var neon: Color = CityBuildings.TOWER_NEONS[style]
				if row == 0:
					_reflect(offset, place * Vector3(0.0, 0.0, CityBuildings.TOWER_SIZES[style].z * 0.5 + 2.0),
							5.0, 6.0, neon)
				_mirror_in_bay(place.origin, CityBuildings.TOWER_SIZES[style].y * rise, neon)


## Les tours en retrait se passent de détails.
func _tower(style: int, is_near: bool) -> Mesh:
	if is_near:
		return _pair(CityBuildings.tower(style, true), CityBuildings.tower(style, false), 0.8)
	return _backdrop(CityBuildings.tower(style, false))


## La façade éclairée d'une tour proche de la rive s'étire sur la baie.
func _mirror_in_bay(foot: Vector3, height: float, neon: Color) -> void:
	if CityPlan.quay_x(foot.z) - foot.x > 130.0:
		return
	_bay_lights.append(Transform3D(Basis.from_scale(Vector3(13.0, height * 0.7, 1.0)),
			Vector3(foot.x, height * 0.7, foot.z)))
	_bay_colors.append(Color(1.0, 0.72, 0.45).lerp(neon, 0.6) * 0.8)


## Villas et leurs palmiers d'un côté, yachts à quai de l'autre.
func _add_marina() -> void:
	var offset: float = 0.0
	while offset < _line.length:
		offset += 26.0
		if _district(offset) != CityPlan.District.MARINA:
			continue
		var home: Transform3D = _spot(offset, -1.0, 17.0)
		if not _is_street(offset) and _is_buildable(home.origin, 11.0):
			_place(CityBuildings.villa(), home)
			_reflect(offset, home * Vector3(0.0, 0.0, 6.0), 3.0, 5.0, Color(0.3, 0.9, 1.0) * 0.5)
	var z: float = CityPlan.MARINA_START - 10.0
	while z < 690.0:
		z += 13.0
		var quay: Vector3 = Vector3(CityPlan.quay_x(z), 0.0, z)
		_place(CoastVillage.pier(36.0), Transform3D(_facing(Vector3.RIGHT), quay + Vector3.UP * 0.2))
		for berth: int in 2:
			_place(CityProps.yacht() if (berth + roundi(z)) % 3 != 0 else CoastVillage.sailboat(),
					Transform3D(_facing(Vector3.LEFT), quay + Vector3(12.0 + berth * 23.0, 0.0, 6.2)),
					_pick(FABRICS))


## Sable, parasols, postes de secours et promeneurs.
func _add_beach() -> void:
	var parasol: Mesh = _pair(CoastVillage.parasol(), CoastVillage.parasol())
	var seaward: Basis = _facing(Vector3.RIGHT)
	var z: float = CityPlan.BEACH_Z.x + 90.0
	var index: int = 0
	while z < CityPlan.BEACH_Z.y - 90.0:
		z += 5.5
		index += 1
		var width: float = CityPlan.beach_width(z)
		for row: int in 3:
			if _random.randf() < 0.55:
				_place(parasol, Transform3D(seaward.rotated(Vector3.UP, _random.randf_range(-0.3, 0.3)),
						CityPlan.sand(z, width * (0.4 + 0.16 * row))), FABRICS[(index / 6 + row) % FABRICS.size()])
		if index % 26 == 0:
			_place(CityProps.lifeguard_hut(), Transform3D(seaward, CityPlan.sand(z, width * 0.3)), _pick(PASTELS))
		if index % 3 == 0:
			_place(CoastPlants.palm(false), Transform3D(_any_turn(_random.randf_range(0.9, 1.3)),
					CityPlan.sand(z, _random.randf_range(3.0, 12.0))), _pick(PALM_COLORS))


## Palmiers en rang, voitures garées et passants.
func _add_roadside() -> void:
	var palm: Mesh = _pair(CoastPlants.palm(true), CoastPlants.palm(false), 0.7)
	var hedge: Mesh = _pair(SceneryNature.bush(), null)
	for i: int in int(_line.length / PALM_SPACING):
		var offset: float = i * PALM_SPACING
		if _district(offset) == CityPlan.District.BAY:
			continue
		for side: float in [1.0, -1.0] as Array[float]:
			if _is_street(offset):
				continue
			var foot: Vector3 = _spot(offset, side, 2.6).origin
			if CityPlan.is_land(foot):
				_place(palm, Transform3D(_any_turn(_random.randf_range(0.9, 1.25)), foot), _pick(PALM_COLORS))
				_place(hedge, Transform3D(_any_turn(0.8), foot), _pick(HEDGE_COLORS))
			var curb: Transform3D = _spot(offset + 8.0, side, 1.9)
			if _random.randf() < 0.5 and CityPlan.is_land(curb.origin) and not _is_street(offset + 8.0):
				_place(CityProps.parked_car(), Transform3D(_facing(_line.direction_at(offset + 8.0) * side),
						curb.origin), _pick(CAR_COLORS))
			var walk: Transform3D = _spot(offset + _random.randf_range(0.0, PALM_SPACING), side,
					_random.randf_range(3.5, 4.6))
			if CityPlan.is_land(walk.origin):
				_place(CityProps.walker(), Transform3D(_facing(_line.direction_at(offset)), walk.origin),
						_pick(CLOTHES))


## Îlots plantés de palmiers au milieu de la baie.
func _add_islets() -> void:
	for middle: Vector3 in [Vector3(60.0, 0.0, -430.0), Vector3(-150.0, 0.0, 60.0), Vector3(170.0, 0.0, 330.0)] \
			as Array[Vector3]:
		for i: int in 9:
			var around: Vector3 = middle + Vector3.BACK.rotated(Vector3.UP, i * 2.4) * (6.0 + i * 3.4)
			_place(SceneryNature.rock(), Transform3D(_any_turn(12.0), around + Vector3.DOWN * 5.0),
					Color(0.8, 0.7, 0.52))
			_place(CoastPlants.palm(false), Transform3D(_any_turn(1.3), around + Vector3.UP * 1.2), _pick(PALM_COLORS))
		_place(CityBuildings.villa(), Transform3D(_any_turn(1.0), middle + Vector3.UP * 2.4))


## Retient une lumière à refléter, face à cet endroit de la route. `height` : au-dessus de la
## chaussée, puisque c'est là qu'on regarde (m).
func _reflect(
		offset: float, place: Vector3, height: float, width: float, color: Color
) -> void:
	var ground: float = _line.position_at(offset).y + Track.ROAD_HEIGHT + 0.02
	_road_lights.append(Transform3D(Basis.from_scale(Vector3(width, height, 1.0)),
			Vector3(place.x, ground + height, place.z)))
	_road_colors.append(color)


func _add_glimmers() -> void:
	var road: ShaderMaterial = ShaderMaterial.new()
	road.shader = preload("res://resources/city/glimmer.gdshader")
	var bay: ShaderMaterial = road.duplicate()
	bay.set_shader_parameter("is_water", 1.0)
	_add_glimmer_batches(road, _road_lights, _road_colors, GLIMMER_RANGE)
	_add_glimmer_batches(bay, _bay_lights, _bay_colors, 0.0)


## Un lot par zone. `view_range` : portée (m), 0 = sans limite.
func _add_glimmer_batches(
		material: ShaderMaterial, lights: Array[Transform3D], colors: PackedColorArray, view_range: float
) -> void:
	var quad: PlaneMesh = PlaneMesh.new()
	quad.material = material
	var cells: Dictionary[Vector2i, PackedInt32Array] = {}
	for i: int in lights.size():
		var spot: Vector3 = lights[i].origin / CELL
		cells.get_or_add(Vector2i(floori(spot.x), floori(spot.z)), PackedInt32Array()).append(i)
	for cell: Vector2i in cells:
		var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
		batch.multimesh = MultiMesh.new()
		batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		batch.multimesh.use_colors = true
		batch.multimesh.mesh = quad
		batch.multimesh.instance_count = cells[cell].size()
		var bounds: AABB = AABB(lights[cells[cell][0]].origin, Vector3.ZERO)
		for i: int in cells[cell].size():
			var light: Transform3D = lights[cells[cell][i]]
			batch.multimesh.set_instance_transform(i, light)
			batch.multimesh.set_instance_color(i, colors[cells[cell][i]])
			bounds = bounds.expand(light.origin).expand(Vector3(light.origin.x, 0.0, light.origin.z))
		# Le reflet se dessine plus près de la caméra que la lumière.
		batch.custom_aabb = bounds.grow(12.0)
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = view_range
		add_child(batch)
