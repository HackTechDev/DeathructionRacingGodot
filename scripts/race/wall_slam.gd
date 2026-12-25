class_name WallSlam
extends Node
## Repère les voitures qu'une autre vient d'envoyer contre un mur.
## Doit passer avant les voitures : il lui faut leurs vitesses d'avant le choc.

signal slammed(attacker: Car, victim: Car)

## Le mur doit suivre la poussée de près (s), sans se confondre avec elle.
const LINK_TIME: float = 1.6
const MIN_GAP: float = 0.04
## Choc minimal contre le mur, et contre la voiture qui pousse (m/s).
const MIN_WALL_IMPACT: float = 4.5
const MIN_PUSH: float = 2.0
## Deux écrasements de la même voiture sont séparés d'autant (s).
const COOLDOWN: float = 4.0

var _attackers: Dictionary[Car, Car] = {}
var _since_push: Dictionary[Car, float] = {}
var _since_slam: Dictionary[Car, float] = {}
var _velocities_before: Dictionary[Car, Vector3] = {}
var _velocities_now: Dictionary[Car, Vector3] = {}


func watch(car: Car) -> void:
	_since_push[car] = INF
	_since_slam[car] = INF
	_velocities_now[car] = Vector3.ZERO
	_velocities_before[car] = Vector3.ZERO
	car.shoved.connect(_blame.bind(car))
	car.impacted.connect(_on_impacted.bind(car))


func _physics_process(delta: float) -> void:
	for car: Car in _since_push:
		_since_push[car] += delta
		_since_slam[car] += delta
		_velocities_before[car] = _velocities_now[car]
		_velocities_now[car] = car.linear_velocity


func _blame(attacker: Car, victim: Car) -> void:
	_attackers[victim] = attacker
	_since_push[victim] = 0.0


func _on_impacted(change: Vector3, car: Car) -> void:
	var strength: float = change.length()
	if car.touches_wall and strength >= MIN_WALL_IMPACT and _since_push[car] > MIN_GAP \
			and _since_push[car] < LINK_TIME and _since_slam[car] > COOLDOWN:
		_since_slam[car] = 0.0
		slammed.emit(_attackers[car], car)
		return
	if strength < MIN_PUSH:
		return
	for body: Node3D in car.get_colliding_bodies():
		var other: Car = body as Car
		if other and _velocities_before.has(other) and _is_attacker(other, car):
			_blame(other, car)


## Vrai si `other` fonçait sur la voiture plus que l'inverse.
func _is_attacker(other: Car, car: Car) -> bool:
	var toward: Vector3 = other.global_position.direction_to(car.global_position)
	return _velocities_before[other].dot(toward) > -_velocities_before[car].dot(toward)
