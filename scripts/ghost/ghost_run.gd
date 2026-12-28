class_name GhostRun
extends Node
## Enregistre les tours du joueur et rejoue le meilleur sous forme de fantôme.

signal record_beaten(lap_time: float)

const SAMPLE_INTERVAL: float = 0.05
## Un tour à peine commencé peut encore changer de conduite (s).
const STYLE_GRACE: float = 0.1

## Choix du joueur, conservé d'une course à l'autre.
static var _is_ghost_wanted: bool = true

## Meilleur tour connu, ou null.
var record: LapRecording

## Autres fantômes à suivre : médaille ou tour d'un ami.
var _rivals: Dictionary[GhostCar, LapRecording] = {}
var _medal_ghost: GhostCar
var _tracker: LapTracker
var _track: Track
var _track_id: String
var _car_id: String
var _current: LapRecording = LapRecording.new()
## Distance depuis la ligne (m), négative avant le premier passage.
var _distance: float = 0.0
var _previous_offset: float = 0.0
var _next_sample_time: float = 0.0
var _style: DrivingStyle.Kind
## Tour couru dans deux styles de conduite : il ne compte pour aucun.
var _is_mixed: bool = false

@onready var _ghost: GhostCar = $GhostCar


func setup(tracker: LapTracker, track: Track, track_id: String) -> void:
	_tracker = tracker
	_track = track
	_track_id = track_id
	_car_id = RecordBook.id_of(tracker.car.specs)
	_load_record()
	_previous_offset = tracker.offset
	_distance = track.signed_distance(0.0, tracker.offset)
	_ghost.copy_car(tracker.car)
	_ghost.hide()
	tracker.lap_completed.connect(_on_lap_completed)


## Appelé à chaque tick de course, une fois le chrono à jour.
func update() -> void:
	if _tracker.is_finished or _tracker.is_out:
		_ghost.hide()
		for ghost: GhostCar in _rivals:
			ghost.hide()
		return
	if DrivingStyle.choice != _style:
		_is_mixed = _tracker.lap_time > STYLE_GRACE
		_load_record()
	_distance += _track.signed_distance(_previous_offset, _tracker.offset)
	_previous_offset = _tracker.offset
	if _tracker.lap_time >= _next_sample_time:
		_add_sample(_tracker.lap_time)
		_next_sample_time = _tracker.lap_time + SAMPLE_INTERVAL
	_move_ghost(_ghost, record)
	for ghost: GhostCar in _rivals:
		_move_ghost(ghost, _rivals[ghost])


func _load_record() -> void:
	_style = DrivingStyle.choice
	record = RecordBook.load_record(_track_id, _track.signature(), _car_id)


func add_rival(recording: LapRecording, color: Color) -> GhostCar:
	var ghost: GhostCar = GhostCar.new()
	ghost.color = color
	add_child(ghost)
	ghost.copy_car(_tracker.car)
	ghost.hide()
	_rivals[ghost] = recording
	return ghost


## Un seul fantôme de médaille à la fois. `recording` vide = plus aucun.
func show_medal(recording: LapRecording, color: Color) -> void:
	if _medal_ghost:
		_rivals.erase(_medal_ghost)
		_medal_ghost.queue_free()
	_medal_ghost = add_rival(recording, color) if recording else null


## Retard sur le record au même endroit (s), négatif en avance. NAN sans record.
func delta_to_record() -> float:
	return _tracker.lap_time - record.time_at(_distance) if record else NAN


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ghost"):
		_is_ghost_wanted = not _is_ghost_wanted


func _add_sample(time: float) -> void:
	_current.add(time, _distance, _tracker.car.global_transform)


func _move_ghost(ghost: GhostCar, recording: LapRecording) -> void:
	var was_visible: bool = ghost.visible
	# Un fantôme arrivé avant le joueur disparaît à la ligne.
	ghost.visible = _is_ghost_wanted and recording != null \
			and _tracker.lap_time <= recording.lap_time
	if not ghost.visible:
		return
	var pose: Transform3D = recording.pose_at(_tracker.lap_time)
	var has_jumped: bool = ghost.global_position.distance_to(pose.origin) > 5.0
	ghost.global_transform = pose
	if has_jumped or not was_visible:
		ghost.reset_physics_interpolation()
	ghost.fade_near(_tracker.car.global_position)


func _on_lap_completed(_lap: int, time: float, _is_best: bool) -> void:
	_distance = _track.line.finish()
	# Le passage de la ligne tombe entre deux ticks : dernier point au temps exact.
	if time > _next_sample_time - SAMPLE_INTERVAL:
		_add_sample(time)
	_current.lap_time = time
	if not _is_mixed and (not record or time < record.lap_time):
		record = _current
		RecordBook.save_record(_track_id, _track.signature(), _car_id, record)
		record_beaten.emit(time)
	_is_mixed = false
	_current = LapRecording.new()
	_next_sample_time = 0.0
	_previous_offset = _tracker.offset
	_distance = _track.signed_distance(0.0, _tracker.offset)
