class_name RacingLine
extends RefCounted
## Trajectoire qui ouvre les virages, décrite par son écart à la ligne centrale.
##
## Échantillonnée aux mêmes offsets que TrackLine ; écart positif vers la gauche.

const NODE_SPACING: float = 7.0
const ITERATIONS: int = 500
## Demi-fenêtre de mesure de la courbure, en échantillons.
const CURVATURE_REACH: int = 2

## Dernier calcul : tous les pilotes d'une course partagent le même, et il est long.
static var _known_line: WeakRef
static var _known_limit: float = 0.0
static var _known_nodes: PackedFloat32Array = []

var laterals: PackedFloat32Array = []
var curvatures: PackedFloat32Array = []

var _line: TrackLine


## `limit` : écart maximal au milieu de piste (m).
func _init(line: TrackLine, limit: float, amplitude: float, side_offset: float) -> void:
	_line = line
	var nodes: PackedFloat32Array = _best_nodes(limit) if amplitude > 0.0 \
			else PackedFloat32Array([0.0])
	for i: int in line.count:
		var at: float = float(i) / line.count * nodes.size()
		var lateral: float = _interpolate(nodes, at) * amplitude + side_offset
		laterals.append(clampf(lateral, -limit, limit))
	for i: int in line.count:
		curvatures.append(_measure_curvature(i))


func lateral_at(offset: float) -> float:
	var index: float = fposmod(offset, _line.length) / _line.spacing
	var first: int = int(index) % _line.count
	return lerpf(laterals[first], laterals[(first + 1) % _line.count], index - floorf(index))


func _best_nodes(limit: float) -> PackedFloat32Array:
	if not _known_line or _known_line.get_ref() != _line or _known_limit != limit:
		_known_nodes = _relax(limit)
		_known_line = weakref(_line)
		_known_limit = limit
	return _known_nodes


## Minimise la courbure : chaque nœud glisse en travers de la piste vers la position
## la plus lisse au vu de ses quatre voisins.
func _relax(limit: float) -> PackedFloat32Array:
	var count: int = maxi(roundi(_line.length / NODE_SPACING), 8)
	var centers: PackedVector3Array = []
	var lefts: PackedVector3Array = []
	var nodes: PackedFloat32Array = []
	for i: int in count:
		var offset: float = _line.length * i / count
		centers.append(_line.position_at(offset))
		lefts.append(_line.left_at(offset))
		nodes.append(0.0)
	var points: PackedVector3Array = centers.duplicate()
	for iteration: int in ITERATIONS:
		for i: int in count:
			var near: Vector3 = points[i - 1] + points[(i + 1) % count]
			var far: Vector3 = points[i - 2] + points[(i + 2) % count]
			var smooth: Vector3 = (near * 4.0 - far) / 6.0
			nodes[i] = clampf((smooth - centers[i]).dot(lefts[i]), -limit, limit)
			points[i] = centers[i] + lefts[i] * nodes[i]
	return nodes


func _interpolate(nodes: PackedFloat32Array, at: float) -> float:
	var count: int = nodes.size()
	var i: int = int(at)
	return cubic_interpolate(
			nodes[i % count], nodes[(i + 1) % count],
			nodes[posmod(i - 1, count)], nodes[(i + 2) % count], at - i)


func _measure_curvature(index: int) -> float:
	var before: Vector3 = _point(index - CURVATURE_REACH)
	var here: Vector3 = _point(index)
	var after: Vector3 = _point(index + CURVATURE_REACH)
	var arc: float = (before.distance_to(here) + here.distance_to(after)) * 0.5
	var arriving: Vector3 = here - before
	var leaving: Vector3 = after - here
	# Vue de dessus : une bosse n'est pas un virage.
	arriving.y = 0.0
	leaving.y = 0.0
	return arriving.signed_angle_to(leaving, Vector3.UP) / arc


func _point(index: int) -> Vector3:
	var i: int = posmod(index, _line.count)
	var left: Vector3 = Vector3.UP.cross(_line.tangents[i]).normalized()
	return _line.positions[i] + left * laterals[i]
