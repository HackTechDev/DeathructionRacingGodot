class_name EvaderController
extends ArenaPilot
## Fuit une voiture dans une arène, avec la même physique qu'elle.

## Vitesse de fuite pour une adhérence utilisée de 1 (m/s).
const FLEE_SPEED: float = 21.0
## Vitesse tant que le chasseur est loin (m/s).
const CALM_SPEED: float = 11.0
const ALERT_DISTANCE: float = 30.0
const CALM_DISTANCE: float = 48.0
## Au-delà, s'éloigner davantage n'apporte rien (m).
const SAFE_DISTANCE: float = 45.0

## Serré de plus près que cela, le pilote risque de paniquer (m).
const PANIC_DISTANCE: float = 24.0
## Temps entre deux risques de panique, puis durée minimale et maximale (s).
const PANIC_INTERVAL: float = 1.5
const PANIC_DURATIONS: Vector2 = Vector2(1.0, 1.9)

## Marge souhaitée autour des obstacles (m).
const COMFORT_MARGIN: float = 3.0
const TIGHT_COST: float = 5.0
## Coût de longer l'enceinte plutôt que de rester au large.
const EDGE_COST: float = 12.0

var _panic_check_timer: float = PANIC_INTERVAL
## Tant qu'il dure, le pilote roule tout droit sans réagir.
var _panic_timer: float = 0.0


func update(car: Car, delta: float) -> void:
	_update_panic(car, delta)
	super(car, delta)


func _wanted_speed(car: Car) -> float:
	var distance: float = car.global_position.distance_to(_rival.global_position)
	var alarm: float = 1.0 - smoothstep(ALERT_DISTANCE, CALM_DISTANCE, distance)
	return lerpf(CALM_SPEED, FLEE_SPEED * _profile.cornering_usage, alarm)


func _choose_path(car: Car) -> void:
	if _panic_timer > 0.0:
		_wanted_steering = 0.0
	else:
		super(car)


func _update_panic(car: Car, delta: float) -> void:
	_panic_timer -= delta
	if car.global_position.distance_to(_rival.global_position) > PANIC_DISTANCE:
		return
	_panic_check_timer -= delta
	if _panic_check_timer > 0.0:
		return
	_panic_check_timer = PANIC_INTERVAL
	if randf() > _profile.composure:
		_panic_timer = randf_range(PANIC_DURATIONS.x, PANIC_DURATIONS.y)
		_wanted_steering = 0.0


func _judge_path(car: Car, candidate: float) -> Vector2:
	var cost: float = 0.0
	var path: PackedVector3Array = _predict_path(car, candidate)
	for i: int in path.size():
		var time: float = (i + 1) * STEP
		var margin: float = _free_margin(car, path[i], time)
		if margin < 0.0:
			return Vector2(cost + _collision_cost(time), time)
		cost += maxf(COMFORT_MARGIN - margin, 0.0) * TIGHT_COST / path.size()
		var gap: float = path[i].distance_to(_rival_place_at(time))
		cost += maxf(SAFE_DISTANCE - gap, 0.0) / path.size() * 2.0
	cost += EDGE_COST * pow(path[-1].length() / _arena.extent_towards(path[-1]), 4.0)
	return Vector2(cost, INF)
