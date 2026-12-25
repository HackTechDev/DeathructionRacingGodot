class_name PitStrategy
extends RefCounted
## Décide quand un pilote IA s'arrête aux stands, et l'y conduit.

const WORN_TIRES: float = 0.62
const MINOR_HEALTH: float = 0.75
const POOR_HEALTH: float = 0.4
## La décision se prend dans la ligne droite, à cette distance de l'emplacement (m).
const DECISION_RANGE: Vector2 = Vector2(70.0, 170.0)
const APPROACH_SPEED: float = 24.0
const DECELERATION: float = 4.5
## La voiture quitte la route à cette distance de son emplacement (m).
const TURN_IN_DISTANCE: float = 26.0

## Vrai de la décision jusqu'à la fin du service.
var is_stopping: bool = false

var _tracker: LapTracker
var _track: Track
var _box: float
var _order: PitOrder


func _init(tracker: LapTracker, track: Track, box_index: int, order: PitOrder) -> void:
	_order = order
	_tracker = tracker
	_track = track
	_box = track.pit_lane.box_offset(box_index)


func update() -> void:
	var distance: float = _track.signed_distance(_tracker.offset, _box)
	if not is_stopping:
		is_stopping = distance > DECISION_RANGE.x and distance < DECISION_RANGE.y \
				and _needs_stop()
		if is_stopping:
			_order.compound = PitOrder.best_for(
					_tracker.lap_count - _tracker.current_lap, CarWheel.wetness,
					_track.is_loose())
			# Quelques bosses ne valent pas le temps perdu.
			_order.has_repair = _tracker.car.damage.health() < MINOR_HEALTH
	elif distance < -4.0 or not _is_damaged_or_worn():
		is_stopping = false


## Écart à viser : le bord de la route, puis l'axe des stands.
func lateral(road_limit: float) -> float:
	var distance: float = _track.signed_distance(_tracker.offset, _box)
	return -road_limit if distance > TURN_IN_DISTANCE else _track.pit_lane.center_side


func speed() -> float:
	var distance: float = _track.signed_distance(_tracker.offset, _box)
	# Une vitesse d'approche non nulle, pour atteindre vraiment l'emplacement.
	return minf(sqrt(2.0 * DECELERATION * maxf(distance, 0.0)) + 0.5, APPROACH_SPEED)


## Un arrêt doit avoir le temps de se rentabiliser avant l'arrivée.
func _needs_stop() -> bool:
	var laps_left: int = _tracker.lap_count - _tracker.current_lap
	if not _track.pit_lane.is_open() or laps_left < 1:
		return false
	return _tracker.car.damage.health() < POOR_HEALTH or _has_wrong_tires() \
			or (laps_left >= 2 and _tracker.car.tire_wear() > WORN_TIRES)


func _is_damaged_or_worn() -> bool:
	return _tracker.car.damage.health() < POOR_HEALTH \
			or _tracker.car.tire_wear() > PitCrew.USEFUL_WEAR or _has_wrong_tires()


func _has_wrong_tires() -> bool:
	return PitOrder.is_wrong_for(_tracker.car.compound, CarWheel.wetness, _track.is_loose())
