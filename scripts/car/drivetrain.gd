class_name Drivetrain
extends RefCounted
## Moteur et boîte, automatique ou manuelle. Convertit les pédales en couple aux roues motrices.

const REVERSE: int = -1
const RPM_TO_RAD: float = TAU / 60.0
## Durée d'appui à l'arrêt avant d'engager la marche opposée.
const DIRECTION_CHANGE_DELAY: float = 0.25
const STANDSTILL_SPEED: float = 1.0
const MIN_TIME_BETWEEN_SHIFTS: float = 0.5
## Couple transmis par le différentiel par rad/s d'écart entre ses deux roues (N·m).
const DIFFERENTIAL_STIFFNESS: float = 25.0

var gear: int = 1
var rpm: float = 0.0
## Accélérateur effectif, quel que soit le sens de marche.
var gas: float = 0.0
## Couple moteur total aux roues (N·m), positif vers l'avant.
var drive_torque: float = 0.0
## Couple de frein moteur total aux roues (N·m), toujours positif.
var engine_brake_torque: float = 0.0
## Inertie du moteur ramenée aux roues (kg·m²), nulle embrayage ouvert.
var driven_inertia: float = 0.0
## Pédale de frein effective : les pédales s'inversent en marche arrière.
var brake_pedal: float = 0.0
## Le pilote passe lui-même les rapports ; la marche arrière reste automatique.
var is_manual: bool = false
## Part de puissance disponible, réduite par les dégâts.
var power_factor: float = 1.0

var _specs: CarSpecs
var _speed: float = 0.0
var _shift_timer: float = 0.0
var _since_shift: float = 0.0
var _direction_timer: float = 0.0


func _init(specs: CarSpecs) -> void:
	_specs = specs
	reset()


func reset() -> void:
	gear = 1
	rpm = _specs.idle_rpm
	drive_torque = 0.0
	engine_brake_torque = 0.0
	driven_inertia = 0.0
	brake_pedal = 0.0
	_shift_timer = 0.0
	_since_shift = 0.0
	_direction_timer = 0.0


## `wheel_spin` : rotation moyenne des roues motrices (rad/s).
func update(
		throttle: float, brake: float, speed: float, wheel_spin: float, delta: float
) -> void:
	_speed = speed
	_update_direction(throttle, brake, speed, delta)
	var reversing: bool = gear == REVERSE
	gas = brake if reversing else throttle
	brake_pedal = throttle if reversing else brake

	_shift_timer = maxf(_shift_timer - delta, 0.0)
	_since_shift += delta
	if not reversing and not is_manual:
		_update_gear(speed)

	var wheel_rpm: float = absf(wheel_spin) / RPM_TO_RAD * _total_ratio(gear)
	# Embrayage : au démarrage, le moteur tourne plus vite que les roues.
	var clutch_rpm: float = lerpf(_specs.idle_rpm, _specs.launch_rpm, gas)
	var target_rpm: float = clampf(maxf(wheel_rpm, clutch_rpm), _specs.idle_rpm, _specs.max_rpm)
	rpm = lerpf(rpm, target_rpm, 1.0 - exp(-20.0 * delta))

	var ratio: float = _total_ratio(gear)
	var is_engaged: bool = _shift_timer <= 0.0
	drive_torque = 0.0
	if is_engaged and wheel_rpm < _specs.max_rpm:
		drive_torque = gas * _specs.torque_at(target_rpm) * ratio \
				* _specs.efficiency * power_factor
		if reversing:
			drive_torque = -drive_torque
	engine_brake_torque = (1.0 - gas) * _specs.engine_brake_torque * ratio \
			* minf(wheel_rpm / _specs.max_rpm, 1.0)
	# Tant que l'embrayage patine, le moteur ne freine pas la montée en régime des roues.
	driven_inertia = _specs.engine_inertia * ratio * ratio \
			if is_engaged and wheel_rpm >= clutch_rpm else 0.0


## Monte (1) ou descend (-1) un rapport. Refuse celui qui ferait exploser le moteur.
func shift(direction: int) -> void:
	var new_gear: int = gear + direction
	if gear == REVERSE or new_gear < 1 or new_gear > _specs.gear_ratios.size():
		return
	if direction < 0 and _rpm_in_gear(new_gear, _speed) > _specs.max_rpm:
		return
	_change_gear(new_gear)


## Couple que le différentiel ajoute à une roue, selon l'avance de l'autre (N·m).
func differential_torque(spin_gap: float) -> float:
	return clampf(spin_gap * DIFFERENTIAL_STIFFNESS,
			-_specs.differential_lock, _specs.differential_lock) * 0.5


func _update_direction(throttle: float, brake: float, speed: float, delta: float) -> void:
	var wants_change: bool
	if gear == REVERSE:
		wants_change = throttle > 0.1 and speed > -STANDSTILL_SPEED
	else:
		wants_change = brake > 0.1 and throttle < 0.1 and speed < STANDSTILL_SPEED
	_direction_timer = _direction_timer + delta if wants_change else 0.0
	if _direction_timer >= DIRECTION_CHANGE_DELAY:
		_direction_timer = 0.0
		_change_gear(1 if gear == REVERSE else REVERSE)


func _update_gear(speed: float) -> void:
	if _since_shift < MIN_TIME_BETWEEN_SHIFTS:
		return
	var current_rpm: float = _rpm_in_gear(gear, speed)
	var up_rpm: float = lerpf(_specs.upshift_rpm.x, _specs.upshift_rpm.y, gas)
	var down_rpm: float = lerpf(_specs.downshift_rpm.x, _specs.downshift_rpm.y, gas)
	if gear < _specs.gear_ratios.size() and current_rpm > up_rpm:
		_change_gear(gear + 1)
	elif gear > 1 and current_rpm < down_rpm and _rpm_in_gear(gear - 1, speed) < up_rpm * 0.95:
		_change_gear(gear - 1)


func _change_gear(new_gear: int) -> void:
	gear = new_gear
	_shift_timer = _specs.shift_time
	_since_shift = 0.0


func _total_ratio(for_gear: int) -> float:
	var ratio: float = _specs.reverse_ratio if for_gear == REVERSE \
			else _specs.gear_ratios[for_gear - 1]
	return ratio * _specs.final_drive


func _rpm_in_gear(for_gear: int, speed: float) -> float:
	return absf(speed) / _specs.wheel_radius / RPM_TO_RAD * _total_ratio(for_gear)
