class_name EvaderController
extends CarController
## Fuit une voiture dans une arène, avec la même physique qu'elle.
##
## Compare plusieurs braquages en prolongeant chaque trajectoire de quelques secondes, et
## retient celle qui évite les obstacles tout en s'éloignant le plus du chasseur.

## Braquages comparés de chaque côté, en plus de la ligne droite.
const CHOICES_PER_SIDE: int = 5
const HORIZON: float = 2.4
const STEP: float = 0.2
## Temps entre deux décisions (s).
const THINK_INTERVAL: float = 0.25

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
## Vitesse conservée par une voiture presque détruite.
const WOUNDED_PACE: float = 0.6

const CAR_RADIUS: float = 2.0
## Marge souhaitée autour des obstacles (m).
const COMFORT_MARGIN: float = 3.0
const COLLISION_COST: float = 120.0
const TIGHT_COST: float = 5.0
## Coût de longer l'enceinte plutôt que de rester au large.
const EDGE_COST: float = 12.0
const STEER_CHANGE_COST: float = 2.0
## Freine si le choc prévu est plus proche que cela (s).
const BRAKING_TIME: float = 1.4

const STUCK_SPEED: float = 1.5
const STUCK_DELAY: float = 0.8
const REVERSE_DURATION: float = 1.3
const FLIPPED_DELAY: float = 2.5

var _hunter: Car
var _others: Array[Car] = []
var _arena: Arena
var _profile: AIProfile
var _obstacle_places: PackedVector3Array = []
var _obstacle_radii: PackedFloat32Array = []
var _think_timer: float = randf() * THINK_INTERVAL
var _wanted_steering: float = 0.0
var _time_to_crash: float = INF
var _stuck_timer: float = 0.0
var _reverse_timer: float = 0.0
var _panic_check_timer: float = PANIC_INTERVAL
## Tant qu'il dure, le pilote roule tout droit sans réagir.
var _panic_timer: float = 0.0
var _flipped_timer: float = 0.0


## `others` : toutes les voitures, partagé avec la partie.
func setup(hunter: Car, others: Array[Car], arena: Arena, profile: AIProfile) -> void:
	_hunter = hunter
	_others = others
	_arena = arena
	_profile = profile
	for obstacle: ArenaObstacle in arena.obstacles():
		_obstacle_places.append(arena.to_local(obstacle.global_position))
		_obstacle_radii.append(obstacle.avoid_radius)


func update(car: Car, delta: float) -> void:
	_watch_if_flipped(car, delta)
	if _reverse_timer > 0.0:
		_reverse_timer -= delta
		_back_up()
		return
	_update_panic(car, delta)
	_think_timer -= delta
	if _panic_timer > 0.0:
		_wanted_steering = 0.0
	elif _think_timer <= 0.0:
		_think_timer = THINK_INTERVAL
		_choose_path(car)
	steering = _wanted_steering
	_update_pedals(car)
	var is_stuck: bool = absf(car.forward_speed) < STUCK_SPEED
	_stuck_timer = _stuck_timer + delta if is_stuck else 0.0
	if _stuck_timer > STUCK_DELAY:
		_stuck_timer = 0.0
		_reverse_timer = REVERSE_DURATION


func _update_pedals(car: Car) -> void:
	var distance: float = car.global_position.distance_to(_hunter.global_position)
	var alarm: float = 1.0 - smoothstep(ALERT_DISTANCE, CALM_DISTANCE, distance)
	var target: float = lerpf(CALM_SPEED, FLEE_SPEED * _profile.cornering_usage, alarm)
	target *= lerpf(WOUNDED_PACE, 1.0, car.damage.health())
	if _time_to_crash < BRAKING_TIME:
		target = minf(target, maxf(car.forward_speed * 0.6, 5.0))
	var error: float = target - car.forward_speed
	throttle = clampf(error * 0.5, 0.0, 1.0)
	# À l'arrêt, un frein maintenu engagerait la marche arrière.
	brake = clampf(-error * 0.2, 0.0, 1.0) if car.forward_speed > 2.0 else 0.0


func _update_panic(car: Car, delta: float) -> void:
	_panic_timer -= delta
	if car.global_position.distance_to(_hunter.global_position) > PANIC_DISTANCE:
		return
	_panic_check_timer -= delta
	if _panic_check_timer > 0.0:
		return
	_panic_check_timer = PANIC_INTERVAL
	if randf() > _profile.composure:
		_panic_timer = randf_range(PANIC_DURATIONS.x, PANIC_DURATIONS.y)


## En marche arrière, braquer à l'inverse ramène le nez du bon côté.
func _back_up() -> void:
	throttle = 0.0
	brake = 1.0
	steering = -signf(_wanted_steering) if _wanted_steering != 0.0 else 1.0


func _choose_path(car: Car) -> void:
	# Un pilote moyen n'ose pas braquer autant que ses pneus le permettraient.
	var sharpest: float = _profile.cornering_usage * _profile.cornering_usage
	var best_cost: float = INF
	var best_steering: float = 0.0
	var best_crash: float = INF
	for i: int in range(-CHOICES_PER_SIDE, CHOICES_PER_SIDE + 1):
		var candidate: float = sharpest * i / CHOICES_PER_SIDE
		var result: Vector2 = _judge_path(car, candidate)
		var cost: float = result.x + absf(candidate - _wanted_steering) * STEER_CHANGE_COST
		if cost < best_cost:
			best_cost = cost
			best_steering = candidate
			best_crash = result.y
	_wanted_steering = best_steering
	_time_to_crash = best_crash


## Renvoie le coût de ce braquage, et le délai avant un choc (infini s'il n'y en a pas).
func _judge_path(car: Car, candidate: float) -> Vector2:
	var place: Vector3 = _arena.to_local(car.global_position)
	var facing: Vector3 = _arena.global_basis.inverse() * car.global_basis.z
	var heading: float = atan2(facing.x, facing.z)
	var speed: float = maxf(car.forward_speed, 6.0)
	var angle: float = candidate * car.specs.steer_limit(speed)
	var curvature: float = tan(angle) / car.specs.wheelbase
	var hunter_place: Vector3 = _arena.to_local(_hunter.global_position)
	var hunter_velocity: Vector3 = _arena.global_basis.inverse() * _hunter.linear_velocity
	var steps: int = roundi(HORIZON / STEP)
	var cost: float = 0.0
	for i: int in range(1, steps + 1):
		var time: float = i * STEP
		heading += curvature * speed * STEP
		place += Vector3(sin(heading), 0.0, cos(heading)) * speed * STEP
		var margin: float = _free_margin(car, place, time)
		if margin < 0.0:
			# Plus le choc est lointain, plus il reste de temps pour changer d'avis.
			return Vector2(cost + COLLISION_COST * (1.5 - time / HORIZON), time)
		cost += maxf(COMFORT_MARGIN - margin, 0.0) * TIGHT_COST / steps
		var gap: float = place.distance_to(hunter_place + hunter_velocity * time)
		cost += maxf(SAFE_DISTANCE - gap, 0.0) / steps * 2.0
	cost += EDGE_COST * pow(place.length() / _arena.radius, 4.0)
	return Vector2(cost, INF)


## Distance libre autour d'une position future, négative en cas de choc.
func _free_margin(car: Car, place: Vector3, time: float) -> float:
	var margin: float = _arena.radius - Vector2(place.x, place.z).length() - CAR_RADIUS
	for i: int in _obstacle_places.size():
		margin = minf(margin,
				place.distance_to(_obstacle_places[i]) - _obstacle_radii[i] - CAR_RADIUS)
	for other: Car in _others:
		if other == car or other == _hunter:
			continue
		var future: Vector3 = other.global_position + other.linear_velocity * time
		margin = minf(margin, place.distance_to(_arena.to_local(future)) - CAR_RADIUS * 2.0)
	return margin


func _watch_if_flipped(car: Car, delta: float) -> void:
	_flipped_timer = _flipped_timer + delta if car.global_basis.y.y < 0.3 else 0.0
	if _flipped_timer > FLIPPED_DELAY:
		_flipped_timer = 0.0
		respawn_requested.emit()
