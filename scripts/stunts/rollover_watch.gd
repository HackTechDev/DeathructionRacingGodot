class_name RolloverWatch
extends RefCounted
## Signale une voiture restée sur le toit ou sur le flanc, qui ne repartira pas seule.

signal stuck

## Temps laissé à la voiture pour retomber sur ses roues (s).
const DELAY: float = 2.5
## Au-delà, elle glisse ou roule encore (m/s).
const MAX_SPEED: float = 2.0
## Hauteur de l'axe vertical de la voiture sous laquelle ses roues ne portent plus.
const MIN_UPRIGHTNESS: float = 0.5

var _car: Car
var _timer: float = 0.0
## Un seul signal par retournement : le joueur peut choisir de rester ainsi.
var _is_reported: bool = false


func _init(car: Car) -> void:
	_car = car
	car.teleported.connect(_reset)


## À appeler à chaque tick physique.
func update(delta: float) -> void:
	if _car.global_basis.y.y >= MIN_UPRIGHTNESS:
		_reset()
		return
	_timer = _timer + delta if _car.linear_velocity.length() < MAX_SPEED else 0.0
	if _timer >= DELAY and not _is_reported:
		_is_reported = true
		stuck.emit()


func _reset() -> void:
	_timer = 0.0
	_is_reported = false
