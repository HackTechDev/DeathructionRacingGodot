class_name Slipstream
extends RefCounted
## Aspiration : une voiture dans le sillage d'une autre subit moins de traînée.

## Longueur et demi-largeur du sillage (m).
const LENGTH: float = 30.0
const HALF_WIDTH: float = 2.0
const CAR_LENGTH: float = 4.3
## Sous cette vitesse, le sillage est négligeable (m/s).
const MIN_SPEED: float = 15.0


static func update(cars: Array[Car]) -> void:
	for car: Car in cars:
		var strength: float = 0.0
		for leader: Car in cars:
			if leader != car:
				strength = maxf(strength, _wake_strength(car, leader))
		car.slipstream = strength


## 1 juste derrière la voiture de tête, 0 hors de son sillage.
static func _wake_strength(car: Car, leader: Car) -> float:
	if car.forward_speed < MIN_SPEED or leader.forward_speed < MIN_SPEED:
		return 0.0
	var place: Vector3 = leader.global_transform.affine_inverse() * car.global_position
	var distance: float = -place.z - CAR_LENGTH
	if distance < -0.5 or distance > LENGTH or car.global_basis.z.dot(leader.global_basis.z) < 0.8:
		return 0.0
	var alignment: float = 1.0 - smoothstep(HALF_WIDTH * 0.5, HALF_WIDTH, absf(place.x))
	return alignment * (1.0 - clampf(distance / LENGTH, 0.0, 1.0))
