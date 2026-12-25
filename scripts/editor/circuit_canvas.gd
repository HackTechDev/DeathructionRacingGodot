class_name CircuitCanvas
extends Control
## Plan du circuit vu du dessus : on y déplace, ajoute et supprime les points à la souris.

signal selection_changed(index: int)
## Le tracé bouge. `is_over` : le geste est terminé.
signal edited(is_over: bool)

const GRID_STEP: float = 50.0
const POINT_RADIUS: float = 8.0
const GRAB_RADIUS: float = 14.0
const ZOOM_STEP: float = 1.15
const ZOOMS: Vector2 = Vector2(0.25, 6.0)
const PREVIEW_STEP: float = 4.0
const BACK_COLOR: Color = Color(0.16, 0.24, 0.16)
const DESERT_BACK_COLOR: Color = Color(0.32, 0.25, 0.17)
const SNOW_BACK_COLOR: Color = Color(0.36, 0.42, 0.5)
const GRID_COLOR: Color = Color(1.0, 1.0, 1.0, 0.06)
const RUNOFF_COLOR: Color = Color(0.3, 0.44, 0.26)
const ROAD_COLOR: Color = Color(0.36, 0.36, 0.4)
const LINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.35)
const START_COLOR: Color = Color(1.0, 0.8, 0.25)
const POINT_COLOR: Color = Color(0.95, 0.95, 1.0)
const HIGH_COLOR: Color = Color(1.0, 0.45, 0.3)

var design: CircuitDesign: set = _set_design
var selected: int = -1

var _center: Vector2 = Vector2.ZERO
## Pixels par mètre.
var _zoom: float = 1.0
var _is_dragging: bool = false
var _is_panning: bool = false
var _outline: PackedVector2Array = []


## Cadre tout le circuit.
func fit() -> void:
	var bounds: Rect2 = Rect2(_to_plane(design.points[0]), Vector2.ZERO)
	for point: Vector3 in design.points:
		bounds = bounds.expand(_to_plane(point))
	bounds = bounds.grow(60.0)
	_center = bounds.get_center()
	_zoom = clampf(minf(size.x / bounds.size.x, size.y / bounds.size.y), ZOOMS.x, ZOOMS.y)
	refresh()


## À appeler quand le circuit a changé ailleurs que sur le plan.
func refresh() -> void:
	_outline.clear()
	var curve: Curve3D = design.curve()
	var length: float = curve.get_baked_length()
	var count: int = maxi(ceili(length / PREVIEW_STEP), 8)
	for i: int in count + 1:
		_outline.append(_to_plane(curve.sample_baked(length * i / count)))
	queue_redraw()


func remove_selected() -> void:
	if selected < 0 or design.points.size() <= CircuitDesign.MIN_POINTS:
		return
	design.points.remove_at(selected)
	_select(mini(selected, design.points.size() - 1))
	_announce(true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_on_motion(event as InputEventMouseMotion)


func _on_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position)
			elif _is_dragging:
				_is_dragging = false
				_announce(true)
		MOUSE_BUTTON_RIGHT:
			if event.pressed and _point_at(event.position) >= 0:
				_select(_point_at(event.position))
				remove_selected()
		MOUSE_BUTTON_MIDDLE:
			_is_panning = event.pressed
		MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(event.position, ZOOM_STEP)
		MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(event.position, 1.0 / ZOOM_STEP)
		_:
			return
	accept_event()


## Un clic prend un point, en ajoute un sur la piste, ou déplace la vue.
func _press(place: Vector2) -> void:
	grab_focus()
	var index: int = _point_at(place)
	if index < 0 and design.points.size() < CircuitDesign.MAX_POINTS:
		index = _insert_at(place)
	_select(index)
	_is_dragging = index >= 0
	_is_panning = index < 0


func _on_motion(event: InputEventMouseMotion) -> void:
	if not event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE):
		_is_panning = false
	if _is_dragging:
		var place: Vector3 = _to_world(event.position)
		place.y = design.points[selected].y
		design.points[selected] = CircuitDesign.clamped(place.snappedf(1.0))
		_announce(false)
	elif _is_panning:
		_center -= event.relative / _zoom
		queue_redraw()


func _announce(is_over: bool) -> void:
	refresh()
	edited.emit(is_over)


func _select(index: int) -> void:
	selected = index
	selection_changed.emit(index)
	queue_redraw()


func _point_at(place: Vector2) -> int:
	var best: int = -1
	var best_distance: float = GRAB_RADIUS
	for i: int in design.points.size():
		var distance: float = _to_screen(_to_plane(design.points[i])).distance_to(place)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## Ajoute un point sur la piste, sous la souris. Renvoie -1 si le clic est à côté.
func _insert_at(place: Vector2) -> int:
	var curve: Curve3D = design.curve()
	var ground: Vector3 = _to_world(place)
	var offset: float = curve.get_closest_offset(ground)
	var on_track: Vector3 = curve.sample_baked(offset)
	if Vector2(on_track.x - ground.x, on_track.z - ground.z).length() > design.road_width * 0.5 + 4.0 / _zoom:
		return -1
	# Le nouveau point prend place après ceux déjà dépassés.
	var index: int = 1
	while index < design.points.size() \
			and curve.get_closest_offset(design.points[index]) < offset:
		index += 1
	design.points.insert(index, CircuitDesign.clamped(on_track.snappedf(1.0)))
	_announce(true)
	return index


func _zoom_at(place: Vector2, factor: float) -> void:
	var before: Vector2 = _center + (place - size * 0.5) / _zoom
	_zoom = clampf(_zoom * factor, ZOOMS.x, ZOOMS.y)
	_center = before - (place - size * 0.5) / _zoom
	queue_redraw()


func _draw() -> void:
	if not design or _outline.is_empty():
		return
	var back: Color = DESERT_BACK_COLOR if design.is_desert else BACK_COLOR
	if design.surface == CircuitDesign.Surface.SNOW:
		back = SNOW_BACK_COLOR
	draw_rect(Rect2(Vector2.ZERO, size), back)
	_draw_grid()
	var path: PackedVector2Array = []
	for point: Vector2 in _outline:
		path.append(_to_screen(point))
	draw_polyline(path, RUNOFF_COLOR,
			(design.road_width + design.runoff_width * 2.0) * _zoom, true)
	draw_polyline(path, ROAD_COLOR, design.road_width * _zoom, true)
	draw_polyline(path, LINE_COLOR, 1.5, true)
	_draw_start(path)
	for i: int in design.points.size():
		_draw_point(i)


func _draw_grid() -> void:
	var step: float = GRID_STEP * _zoom
	var origin: Vector2 = _to_screen(Vector2.ZERO)
	var x: float = fposmod(origin.x, step)
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), GRID_COLOR)
		x += step
	var y: float = fposmod(origin.y, step)
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), GRID_COLOR)
		y += step


## Ligne de départ, et flèche dans le sens de la course.
func _draw_start(path: PackedVector2Array) -> void:
	var along: Vector2 = (path[1] - path[0]).normalized()
	var across: Vector2 = along.orthogonal() * (design.road_width * 0.5 * _zoom + 4.0)
	draw_line(path[0] - across, path[0] + across, START_COLOR, 4.0, true)
	var tip: Vector2 = path[0] + along * 46.0
	draw_line(path[0] + along * 14.0, tip, START_COLOR, 3.0, true)
	draw_polyline([tip - along * 10.0 + along.orthogonal() * 8.0, tip,
			tip - along * 10.0 - along.orthogonal() * 8.0], START_COLOR, 3.0, true)


func _draw_point(index: int) -> void:
	var point: Vector3 = design.points[index]
	var place: Vector2 = _to_screen(_to_plane(point))
	var color: Color = POINT_COLOR.lerp(HIGH_COLOR, point.y / CircuitDesign.MAX_HEIGHT)
	draw_circle(place, POINT_RADIUS + 2.0, Color(0.0, 0.0, 0.0, 0.6))
	draw_circle(place, POINT_RADIUS, START_COLOR if index == selected else color)
	if point.y > 0.0:
		draw_string(get_theme_default_font(), place + Vector2(13.0, 5.0),
				"%d m" % roundi(point.y), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)


## Même orientation que les cartes : +Z vers le haut, +X à gauche.
func _to_plane(point: Vector3) -> Vector2:
	return Vector2(-point.x, -point.z)


func _to_screen(plane: Vector2) -> Vector2:
	return (plane - _center) * _zoom + size * 0.5


func _to_world(place: Vector2) -> Vector3:
	var plane: Vector2 = _center + (place - size * 0.5) / _zoom
	return Vector3(-plane.x, 0.0, -plane.y)


func _set_design(value: CircuitDesign) -> void:
	design = value
	selected = -1
	selection_changed.emit(-1)
