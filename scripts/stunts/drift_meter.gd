class_name DriftMeter
extends RefCounted
## Note les dérapages contrôlés d'une voiture : angle, vitesse et durée.

signal scored(points: float, text: String)

## Angle entre le nez et la trajectoire : en deçà la voiture roule, au-delà elle part en
## tête-à-queue (radians).
const MIN_ANGLE: float = 0.17
const MAX_ANGLE: float = 1.4
const MIN_SPEED: float = 8.0
const POINTS_RATE: float = 14.0
## Le multiplicateur monte d'autant par seconde de glisse, jusqu'à un maximum.
const COMBO_RATE: float = 0.5
const MAX_COMBO: float = 4.0
## Remise en ligne tolérée entre deux glisses enchaînées (s).
const GRACE: float = 0.7
## Un dérapage plus modeste ne compte pas.
const MIN_POINTS: float = 60.0

var points: float = 0.0
var _car: Car
var _time: float = 0.0
var _pause: float = 0.0


func _init(car: Car) -> void:
	_car = car
	car.teleported.connect(cancel)
	# Un choc met fin au dérapage, sans rien rapporter.
	car.impacted.connect(cancel.unbind(1))


## À appeler à chaque tick physique.
func update(delta: float) -> void:
	if _is_drifting():
		_pause = 0.0
		_time += delta
		var combo: float = minf(1.0 + _time * COMBO_RATE, MAX_COMBO)
		points += absf(_angle()) * _car.linear_velocity.length() * combo * POINTS_RATE * delta
		return
	_pause += delta
	if _pause > GRACE and points > 0.0:
		if points >= MIN_POINTS:
			scored.emit(points, "Dérapage : %d points" % roundi(points))
		cancel()


func cancel() -> void:
	points = 0.0
	_time = 0.0


func _angle() -> float:
	return atan2(_car.linear_velocity.dot(_car.global_basis.x), _car.forward_speed)


func _is_drifting() -> bool:
	if _car.is_held or _car.linear_velocity.length() < MIN_SPEED:
		return false
	var angle: float = absf(_angle())
	return angle > MIN_ANGLE and angle < MAX_ANGLE \
			and _car.wheels[2].is_in_contact() and _car.wheels[3].is_in_contact()
