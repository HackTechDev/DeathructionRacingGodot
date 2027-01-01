class_name ReplayPlayer
extends Node3D
## Rejoue les meilleurs moments d'une partie, le jeu étant en pause.
## Reste actif pendant la pause ; rend les voitures dans leur état à la fin.

signal finished

## Durée du film montrée avant et après l'instant fort (s).
const LEAD_TIME: float = 2.6
const TAIL_TIME: float = 1.9
## Le ralenti entoure l'instant fort (s de film).
const SLOW_BEFORE: float = 0.45
const SLOW_AFTER: float = 0.7
const SLOW_SPEED: float = 0.25

var _recorder: ReplayRecorder
var _moments: Array[Highlight] = []
var _current: int = 0
## Position dans le film, en échantillons.
var _index: float = 0.0
var _is_boomed: bool = false
var _debris: Array[ReplayDebris] = []

@onready var _camera: ReplayCamera = $ReplayCamera
@onready var _screen: CanvasLayer = $Screen
@onready var _title: Label = %MomentTitle
@onready var _counter: Label = %Counter
@onready var _photo: PhotoMode = $PhotoMode
@onready var _boom: AudioStreamPlayer = $Boom


func _ready() -> void:
	# Le film s'arrête le temps de la photo.
	_photo.closed.connect(func() -> void:
		set_process(true)
		set_process_unhandled_input(true))
	_screen.hide()
	set_process(false)
	set_process_unhandled_input(false)


## Faux s'il n'y a rien à revoir.
func play(recorder: ReplayRecorder, moments: Array[Highlight]) -> bool:
	_recorder = recorder
	_moments = moments
	if _moments.is_empty():
		return false
	_boom.stream = SoundBank.impact()
	get_tree().paused = true
	for recording: CarRecording in recorder.recordings:
		recording.begin()
		recording.car.set_effects_always_active(true)
		recording.part_lost.connect(_on_part_lost)
	recorder.props.shattered.connect(_on_prop_shattered)
	_screen.show()
	_camera.make_current()
	set_process(true)
	set_process_unhandled_input(true)
	_show_moment(0)
	return true


func stop() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	_clear_debris()
	for recording: CarRecording in _recorder.recordings:
		recording.part_lost.disconnect(_on_part_lost)
		recording.car.set_effects_always_active(false)
		recording.finish()
	_recorder.props.shattered.disconnect(_on_prop_shattered)
	_recorder.props.finish()
	_screen.hide()
	get_tree().paused = false
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		stop()
	elif event.is_action_pressed("ui_accept"):
		_show_next()
	elif event.is_action_pressed("photo"):
		set_process(false)
		set_process_unhandled_input(false)
		_photo.open()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var moment: Highlight = _moments[_current]
	var gap: float = (_index - moment.index) * _recorder.step
	var speed: float = 1.0
	if gap > -SLOW_BEFORE and gap < SLOW_AFTER:
		speed = SLOW_SPEED
	var film_delta: float = delta * speed
	_index += film_delta / _recorder.step
	if gap > TAIL_TIME or _index >= _recorder.sample_count() - 1:
		_show_next()
		return
	for recording: CarRecording in _recorder.recordings:
		recording.play_to(_index)
	_recorder.props.play_to(_index)
	for debris: ReplayDebris in _debris:
		debris.advance(film_delta)
	if gap >= 0.0 and not _is_boomed:
		_is_boomed = true
		if SoundBank.is_audible and moment.stunt_points == 0 \
				and moment.score != ReplayRecorder.FINISH_SCORE:
			_boom.play()
	_camera.update(delta)


func _show_next() -> void:
	if _current + 1 < _moments.size():
		_show_moment(_current + 1)
	else:
		stop()


func _show_moment(number: int) -> void:
	_current = number
	_is_boomed = false
	_clear_debris()
	var moment: Highlight = _moments[number]
	_index = maxf(moment.index - LEAD_TIME / _recorder.step, 0.0)
	_title.text = moment.title
	_counter.text = "%d / %d" % [number + 1, _moments.size()]
	_recorder.props.seek(_index)
	var spot: Vector3 = Vector3.ZERO
	for recording: CarRecording in _recorder.recordings:
		recording.seek(_index)
		if recording.car == moment.car:
			spot = recording.position_at(moment.index)
	_camera.frame(moment.car, spot, number % 2 == 1)


func _on_part_lost(car: Car, part: MeshInstance3D) -> void:
	_throw(part, car.pose_of(part), _velocity_of(car), car.global_position.y - car.specs.center_of_mass_height)


func _on_prop_shattered(prop: Breakable, velocity: Vector3) -> void:
	for piece: MeshInstance3D in prop.pieces():
		_throw(piece, piece.global_transform, velocity, prop.global_position.y)


func _throw(part: MeshInstance3D, pose: Transform3D, velocity: Vector3, ground: float) -> void:
	var debris: ReplayDebris = ReplayDebris.new()
	add_child(debris)
	debris.throw(part, pose, velocity, ground)
	_debris.append(debris)


func _velocity_of(car: Car) -> Vector3:
	for recording: CarRecording in _recorder.recordings:
		if recording.car == car:
			return (recording.position_at(_index) - recording.position_at(_index - 1.0)) \
					/ _recorder.step
	return Vector3.ZERO


func _clear_debris() -> void:
	for debris: ReplayDebris in _debris:
		debris.queue_free()
	_debris.clear()
