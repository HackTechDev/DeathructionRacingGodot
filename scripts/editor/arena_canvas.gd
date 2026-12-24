class_name ArenaCanvas
extends Control
## Plan de l'arène vue du dessus : on y pose, déplace et supprime les pièces à la souris.

signal selection_changed(index: int)
## Une pièce bouge. `is_over` : le geste est terminé.
signal edited(is_over: bool)

const GRID_STEP: float = 10.0
## Espace gardé autour de l'enceinte (m).
const BORDER: float = 8.0
const MIN_GRAB: float = 10.0
const BACK_COLOR: Color = Color(0.1, 0.11, 0.13)
const GROUND_COLOR: Color = Color(0.3, 0.31, 0.34)
const BAND_COLOR: Color = Color(1.0, 0.8, 0.25, 0.28)
const WALL_COLOR: Color = Color(0.85, 0.3, 0.2)
const GRID_COLOR: Color = Color(1.0, 1.0, 1.0, 0.05)
const SELECTED_COLOR: Color = Color(1.0, 0.8, 0.25)

var design: ArenaDesign: set = _set_design
var selected: int = -1
## Modèle posé par le prochain clic, rang dans ArenaPiece.KINDS.
var next_kind: int = 0

var _is_dragging: bool = false
## Écart entre la souris et le milieu de la pièce prise (m).
var _grip: Vector3 = Vector3.ZERO
var _outline: PackedVector3Array = []


func _ready() -> void:
	resized.connect(queue_redraw)


## À appeler quand l'arène a changé ailleurs que sur le plan.
func refresh() -> void:
	_outline = design.outline()
	queue_redraw()


func remove_selected() -> void:
	if selected < 0:
		return
	design.pieces.remove_at(selected)
	_is_dragging = false
	_select(-1)
	_announce(true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _is_dragging:
		design.pieces[selected].place = _snapped(
				_to_world((event as InputEventMouseMotion).position) + _grip)
		_announce(false)
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if not click:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_press(click.position)
		elif _is_dragging:
			_is_dragging = false
			_announce(true)
	elif click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		var index: int = _piece_at(click.position)
		if index >= 0:
			_select(index)
			remove_selected()
	else:
		return
	accept_event()


## Un clic prend une pièce, ou en pose une nouvelle au sol.
func _press(place: Vector2) -> void:
	grab_focus()
	var index: int = _piece_at(place)
	var spot: Vector3 = _to_world(place)
	if index < 0 and design.pieces.size() < ArenaDesign.MAX_PIECES \
			and spot.length() < design.radius:
		design.pieces.append(ArenaPiece.new(next_kind, _snapped(spot)))
		index = design.pieces.size() - 1
	_select(index)
	_is_dragging = index >= 0
	if _is_dragging:
		_grip = design.pieces[index].place - spot
		_announce(false)


func _snapped(place: Vector3) -> Vector3:
	return ArenaDesign.clamped(place.snappedf(0.5))


func _announce(is_over: bool) -> void:
	queue_redraw()
	edited.emit(is_over)


func _select(index: int) -> void:
	selected = index
	selection_changed.emit(index)
	queue_redraw()


## Pièce sous la souris : la plus petite l'emporte, une plaque peut en porter d'autres.
func _piece_at(place: Vector2) -> int:
	var best: int = -1
	for i: int in design.pieces.size():
		var piece: ArenaPiece = design.pieces[i]
		var reach: float = maxf(piece.radius() * _scale(), MIN_GRAB)
		if _to_screen(piece.place).distance_to(place) < reach \
				and (best < 0 or piece.radius() <= design.pieces[best].radius()):
			best = i
	return best


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK_COLOR)
	if not design or _outline.is_empty():
		return
	var wall: PackedVector2Array = []
	var band: PackedVector2Array = []
	for point: Vector3 in _outline:
		wall.append(_to_screen(point))
		band.append(_to_screen(point * (1.0 - ArenaDesign.START_BAND / point.length())))
	draw_colored_polygon(wall, GROUND_COLOR)
	_draw_grid()
	wall.append(wall[0])
	band.append(band[0])
	draw_polyline(band, BAND_COLOR, 2.0, true)
	draw_polyline(wall, WALL_COLOR, 4.0, true)
	draw_circle(_to_screen(Vector3.ZERO), ArenaDesign.CENTER_ROOM * _scale(), BAND_COLOR, false, 2.0)
	for want_patch: bool in [true, false] as Array[bool]:
		for i: int in design.pieces.size():
			if (design.pieces[i].group() == ArenaPiece.PATCH) == want_patch:
				_draw_piece(design.pieces[i], i == selected)


func _draw_grid() -> void:
	var count: int = floori(design.radius / GRID_STEP)
	for i: int in range(-count, count + 1):
		var at: float = i * GRID_STEP
		var reach: float = design.radius
		draw_line(_to_screen(Vector3(at, 0.0, -reach)), _to_screen(Vector3(at, 0.0, reach)), GRID_COLOR)
		draw_line(_to_screen(Vector3(-reach, 0.0, at)), _to_screen(Vector3(reach, 0.0, at)), GRID_COLOR)


func _draw_piece(piece: ArenaPiece, is_selected: bool) -> void:
	var middle: Vector2 = _to_screen(piece.place)
	var reach: float = piece.radius() * _scale()
	var ends: PackedVector3Array = piece.ends()
	if not ends[0].is_equal_approx(ends[1]):
		draw_line(_to_screen(ends[0]), _to_screen(ends[1]), Color(piece.color(), 0.35), reach * 2.0)
	draw_circle(middle, reach, piece.color())
	# Trait vers l'avant : le sens compte pour un tremplin ou une bande de turbo.
	var tip: Vector2 = _to_screen(piece.pose() * (Vector3.BACK * piece.radius()))
	draw_line(middle, tip, Color(0.0, 0.0, 0.0, 0.7), 2.0, true)
	if is_selected:
		draw_circle(middle, reach + 4.0, SELECTED_COLOR, false, 3.0, true)
		draw_string(get_theme_default_font(), middle + Vector2(reach + 9.0, 5.0),
				piece.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15)


## Pixels par mètre : l'arène remplit toujours le plan.
func _scale() -> float:
	return minf(size.x, size.y) * 0.5 / (design.radius + BORDER)


## Même orientation que les cartes : +Z vers le haut, +X à gauche.
func _to_screen(place: Vector3) -> Vector2:
	return Vector2(-place.x, -place.z) * _scale() + size * 0.5


func _to_world(place: Vector2) -> Vector3:
	var plane: Vector2 = (place - size * 0.5) / _scale()
	return Vector3(-plane.x, 0.0, -plane.y)


func _set_design(value: ArenaDesign) -> void:
	design = value
	_is_dragging = false
	selected = -1
	selection_changed.emit(-1)
