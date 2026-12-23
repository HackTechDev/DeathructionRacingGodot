class_name ChaserController
extends ArenaPilot
## Poursuit une voiture pour la percuter, puis prend du recul avant de recommencer.

## Vitesse de poursuite pour une adhérence utilisée de 1 (m/s).
const CHASE_SPEED: float = 27.0
## Vitesse tant que la cible n'est pas dans l'axe (m/s).
const TURNING_SPEED: float = 15.0
const CHARGE_SPEED: float = 40.0
const CHARGE_DISTANCE: float = 12.0
## Distance à laquelle la cible est considérée comme atteinte (m).
const HIT_DISTANCE: float = 3.5
## Recul après un choc (s) : la cible doit pouvoir repartir.
const RETREAT_DURATIONS: Vector2 = Vector2(1.8, 3.2)
const RETREAT_DISTANCE: float = 30.0
## Préfère un choc proche à un choc lointain (m par seconde).
const DELAY_COST: float = 2.5

## Allure imposée par la partie.
var pace: float = 1.0

var _retreat_timer: float = 0.0


func update(car: Car, delta: float) -> void:
	_retreat_timer -= delta
	if _retreat_timer <= 0.0 and _rival in car.get_colliding_bodies():
		_retreat_timer = randf_range(RETREAT_DURATIONS.x, RETREAT_DURATIONS.y)
	super(car, delta)


func _wanted_speed(car: Car) -> float:
	var cruise: float = CHASE_SPEED * _profile.cornering_usage * pace
	if _retreat_timer > 0.0:
		return cruise * 0.7
	var local: Vector3 = car.to_local(_rival.global_position)
	var is_aligned: bool = local.z > 0.0 and absf(local.x) < local.z * 0.5
	if not is_aligned:
		return minf(cruise, TURNING_SPEED)
	return CHARGE_SPEED if local.length() < CHARGE_DISTANCE else cruise


func _judge_path(car: Car, candidate: float) -> Vector2:
	var closest: float = INF
	var path: PackedVector3Array = _predict_path(car, candidate)
	for i: int in path.size():
		var time: float = (i + 1) * STEP
		var gap: float = path[i].distance_to(_rival_place_at(time))
		if _retreat_timer > 0.0:
			closest = minf(closest, maxf(RETREAT_DISTANCE - gap, 0.0))
		else:
			closest = minf(closest, gap + time * DELAY_COST)
			if gap < HIT_DISTANCE:
				return Vector2(closest, INF)
		if _free_margin(car, path[i], time) < 0.0:
			return Vector2(closest + _collision_cost(time), time)
	return Vector2(closest, INF)
