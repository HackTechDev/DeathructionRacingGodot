class_name ArenaPilot
extends CarController
## Pilote d'arène. Compare plusieurs braquages en prolongeant chaque trajectoire de quelques
## secondes, et retient le moins coûteux. Les classes filles fixent ce coût et l'allure.

## Braquages comparés de chaque côté, en plus de la ligne droite.
const CHOICES_PER_SIDE: int = 5
const HORIZON: float = 2.4
const STEP: float = 0.2
## Temps entre deux décisions (s).
const THINK_INTERVAL: float = 0.25

## Un bonus plus proche que cela de la trajectoire l'allège d'autant.
const LURE_REACH: float = 2.8
const LURE_BONUS: float = 14.0

const CAR_RADIUS: float = 2.0
const COLLISION_COST: float = 120.0
const STEER_CHANGE_COST: float = 2.0
## Freine si le choc prévu est plus proche que cela (s).
const BRAKING_TIME: float = 1.4
## Vitesse conservée par une voiture presque détruite.
const WOUNDED_PACE: float = 0.6

const STUCK_SPEED: float = 1.5
const STUCK_DELAY: float = 0.8
const REVERSE_DURATION: float = 1.3
const FLIPPED_DELAY: float = 2.5

## Bonus qui l'attirent. Partagés avec la partie.
var lures: Array[Pickup] = []

## Voiture à fuir ou à percuter.
var _rival: Car
var _others: Array[Car] = []
var _arena: Arena
var _profile: AIProfile
var _obstacle_places: PackedVector3Array = []
var _obstacle_radii: PackedFloat32Array = []
var _movers: Array[MovingObstacle] = []
## Marge négative déjà subie, contre un mur : seules les trajectoires qui l'aggravent sont des
## chocs. Sinon, toutes se vaudraient et la voiture longerait le mur sans fin.
var _squeeze: float = 0.0
var _think_timer: float = randf() * THINK_INTERVAL
var _wanted_steering: float = 0.0
var _time_to_crash: float = INF
var _stuck_timer: float = 0.0
var _reverse_timer: float = 0.0
var _flipped_timer: float = 0.0


## `others` : toutes les voitures, partagé avec la partie.
func setup(rival: Car, others: Array[Car], arena: Arena, profile: AIProfile) -> void:
	_rival = rival
	_others = others
	_arena = arena
	_profile = profile
	_movers = arena.movers()
	for obstacle: ArenaObstacle in arena.obstacles():
		_obstacle_places.append(arena.to_local(obstacle.global_position))
		_obstacle_radii.append(obstacle.avoid_radius)


## Change de voiture à fuir ou à percuter.
func set_rival(rival: Car) -> void:
	_rival = rival


func update(car: Car, delta: float) -> void:
	_watch_if_flipped(car, delta)
	ram = car.ram.side_in_reach()
	if _reverse_timer > 0.0:
		_reverse_timer -= delta
		_back_up()
		return
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = THINK_INTERVAL
		_choose_path(car)
	steering = _wanted_steering
	_update_pedals(car)
	var is_stuck: bool = absf(car.forward_speed) < STUCK_SPEED
	_stuck_timer = _stuck_timer + delta if is_stuck else 0.0
	if _stuck_timer > STUCK_DELAY:
		_stuck_timer = 0.0
		_reverse_timer = REVERSE_DURATION


## Allure souhaitée (m/s), pour une voiture intacte et une voie libre.
func _wanted_speed(_car: Car) -> float:
	return 0.0


## Renvoie le coût de ce braquage, et le délai avant un choc (infini s'il n'y en a pas).
func _judge_path(_car: Car, _candidate: float) -> Vector2:
	return Vector2(0.0, INF)


func _update_pedals(car: Car) -> void:
	var target: float = _wanted_speed(car) * lerpf(WOUNDED_PACE, 1.0, car.damage.health())
	if _time_to_crash < BRAKING_TIME:
		target = minf(target, maxf(car.forward_speed * 0.6, 5.0))
	var error: float = target - car.forward_speed
	throttle = clampf(error * 0.5, 0.0, 1.0)
	# À l'arrêt, un frein maintenu engagerait la marche arrière.
	brake = clampf(-error * 0.2, 0.0, 1.0) if car.forward_speed > 2.0 else 0.0


## En marche arrière, braquer à l'inverse ramène le nez du bon côté.
func _back_up() -> void:
	throttle = 0.0
	brake = 1.0
	steering = -signf(_wanted_steering) if _wanted_steering != 0.0 else 1.0


func _choose_path(car: Car) -> void:
	_squeeze = 0.0
	_squeeze = minf(_free_margin(car, _arena.to_local(car.global_position), 0.0) - 0.05, 0.0)
	# Un pilote moyen n'ose pas braquer autant que ses pneus le permettraient.
	var sharpest: float = _profile.cornering_usage * _profile.cornering_usage
	var best_cost: float = INF
	var best_steering: float = 0.0
	var best_crash: float = INF
	for i: int in range(-CHOICES_PER_SIDE, CHOICES_PER_SIDE + 1):
		var candidate: float = sharpest * i / CHOICES_PER_SIDE
		var result: Vector2 = _judge_path(car, candidate)
		var cost: float = result.x - _lure(car, candidate) + absf(candidate - _wanted_steering) * STEER_CHANGE_COST
		if cost < best_cost:
			best_cost = cost
			best_steering = candidate
			best_crash = result.y
	_wanted_steering = best_steering
	_time_to_crash = best_crash


## Attrait d'un bonus sur cette trajectoire.
func _lure(car: Car, candidate: float) -> float:
	if lures.is_empty():
		return 0.0
	for place: Vector3 in _predict_path(car, candidate):
		for lure: Pickup in lures:
			if lure.is_available and lure.position.distance_to(place) < LURE_REACH:
				return LURE_BONUS
	return 0.0


## Positions futures dans le repère de l'arène, une par pas, en gardant ce braquage.
func _predict_path(car: Car, candidate: float) -> PackedVector3Array:
	var place: Vector3 = _arena.to_local(car.global_position)
	var facing: Vector3 = _arena.global_basis.inverse() * car.global_basis.z
	var heading: float = atan2(facing.x, facing.z)
	var speed: float = maxf(car.forward_speed, 6.0)
	var angle: float = candidate * car.specs.steer_limit(speed)
	var curvature: float = tan(angle) / car.specs.wheelbase
	var path: PackedVector3Array = []
	for i: int in roundi(HORIZON / STEP):
		heading += curvature * speed * STEP
		place += Vector3(sin(heading), 0.0, cos(heading)) * speed * STEP
		path.append(place)
	return path


func _rival_place_at(time: float) -> Vector3:
	return _arena.to_local(_rival.global_position + _rival.linear_velocity * time)


## Plus le choc est lointain, plus il reste de temps pour changer d'avis.
func _collision_cost(time: float) -> float:
	return COLLISION_COST * (1.5 - time / HORIZON)


## Distance libre autour d'une position future, négative en cas de choc.
func _free_margin(car: Car, place: Vector3, time: float) -> float:
	var margin: float = _arena.wall_margin(place) - CAR_RADIUS
	for i: int in _obstacle_places.size():
		margin = minf(margin,
				place.distance_to(_obstacle_places[i]) - _obstacle_radii[i] - CAR_RADIUS)
	for mover: MovingObstacle in _movers:
		margin = minf(margin,
				_flat_gap(place, mover.place_in(time)) - mover.avoid_radius - CAR_RADIUS)
	for other: Car in _others:
		if other == car or other == _rival:
			continue
		var future: Vector3 = other.global_position + other.linear_velocity * time
		margin = minf(margin, place.distance_to(_arena.to_local(future)) - CAR_RADIUS * 2.0)
	return margin - _squeeze


## Distance au sol : un balancier est dangereux même quand il remonte.
func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _watch_if_flipped(car: Car, delta: float) -> void:
	_flipped_timer = _flipped_timer + delta if car.global_basis.y.y < 0.3 else 0.0
	if _flipped_timer > FLIPPED_DELAY:
		_flipped_timer = 0.0
		respawn_requested.emit()
