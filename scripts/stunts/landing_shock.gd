class_name LandingShock
extends RefCounted
## Abîme une voiture qui retombe d'un saut : la suspension n'encaisse pas tout.
## Plus la chute est rapide et la voiture de travers, plus il y a de casse.

## Une bosse n'est pas un saut (s).
const MIN_AIR_TIME: float = 0.3
## Vitesse de chute que la suspension absorbe (m/s).
const SOFT_SPEED: float = 3.0
## Dégâts par m/s au-delà, pour une voiture de solidité ordinaire.
const DAMAGE_PER_SPEED: float = 0.012
## La tôle souffre bien plus que la mécanique : la casse se voit, la partie continue.
const STRAIN_RATIO: float = 5.0
## Multiplie les dégâts d'une voiture qui retombe sur le toit.
const ROOF_FACTOR: float = 2.5
## Inclinaison sous laquelle la voiture retombe à plat : le moteur, plus lourd, touche d'abord.
const FLAT_TILT: float = 0.06
## Part du choc qui vient du dessous.
const UPWARD_SHARE: float = 0.6

var _car: Car
var _air_time: float = 0.0
var _velocity: Vector3 = Vector3.ZERO


func _init(car: Car) -> void:
	_car = car
	car.teleported.connect(func() -> void: _air_time = 0.0)


## À appeler à chaque tick physique.
func update(delta: float) -> void:
	var normal: Vector3 = Vector3.ZERO
	for wheel: CarWheel in _car.wheels:
		if wheel.is_in_contact():
			normal += wheel.get_contact_normal()
	if normal.is_zero_approx() and _car.get_contact_count() == 0:
		_air_time += delta
		_velocity = _car.linear_velocity
		return
	if _air_time >= MIN_AIR_TIME:
		# Sur une pente de réception, la voiture touche moins fort.
		_strike(normal.normalized() if not normal.is_zero_approx() else Vector3.UP)
	_air_time = 0.0


func _strike(normal: Vector3) -> void:
	var excess: float = -_velocity.dot(normal) - SOFT_SPEED
	if excess <= 0.0:
		return
	var ground: Vector3 = _car.global_basis.inverse() * -normal
	var side: Vector3 = Vector3(ground.x, 0.0, ground.z)
	side = side.normalized() if side.length() > FLAT_TILT else Vector3.BACK
	var uprightness: float = clampf(-ground.y, 0.0, 1.0)
	var amount: float = excess * DAMAGE_PER_SPEED * lerpf(ROOF_FACTOR, 1.0, uprightness) \
			* _car.specs.fragility / CarDamage.USUAL_FRAGILITY
	_car.contact_point = Vector3(side.x * _car.specs.track_width * 0.5,
			signf(ground.y) * 0.3, side.z * _car.specs.wheelbase * 0.75)
	var direction: Vector3 = (side + Vector3.UP * signf(ground.y) * UPWARD_SHARE).normalized()
	# Bruit, étincelles et rayures d'un choc ordinaire.
	_car.impacted.emit(-direction * excess)
	_car.damage.receive(amount, direction, amount * STRAIN_RATIO)
