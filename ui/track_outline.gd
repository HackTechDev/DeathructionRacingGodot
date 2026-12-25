class_name TrackOutline
extends Control
## Tracé d'un circuit vu du dessus (axe +Z vers le haut), ajusté à la taille du contrôle.

const PADDING: float = 14.0
const ROAD_COLOR: Color = Color(0.9, 0.92, 0.95, 0.9)
const ROAD_BORDER_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)
const ROAD_THICKNESS: float = 5.0
const STREET_COLOR: Color = Color(0.9, 0.92, 0.95, 0.45)
const STREET_THICKNESS: float = 2.0
const START_COLOR: Color = Color(1.0, 0.8, 0.25)

var has_start_line: bool = true
## Faux pour une côte : le tracé ne revient pas au départ.
var is_closed: bool = true

## Tracé en mètres, dans le plan de la carte.
var _outline: PackedVector2Array = []
var _bounds: Rect2
## Rues autour du tracé : segments, dans le plan de la carte.
var _streets: PackedVector2Array = []


## Points successifs de la ligne centrale, le premier étant le départ.
func show_line(points: PackedVector3Array) -> void:
	_outline.clear()
	for point: Vector3 in points:
		_outline.append(_to_plane(point))
	if is_closed:
		_outline.append(_outline[0])
	_bounds = Rect2(_outline[0], Vector2.ZERO)
	for point: Vector2 in _outline:
		_bounds = _bounds.expand(point)
	queue_redraw()


## `streets` : points de chaque rue.
func show_streets(streets: Array[PackedVector3Array]) -> void:
	_streets.clear()
	for street: PackedVector3Array in streets:
		for i: int in street.size() - 1:
			_streets.append(_to_plane(street[i]))
			_streets.append(_to_plane(street[i + 1]))
			_bounds = _bounds.expand(_streets[-2]).expand(_streets[-1])
	queue_redraw()


func _draw() -> void:
	if _outline.is_empty():
		return
	var points: PackedVector2Array = []
	for point: Vector2 in _outline:
		points.append(_to_map(point))
	var streets: PackedVector2Array = []
	for point: Vector2 in _streets:
		streets.append(_to_map(point))
	if not streets.is_empty():
		draw_multiline(streets, STREET_COLOR, STREET_THICKNESS)
	draw_polyline(points, ROAD_BORDER_COLOR, ROAD_THICKNESS + 3.0, true)
	draw_polyline(points, ROAD_COLOR, ROAD_THICKNESS, true)
	if not has_start_line:
		return
	var across: Vector2 = (points[1] - points[0]).normalized().orthogonal() * ROAD_THICKNESS * 1.4
	draw_line(points[0] - across, points[0] + across, START_COLOR, 3.0, true)


## Vue du dessus : l'avant (+Z) vers le haut, la gauche (+X) à gauche.
func _to_plane(point: Vector3) -> Vector2:
	return Vector2(-point.x, -point.z)


func _to_map(point: Vector2) -> Vector2:
	return size * 0.5 + (point - _bounds.get_center()) * _map_scale()


## Pixels par mètre.
func _map_scale() -> float:
	var available: Vector2 = size - Vector2.ONE * PADDING * 2.0
	return minf(available.x / _bounds.size.x, available.y / _bounds.size.y)
