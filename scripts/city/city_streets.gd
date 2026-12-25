@tool
class_name CityStreets
extends RefCounted
## Plan des rues, tiré des courbes du nœud `Streets`, et des carrefours entre elles et avec le
## circuit. La circulation passe des unes à l'autre.

## Tronçon entre deux carrefours.
class Link:
	var from: int
	var to: int
	## De `from` à `to`, au milieu de la chaussée.
	var points: PackedVector3Array = []
	## Feu à chaque bout : rang de la rue pour CitySignals, ou -1 sans feu.
	var from_phase: int = -1
	var to_phase: int = -1

	func phase_at(node: int) -> int:
		return from_phase if node == from else to_phase

	func other(node: int) -> int:
		return to if node == from else from


## Demi-largeur des rues (m), la même que celle du circuit.
const HALF_WIDTH: float = 5.0
## Écart entre le milieu de la rue et une voiture qui roule à droite (m).
const LANE: float = 2.4
## La chaussée dépasse à peine du trottoir, pour ne pas secouer les roues (m).
const LEVEL: float = CityPlan.GROUND + 0.04
## Pas des tronçons (m).
const STEP: float = 6.0
## Une rue qui finit plus près que cela du circuit, ou d'une autre rue, s'y raccorde (m).
const LINE_SNAP: float = 15.0
const STREET_SNAP: float = 8.0
## Deux carrefours plus proches que cela n'en font qu'un (m).
const MERGE_DISTANCE: float = 4.0
## Côté des cases où l'on range les tronçons, et distance rendue quand tout est loin (m).
const CELL: float = 40.0

var line: TrackLine
## Rues : points tous les `STEP` mètres environ.
var roads: Array[PackedVector3Array] = []
var lengths: PackedFloat32Array = []
var nodes: PackedVector3Array = []
var links: Array[Link] = []
## Tronçons de chaque carrefour.
var exits: Array[PackedInt32Array] = []
## Croisements entre rues, circuit exclu, pour chaque rue : distance depuis son début (m).
var crossings: Array[PackedFloat32Array] = []
## Rang de la rue à chacun de ces croisements, pour les feux.
var phases: Array[PackedInt32Array] = []

## Pont basculant : sa rue, ou -1 sans pont, et la distance de son milieu (m).
var draw_road: int = -1
var draw_along: float = 0.0

## Pour chaque rue : distance depuis son début, puis numéro du carrefour.
var _stops: Array[Array] = []
var _line_stops: Array[Vector2] = []
## Tronçons rangés par case : ceux des rues, puis ceux du circuit.
var _cells: Dictionary[Vector2i, PackedVector2Array] = {}
var _line_cells: Dictionary[Vector2i, PackedVector2Array] = {}


func _init(track_line: TrackLine, curves: Array[Curve3D]) -> void:
	line = track_line
	for curve: Curve3D in curves:
		_add_road(curve)
	for i: int in roads.size():
		_join_end(i, 0)
		_join_end(i, roads[i].size() - 1)
	for i: int in roads.size():
		_cross_line(i)
		for j: int in i:
			_cross_roads(i, j)
	for i: int in roads.size():
		_stops[i].sort()
		for k: int in _stops[i].size() - 1:
			_link_road(i, _stops[i][k], _stops[i][k + 1])
	_line_stops.sort()
	for k: int in _line_stops.size():
		_link_line(_line_stops[k], _line_stops[(k + 1) % _line_stops.size()])
	for road: PackedVector3Array in roads:
		for k: int in road.size() - 1:
			_store(_cells, road[k], road[k + 1])
	for i: int in line.count:
		_store(_line_cells, line.positions[i], line.positions[(i + 1) % line.count])


## Installe un pont basculant sur la digue la plus proche de ce point.
func add_drawbridge(place: Vector3) -> void:
	var best: float = CELL
	for road: int in roads.size():
		for i: int in range(3, int(lengths[road] / STEP) - 3):
			var gap: float = _flat(point_at(road, i * STEP)).distance_to(_flat(place))
			if gap < best and CityPaving.is_causeway(self, road, i * STEP):
				best = gap
				draw_road = road
				draw_along = i * STEP


## Vrai si la chaussée est remplacée ici par le pont basculant.
func is_draw_span(road: int, along: float) -> bool:
	return road == draw_road and absf(along - draw_along) < DrawSpan.LEAF


## Repère du milieu du pont : +Z suit la rue.
func draw_place() -> Transform3D:
	var way: Vector3 = way_at(draw_road, draw_along)
	return Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), point_at(draw_road, draw_along))


## Milieu de la chaussée d'une rue, à cette distance de son début.
func point_at(road: int, along: float) -> Vector3:
	var index: float = clampf(along / lengths[road], 0.0, 1.0) * (roads[road].size() - 1)
	var first: int = mini(int(index), roads[road].size() - 2)
	return roads[road][first].lerp(roads[road][first + 1], index - first)


func way_at(road: int, along: float) -> Vector3:
	var way: Vector3 = point_at(road, along + 1.0) - point_at(road, along - 1.0)
	way.y = 0.0
	return way.normalized()


## Distance au milieu de la rue la plus proche, circuit exclu (m). Au plus `CELL`.
func distance_to(place: Vector3) -> float:
	return _nearest_in(_cells, place)


## Distance au milieu du circuit (m). Au plus `CELL`.
func distance_to_line(place: Vector3) -> float:
	return _nearest_in(_line_cells, place)


func _nearest_in(cells: Dictionary[Vector2i, PackedVector2Array], place: Vector3) -> float:
	var spot: Vector2 = Vector2(place.x, place.z)
	var cell: Vector2i = Vector2i((spot / CELL).floor())
	var nearest: float = CELL
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			var ends: PackedVector2Array = cells.get(cell + Vector2i(x, y), PackedVector2Array())
			for k: int in range(0, ends.size(), 2):
				nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(
						spot, ends[k], ends[k + 1]).distance_to(spot))
	return nearest


## Place dans la voie de droite la plus proche, dans le sens où regarde `pose`.
func lane_near(pose: Transform3D) -> Transform3D:
	var best: float = INF
	var spot: Vector3 = Vector3.ZERO
	var forward: Vector3 = Vector3.BACK
	for link: Link in links:
		for i: int in link.points.size() - 1:
			var point: Vector3 = Geometry3D.get_closest_point_to_segment(
					pose.origin, link.points[i], link.points[i + 1])
			var distance: float = point.distance_squared_to(pose.origin)
			if distance < best:
				best = distance
				spot = point
				forward = (link.points[i + 1] - link.points[i]).normalized()
	if forward.dot(pose.basis.z) < 0.0:
		forward = -forward
	return lane(spot, forward)


## Place dans la voie de droite, à partir du milieu de la rue.
static func lane(middle: Vector3, forward: Vector3) -> Transform3D:
	var left: Vector3 = Vector3.UP.cross(forward).normalized()
	return Transform3D(Basis(left, forward.cross(left), forward), middle - left * LANE)


func _add_road(curve: Curve3D) -> void:
	if not curve or curve.point_count < 2 or curve.get_baked_length() < STEP * 2.0:
		return
	var length: float = curve.get_baked_length()
	var steps: int = ceili(length / STEP)
	var points: PackedVector3Array = []
	for i: int in steps + 1:
		var point: Vector3 = curve.sample_baked(length * i / steps)
		points.append(Vector3(point.x, maxf(point.y, LEVEL), point.z))
	roads.append(points)
	lengths.append(length)
	crossings.append(PackedFloat32Array())
	phases.append(PackedInt32Array())
	_stops.append([] as Array[Vector2])


## Raccorde un bout de rue au circuit, ou sinon à la rue la plus proche.
func _join_end(road: int, end: int) -> void:
	var place: Vector3 = roads[road][end]
	var along: float = 0.0 if end == 0 else lengths[road]
	var offset: float = line.closest_offset(place)
	var meeting: Vector3 = line.position_at(offset)
	if _flat(meeting).distance_to(_flat(place)) < LINE_SNAP:
		roads[road][end] = Vector3(meeting.x, place.y, meeting.z)
		var node: int = _node_at(meeting)
		_stops[road].append(Vector2(along, node))
		_line_stops.append(Vector2(offset, node))
		return
	var best: float = STREET_SNAP
	var other: int = -1
	var other_along: float = 0.0
	for j: int in roads.size():
		for k: int in roads[j].size() - 1 if j != road else 0:
			var spot: Vector3 = Geometry3D.get_closest_point_to_segment(place, roads[j][k], roads[j][k + 1])
			if spot.distance_to(place) < best:
				best = spot.distance_to(place)
				other = j
				meeting = spot
				other_along = (k + roads[j][k].distance_to(spot) / roads[j][k].distance_to(roads[j][k + 1])) \
						* lengths[j] / (roads[j].size() - 1)
	if other < 0:
		_stops[road].append(Vector2(along, _node_at(place)))
		return
	roads[road][end] = meeting
	_meet(road, along, other, other_along, meeting)


func _cross_line(road: int) -> void:
	var bounds: Rect2 = _bounds_of(roads[road])
	for i: int in line.count:
		var a: Vector2 = _flat(line.positions[i])
		if not bounds.has_point(a):
			continue
		var b: Vector2 = _flat(line.positions[(i + 1) % line.count])
		for k: int in roads[road].size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(
					_flat(roads[road][k]), _flat(roads[road][k + 1]), a, b)
			if hit == null:
				continue
			var place: Vector2 = hit
			var along: float = _along(road, k, place)
			if _is_new_stop(road, along, LINE_SNAP):
				var offset: float = i * line.spacing + a.distance_to(place)
				var node: int = _node_at(line.position_at(offset))
				_stops[road].append(Vector2(along, node))
				_line_stops.append(Vector2(offset, node))


func _cross_roads(i: int, j: int) -> void:
	var bounds: Rect2 = _bounds_of(roads[j])
	if not bounds.intersects(_bounds_of(roads[i])):
		return
	for k: int in roads[i].size() - 1:
		var a: Vector2 = _flat(roads[i][k])
		var b: Vector2 = _flat(roads[i][k + 1])
		if not bounds.has_point(a) and not bounds.has_point(b):
			continue
		for m: int in roads[j].size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(
					a, b, _flat(roads[j][m]), _flat(roads[j][m + 1]))
			if hit == null:
				continue
			var place: Vector2 = hit
			var first: float = _along(i, k, place)
			var second: float = _along(j, m, place)
			if _is_new_stop(i, first, STREET_SNAP) and _is_new_stop(j, second, STREET_SNAP):
				_meet(i, first, j, second, point_at(i, first))


func _meet(i: int, first: float, j: int, second: float, place: Vector3) -> void:
	var node: int = _node_at(place)
	_stops[i].append(Vector2(first, node))
	_stops[j].append(Vector2(second, node))
	crossings[i].append(first)
	crossings[j].append(second)
	phases[i].append(0)
	phases[j].append(1)


func _is_new_stop(road: int, along: float, clearance: float) -> bool:
	for stop: Vector2 in _stops[road]:
		if absf(stop.x - along) < clearance:
			return false
	return true


func _along(road: int, segment: int, place: Vector2) -> float:
	var step: float = lengths[road] / (roads[road].size() - 1)
	return segment * step + _flat(roads[road][segment]).distance_to(place)


func _bounds_of(road: PackedVector3Array) -> Rect2:
	var bounds: Rect2 = Rect2(_flat(road[0]), Vector2.ZERO)
	for point: Vector3 in road:
		bounds = bounds.expand(_flat(point))
	return bounds.grow(STEP * 1.5)


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


func _node_at(place: Vector3) -> int:
	for i: int in nodes.size():
		if nodes[i].distance_to(place) < MERGE_DISTANCE:
			return i
	nodes.append(place)
	exits.append(PackedInt32Array())
	return nodes.size() - 1


func _link_road(road: int, from: Vector2, to: Vector2) -> void:
	var points: PackedVector3Array = []
	var steps: int = maxi(ceili((to.x - from.x) / STEP), 1)
	for i: int in steps + 1:
		points.append(point_at(road, lerpf(from.x, to.x, float(i) / steps)))
	points[0] = nodes[roundi(from.y)]
	points[-1] = nodes[roundi(to.y)]
	_add_link(roundi(from.y), roundi(to.y), points, _phase_of(road, from.x), _phase_of(road, to.x))


func _phase_of(road: int, along: float) -> int:
	for i: int in crossings[road].size():
		if absf(crossings[road][i] - along) < 0.5:
			return phases[road][i]
	return -1


func _link_line(from: Vector2, to: Vector2) -> void:
	var points: PackedVector3Array = []
	var length: float = fposmod(to.x - from.x, line.length)
	var steps: int = maxi(ceili(length / STEP), 1)
	for i: int in steps + 1:
		points.append(line.position_at(from.x + length * i / steps))
	_add_link(roundi(from.y), roundi(to.y), points)


func _add_link(from: int, to: int, points: PackedVector3Array, from_phase: int = -1, to_phase: int = -1) -> void:
	if from == to:
		return
	var link: Link = Link.new()
	link.from = from
	link.to = to
	link.points = points
	link.from_phase = from_phase
	link.to_phase = to_phase
	exits[from].append(links.size())
	exits[to].append(links.size())
	links.append(link)


func _store(cells: Dictionary[Vector2i, PackedVector2Array], from: Vector3, to: Vector3) -> void:
	var cell: Vector2i = Vector2i((_flat(from) / CELL).floor())
	var ends: PackedVector2Array = cells.get(cell, PackedVector2Array())
	ends.append(_flat(from))
	ends.append(_flat(to))
	cells[cell] = ends
