class_name PlayerController
extends CarController
## Commandes du joueur : manette directe, clavier lissé.

## Variation par seconde des commandes au clavier.
@export var pedal_press_rate: float = 4.0
@export var pedal_release_rate: float = 8.0
@export var steer_rate: float = 14.0
@export var steer_return_rate: float = 16.0

var _using_gamepad: bool = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_using_gamepad = false
	elif event is InputEventJoypadButton:
		_using_gamepad = true
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.2:
			_using_gamepad = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("respawn"):
		respawn_requested.emit()


func update(car: Car, delta: float) -> void:
	var throttle_target: float = Input.get_action_strength("throttle")
	var brake_target: float = Input.get_action_strength("brake")
	var steer_target: float = Input.get_axis("steer_right", "steer_left")
	handbrake = Input.get_action_strength("handbrake")
	boost = Input.is_action_pressed("boost")
	jump = Input.is_action_pressed("jump")
	fire = Input.is_action_pressed("fire")
	ram = int(Input.is_action_pressed("ram_left")) - int(Input.is_action_pressed("ram_right"))
	is_manual = Settings.has_manual_gearbox
	shift = int(Input.is_action_just_pressed("shift_up")) \
			- int(Input.is_action_just_pressed("shift_down"))
	gadget = Input.is_action_pressed("gadget")
	if _using_gamepad:
		throttle = throttle_target
		brake = brake_target
		steering = steer_target
	else:
		throttle = _smooth_pedal(throttle, throttle_target, delta)
		brake = _smooth_pedal(brake, brake_target, delta)
		var returning: bool = is_zero_approx(steer_target) or steer_target * steering < 0.0
		var rate: float = steer_return_rate if returning else steer_rate
		steering = move_toward(steering, steer_target, rate * delta)

	if Input.is_action_just_pressed("toggle_abs"):
		car.abs_enabled = not car.abs_enabled
	if Input.is_action_just_pressed("toggle_traction_control"):
		car.traction_control_enabled = not car.traction_control_enabled


func _smooth_pedal(current: float, target: float, delta: float) -> float:
	var rate: float = pedal_press_rate if target > current else pedal_release_rate
	return move_toward(current, target, rate * delta)
