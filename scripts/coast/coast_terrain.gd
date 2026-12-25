@tool
class_name CoastTerrain
extends RefCounted
## Relief d'une île dont la route fait le tour : collines d'un côté, plage ou falaise de
## l'autre. Se lit par distance le long de la route, côté, et écart au mur.
##
## Chaque colonne du relief est un rayon qui part de la route : vers le milieu de l'île, ou
## vers le large. Les rayons ne se croisent jamais, quels que soient les virages.

const LAND: float = 1.0
const SEA: float = -1.0
## Longueur visée entre deux colonnes, le long de la route (m).
const COLUMN_WIDTH: float = 12.0
## Rangées, en part du rayon : serrées près de la route, où l'on regarde.
const LAND_ROWS: PackedFloat32Array = [
	0.0, 0.006, 0.016, 0.032, 0.055, 0.085, 0.125, 0.18, 0.25, 0.34, 0.45, 0.58, 0.76, 1.0]
const SEA_ROWS: PackedFloat32Array = [0.0, 0.08, 0.2, 0.34, 0.48, 0.64, 0.82, 1.0]
## Largeur du rivage : falaise, puis plage (m).
const SHORE_WIDTHS: Vector2 = Vector2(30.0, 58.0)
## Hauteur de la route sous laquelle le rivage est une plage, et au-dessus de laquelle c'est
## une falaise (m).
const BEACH_HEIGHTS: Vector2 = Vector2(6.5, 11.0)
const PEAK: float = 175.0
const HILLS: float = 52.0
## Les villages : place en part du tour, et demi-longueur (m).
const VILLAGES: PackedFloat32Array = [0.0, 0.3333, 0.6667]
const VILLAGE_REACH: Vector2 = Vector2(110.0, 210.0)

const SAND: Color = Color(0.95, 0.84, 0.62)
const WET_SAND: Color = Color(0.7, 0.58, 0.42)
const CLIFF: Color = Color(0.8, 0.56, 0.4)
const WET_CLIFF: Color = Color(0.4, 0.3, 0.26)
const ROCK: Color = Color(0.7, 0.57, 0.45)
const DRY_GRASS: Color = Color(0.72, 0.64, 0.38)
const SCRUB: Color = Color(0.45, 0.51, 0.26)

var column_count: int = 0

var _line: TrackLine
var _wall: float = 0.0
var _center: Vector3
var _hills: FastNoiseLite = FastNoiseLite.new()
var _crags: FastNoiseLite = FastNoiseLite.new()
## Colonnes bout à bout, une liste par côté.
var _land: PackedVector3Array = []
var _sea: PackedVector3Array = []


## `wall` : distance du milieu de la route au dos du mur (m).
func _init(line: TrackLine, wall: float) -> void:
	_line = line
	_wall = wall
	_hills.frequency = 1.0 / 260.0
	_hills.seed = 4
	_crags.frequency = 1.0 / 26.0
	_crags.seed = 9
	column_count = roundi(line.length / COLUMN_WIDTH)
	for point: Vector3 in line.positions:
		_center += point / line.count
	_center.y = 0.0
	for i: int in column_count:
		var offset: float = line.length * i / column_count
		for row: float in LAND_ROWS:
			_land.append(_land_point(offset, row))
		for row: float in SEA_ROWS:
			_sea.append(_sea_point(offset, row))


## 1 au milieu d'un village, 0 en pleine campagne.
func village_at(offset: float) -> float:
	var nearest: float = INF
	for village: float in VILLAGES:
		nearest = minf(nearest, absf(wrapf(offset - village * _line.length,
				-_line.length * 0.5, _line.length * 0.5)))
	return 1.0 - smoothstep(VILLAGE_REACH.x, VILLAGE_REACH.y, nearest)


## 1 le long d'une plage, 0 au-dessus d'une falaise.
func beach_at(offset: float) -> float:
	return 1.0 - smoothstep(BEACH_HEIGHTS.x, BEACH_HEIGHTS.y, _line.position_at(offset).y)


## Sol à `distance` du mur, du côté `side` (LAND ou SEA).
func ground(offset: float, side: float, distance: float) -> Vector3:
	var at: float = fposmod(offset, _line.length) / _line.length * column_count
	var first: int = int(at) % column_count
	return _on_column(first, side, distance).lerp(
			_on_column((first + 1) % column_count, side, distance), at - floorf(at))


## Distance du mur au bord de l'eau (m).
func shore_distance(offset: float) -> float:
	var at: int = roundi(fposmod(offset, _line.length) / _line.length * column_count) % column_count
	var foot: Vector3 = _sea[at * SEA_ROWS.size()]
	var shore: Vector3 = _shoreline(at)
	return Vector2(shore.x - foot.x, shore.z - foot.z).length()


## Direction horizontale du large.
func seaward(offset: float) -> Vector3:
	var out: Vector3 = _line.position_at(offset) - _center
	out.y = 0.0
	return out.normalized()


func build_ground() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for column: int in column_count:
		var beach: float = beach_at(_line.length * (column + 0.5) / column_count)
		_add_column(tool, _land, LAND_ROWS.size(), column, -1.0)
		_add_column(tool, _sea, SEA_ROWS.size(), column, beach)
	return tool.commit()


## Eau peu profonde et écume. UV : distance à la rive, puis distance le long de la rive (m).
func build_shallows(rows: PackedFloat32Array, height: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for column: int in column_count:
		for row: int in rows.size() - 1:
			var corners: Array[Vector3] = []
			var places: PackedVector2Array = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0),
					Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i]:
				var at: int = (column + corner.x) % column_count
				var shore: Vector3 = _shoreline(at)
				var out: Vector3 = seaward(_line.length * at / column_count)
				shore += out * rows[row + corner.y]
				shore.y = height
				corners.append(shore)
				places.append(Vector2(rows[row + corner.y],
						_line.length * (column + corner.x) / column_count))
			# Le sens de la route décide de la face visible.
			var is_flipped: bool = (corners[2] - corners[0]).cross(corners[1] - corners[0]).y < 0.0
			for i: int in [0, 2, 1, 3, 5, 4] if is_flipped else [0, 1, 2, 3, 4, 5]:
				tool.set_uv(places[i])
				tool.add_vertex(corners[i])
	return tool.commit()


func _edge(offset: float, side: float) -> Vector3:
	return _line.point_beside(offset, side * _wall)


func _land_point(offset: float, row: float) -> Vector3:
	var edge: Vector3 = _edge(offset, LAND)
	var place: Vector3 = edge.lerp(_center, row)
	var distance: float = row * Vector2(edge.x - _center.x, edge.z - _center.z).length()
	var village: float = village_at(offset) * (1.0 - smoothstep(110.0, 260.0, distance))
	var hills: float = (_hills.get_noise_2d(place.x, place.z) * 0.5 + 0.55) * HILLS \
			* smoothstep(4.0, 130.0, distance) * (1.0 - 0.8 * village)
	var crags: float = _crags.get_noise_2d(place.x, place.z) * 5.0 \
			* smoothstep(10.0, 60.0, distance) * (1.0 - village)
	place.y = edge.y * (1.0 - smoothstep(0.0, 0.5, row)) - 0.04 + hills + crags \
			+ PEAK * pow(smoothstep(0.1, 1.0, row), 1.4)
	return place


func _sea_point(offset: float, row: float) -> Vector3:
	var edge: Vector3 = _edge(offset, SEA)
	var beach: float = beach_at(offset)
	var place: Vector3 = edge + seaward(offset) * row * lerpf(SHORE_WIDTHS.x, SHORE_WIDTHS.y, beach)
	var crag: float = _crags.get_noise_2d(place.x, place.z)
	# Un muret, puis le sable en pente douce ; ou un à-pic coupé de corniches.
	var sand: float = lerpf(edge.y, 0.0, smoothstep(0.0, 0.2, row) * 0.72 + smoothstep(0.1, 0.8, row) * 0.28) \
			- 2.0 * smoothstep(0.75, 1.0, row)
	var cliff: float = edge.y * (1.0 - smoothstep(0.05, 0.72, row + crag * 0.16)) + crag * 3.2 \
			- 3.0 * smoothstep(0.6, 1.0, row)
	var is_free: float = smoothstep(0.0, 0.2, row)
	place.y = lerpf(edge.y - 0.04, lerpf(cliff, sand, beach), maxf(is_free, 0.0))
	return place


func _on_column(column: int, side: float, distance: float) -> Vector3:
	var points: PackedVector3Array = _land if side > 0.0 else _sea
	var rows: int = LAND_ROWS.size() if side > 0.0 else SEA_ROWS.size()
	var start: int = column * rows
	var foot: Vector2 = Vector2(points[start].x, points[start].z)
	var before: float = 0.0
	for row: int in range(1, rows):
		var point: Vector3 = points[start + row]
		var after: float = foot.distance_to(Vector2(point.x, point.z))
		if after >= distance or row == rows - 1:
			return points[start + row - 1].lerp(
					point, (distance - before) / maxf(after - before, 0.001))
		before = after
	return points[start]


## Point où la colonne entre dans l'eau.
func _shoreline(column: int) -> Vector3:
	var start: int = column * SEA_ROWS.size()
	for row: int in range(1, SEA_ROWS.size()):
		var above: Vector3 = _sea[start + row - 1]
		var below: Vector3 = _sea[start + row]
		if below.y <= 0.0:
			return above.lerp(below, clampf(above.y / maxf(above.y - below.y, 0.001), 0.0, 1.0))
	return _sea[start + SEA_ROWS.size() - 1]


## `beach` : part de sable du rivage, ou -1 pour l'intérieur de l'île.
func _add_column(
		tool: SurfaceTool, points: PackedVector3Array, rows: int, column: int, beach: float
) -> void:
	var here: int = column * rows
	var next: int = (column + 1) % column_count * rows
	for row: int in rows - 1:
		var a: Vector3 = points[here + row]
		var b: Vector3 = points[next + row]
		var c: Vector3 = points[here + row + 1]
		var d: Vector3 = points[next + row + 1]
		_add_face(tool, a, b, c, beach)
		_add_face(tool, b, d, c, beach)


func _add_face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, beach: float) -> void:
	var normal: Vector3 = (c - a).cross(b - a)
	# Les colonnes se rejoignent au milieu de l'île.
	if normal.length_squared() < 0.0001:
		return
	normal = normal.normalized()
	if normal.y < 0.0:
		var swapped: Vector3 = b
		b = c
		c = swapped
		normal = -normal
	var middle: Vector3 = (a + b + c) / 3.0
	var tint: float = _hills.get_noise_2d(middle.x * 3.0, middle.z * 3.0) * 0.6 + 0.5
	var steepness: float = 1.0 - smoothstep(0.62, 0.84, normal.y)
	var color: Color = DRY_GRASS.lerp(SCRUB, smoothstep(0.2, 0.8, tint)).lerp(ROCK, steepness)
	if beach >= 0.0:
		var wetness: float = 1.0 - smoothstep(0.3, 1.6, middle.y)
		steepness = 1.0 - smoothstep(0.4, 0.6, beach)
		color = SAND.lerp(WET_SAND, wetness).lerp(
				(CLIFF * (0.85 + 0.3 * tint)).lerp(WET_CLIFF, wetness), steepness)
	tool.set_color(color)
	tool.set_normal(normal)
	tool.set_uv(Vector2(steepness, 0.0))
	for corner: Vector3 in [a, b, c] as Array[Vector3]:
		tool.add_vertex(corner)
