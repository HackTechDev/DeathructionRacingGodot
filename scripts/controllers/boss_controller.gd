class_name BossController
extends BrawlerController
## Pilote d'une Tumbler : se sert de la mitrailleuse, du bélier, du turbo et du saut.

## Tir : angle (radians) et distance (m) de la cible.
const FIRE_ANGLE: float = 0.14
const FIRE_RANGE: float = 55.0
## Rafale et pause (s) : la cible doit pouvoir s'échapper.
const BURST_TIME: float = 1.1
const PAUSE_TIME: float = 1.6
## Turbo : cible bien dans l'axe, ni trop près ni trop loin (m).
const BOOST_ANGLE: float = 0.2
const BOOST_RANGE: Vector2 = Vector2(14.0, 60.0)
## Saute pour se dégager quand autant de voitures le serrent, à cette distance (m).
const CROWD_SIZE: int = 2
const CROWD_DISTANCE: float = 6.0

var _fire_clock: float = 0.0


func update(car: Car, delta: float) -> void:
	super(car, delta)
	var local: Vector3 = car.to_local(_rival.global_position)
	var distance: float = local.length()
	var angle: float = absf(atan2(local.x, local.z))
	var is_attacking: bool = _retreat_timer <= 0.0 and not _rival.is_held
	_fire_clock += delta
	fire = is_attacking and angle < FIRE_ANGLE and distance < FIRE_RANGE \
			and fposmod(_fire_clock, BURST_TIME + PAUSE_TIME) < BURST_TIME
	boost = is_attacking and angle < BOOST_ANGLE \
			and distance > BOOST_RANGE.x and distance < BOOST_RANGE.y \
			and _time_to_crash > BRAKING_TIME
	ram = car.ram.side_in_reach()
	jump = _crowd(car) >= CROWD_SIZE


func _crowd(car: Car) -> int:
	var count: int = 0
	for other: Car in _others:
		if other != car and not other.is_held \
				and other.global_position.distance_to(car.global_position) < CROWD_DISTANCE:
			count += 1
	return count
