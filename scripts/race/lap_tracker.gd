class_name LapTracker
extends RefCounted
## Suit une voiture : checkpoints, tours, temps et sens de marche.
##
## Les checkpoints doivent être franchis dans l'ordre et vers l'avant. Le n° 0 est la
## ligne : il ne valide un tour que si tous les autres ont été passés.

signal lap_completed(lap: int, time: float, is_best: bool)
signal finished(total_time: float)

## Au-delà de ce déplacement en un tick, c'est une téléportation ou une coupe.
const MAX_STEP: float = 5.0
const WRONG_WAY_DELAY: float = 0.6

var car: Car
## 0 avant le premier passage sur la ligne, puis 1 au premier tour.
var current_lap: int = 0
var lap_count: int = 0
var total_time: float = 0.0
var lap_time: float = 0.0
## Attente avant de partir (s) : le chrono ne tourne pas encore.
var start_delay: float = 0.0
var lap_times: PackedFloat64Array = []
var best_lap: float = INF
## Pénalités (s), ajoutées au temps total à l'arrivée.
var penalty: float = 0.0
var is_finished: bool = false
## Éliminée : elle ne progresse plus.
var is_out: bool = false
## Monde ouvert : ni tours, ni sens de marche.
var is_free: bool = false
var is_wrong_way: bool = false
var next_checkpoint: int = 0
## Distance depuis la ligne, le long de la piste (m).
var offset: float = 0.0
## Écart au milieu de piste (m), positif vers la gauche.
var lateral: float = 0.0

var _track: Track
var _checkpoints: PackedFloat32Array
var _wrong_way_timer: float = 0.0


func _init(tracked_car: Car, track: Track, laps: int) -> void:
	car = tracked_car
	lap_count = laps
	_track = track
	car.teleported.connect(_locate)
	_checkpoints = track.checkpoint_offsets()
	_locate()


func update(delta: float) -> void:
	if is_free:
		total_time += delta if not is_finished else 0.0
		return
	var previous: float = offset
	offset = _track.offset_near(car.global_position, previous)
	lateral = _track.lateral_of(car.global_position, offset)
	_update_wrong_way(delta)
	if is_finished or is_out:
		return
	if start_delay > 0.0:
		start_delay -= delta
		return
	total_time += delta
	lap_time += delta
	var step: float = _track.signed_distance(previous, offset)
	if step <= 0.0 or step > MAX_STEP or not _track.is_inside(car.global_position, offset):
		return
	var beyond: float = _track.signed_distance(_checkpoints[next_checkpoint], offset)
	if beyond >= 0.0 and beyond < step:
		# Instant exact du franchissement, entre deux ticks.
		_pass_checkpoint(delta * beyond / step)


## Distance de course parcourue, pour le classement. Bornée par les checkpoints validés.
func progress() -> float:
	var last: int = _last_checkpoint()
	return (current_lap - 1) * _track.line.length + _checkpoints[last] + _beyond_last(last)


## La voiture vient d'être posée ailleurs par les règles : elle repart de là.
func resume_here() -> void:
	current_lap = maxi(current_lap, 1)
	next_checkpoint = 0
	for i: int in range(1, _checkpoints.size()):
		if _checkpoints[i] > offset:
			next_checkpoint = i
			break


## Où replacer la voiture : au plus près, sans dépasser le prochain checkpoint.
func respawn_offset() -> float:
	var last: int = _last_checkpoint()
	return _checkpoints[last] + _beyond_last(last)


## Recherche complète, nécessaire après une téléportation.
func _locate() -> void:
	if is_free:
		return
	offset = _track.offset_of(car.global_position)
	lateral = _track.lateral_of(car.global_position, offset)


func _pass_checkpoint(time_since: float) -> void:
	var is_line: bool = next_checkpoint == 0
	var is_summit: bool = _track.is_climb() and next_checkpoint == _checkpoints.size() - 1
	next_checkpoint = (next_checkpoint + 1) % _checkpoints.size()
	if is_summit:
		_complete_lap(time_since)
	if not is_line:
		return
	if current_lap > 0 and not _track.is_climb():
		_complete_lap(time_since)
	if not is_finished:
		current_lap += 1


func _complete_lap(time_since: float) -> void:
	var time: float = lap_time - time_since
	var is_best: bool = time < best_lap
	lap_times.append(time)
	best_lap = minf(best_lap, time)
	lap_time = time_since
	if current_lap >= lap_count:
		is_finished = true
		total_time += penalty - time_since
		lap_time = time
	lap_completed.emit(current_lap, time, is_best)
	if is_finished:
		finished.emit(total_time)


func _update_wrong_way(delta: float) -> void:
	var direction: Vector3 = _track.global_basis * _track.line.direction_at(offset)
	var facing_back: bool = car.global_basis.z.dot(direction) < -0.2
	var advancing: bool = car.linear_velocity.dot(direction) > 1.0
	_wrong_way_timer = _wrong_way_timer + delta if facing_back and not advancing else 0.0
	is_wrong_way = _wrong_way_timer >= WRONG_WAY_DELAY


func _last_checkpoint() -> int:
	return posmod(next_checkpoint - 1, _checkpoints.size())


## Distance au-delà du dernier checkpoint validé, limitée au suivant.
func _beyond_last(last: int) -> float:
	var gap: float = _checkpoints[1] - _checkpoints[0]
	return clampf(_track.signed_distance(_checkpoints[last], offset), 0.0, gap - 0.5)
