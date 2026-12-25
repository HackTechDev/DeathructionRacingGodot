class_name Minimap
extends TrackOutline
## Plan fixe du circuit vu du dessus (axe +Z vers le haut), avec les voitures.

const DOT_RADIUS: float = 5.0
const ARROW_SIZE: float = 9.0
const ROUTE_COLOR: Color = Color(1.0, 0.35, 0.75)
const LABEL_SIZE: int = 15

## Vrai sur la grande carte : chaque repère porte son nom.
var has_labels: bool = false

var _track: Track
var _trackers: Array[LapTracker] = []
var _followed: LapTracker
## Missions et itinéraire d'une ville ouverte, ou null.
var _activities: CityActivities

## Dessinées à part : le tracé, lui, n'est redessiné que si la carte change de taille.
@onready var _markers: Control = $Markers


func _ready() -> void:
	_markers.draw.connect(_draw_markers)


## `trackers` est partagé avec la course : les voitures sont lues à chaque image.
func setup(track: Track, trackers: Array[LapTracker], followed: LapTracker) -> void:
	_track = track
	_trackers = trackers
	_followed = followed
	is_closed = not track.is_climb()
	show_line(track.line.positions if is_closed else track.line.positions.slice(
			0, roundi(track.line.course / track.line.spacing) + 1))
	if track.is_open_world:
		has_start_line = false
		show_streets(track.side_streets())


func show_activities(activities: CityActivities) -> void:
	_activities = activities


## Point de la carte (pixels) d'une place du monde, et l'inverse.
func map_of(place: Vector3) -> Vector2:
	return _to_map(_to_plane(_track.to_local(place)))


func place_of(spot: Vector2) -> Vector3:
	var plane: Vector2 = (spot - size * 0.5) / _map_scale() + _bounds.get_center()
	return _track.to_global(Vector3(-plane.x, 0.0, -plane.y))


func _process(_delta: float) -> void:
	if _track:
		_markers.queue_redraw()


func _draw_markers() -> void:
	if _activities:
		_draw_activities()
	for tracker: LapTracker in _trackers:
		if tracker != _followed and not tracker.car.is_retired:
			_draw_dot(tracker.car)
	# En dernier, pour rester visible au-dessus des autres.
	if _followed:
		_draw_arrow(_followed.car)


func _draw_activities() -> void:
	var points: PackedVector2Array = []
	for place: Vector3 in _activities.route:
		points.append(map_of(place))
	if points.size() > 1:
		_markers.draw_polyline(points, ROUTE_COLOR, 4.0, true)
	for pin: CityPin in _activities.pins():
		var center: Vector2 = map_of(pin.place)
		var half: float = 7.0 if has_labels else 5.0
		var shape: PackedVector2Array = [center + Vector2(0.0, -half), center + Vector2(half, 0.0),
			center + Vector2(0.0, half), center + Vector2(-half, 0.0)]
		_markers.draw_colored_polygon(shape, pin.color)
		shape.append(shape[0])
		_markers.draw_polyline(shape, Color.BLACK, 1.5, true)
		if has_labels:
			_markers.draw_string_outline(get_theme_default_font(), center + Vector2(12.0, 5.0), pin.label,
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE, 5, Color.BLACK)
			_markers.draw_string(get_theme_default_font(), center + Vector2(12.0, 5.0), pin.label,
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE, pin.color)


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
