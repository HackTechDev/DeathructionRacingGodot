class_name Drivetrain
extends RefCounted
## Moteur et boîte automatique. Convertit les pédales en force aux roues arrière.

const REVERSE: int = -1
const RPM_TO_RAD: float = TAU / 60.0
## Durée d'appui à l'arrêt avant d'engager la marche opposée.
const DIRECTION_CHANGE_DELAY: float = 0.25
const STANDSTILL_SPEED: float = 1.0
const MIN_TIME_BETWEEN_SHIFTS: float = 0.5

var gear: int = 1
var rpm: float = 0.0
## Force motrice signée (N), positive vers l'avant.
var drive_force: float = 0.0
## Force de frein moteur (N), toujours positive.
var engine_brake_force: float = 0.0
## Pédale de frein effective : les pédales s'inversent en marche arrière.
var brake_pedal: float = 0.0

var _specs: CarSpecs
var _shift_timer: float = 0.0
var _since_shift: float = 0.0
var _direction_timer: float = 0.0


func _init(specs: CarSpecs) -> void:
	_specs = specs
	reset()


func reset() -> void:
	gear = 1
	rpm = _specs.idle_rpm
	drive_force = 0.0
	engine_brake_force = 0.0
	brake_pedal = 0.0
	_shift_timer = 0.0
	_since_shift = 0.0
	_direction_timer = 0.0


func update(throttle: float, brake: float, speed: float, delta: float) -> void:
	_update_direction(throttle, brake, speed, delta)
	var reversing: bool = gear == REVERSE
	var gas: float = brake if reversing else throttle
	brake_pedal = throttle if reversing else brake

	_shift_timer = maxf(_shift_timer - delta, 0.0)
	_since_shift += delta
	if not reversing:
		_update_gear(gas, speed)

	var wheel_rpm: float = _rpm_in_gear(gear, speed)
	# Embrayage : au démarrage, le moteur tourne plus vite que les roues.
	var clutch_rpm: float = lerpf(_specs.idle_rpm, _specs.launch_rpm, gas)
	var target_rpm: float = clampf(maxf(wheel_rpm, clutch_rpm), _specs.idle_rpm, _specs.max_rpm)
	rpm = lerpf(rpm, target_rpm, 1.0 - exp(-20.0 * delta))

	var torque_to_force: float = _total_ratio(gear) / _specs.wheel_radius
	drive_force = 0.0
	if _shift_timer <= 0.0 and wheel_rpm < _specs.max_rpm:
		drive_force = gas * _specs.torque_at(target_rpm) * torque_to_force * _specs.efficiency
		if reversing:
			drive_force = -drive_force
	engine_brake_force = (1.0 - gas) * _specs.engine_brake_torque \
			* minf(wheel_rpm / _specs.max_rpm, 1.0) * torque_to_force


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


func _update_gear(gas: float, speed: float) -> void:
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
