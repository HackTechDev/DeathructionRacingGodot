@tool
class_name TrackScenery
extends Scenery
## Décor d'un circuit : tribunes, garages, panneaux, végétation et bâtiments, toujours
## derrière les murs. Se réinstalle tout seul quand le tracé change.

signal changed

enum Landscape { COUNTRYSIDE, DESERT, WINTER }

## Écart entre le mur et le premier objet (m).
const WALL_GAP: float = 2.0
## Pas des mesures de distance à la piste (m).
const CLEARANCE_STEP: float = 6.0
## Les tribunes restent en bas des côtes (m).
const MAX_STAND_HEIGHT: float = 0.2
const STAND_RANGE: Vector2 = Vector2(-66.0, 90.0)
const TREE_REACH: float = 85.0
const BUILDING_DISTANCES: Vector2 = Vector2(60.0, 190.0)
const BILLBOARD_CURVATURE: float = 0.012
const BILLBOARD_SPACING: float = 90.0
## Distance d'où un panneau doit être lisible (m).
const BILLBOARD_VIEW: float = 55.0
const SLOGANS: PackedStringArray = [
	"DEATHRUCTION", "TÔLE & FILS", "PNEUS TURBO", "CASSE AUTO", "FREINEZ !", "BOULON 24H",
	"GARAGE DU CHOC", "ÉPAVES EXPRESS",
]
const SIGN_COLORS: PackedColorArray = [
	Color(0.75, 0.12, 0.1), Color(0.1, 0.25, 0.6), Color(0.1, 0.45, 0.25), Color(0.12, 0.12, 0.14),
]
const TREE_COLORS: PackedColorArray = [
	Color(0.16, 0.36, 0.16), Color(0.22, 0.42, 0.17), Color(0.3, 0.45, 0.18), Color(0.2, 0.34, 0.2),
]
## Sapins chargés de neige.
const SNOWY_COLORS: PackedColorArray = [
	Color(0.66, 0.76, 0.76), Color(0.8, 0.86, 0.9), Color(0.3, 0.44, 0.38), Color(0.5, 0.62, 0.6),
]
const CACTUS_COLORS: PackedColorArray = [Color(0.3, 0.45, 0.24), Color(0.36, 0.48, 0.28)]
const ROCK_COLORS: PackedColorArray = [Color(0.6, 0.42, 0.28), Color(0.52, 0.36, 0.26)]
## Herbe verte, broussailles sèches, puis herbe givrée.
const UNDERGROWTH_COLORS: Array[PackedColorArray] = [
	[Color(0.3, 0.5, 0.2), Color(0.4, 0.55, 0.22), Color(0.24, 0.42, 0.18)],
	[Color(0.62, 0.5, 0.26), Color(0.5, 0.42, 0.22), Color(0.45, 0.46, 0.26)],
	[Color(0.75, 0.82, 0.86), Color(0.62, 0.68, 0.66)],
]
const UNDERGROWTH_WIDTH: float = 14.0
## Part de la portée des détails : une herbe ne se voit pas de loin.
const UNDERGROWTH_REACH: float = 0.8
const TUFTS_PER_TREE: int = 3
const BUILDING_COLORS: PackedColorArray = [
	Color(0.62, 0.6, 0.57), Color(0.5, 0.52, 0.56), Color(0.66, 0.5, 0.4), Color(0.72, 0.7, 0.62),
]
const ROOF_COLORS: PackedColorArray = [Color(0.7, 0.14, 0.12), Color(0.15, 0.3, 0.65)]

@export var is_enabled: bool = true: set = _set_is_enabled
@export var landscape: Landscape = Landscape.COUNTRYSIDE: set = _set_landscape
@export_range(0, 1500, 10) var tree_count: int = 420: set = _set_tree_count
@export_range(0, 60) var building_count: int = 16: set = _set_building_count
## Change la répartition du décor.
@export var layout_seed: int = 1: set = _set_layout_seed

var _line: TrackLine
var _wall: float = 0.0
## Emprises déjà occupées : centre (x, y = z du monde) et rayon.
var _taken: PackedVector3Array = []


## `wall` : distance du milieu de piste à l'extérieur du mur.
func build(line: TrackLine, wall: float, pit_lane: PitLane) -> void:
	clear()
	if not is_enabled:
		return
	_line = line
	_wall = wall
	_taken.clear()
	_random.seed = layout_seed
	_add_garages(pit_lane)
	var stand: Mesh = _pair(SceneryWorks.grandstand(), SceneryKit.grandstand())
	var spectator: Mesh = _pair(
			SceneryWorks.spectator(), SceneryKit.spectator(), CROWD_REACH)
	_add_stands(stand, spectator, STAND_RANGE.x, STAND_RANGE.y)
	_add_far_stands(stand, spectator)
	_add_billboards()
	_add_buildings()
	_commit([spectator, _add_trees(0), _add_trees(1), _add_undergrowth()])


func _add_garages(pit_lane: PitLane) -> void:
	if not pit_lane.is_open():
		return
	var width: float = PitLane.BOX_LENGTH - 0.6
	var garage: Mesh = _pair(SceneryWorks.garage(width), SceneryKit.garage(width))
	for box: int in pit_lane.box_count():
		var place: Transform3D = _beside(pit_lane.box_offset(box), -1.0, _wall + 3.0)
		if _is_clear(place * Vector3(0.0, 0.0, -4.0), 7.0):
			_place(garage, place, ROOF_COLORS[box % ROOF_COLORS.size()])


func _add_stands(stand: Mesh, spectator: Mesh, from: float, to: float) -> void:
	for i: int in int((to - from) / SceneryKit.STAND_WIDTH):
		var offset: float = from + (i + 0.5) * SceneryKit.STAND_WIDTH
		for side: float in [1.0, -1.0] as Array[float]:
			var place: Transform3D = _beside(offset, side, _wall + WALL_GAP)
			if _line.has_road(offset) and _is_straight(offset) and place.origin.y < MAX_STAND_HEIGHT and _is_clear(place * Vector3(0.0, 0.0, -4.0), 6.5):
				_place_stand(stand, spectator, place, ROOF_COLORS[i % ROOF_COLORS.size()])
				break


## Une seconde tribune, dans la première ligne droite de l'autre moitié du circuit.
func _add_far_stands(stand: Mesh, spectator: Mesh) -> void:
	if _line.course > 0.0:
		return
	var length: float = SceneryKit.STAND_WIDTH * 5.0
	var offset: float = _line.length * 0.35
	while offset < _line.length * 0.85:
		if _is_straight(offset) and _is_straight(offset + length * 0.5) \
				and _is_straight(offset + length):
			_add_stands(stand, spectator, offset, offset + length)
			return
		offset += CLEARANCE_STEP


## Panneaux à l'extérieur des virages, face aux voitures qui arrivent.
func _add_billboards() -> void:
	var billboard: Mesh = _pair(SceneryWorks.billboard(), SceneryKit.billboard())
	var last: float = -BILLBOARD_SPACING
	var count: int = 0
	for i: int in _line.count:
		var offset: float = i * _line.spacing
		var curvature: float = _line.curvatures[i]
		if not _line.has_road(offset + 8.0) or absf(curvature) < BILLBOARD_CURVATURE or offset - last < BILLBOARD_SPACING:
			continue
		var place: Transform3D = _beside(offset + 8.0, -signf(curvature), _wall + 4.0)
		if not _is_clear(place.origin, 4.5):
			continue
		last = offset
		var toward: Vector3 = _line.position_at(offset - BILLBOARD_VIEW) - place.origin
		toward.y = 0.0
		place.basis = _facing(toward.normalized())
		_place(billboard, place, SIGN_COLORS[count % SIGN_COLORS.size()])
		var label: Label3D = Label3D.new()
		label.text = SLOGANS[count % SLOGANS.size()]
		label.font_size = 96
		label.pixel_size = minf(0.019, 0.125 / label.text.length())
		label.outline_size = 0
		label.transform = place * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.0, 0.12))
		add_child(label)
		count += 1


## Immeubles au loin, ou mesas dans le désert.
func _add_buildings() -> void:
	var is_desert: bool = landscape == Landscape.DESERT
	var mesh: ArrayMesh = SceneryNature.mesa() if is_desert else SceneryKit.building()
	for i: int in building_count * 4:
		var size: Vector3 = Vector3(_random.randf_range(14.0, 34.0),
				_random.randf_range(9.0, 38.0), _random.randf_range(12.0, 26.0))
		if is_desert:
			size = Vector3(size.x * 1.8, size.y * 0.8, size.z * 1.8)
		var place: Transform3D = _beside(_random.randf() * _line.length, _random_side(),
				_random.randf_range(BUILDING_DISTANCES.x, BUILDING_DISTANCES.y))
		if not _is_clear(place.origin, maxf(size.x, size.z) * 0.75):
			continue
		place.basis = place.basis * Basis.from_scale(size)
		_place(mesh, place, _pick(ROCK_COLORS if is_desert else BUILDING_COLORS))
		if _places[mesh].size() >= building_count:
			return


## Une des deux espèces du paysage. Renvoie son maillage.
func _add_trees(species: int) -> Mesh:
	var is_desert: bool = landscape == Landscape.DESERT
	var mesh: Mesh
	var colors: PackedColorArray = TREE_COLORS
	if is_desert:
		mesh = _pair(SceneryNature.cactus(), SceneryKit.cactus()) if species == 0 \
				else _pair(SceneryNature.rock(), SceneryKit.rock())
		colors = CACTUS_COLORS if species == 0 else ROCK_COLORS
	elif landscape == Landscape.WINTER:
		mesh = _pair(SceneryNature.conifer(), SceneryKit.conifer())
		colors = SNOWY_COLORS
	else:
		mesh = _pair(SceneryNature.conifer(), SceneryKit.conifer()) if species == 0 \
				else _pair(SceneryNature.leafy_tree(), SceneryKit.leafy_tree())
	for i: int in floori(tree_count * 0.5):
		var spread: float = _random.randf()
		var place: Transform3D = _beside(_random.randf() * _line.length, _random_side(),
				_wall + WALL_GAP + 1.5 + spread * spread * TREE_REACH)
		if not _is_clear(place.origin, 2.0, false):
			continue
		var size: float = _random.randf_range(0.75, 1.5)
		place.basis = Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		_place(mesh, place, _pick(colors))
	return mesh


## Herbes et buissons près du mur, là où la piste les montre de près. Absents au loin et en
## qualité basse.
func _add_undergrowth() -> Mesh:
	var tuft: Mesh = _pair(SceneryNature.tuft(), null, UNDERGROWTH_REACH)
	var bush: Mesh = _pair(SceneryNature.bush(), null, UNDERGROWTH_REACH)
	var colors: PackedColorArray = UNDERGROWTH_COLORS[landscape]
	for i: int in tree_count * TUFTS_PER_TREE:
		var place: Transform3D = _beside(_random.randf() * _line.length, _random_side(),
				_wall + 0.6 + _random.randf() * UNDERGROWTH_WIDTH)
		if not _is_clear(place.origin, 0.4, false):
			continue
		var size: float = _random.randf_range(0.7, 1.5)
		place.basis = Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		_place(bush if i % 6 == 0 else tuft, place, _pick(colors))
	return tuft


func _random_side() -> float:
	return 1.0 if _random.randf() < 0.5 else -1.0


## Emplacement au bord de la piste, +Z vers elle. `side` : 1 = gauche, -1 = droite.
func _beside(offset: float, side: float, distance: float) -> Transform3D:
	var outward: Vector3 = _line.left_at(offset) * side
	var place: Vector3 = _line.position_at(offset) + outward * distance
	# Au bord d'une côte, le talus redescend jusqu'au terrain.
	place.y = maxf(place.y - maxf(distance - _wall, 0.0) / Track.EMBANKMENT_SLOPE, 0.0)
	return Transform3D(_facing(-outward), place)


func _facing(direction: Vector3) -> Basis:
	return Basis(Vector3.UP.cross(direction), Vector3.UP, direction)


func _is_straight(offset: float) -> bool:
	return absf(_line.curvature_at(offset)) < 0.004


## Vrai si un disque ne touche ni la piste ni le décor déjà posé, qu'il rejoint alors.
func _is_clear(center: Vector3, radius: float, is_kept: bool = true) -> bool:
	var spot: Vector2 = Vector2(center.x, center.z)
	for taken: Vector3 in _taken:
		# Les modules d'une même rangée se touchent : on tolère un léger recouvrement.
		if spot.distance_to(Vector2(taken.x, taken.y)) < (radius + taken.z) * 0.9:
			return false
	var step: int = maxi(int(CLEARANCE_STEP / _line.spacing), 1)
	var min_distance: float = _wall + radius * 0.6 + 0.5
	for i: int in range(0, _line.count, step):
		if spot.distance_squared_to(Vector2(_line.positions[i].x, _line.positions[i].z)) \
				< min_distance * min_distance:
			return false
	if is_kept:
		_taken.append(Vector3(spot.x, spot.y, radius))
	return true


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


func _set_is_enabled(value: bool) -> void:
	is_enabled = value
	changed.emit()


func _set_landscape(value: Landscape) -> void:
	landscape = value
	changed.emit()


func _set_tree_count(value: int) -> void:
	tree_count = value
	changed.emit()


func _set_building_count(value: int) -> void:
	building_count = value
	changed.emit()


func _set_layout_seed(value: int) -> void:
	layout_seed = value
	changed.emit()
