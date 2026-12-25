class_name CityMap
extends CanvasLayer
## Grande carte de la ville, en plein écran. Le jeu attend ; un clic ou la validation pose un
## repère, et l'itinéraire s'affiche sur le petit plan.

const HELP: String = "Clic, ou flèches puis Entrée : poser un repère     Retour arrière : l'enlever, " \
		+ "ou abandonner la mission     Échap : revenir"
const CURSOR_SPEED: float = 420.0
const MARGIN: float = 60.0

var _activities: CityActivities
var _plan: Minimap = Minimap.new()
var _cursor: Control = Control.new()
var _track: Track
var _trackers: Array[LapTracker] = []
var _player: LapTracker


func _init(activities: CityActivities, track: Track, trackers: Array[LapTracker], player: LapTracker) -> void:
	_activities = activities
	_track = track
	_trackers = trackers
	_player = player


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.03, 0.06, 0.12, 0.93)
	_fill(self, back, 0.0)
	var markers: Control = Control.new()
	markers.name = "Markers"
	_plan.add_child(markers)
	markers.set_anchors_preset(Control.PRESET_FULL_RECT)
	markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plan.has_labels = true
	_fill(self, _plan, MARGIN)
	_plan.setup(_track, _trackers, _player)
	_plan.show_activities(_activities)
	_plan.gui_input.connect(_on_plan_input)
	_plan.add_child(_cursor)
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.draw.connect(func() -> void:
		_cursor.draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 28, Color.WHITE, 2.0, true)
		_cursor.draw_line(Vector2(-19.0, 0.0), Vector2(19.0, 0.0), Color.WHITE, 1.5)
		_cursor.draw_line(Vector2(0.0, -19.0), Vector2(0.0, 19.0), Color.WHITE, 1.5))
	var help: Label = Label.new()
	help.text = HELP
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override(&"font_size", 18)
	add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 18)


func open() -> void:
	if visible or get_tree().paused:
		return
	get_tree().paused = true
	show()
	_cursor.position = _plan.map_of(_player.car.global_position)


func close() -> void:
	hide()
	get_tree().paused = false


## Avant les autres : sinon Échap ouvrirait aussi la pause.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("map") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_accept"):
		choose(_cursor.position)
	elif event.is_action_pressed("ui_text_backspace"):
		if _activities.waypoint.is_finite():
			_activities.set_waypoint(Vector3.INF)
		else:
			_activities.jobs.abandon()
		_activities.refresh_route()
	elif event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	var way: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	_cursor.position = (_cursor.position + way * CURSOR_SPEED * delta).clamp(Vector2.ZERO, _plan.size)


## `spot` : point de la carte, en pixels.
func choose(spot: Vector2) -> void:
	_cursor.position = spot
	_activities.set_waypoint(_plan.place_of(spot))
	_activities.refresh_route()


func _on_plan_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		choose(click.position)


func _fill(parent: Node, control: Control, margin: float) -> void:
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(margin))
