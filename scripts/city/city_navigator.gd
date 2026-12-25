class_name CityNavigator
extends RefCounted
## Plus court chemin par les rues, d'un point à un autre.

## Une place sur le réseau : son tronçon et le rang du point le plus proche.
class Spot:
	var link: int = 0
	var index: int = 0


var _streets: CityStreets
var _lengths: PackedFloat32Array = []


func _init(streets: CityStreets) -> void:
	_streets = streets
	for link: CityStreets.Link in streets.links:
		_lengths.append(length_of(link.points))


## Milieu de la chaussée, du point le plus proche de `from` jusqu'à celui de `to`.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start: Spot = spot_near(from)
	var goal: Spot = spot_near(to)
	var first: CityStreets.Link = _streets.links[start.link]
	var last: CityStreets.Link = _streets.links[goal.link]
	if start.link == goal.link:
		return _slice(first.points, start.index, goal.index)
	var costs: Dictionary[int, float] = {}
	var previous: Dictionary[int, int] = {}
	var open: Dictionary[int, float] = {
		first.from: length_of(_slice(first.points, start.index, 0)),
		first.to: length_of(_slice(first.points, start.index, first.points.size() - 1)),
	}
	while not open.is_empty():
		var node: int = open.keys()[0]
		for other: int in open:
			if open[other] < open[node]:
				node = other
		costs[node] = open[node]
		open.erase(node)
		for exit: int in _streets.exits[node]:
			var next: int = _streets.links[exit].other(node)
			var cost: float = costs[node] + _lengths[exit]
			if not costs.has(next) and cost < (open.get(next, INF) as float):
				open[next] = cost
				previous[next] = exit
	var by_from: float = (costs.get(last.from, INF) as float) + length_of(_slice(last.points, 0, goal.index))
	var by_to: float = (costs.get(last.to, INF) as float) \
			+ length_of(_slice(last.points, last.points.size() - 1, goal.index))
	if is_inf(minf(by_from, by_to)):
		return []
	var node: int = last.from if by_from < by_to else last.to
	var path: PackedVector3Array = _slice(last.points, 0 if by_from < by_to else last.points.size() - 1, goal.index)
	while previous.has(node):
		var link: CityStreets.Link = _streets.links[previous[node]]
		var points: PackedVector3Array = link.points.duplicate()
		if link.to != node:
			points.reverse()
		path = points + path
		node = link.other(node)
	return _slice(first.points, start.index, 0 if node == first.from else first.points.size() - 1) + path


## Chemin qui part dans le sens où l'on roule, et tourne au premier carrefour plutôt que de faire
## demi-tour dans la rue. À défaut, le plus court.
func route_ahead(pose: Transform3D, to: Vector3) -> PackedVector3Array:
	var direct: PackedVector3Array = route(pose.origin, to)
	if direct.size() > 1 and (direct[1] - direct[0]).dot(pose.basis.z) > 0.0:
		return direct
	var start: Spot = spot_near(pose.origin)
	var link: CityStreets.Link = _streets.links[start.link]
	var is_forward: bool = (link.points[-1] - link.points[0]).dot(pose.basis.z) > 0.0
	var node: int = link.to if is_forward else link.from
	var first: PackedVector3Array = _slice(link.points, start.index, link.points.size() - 1 if is_forward else 0)
	var best: PackedVector3Array = []
	for exit: int in _streets.exits[node]:
		var next: PackedVector3Array = _streets.links[exit].points.duplicate()
		if exit == start.link:
			continue
		if _streets.links[exit].from != node:
			next.reverse()
		var rest: PackedVector3Array = route(next[-1], to)
		# Revenir sur ses pas n'avance à rien.
		if rest.size() > 1 and (rest[1] - rest[0]).dot(next[-1] - next[-2]) < 0.0:
			continue
		var path: PackedVector3Array = first + next + rest
		if best.is_empty() or length_of(path) < length_of(best):
			best = path
	return best if not best.is_empty() else direct


func spot_near(place: Vector3) -> Spot:
	var best: float = INF
	var result: Spot = Spot.new()
	for i: int in _streets.links.size():
		var points: PackedVector3Array = _streets.links[i].points
		for k: int in points.size():
			var gap: float = points[k].distance_squared_to(place)
			if gap < best:
				best = gap
				result.link = i
				result.index = k
	return result


static func length_of(points: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	return total


## Points d'un rang à l'autre, dans un sens ou dans l'autre, bouts compris.
static func _slice(points: PackedVector3Array, from: int, to: int) -> PackedVector3Array:
	if from <= to:
		return points.slice(from, to + 1)
	var result: PackedVector3Array = points.slice(to, from + 1)
	result.reverse()
	return result
