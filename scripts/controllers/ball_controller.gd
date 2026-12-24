class_name BallController
extends ArenaPilot
## Joue au ballon : se place derrière lui, dans l'axe du but adverse, puis le pousse.
## Un gardien reste entre le ballon et son but tant que le jeu est loin.

## Le point visé est atteint à cette distance (m).
const REACHED: float = 2.0
## Coût d'un radian d'écart avec la direction voulue.
const TURN_COST: float = 14.0
## Point visé dans le dos : recule en braquant plutôt que de faire un grand tour.
const BEHIND_ANGLE: float = 2.0
const TURNAROUND_TIME: float = 0.9
const TURNAROUND_PAUSE: float = 4.5
const TURNAROUND_DISTANCE: float = 14.0
const RUN_SPEED: float = 28.0
const TURNING_SPEED: float = 10.0
## Accélération latérale admise en virage (m/s²).
const CORNERING: float = 11.0
## Distance de placement derrière le ballon (m).
const APPROACH: float = 8.0
## Alignement avec le but à partir duquel la voiture frappe.
const SHOOTING_ALIGNMENT: float = 0.35
const APPROACH_SHARE: float = 0.5
const BALL_ANTICIPATION: float = 0.5
## Point visé derrière le centre du ballon, pour le pousser vers le but (m).
const CONTACT_OFFSET: float = 1.6
## Le gardien sort si le ballon est plus près que cela de son but (m).
const KEEPER_REACH: float = 30.0
## Le gardien s'arrête à cette distance de son poste (m).
const KEEPER_CALM: float = 5.0

var _ball: ArenaBall
var _own_goal: Vector3
var _target_goal: Vector3
var _is_keeper: bool = false
var _turnaround_timer: float = 0.0
var _is_waiting: bool = false
var _aim: Vector3 = Vector3.ZERO


func play(ball: ArenaBall, own: BallGoal, target: BallGoal, is_keeper: bool) -> void:
	_ball = ball
	_own_goal = own.position
	_target_goal = target.position
	_is_keeper = is_keeper
	# Les chocs sont sans danger : il n'évite personne.
	set_rival(null)
	_others = []


func update(car: Car, delta: float) -> void:
	_aim = _choose_aim(car)
	_turnaround_timer -= delta
	var local: Vector3 = car.to_local(_arena.to_global(_aim))
	if _turnaround_timer <= 0.0 and not _is_waiting and local.length() < TURNAROUND_DISTANCE \
			and absf(atan2(local.x, local.z)) > BEHIND_ANGLE:
		_turnaround_timer = TURNAROUND_PAUSE
		_reverse_timer = TURNAROUND_TIME
	super(car, delta)


func _choose_aim(car: Car) -> Vector3:
	var ball: Vector3 = _arena.to_local(
			_ball.global_position + _ball.linear_velocity * BALL_ANTICIPATION)
	ball.y = 0.0
	_is_waiting = _is_keeper and ball.distance_to(_own_goal) > KEEPER_REACH
	if _is_waiting:
		return _own_goal.lerp(ball, 0.25)
	var toward_goal: Vector3 = ball.direction_to(_target_goal)
	var here: Vector3 = _arena.to_local(car.global_position)
	here.y = 0.0
	var gap: float = here.distance_to(ball)
	var alignment: float = here.direction_to(ball).dot(toward_goal)
	if alignment > SHOOTING_ALIGNMENT:
		# Arrive en courbe : le point visé rejoint le ballon à mesure qu'il approche.
		return ball - toward_goal * maxf(gap * APPROACH_SHARE * (1.0 - alignment) * 2.0,
				CONTACT_OFFSET)
	# Mal placé : contourne le ballon, sans le pousser vers son propre but.
	var side: Vector3 = Vector3.UP.cross(toward_goal)
	var detour: float = signf(side.dot(here - ball)) * APPROACH * (1.0 if alignment < -0.3 else 0.3)
	return ball - toward_goal * APPROACH + side * detour


## Aussi vite que le virage vers le point visé le permet.
func _wanted_speed(car: Car) -> float:
	var local: Vector3 = car.to_local(_arena.to_global(_aim))
	var distance: float = Vector2(local.x, local.z).length()
	if _is_waiting and distance < KEEPER_CALM:
		return 0.0
	if local.z < 0.0:
		return TURNING_SPEED
	var radius: float = distance * distance / maxf(2.0 * absf(local.x), 0.1)
	var speed: float = clampf(sqrt(CORNERING * radius), TURNING_SPEED, RUN_SPEED)
	# Le gardien ralentit en arrivant à son poste.
	return minf(speed, distance) if _is_waiting else speed


## Préfère passer près du point visé ou, à défaut, finir tourné vers lui.
func _judge_path(car: Car, candidate: float) -> Vector2:
	var path: PackedVector3Array = _predict_path(car, candidate)
	var end: Vector3 = path[path.size() - 1]
	var heading: Vector3 = path[path.size() - 1] - path[path.size() - 2]
	var toward: Vector3 = _aim - end
	toward.y = 0.0
	var cost: float = toward.length() + heading.angle_to(toward) * TURN_COST
	for i: int in path.size():
		var time: float = (i + 1) * STEP
		if _flat_gap(path[i], _aim) < REACHED:
			return Vector2(time - COLLISION_COST, INF)
		if _free_margin(car, path[i], time) < 0.0:
			return Vector2(cost + _collision_cost(time), time)
	return Vector2(cost, INF)
