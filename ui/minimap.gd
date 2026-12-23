class_name Minimap
extends Control
## Plan fixe du circuit vu du dessus (axe +Z vers le haut), avec les voitures.

const PADDING: float = 14.0
const ROAD_COLOR: Color = Color(0.9, 0.92, 0.95, 0.9)
const ROAD_BORDER_COLOR: Color = Color(0.0, 0.0, 0.0, 0.6)
const ROAD_THICKNESS: float = 5.0
const START_COLOR: Color = Color(1.0, 0.8, 0.25)
const DOT_RADIUS: float = 5.0
const ARROW_SIZE: float = 9.0

var _track: Track
var _trackers: Array[LapTracker] = []
var _followed: LapTracker
## Tracé en mètres, dans le plan de la carte.
var _outline: PackedVector2Array = []
var _bounds: Rect2

## Dessinées à part : le tracé, lui, n'est redessiné que si la carte change de taille.
@onready var _markers: Control = $Markers


func _ready() -> void:
	_markers.draw.connect(_draw_markers)


## `trackers` est partagé avec la course : les voitures sont lues à chaque image.
func setup(track: Track, trackers: Array[LapTracker], followed: LapTracker) -> void:
	_track = track
	_trackers = trackers
	_followed = followed
	_outline.clear()
	for point: Vector3 in track.line.positions:
		_outline.append(_to_plane(point))
	_outline.append(_outline[0])
	_bounds = Rect2(_outline[0], Vector2.ZERO)
	for point: Vector2 in _outline:
		_bounds = _bounds.expand(point)
	queue_redraw()


func _process(_delta: float) -> void:
	if _track:
		_markers.queue_redraw()


func _draw() -> void:
	if not _track:
		return
	var points: PackedVector2Array = []
	for point: Vector2 in _outline:
		points.append(_to_map(point))
	draw_polyline(points, ROAD_BORDER_COLOR, ROAD_THICKNESS + 3.0, true)
	draw_polyline(points, ROAD_COLOR, ROAD_THICKNESS, true)
	var across: Vector2 = (points[1] - points[0]).normalized().orthogonal() * ROAD_THICKNESS * 1.4
	draw_line(points[0] - across, points[0] + across, START_COLOR, 3.0, true)


func _draw_markers() -> void:
	for tracker: LapTracker in _trackers:
		if tracker != _followed:
			_draw_dot(tracker.car)
	# En dernier, pour rester visible au-dessus des autres.
	if _followed:
		_draw_arrow(_followed.car)


func _draw_dot(car: Car) -> void:
	var center: Vector2 = _to_map(_to_plane(_track.to_local(car.global_position)))
	_markers.draw_circle(center, DOT_RADIUS + 1.5, Color.BLACK, true, -1.0, true)
	_markers.draw_circle(center, DOT_RADIUS, car.body_color, true, -1.0, true)


func _draw_arrow(car: Car) -> void:
	var center: Vector2 = _to_map(_to_plane(_track.to_local(car.global_position)))
	var forward: Vector3 = _track.global_basis.inverse() * car.global_basis.z
	var angle: float = _to_plane(forward).angle()
	var shape: PackedVector2Array = []
	for corner: Vector2 in [Vector2(1.0, 0.0), Vector2(-0.8, 0.75), Vector2(-0.4, 0.0),
			Vector2(-0.8, -0.75)] as Array[Vector2]:
		shape.append(center + corner.rotated(angle) * ARROW_SIZE)
	_markers.draw_colored_polygon(shape, car.body_color)
	shape.append(shape[0])
	_markers.draw_polyline(shape, Color.WHITE, 1.5, true)


## Vue du dessus : l'avant (+Z) vers le haut, la gauche (+X) à gauche.
func _to_plane(point: Vector3) -> Vector2:
	return Vector2(-point.x, -point.z)


func _to_map(point: Vector2) -> Vector2:
	var available: Vector2 = size - Vector2.ONE * PADDING * 2.0
	var ratio: float = minf(available.x / _bounds.size.x, available.y / _bounds.size.y)
	return size * 0.5 + (point - _bounds.get_center()) * ratio
