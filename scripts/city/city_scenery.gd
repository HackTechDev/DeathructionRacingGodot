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
## Du milieu d'une rue au premier objet du trottoir, puis au mobilier et aux passants (m).
const VERGE: float = CityStreets.HALF_WIDTH + 2.0
const WALKWAY: float = CityStreets.HALF_WIDTH + 3.6
## Zones des petits objets, bien plus petites que leur portée : la distance se mesure au centre
## de la zone (m).
const SMALL_CELL: float = 96.0
## Volume solide d'un tronc de palmier (m).
const TRUNK: Vector3 = Vector3(0.5, 7.0, 0.5)
const HUT: Vector3 = Vector3(3.0, 4.2, 3.0)
const BUS_SHELTER: Vector3 = Vector3(3.8, 2.6, 1.3)
const PALM_SPACING: float = 17.0
## Place que prennent au sol un poteau, un tronc et le mobilier (m).
const POST_RADIUS: float = 0.25
const TRUNK_RADIUS: float = 0.45
const FURNITURE_RADIUS: float = 0.8
## Mobilier trop léger pour arrêter une voiture.
const LOOSE_KINDS: Array[CityFurniture.Kind] = [
	CityFurniture.Kind.HYDRANT, CityFurniture.Kind.BIN, CityFurniture.Kind.PHONE, CityFurniture.Kind.PAPERS,
	CityFurniture.Kind.PLANTER, CityFurniture.Kind.SIGN, CityFurniture.Kind.BIKES]
## Rangées de bâtiments, en distance au mur (m).
const ISLAND_ROWS: PackedFloat32Array = [15.0, 44.0, 72.0, 104.0, 136.0]
const TOWN_ROWS: PackedFloat32Array = [21.0, 62.0, 104.0, 150.0, 205.0, 265.0]
const LABEL_RANGE: float = 170.0
const GLIMMER_RANGE: float = 150.0

@export_group("Ville")
## Part des places de stationnement occupées.
@export_range(0.0, 1.0, 0.05) var parked_share: float = 0.5: set = _set_parked_share
## Nombre de passants, par rapport à l'ordinaire.
@export_range(0.0, 3.0, 0.1) var crowd: float = 1.0: set = _set_crowd
## Bancs, cabines, terrasses, kiosques, par rapport à l'ordinaire.
@export_range(0.0, 2.0, 0.1) var furniture: float = 1.0: set = _set_furniture
## Affiches, bannières et enseignes de la collection choisie dans les options.
@export var propaganda: bool = true: set = _set_propaganda

## Rues autour du circuit, données par celui-ci.
var streets: CityStreets
## Volumes contre lesquels bute une voiture : ceux que la caméra évite aussi, puis les petits.
var solids: SolidBlocks = SolidBlocks.new()
var small_solids: SolidBlocks = SolidBlocks.new()
## Pieds des tours, à leur sommet : la foudre les vise.
var towers: PackedVector3Array = []
## Mobilier que les voitures renversent, rempli à chaque construction.
var breakables: CityBreakables
var parking: CityParking = CityParking.new()
## Lampadaires des rues, tournés vers la chaussée.
var lamps: Array[Transform3D] = []
## Voitures garées, une fois leur place trouvée, et leur modèle.
var parked: Array[Transform3D] = []
var parked_kinds: Array[CityCars.Kind] = []
## Places souhaitées : les voitures se garent quand tout le reste est posé.
var _wanted: Array[Transform3D] = []
## Modèles qui cèdent.
var _loose: Dictionary[Mesh, bool] = {}
## Lumières à refléter : sur le bitume, puis sur l'eau de la baie.
var _road_lights: Array[Transform3D] = []
var _road_colors: PackedColorArray = []
var _bay_lights: Array[Transform3D] = []
var _bay_colors: PackedColorArray = []
var _hotel_count: int = 0
## Bâtiments posés, et leur emprise : un panneau ne doit pas entrer dans leur auvent.
var _facades: Array[Transform3D] = []
var _facade_sizes: PackedVector3Array = []
var _giant_count: int = 0
var _posters: PosterLibrary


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
	_facades.clear()
	_facade_sizes.clear()
	_giant_count = 0
	_posters = PosterLibrary.chosen() if propaganda else PosterLibrary.new()
	CityPosters.keep_only(_posters.designs)
	towers.clear()
	breakables = CityBreakables.new()
	parking = CityParking.new()
	parked.clear()
	lamps.clear()
	parked_kinds.clear()
	_wanted.clear()
	_reserve_lamps()
	_loose.clear()
	for kind: CityFurniture.Kind in LOOSE_KINDS as Array[CityFurniture.Kind]:
		_loose[CityFurniture.item(kind)] = kind == CityFurniture.Kind.HYDRANT
	_loose[CoastVillage.parasol()] = false
	_random.seed = layout_seed
	solids = SolidBlocks.new()
	small_solids = SolidBlocks.new()
	if not streets or streets.line != line:
		streets = CityStreets.new(line, [])
	_add_landmarks()
	_add_hotels()
	_add_towers()
	_add_marina()
	_add_beach()
	_add_roadside()
	_add_verges()
	_add_crossroads()
	_add_posters()
	_park_cars()
	_add_islets()
	add_child(breakables)
	_commit([])
	var bridge: MeshInstance3D = MeshInstance3D.new()
	bridge.mesh = CityBridge.build(line, wall)
	bridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bridge)
	var piers: ArrayMesh = CityBridge.build_piers(streets)
	if piers:
		var part: MeshInstance3D = bridge.duplicate()
		part.mesh = piers
		add_child(part)
	for i: int in int(line.length / Weather.LAMP_SPACING):
		var place: Vector3 = line.position_at(i * Weather.LAMP_SPACING)
		if CityPlan.is_land(place) and streets.distance_to(place) > VERGE + 9.0:
			_reflect(i * Weather.LAMP_SPACING, line.point_beside(i * Weather.LAMP_SPACING,
					(1.0 if i % 2 == 0 else -1.0) * (wall - 2.4)), 7.2, 1.3, LampPost.COLOR * 0.8)
	_add_glimmers()


func _on_batch(
		batch: MultiMesh, mesh: Mesh, spots: Array[Transform3D], tints: PackedColorArray
) -> void:
	if not _loose.has(mesh):
		return
	for i: int in spots.size():
		breakables.add_item(batch, i, mesh, spots[i], tints[i], _loose[mesh])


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
	return streets.distance_to(center) > radius + CityStreets.HALF_WIDTH and _is_clear(center, radius)


## Vrai si une rue débouche de ce côté du circuit.
func _is_street(offset: float, side: float) -> bool:
	return streets.distance_to(_spot(offset, side, 1.0).origin) < CityStreets.HALF_WIDTH + 3.0


## Bâtiments posés à la main : ils passent avant tous les autres.
func _add_landmarks() -> void:
	for node: Node in get_parent().find_children("*", "Marker3D", true, false) if get_parent() else []:
		var landmark: CityLandmark = node as CityLandmark
		if not landmark:
			continue
		var place: Transform3D = Transform3D(landmark.basis, landmark.position)
		var box: AABB = landmark.mesh(false).get_aabb()
		_place(_pair(landmark.mesh(true), landmark.mesh(false), 0.9), place, landmark.color)
		_solid(place, box.size)
		_taken.append(Vector3(place.origin.x, place.origin.z, maxf(box.size.x, box.size.z) * 0.55))


## Rend un volume solide, compte tenu de l'échelle de l'exemplaire.
func _solid(place: Transform3D, size: Vector3) -> void:
	solids.add(place, size)
	_facades.append(place)
	_facade_sizes.append(size)


## Les lampadaires du circuit, posés à part, tiennent aussi sur ce trottoir.
func _reserve_lamps() -> void:
	for i: int in int(_line.length / Weather.LAMP_SPACING):
		var side: float = 1.0 if i % 2 == 0 else -1.0
		parking.block(_line.point_beside(i * Weather.LAMP_SPACING,
				side * (_wall - Track.WALL_THICKNESS + Weather.LAMP_GAP)), POST_RADIUS)


func _park_cars() -> void:
	for place: Transform3D in _wanted:
		_park(place)


func _is_curb(place: Vector3) -> bool:
	return CityPlan.is_land(place) and streets.distance_to(place) > VERGE - 0.4 \
			and streets.distance_to_line(place) > _wall + 1.6


func _park(place: Transform3D) -> void:
	var kind: CityCars.Kind = _random.randi_range(0, CityCars.PARKED_COUNT - 1) as CityCars.Kind
	if kind == CityCars.Kind.TAXI and _random.randf() < 0.5:
		kind = CityCars.Kind.SEDAN
	var shift: float = parking.take(place, CityCars.SIZES[kind], _is_curb)
	if is_nan(shift):
		return
	place = place.translated_local(Vector3(0.0, 0.0, shift))
	parked.append(place)
	parked_kinds.append(kind)
	_place_variant(CityCars.parked(kind), CityProps.parked_car() if kind != CityCars.Kind.SCOOTER else null,
			SMALL_CELL, place, _pick(CAR_COLORS))
	small_solids.add(place, CityCars.SIZES[kind])


## Un passant au hasard, qui marche le long de +Z.
func _add_walker(place: Transform3D) -> void:
	var kind: CityPeople.Walker = _random.randi_range(0, CityPeople.Walker.size() - 1) as CityPeople.Walker
	_place_variant(CityPeople.walker(kind), CityProps.walker(), SMALL_CELL, place, _pick(CLOTHES))


## Piétons qui attendent leur tour, puis traversent sur les bandes blanches.
func _add_crossers(middle: Vector3, across: Vector3) -> void:
	for i: int in 2:
		var kind: CityPeople.Walker = _random.randi_range(0, CityPeople.Walker.size() - 1) as CityPeople.Walker
		var place: Vector3 = middle + Vector3.UP.cross(across) * (i - 0.5) * 1.3
		_place_variant(CityPeople.walker(kind, CityPeople.Gait.CROSSING), null, SMALL_CELL,
				Transform3D(_facing(across), Vector3(place.x, CityPlan.GROUND, place.z)), _pick(CLOTHES))


## Vrai si ce bout de trottoir est à l'écart des autres rues, du circuit et de l'eau.
func _is_verge(place: Vector3) -> bool:
	return CityPlan.is_land(place) and streets.distance_to(place) > VERGE - 0.4 \
			and streets.distance_to_line(place) > _wall + 2.0


## Trottoirs des rues : palmiers, lampadaires, voitures garées, mobilier et passants.
func _add_verges() -> void:
	var palm: Mesh = _pair(CoastPlants.palm(true), CoastPlants.palm(false), 0.7)
	var lamp: Mesh = SceneryWorks.lamp_post(LampPost.HEIGHT, LampPost.REACH, LampPost.COLOR)
	for road: int in streets.roads.size():
		for i: int in int(streets.lengths[road] / PALM_SPACING):
			var along: float = (i + 0.5) * PALM_SPACING
			var middle: Vector3 = streets.point_at(road, along)
			var way: Vector3 = streets.way_at(road, along)
			for side: float in [1.0, -1.0] as Array[float]:
				var out: Vector3 = Vector3.UP.cross(way) * side
				var foot: Vector3 = middle + out * VERGE
				foot.y = CityPlan.GROUND
				if not _is_verge(foot):
					continue
				if (i + int(side)) % 3 == 0:
					_place(lamp, Transform3D(_facing(-out), foot))
					parking.block(foot, POST_RADIUS)
					lamps.append(Transform3D(_facing(-out), foot))
					small_solids.add(lamps[-1], LampPost.POLE)
					_reflect_on(middle.y, foot - out * 3.0, 7.2, 1.3, LampPost.COLOR * 0.8)
				else:
					_place(palm, Transform3D(_any_turn(_random.randf_range(0.85, 1.15)), foot), _pick(PALM_COLORS))
					small_solids.add(Transform3D(Basis.IDENTITY, foot), TRUNK)
					parking.block(foot, TRUNK_RADIUS)
				var spot: Vector3 = foot + way * PALM_SPACING * 0.5
				if not _is_verge(spot):
					continue
				if _random.randf() < parked_share:
					_wanted.append(Transform3D(_facing(way * -side), spot))
				spot += out * (WALKWAY - VERGE)
				if _random.randf() < 0.35 * furniture:
					_add_furniture(Transform3D(_facing(-out), spot + out * 0.8))
				if _random.randf() < 0.6 * crowd:
					_add_walker(Transform3D(_facing(way), spot + way * 4.0))


func _add_furniture(place: Transform3D) -> void:
	if not _is_open(place.origin, 1.0):
		return
	parking.block(place.origin, FURNITURE_RADIUS)
	var pick: int = _random.randi_range(0, 11)
	if pick < 8:
		var kinds: Array[CityFurniture.Kind] = [
			CityFurniture.Kind.HYDRANT, CityFurniture.Kind.BIN, CityFurniture.Kind.PHONE, CityFurniture.Kind.PAPERS,
			CityFurniture.Kind.BUS_STOP, CityFurniture.Kind.PLANTER, CityFurniture.Kind.PLANTER, CityFurniture.Kind.BIKES]
		_place_variant(CityFurniture.item(kinds[pick]), null, SMALL_CELL, place, _pick(FABRICS))
		if kinds[pick] == CityFurniture.Kind.BUS_STOP:
			small_solids.add(place, BUS_SHELTER)
		return
	var idlers: Array[CityPeople.Idle] = [
		CityPeople.Idle.DINERS, CityPeople.Idle.SAX, CityPeople.Idle.VENDOR, CityPeople.Idle.TALKERS]
	_place_variant(CityPeople.idler(idlers[pick - 8]), null, SMALL_CELL, place, _pick(FABRICS))


## Feux à potence et plaques de rue, aux croisements.
func _add_crossroads() -> void:
	var light: Mesh = _variant(CityFurniture.traffic_light(), null, SMALL_CELL)
	var plate: Mesh = _variant(CityFurniture.item(CityFurniture.Kind.SIGN), null, SMALL_CELL)
	var bulbs: Mesh = _variant(CityFurniture.traffic_bulbs(), null, SMALL_CELL)
	for road: int in streets.roads.size():
		for index: int in streets.crossings[road].size():
			var along: float = streets.crossings[road][index]
			for side: float in [1.0, -1.0] as Array[float]:
				# Après le croisement, à droite de qui arrive.
				var spot: float = along + side * (CityStreets.HALF_WIDTH + 1.4)
				if spot < 0.0 or spot > streets.lengths[road]:
					continue
				var way: Vector3 = streets.way_at(road, spot) * side
				var right: Vector3 = way.cross(Vector3.UP)
				var foot: Vector3 = streets.point_at(road, spot) + right * (CityStreets.HALF_WIDTH + 1.2)
				foot.y = CityPlan.GROUND
				_place(light, Transform3D(_facing(-way), foot))
				_place(bulbs, Transform3D(_facing(-way), foot), Color(streets.phases[road][index], 0.0, 0.0))
				if _random.randf() < 0.8 * crowd:
					_add_crossers(streets.point_at(road, spot + side * 1.2), right)
				small_solids.add(Transform3D(Basis.IDENTITY, foot), Vector3(0.3, 5.0, 0.3))
				_place(plate, Transform3D(_facing(-way), foot + right * 1.0 + way * 0.8))
				parking.block(foot, POST_RADIUS)
				parking.block(foot + right * 1.0 + way * 0.8, POST_RADIUS)


## Front de mer : hôtels à néons, puis immeubles jusqu'à la baie.
func _add_hotels() -> void:
	var offset: float = 0.0
	while offset < _line.length:
		var style: int = _random.randi_range(0, CityBuildings.HOTEL_SIZES.size() - 1)
		var size: Vector3 = CityBuildings.HOTEL_SIZES[style]
		var middle: float = offset + size.x * 0.5
		offset += size.x + _random.randf_range(3.0, 7.0)
		if _district(middle) != CityPlan.District.BEACH or _is_street(middle - size.x * 0.4, 1.0) \
				or _is_street(middle + size.x * 0.4, 1.0):
			continue
		var place: Transform3D = _spot(middle, 1.0, ISLAND_ROWS[0])
		if not _is_buildable(place.origin, size.x * 0.48):
			continue
		_place(_hotel(style), place, _pick(PASTELS))
		_solid(place, size)
		_add_terrace(place, size)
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
				_solid(place, Vector3(24.0, 34.0, 15.0))


## Terrasse de café devant l'hôtel : clients attablés et bacs fleuris.
func _add_terrace(hotel: Transform3D, size: Vector3) -> void:
	for i: int in int(size.x / 3.6):
		if _random.randf() > 0.55 * furniture:
			continue
		var spot: Transform3D = hotel * Transform3D(Basis.IDENTITY,
				Vector3((i + 0.5) * 3.6 - size.x * 0.5, 0.0, size.z * 0.5 + 4.2))
		var mesh: Mesh = CityPeople.idler(CityPeople.Idle.DINERS) if _random.randf() < 0.7 \
				else CityFurniture.item(CityFurniture.Kind.PLANTER)
		_place_variant(mesh, null, SMALL_CELL, spot, _pick(FABRICS))


func _hotel(style: int) -> Mesh:
	return _pair(CityBuildings.hotel(style, true), CityBuildings.hotel(style, false), 0.9)


## Lettres au néon, l'une sous l'autre, sur le fronton.
func _add_name(hotel: Transform3D, style: int) -> void:
	var size: Vector3 = CityBuildings.HOTEL_SIZES[style]
	var names: PackedStringArray = NAMES if _posters.signs.is_empty() else _posters.signs
	var text: String = names[_hotel_count % names.size()]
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
				if row == 0 and _is_street(offset, side):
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
				_solid(place, CityBuildings.TOWER_SIZES[style])
				towers.append(place * Vector3(0.0, CityBuildings.TOWER_SIZES[style].y, 0.0))
				var neon: Color = CityBuildings.TOWER_NEONS[style]
				if row == 0:
					_reflect(offset, place * Vector3(0.0, 0.0, CityBuildings.TOWER_SIZES[style].z * 0.5 + 2.0),
							5.0, 6.0, neon)
					# Le mur de la tour ronde ne porte pas d'affiche.
					if not _posters.designs.is_empty() and style != 2:
						_add_giant(place, CityBuildings.TOWER_SIZES[style].z * 0.5)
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
		if not _is_street(offset, -1.0) and _is_buildable(home.origin, 11.0):
			_place(CityBuildings.villa(), home)
			_solid(home.translated_local(Vector3(0.0, 0.0, -4.0)), Vector3(17.0, 7.0, 10.0))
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
	var parasol: Mesh = _pair(CoastVillage.parasol(), null, 1.6)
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
		if _random.randf() < 0.3 * crowd:
			_add_beachgoer(z, width)
		if index % 40 == 20:
			_place(_pair(CityFurniture.item(CityFurniture.Kind.FOOD_TRUCK), null, 1.0), Transform3D(
					_facing(Vector3.LEFT), CityPlan.sand(z, 9.0)), _pick(PASTELS))
			small_solids.add(Transform3D(_facing(Vector3.LEFT), CityPlan.sand(z, 9.0)), Vector3(6.6, 2.6, 2.2))
		if index % 26 == 0:
			_place(CityProps.lifeguard_hut(), Transform3D(seaward, CityPlan.sand(z, width * 0.3)), _pick(PASTELS))
			small_solids.add(Transform3D(seaward, CityPlan.sand(z, width * 0.3)), HUT)
		if index % 3 == 0:
			var palm: Transform3D = Transform3D(_any_turn(_random.randf_range(0.9, 1.3)),
					CityPlan.sand(z, _random.randf_range(3.0, 12.0)))
			_place(CoastPlants.palm(false), palm, _pick(PALM_COLORS))
			small_solids.add(Transform3D(Basis.IDENTITY, palm.origin), TRUNK)


## Bronzeurs près des parasols, baigneurs et surfeurs au bord de l'eau.
func _add_beachgoer(z: float, width: float) -> void:
	if _random.randf() < 0.55:
		var idle: CityPeople.Idle = CityPeople.Idle.SUNBATHER if _random.randf() < 0.6 else CityPeople.Idle.READER
		_place_variant(CityPeople.idler(idle), null, SMALL_CELL, Transform3D(
				_facing(Vector3.RIGHT).rotated(Vector3.UP, _random.randf_range(-0.4, 0.4)),
				CityPlan.sand(z + 2.0, width * _random.randf_range(0.35, 0.72))), _pick(FABRICS))
		return
	var kind: CityPeople.Beach = _random.randi_range(0, CityPeople.Beach.size() - 1) as CityPeople.Beach
	_place_variant(CityPeople.beachgoer(kind), CityProps.walker(), SMALL_CELL, Transform3D(
			Basis(Vector3.UP, 0.0 if _random.randf() < 0.5 else PI),
			CityPlan.sand(z, width * _random.randf_range(0.76, 0.92))), _pick(FABRICS))


## Palmiers en rang, voitures garées et passants.
func _add_roadside() -> void:
	var palm: Mesh = _pair(CoastPlants.palm(true), CoastPlants.palm(false), 0.7)
	var hedge: Mesh = _pair(SceneryNature.bush(), null)
	for i: int in int(_line.length / PALM_SPACING):
		var offset: float = i * PALM_SPACING
		if _district(offset) == CityPlan.District.BAY:
			continue
		for side: float in [1.0, -1.0] as Array[float]:
			if _is_street(offset, side):
				continue
			var foot: Vector3 = _spot(offset, side, 2.6).origin
			# Un palmier au pied d'un lampadaire le traverserait.
			if CityPlan.is_land(foot) and parking.is_free(Transform3D(Basis.IDENTITY, foot), Vector3.ZERO, 1.4):
				_place(palm, Transform3D(_any_turn(_random.randf_range(0.9, 1.25)), foot), _pick(PALM_COLORS))
				_place(hedge, Transform3D(_any_turn(0.8), foot), _pick(HEDGE_COLORS))
				small_solids.add(Transform3D(Basis.IDENTITY, foot), TRUNK)
				parking.block(foot, TRUNK_RADIUS)
			var curb: Transform3D = _spot(offset + 8.0, side, 1.9)
			if _random.randf() < parked_share and CityPlan.is_land(curb.origin) and not _is_street(offset + 8.0, side):
				_wanted.append(Transform3D(_facing(_line.direction_at(offset + 8.0) * side), curb.origin))
			var walk: Transform3D = _spot(offset + _random.randf_range(0.0, PALM_SPACING), side,
					_random.randf_range(3.5, 4.6))
			if CityPlan.is_land(walk.origin) and _random.randf() < crowd:
				_add_walker(Transform3D(_facing(_line.direction_at(offset)), walk.origin))
			var stall: Transform3D = _spot(offset + 4.0, side, 6.0)
			if _random.randf() < 0.25 * furniture and CityPlan.is_land(stall.origin) \
					and not _is_street(offset + 4.0, side):
				_add_furniture(stall)


## Panneaux d'affichage le long du circuit, d'un côté puis de l'autre, et bannières des rues.
## Aucun tirage au sort : le reste de la ville ne bouge pas.
func _add_posters() -> void:
	var count: int = 0
	# À mi-chemin entre deux palmiers.
	var offset: float = PALM_SPACING * 0.5
	while offset < _line.length and not _posters.designs.is_empty():
		var side: float = 1.0 if count % 2 == 0 else -1.0
		if _add_panel(offset, side, count) or _add_panel(offset, -side, count):
			count += 1
			offset += PALM_SPACING * CityPosters.SPACING
		else:
			offset += PALM_SPACING
	if _posters.banner_colors.is_empty():
		return
	var banner: ArrayMesh = CityPosters.banner(_posters.banner_colors[0], _posters.banner_colors[1])
	for i: int in range(0, lamps.size(), 2):
		_place(_variant(banner, null, SMALL_CELL), lamps[i])


## Panneau tourné vers les voitures qui arrivent, une autre affiche au dos. Faux s'il n'y a pas
## la place.
func _add_panel(offset: float, side: float, index: int) -> bool:
	if _is_street(offset, side):
		return false
	var formats: Array[PosterArt.Format] = [PosterArt.Format.STANDARD, PosterArt.Format.TALL]
	if index % 5 == 2:
		formats.push_front(PosterArt.Format.WIDE)
	elif index % 5 == 4:
		formats.reverse()
	for format: PosterArt.Format in formats:
		var width: float = PosterArt.SIZES[format].x
		var place: Transform3D = _spot(offset, side, CityPosters.WALL_GAP + width * 0.5)
		var toward: Vector3 = _line.position_at(offset - CityPosters.VIEW) - place.origin
		toward.y = 0.0
		place.basis = _facing(toward.normalized())
		if not _is_panel_free(place, width):
			continue
		_place(CityPosters.panel(format), place)
		for is_back: bool in [false, true] as Array[bool]:
			var design: PosterDesign = _posters.designs[(index + (3 if is_back else 0)) % _posters.designs.size()]
			_place(CityPosters.sheet(design, format), place * CityPosters.sheet_place(format, is_back))
		small_solids.add(place, CityPosters.MAST)
		parking.block(place.origin, CityPosters.MAST.x)
		_reflect(offset, place.origin, 5.0, width * 0.4, _glow() * 0.6)
		return true
	return false


## Lueur des panneaux sur la chaussée mouillée.
func _glow() -> Color:
	return _posters.banner_colors[0] if not _posters.banner_colors.is_empty() else Color(0.7, 0.6, 0.5)


## Soucis du fichier d'affiches du joueur.
func poster_problems() -> PackedStringArray:
	return _posters.problems if _posters else PackedStringArray()


## Vrai si le mât a sa place au sol, et le cadre la sienne devant les façades.
func _is_panel_free(place: Transform3D, width: float) -> bool:
	if not parking.is_free(Transform3D(Basis.IDENTITY, place.origin), Vector3.ZERO, 0.8):
		return false
	for part: float in [-0.5, 0.0, 0.5] as Array[float]:
		var spot: Vector3 = place * Vector3(width * part, 0.0, 0.0)
		if not CityPlan.is_land(spot) or streets.distance_to_line(spot) < _wall + 0.3 \
				or streets.distance_to(spot) < CityStreets.HALF_WIDTH + 1.0:
			return false
		for i: int in _facades.size():
			var inside: Vector3 = (_facades[i].affine_inverse() * spot).abs() - _facade_sizes[i] * 0.5
			# Les auvents avancent d'environ trois mètres.
			if inside.x < 0.5 and inside.z < 3.8:
				return false
	return true


## Affiche géante, sur la façade d'une tour sur deux. `front` : du milieu de la tour au mur (m).
func _add_giant(tower: Transform3D, front: float) -> void:
	_giant_count += 1
	if _giant_count % 2 == 0:
		return
	var tall: float = PosterArt.SIZES[PosterArt.Format.TALL].y * CityPosters.FACADE_SCALE
	var place: Transform3D = Transform3D(tower.basis.orthonormalized(), tower.origin).translated_local(
			Vector3(0.0, CityPosters.FACADE_BOTTOM + tall * 0.5, front + 0.1))
	_place(CityPosters.facade_frame(), place)
	@warning_ignore("integer_division")
	var design: PosterDesign = _posters.designs[_giant_count / 2 % _posters.designs.size()]
	_place(CityPosters.sheet(design, PosterArt.Format.TALL), place * Transform3D(
			Basis.from_scale(Vector3.ONE * CityPosters.FACADE_SCALE), Vector3(0.0, 0.0, 0.55)))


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
	_reflect_on(_line.position_at(offset).y + Track.ROAD_HEIGHT, place, height, width, color)


## La même, au-dessus d'une chaussée à cette hauteur (m).
func _reflect_on(level: float, place: Vector3, height: float, width: float, color: Color) -> void:
	var ground: float = level + 0.02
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


func _set_parked_share(value: float) -> void:
	parked_share = value
	changed.emit()


func _set_crowd(value: float) -> void:
	crowd = value
	changed.emit()


func _set_furniture(value: float) -> void:
	furniture = value
	changed.emit()


func _set_propaganda(value: bool) -> void:
	propaganda = value
	changed.emit()
