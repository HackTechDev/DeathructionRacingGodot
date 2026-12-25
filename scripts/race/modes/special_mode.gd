class_name SpecialMode
extends RaceMode
## Spéciale de rallye : départs décalés, un seul passage, et le chrono pour seul adversaire.
## Le classement porte sur le temps cumulé de toutes les spéciales.

## Temps entre deux départs (s).
const START_INTERVAL: float = 5.0
## Une voiture avance jusqu'à la ligne ce temps avant de partir (s).
const LINE_UP_TIME: float = 1.5
## Le joueur a quelqu'un à rattraper, et quelqu'un derrière lui.
const PLAYER_SLOT: int = 2
## Au départ, l'allure d'une voiture ne dit encore rien : on suppose ceci (m et m/s).
const ASSUMED_DISTANCE: float = 250.0
const ASSUMED_SPEED: float = 25.0

var rally: RallyEvent

var _track: Track
var _healths: Dictionary[LapTracker, float] = {}
var _waiting: Array[LapTracker] = []
var _last_second: int = 0


func _init(event: RallyEvent) -> void:
	rally = event


func setup(trackers: Array[LapTracker], player: LapTracker, track: Track) -> void:
	super(trackers, player, track)
	_track = track
	for i: int in trackers.size():
		var tracker: LapTracker = trackers[i]
		tracker.start_delay = i * START_INTERVAL
		tracker.car.damage.start_worn(rally.health_of(tracker.car.driver_name))


func start() -> void:
	for tracker: LapTracker in _trackers:
		if tracker.start_delay > 0.0:
			tracker.car.is_held = true
			_waiting.append(tracker)


func update(_delta: float) -> void:
	# Ce qui arrive après la ligne ne compte plus.
	for tracker: LapTracker in _trackers:
		if tracker.is_finished and not _healths.has(tracker):
			_healths[tracker] = tracker.car.damage.health()
	for tracker: LapTracker in _waiting.duplicate():
		if tracker.start_delay <= 0.0:
			_waiting.erase(tracker)
			tracker.car.is_held = false
			if tracker == _player:
				announced.emit("Partez !")
		elif tracker.start_delay < LINE_UP_TIME and not _is_on_line(tracker):
			tracker.car.place_at(_track.grid_transform(0))
	var second: int = ceili(_player.start_delay)
	if second != _last_second and second > 0:
		announced.emit("Votre départ dans %d s" % second)
	_last_second = second


func lap_count(_chosen: int, _car_count: int) -> int:
	return 1


func player_slot(_wanted: int) -> int:
	return PLAYER_SLOT


func has_pit_stops() -> bool:
	return false


func has_fitted_tires() -> bool:
	return true


func has_open_pits() -> bool:
	return false


func has_marshal() -> bool:
	return false


func has_grudges() -> bool:
	return false


func is_victory() -> bool:
	return rally.is_last_stage() and super()


func ranked() -> Array[LapTracker]:
	var result: Array[LapTracker] = _trackers.duplicate()
	result.sort_custom(func(a: LapTracker, b: LapTracker) -> bool:
		var is_waiting: bool = a.start_delay > 0.0
		if is_waiting != (b.start_delay > 0.0):
			return not is_waiting
		return _overall_time(a) < _overall_time(b))
	return result


func start_text() -> String:
	return "Partez !" if _player.start_delay <= 0.0 else "Départs décalés"


func live_text(tracker: LapTracker, leader: LapTracker) -> String:
	if tracker.start_delay > 0.0:
		return "au départ"
	return "" if tracker == leader \
			else "+%.1f" % (_overall_time(tracker) - _overall_time(leader))


func result_title(place: int) -> String:
	if not rally.is_last_stage():
		return "Spéciale %d/%d : %de au général" % [rally.stage, rally.stage_count, place]
	return "Rallye gagné !" if place == 1 else "Rallye terminé : %de" % place


func result_headers() -> PackedStringArray:
	return ["Spéciale", "Temps cumulé"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	if not tracker.is_finished:
		return ["en course", "~ " + TimeFormat.lap(_overall_time(tracker))]
	return [TimeFormat.lap(tracker.total_time), TimeFormat.lap(_overall_time(tracker))]


func restart_text() -> String:
	return "Nouveau rallye" if rally.is_last_stage() else "Spéciale suivante"


func advance(config: RaceConfig) -> void:
	for tracker: LapTracker in _trackers:
		rally.record(tracker.car.driver_name, _stage_time(tracker),
				_healths.get(tracker, tracker.car.damage.health()))
	rally.advance(config)


func _is_on_line(tracker: LapTracker) -> bool:
	var line: Vector3 = _track.grid_transform(0).origin
	return tracker.car.global_position.distance_to(line) < 2.0


func _overall_time(tracker: LapTracker) -> float:
	return rally.time_of(tracker.car.driver_name) + _stage_time(tracker)


## Temps de la spéciale, estimé d'après l'allure pour une voiture encore en route.
func _stage_time(tracker: LapTracker) -> float:
	if tracker.is_finished:
		return tracker.total_time
	var done: float = clampf(tracker.progress(), 0.0, _track.line.length)
	var speed: float = (done + ASSUMED_DISTANCE) \
			/ (tracker.total_time + ASSUMED_DISTANCE / ASSUMED_SPEED)
	return tracker.total_time + (_track.line.length - done) / speed
