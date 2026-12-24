class_name Marshal
extends RefCounted
## Commissaires de course : drapeaux jaunes, vitesse aux stands et virages coupés.

## Vrai quand le joueur est sous drapeau jaune.
signal flag_changed(is_yellow: bool)
signal penalized(tracker: LapTracker, text: String)

## Une voiture presque arrêtée ce temps-là sort le drapeau (s et m/s).
const STOPPED_SPEED: float = 3.0
const STOPPED_DELAY: float = 2.0
## Zone neutralisée avant et après elle (m).
const ZONE: Vector2 = Vector2(130.0, 12.0)
## Pas de drapeau pendant le départ (s).
const START_DELAY: float = 12.0
## Sous drapeau, doubler une voiture qui roule au moins à cette vitesse est interdit (m/s).
const RACING_SPEED: float = 12.0
const PIT_LIMIT: float = 25.0
const PIT_DELAY: float = 0.5
## Couper : quatre roues dans l'herbe, du côté intérieur d'un virage, à bonne vitesse.
const CUT_CURVATURE: float = 0.008
const CUT_SPEED: float = 13.0
const CUT_DELAY: float = 0.55
## Un même pilote n'est pas puni deux fois de suite pour la même faute (s).
const COOLDOWN: float = 5.0
const OVERTAKING_PENALTY: float = 5.0
const PIT_PENALTY: float = 5.0
const CUT_PENALTY: float = 3.0

var _trackers: Array[LapTracker]
var _player: LapTracker
var _track: Track
var _time: float = 0.0
var _stopped: Dictionary[LapTracker, float] = {}
var _pit_times: Dictionary[LapTracker, float] = {}
var _cut_times: Dictionary[LapTracker, float] = {}
var _cooldowns: Dictionary[LapTracker, float] = {}
var _warned: Dictionary[LapTracker, bool] = {}
## Voitures devant le joueur à son entrée dans la zone.
var _ahead: Array[LapTracker] = []
var _is_yellow: bool = false


func _init(trackers: Array[LapTracker], player: LapTracker, track: Track) -> void:
	_trackers = trackers
	_player = player
	_track = track
	for tracker: LapTracker in trackers:
		_stopped[tracker] = 0.0
		_pit_times[tracker] = 0.0
		_cut_times[tracker] = 0.0
		_cooldowns[tracker] = 0.0


func update(delta: float) -> void:
	_time += delta
	for tracker: LapTracker in _trackers:
		_cooldowns[tracker] -= delta
		_watch_stop(tracker, delta)
		if tracker.is_finished or tracker.is_out:
			continue
		_watch_pit(tracker, delta)
		_watch_cut(tracker, delta)
		var pilot: AIController = tracker.car.controller as AIController
		if pilot:
			pilot.is_under_yellow = is_yellow_for(tracker)
	_watch_player()


## Vrai si une voiture arrêtée est toute proche devant.
func is_yellow_for(tracker: LapTracker) -> bool:
	for other: LapTracker in _trackers:
		if other == tracker or _stopped[other] < STOPPED_DELAY:
			continue
		var gap: float = _track.signed_distance(tracker.offset, other.offset)
		if gap > -ZONE.y and gap < ZONE.x:
			return true
	return false


func _watch_stop(tracker: LapTracker, delta: float) -> void:
	var car: Car = tracker.car
	var is_stopped: bool = _time > START_DELAY and not car.is_retired and not tracker.is_finished \
			and car.linear_velocity.length() < STOPPED_SPEED \
			and not _track.pit_lane.contains(tracker.offset, tracker.lateral)
	_stopped[tracker] = _stopped[tracker] + delta if is_stopped else 0.0


func _watch_pit(tracker: LapTracker, delta: float) -> void:
	var is_speeding: bool = _track.pit_lane.contains(tracker.offset, tracker.lateral) \
			and tracker.car.forward_speed > PIT_LIMIT
	_pit_times[tracker] = _pit_times[tracker] + delta if is_speeding else 0.0
	if _pit_times[tracker] > PIT_DELAY:
		_punish(tracker, PIT_PENALTY, "vitesse aux stands")


func _watch_cut(tracker: LapTracker, delta: float) -> void:
	var curvature: float = _track.line.curvature_at(tracker.offset)
	var is_cutting: bool = absf(curvature) > CUT_CURVATURE \
			and curvature * tracker.lateral > 0.0 \
			and absf(tracker.lateral) > _track.road_width * 0.5 \
			and tracker.car.forward_speed > CUT_SPEED and _is_off_road(tracker.car)
	_cut_times[tracker] = _cut_times[tracker] + delta if is_cutting else 0.0
	if _cut_times[tracker] < CUT_DELAY:
		return
	if _warned.has(tracker):
		_punish(tracker, CUT_PENALTY, "virage coupé")
	elif _cooldowns[tracker] <= 0.0:
		_warned[tracker] = true
		_cooldowns[tracker] = COOLDOWN
		penalized.emit(tracker, "Virage coupé\nAvertissement")


func _is_off_road(car: Car) -> bool:
	for wheel: CarWheel in car.wheels:
		if not wheel.surface or wheel.surface.rolling_resistance < 5.0:
			return false
	return true


func _watch_player() -> void:
	var is_yellow: bool = is_yellow_for(_player) and not _player.is_finished
	if is_yellow != _is_yellow:
		_is_yellow = is_yellow
		_ahead.clear()
		if is_yellow:
			_ahead = _trackers.filter(func(other: LapTracker) -> bool:
				return other != _player and other.progress() > _player.progress())
		flag_changed.emit(is_yellow)
	if not is_yellow:
		return
	for other: LapTracker in _ahead.duplicate():
		if other.progress() < _player.progress():
			_ahead.erase(other)
			if other.car.linear_velocity.length() > RACING_SPEED:
				_punish(_player, OVERTAKING_PENALTY, "dépassement sous drapeau jaune")


func _punish(tracker: LapTracker, seconds: float, reason: String) -> void:
	if _cooldowns[tracker] > 0.0:
		return
	_cooldowns[tracker] = COOLDOWN
	tracker.penalty += seconds
	penalized.emit(tracker, "+%d s : %s" % [roundi(seconds), reason])
