class_name CopilotPanel
extends PanelContainer
## Annonces du copilote : une flèche qui tourne comme le virage, et sa description.

const ARROW_SIZE: float = 52.0
const ARROW_WIDTH: float = 7.0
const FONT_SIZE: int = 24
## Du virage rapide à l'épingle, puis la bosse.
const COLORS: Array[Color] = [
	Color(0.55, 0.95, 0.6), Color(1.0, 0.9, 0.4), Color(1.0, 0.62, 0.2), Color(1.0, 0.35, 0.3),
	Color(0.6, 0.85, 1.0),
]
## Au-delà, la flèche se refermerait sur elle-même (rad).
const MAX_BEND: float = 3.0

var _copilot: Copilot
var _tracker: LapTracker
var _note: Copilot.Note
var _arrow: Control = Control.new()
var _label: Label = Label.new()


func _ready() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	_arrow.custom_minimum_size = Vector2.ONE * ARROW_SIZE
	_arrow.draw.connect(_draw_arrow)
	row.add_child(_arrow)
	_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_label.custom_minimum_size.x = 230.0
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_label)
	hide()


func follow(tracker: LapTracker, line: TrackLine) -> void:
	_tracker = tracker
	_copilot = Copilot.new(line)
	show()


func _process(_delta: float) -> void:
	if not _tracker:
		return
	var note: Copilot.Note = null
	if not _tracker.is_finished and not _tracker.is_out:
		note = _copilot.next_note(_tracker.offset, _tracker.car.forward_speed)
	# Transparent plutôt que caché : les messages d'en dessous ne sautent pas.
	modulate.a = 1.0 if note else 0.0
	if not note:
		return
	_label.text = _copilot.announcement(note, _tracker.offset)
	if note != _note:
		_note = note
		_label.modulate = COLORS[note.kind]
		_arrow.queue_redraw()


func _draw_arrow() -> void:
	if not _note:
		return
	var bend: float = minf(_note.angle, MAX_BEND) * _note.side
	var points: PackedVector2Array = [Vector2.ZERO]
	var steps: int = 14
	for i: int in steps:
		# Droite au début, puis courbée. À l'écran, la gauche est à -X et le haut à -Y.
		var heading: float = bend * clampf((i - 3.0) / (steps - 5.0), 0.0, 1.0)
		points.append(points[-1] + Vector2(-sin(heading), -cos(heading)))
	var bounds: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	var room: float = ARROW_SIZE - ARROW_WIDTH * 2.6
	var scale_up: float = room / maxf(bounds.size.x, bounds.size.y)
	for i: int in points.size():
		points[i] = Vector2.ONE * ARROW_SIZE * 0.5 + (points[i] - bounds.get_center()) * scale_up
	var color: Color = COLORS[_note.kind]
	_arrow.draw_polyline(points, color, ARROW_WIDTH, true)
	var along: Vector2 = (points[-1] - points[-2]).normalized()
	var tip: Vector2 = points[-1] + along * ARROW_WIDTH * 1.4
	var side: Vector2 = along.orthogonal() * ARROW_WIDTH * 1.4
	_arrow.draw_colored_polygon([tip, points[-1] + side, points[-1] - side], color)
