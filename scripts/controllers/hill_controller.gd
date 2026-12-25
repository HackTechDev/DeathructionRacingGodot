class_name HillController
extends ChaserController
## Roi de la colline : rejoint la zone et y tourne, ou en chasse celui qui l'occupe.

const APPROACH_SPEED: float = 25.0
## Dans la zone, il roule au pas : arrêté, il serait une cible facile.
const HOLDING_SPEED: float = 5.0
## Ralentit en arrivant (m/s par mètre restant).
const ARRIVAL_SLOPE: float = 1.1
## Recul après un choc, plus court que celui d'un simple poursuivant (s).
const MAX_RETREAT: float = 0.8
## Il ne vise un intrus que d'assez près pour ne pas le manquer (m).
const ATTACK_DISTANCE: float = 26.0

var zone: HillZone

var _is_attacking: bool = false


func update(car: Car, delta: float) -> void:
	var intruder: Car = _find_intruder(car)
	_is_attacking = intruder != null
	if intruder:
		_rival = intruder
	super(car, delta)
	_retreat_timer = minf(_retreat_timer, MAX_RETREAT)


func _find_intruder(car: Car) -> Car:
	if _gap_to_zone(_arena.to_local(car.global_position)) > ATTACK_DISTANCE:
		return null
	for other: Car in _others:
		if other != car and not other in car.gadget.allies and zone.holds(other):
			return other
	return null


func _wanted_speed(car: Car) -> float:
	if _is_attacking:
		return super(car)
	var gap: float = _gap_to_zone(_arena.to_local(car.global_position))
	return clampf((gap - HillZone.RADIUS * 0.5) * ARRIVAL_SLOPE,
			HOLDING_SPEED, APPROACH_SPEED * _profile.cornering_usage)


func _judge_path(car: Car, candidate: float) -> Vector2:
	if _is_attacking:
		return super(car, candidate)
	var closest: float = INF
	var path: PackedVector3Array = _predict_path(car, candidate)
	for i: int in path.size():
		var time: float = (i + 1) * STEP
		closest = minf(closest, _gap_to_zone(path[i]) + time * DELAY_COST)
		if _free_margin(car, path[i], time) < 0.0:
			return Vector2(closest + _collision_cost(time), time)
	return Vector2(closest, INF)


func _gap_to_zone(place: Vector3) -> float:
	return _flat_gap(place, _arena.to_local(zone.global_position))
