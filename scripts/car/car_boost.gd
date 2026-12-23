class_name CarBoost
extends Node3D
## Turbo à réserve et saut. Enfant d'une voiture ; inactif si le modèle n'en a pas.

## Les flammes du turbo s'allument ou s'éteignent.
signal flame_changed
signal jumped

## Réserve nécessaire pour rallumer un turbo vidé.
const RESTART_CHARGE: float = 0.25
## La poussée faiblit puis disparaît entre ces vitesses (m/s).
const FADE_SPEEDS: Vector2 = Vector2(48.0, 66.0)
const MIN_GROUNDED_WHEELS: int = 3
## En l'air après un saut, la voiture se remet à plat (1/s² puis 1/s).
const LEVELING: float = 9.0
const SPIN_DAMPING: float = 3.0
const SOUND_VOLUME: float = -2.0

## Réserve de turbo, puis préparation du saut : de 0 à 1.
var charge: float = 1.0
var jump_charge: float = 1.0
var is_boosting: bool = false

var _is_empty: bool = false
var _is_jumping: bool = false
var _was_jump_pressed: bool = false
var _sound: AudioStreamPlayer3D

@onready var _car: Car = get_parent()
@onready var _flame: GPUParticles3D = $Flame
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	if not has_boost() and not has_jump():
		hide()
		set_physics_process(false)
		return
	var body: CarBody = $"../Body"
	# Après la mise à l'échelle de la carrosserie, faite par la voiture.
	(func() -> void: position = body.transform * body.exhaust_position).call_deferred()
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = SoundBank.wind()
	_sound.bus = &"Moteurs"
	_sound.volume_db = SOUND_VOLUME
	_sound.pitch_scale = 1.7
	_sound.unit_size = 10.0
	add_child(_sound)


func has_boost() -> bool:
	return _car.specs.boost_force > 0.0


func has_jump() -> bool:
	return _car.specs.jump_speed > 0.0


func has_flame() -> bool:
	return _light.visible


func show_flame(is_lit: bool) -> void:
	_flame.emitting = is_lit
	_light.visible = is_lit


## Pour un ralenti : les flammes bougent malgré la pause, mais le turbo ne pousse pas.
func set_always_active(is_active: bool) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS if is_active else Node.PROCESS_MODE_INHERIT
	set_physics_process(not is_active and (has_boost() or has_jump()))


func _physics_process(delta: float) -> void:
	var controller: CarController = _car.controller
	var is_free: bool = controller != null and not _car.is_held
	_update_boost(is_free and controller.boost, delta)
	_update_jump(is_free and controller.jump, delta)


func _update_boost(is_wanted: bool, delta: float) -> void:
	var specs: CarSpecs = _car.specs
	is_boosting = is_wanted and has_boost() and not _is_empty
	if is_boosting:
		charge = maxf(charge - delta / specs.boost_duration, 0.0)
		_is_empty = charge <= 0.0
		var fade: float = 1.0 - smoothstep(FADE_SPEEDS.x, FADE_SPEEDS.y, _car.forward_speed)
		_car.apply_central_force(_car.global_basis.z * specs.boost_force * fade)
	else:
		charge = minf(charge + delta / specs.boost_recharge_time, 1.0)
		_is_empty = _is_empty and charge < RESTART_CHARGE
	if has_flame() != is_boosting:
		show_flame(is_boosting)
		if SoundBank.is_audible:
			_sound.playing = is_boosting
		flame_changed.emit()


func _update_jump(is_pressed: bool, delta: float) -> void:
	jump_charge = minf(jump_charge + delta / _car.specs.jump_recharge_time, 1.0)
	var grounded: int = _grounded_wheels()
	if is_pressed and not _was_jump_pressed and has_jump() and jump_charge >= 1.0 \
			and grounded >= MIN_GROUNDED_WHEELS:
		jump_charge = 0.0
		_is_jumping = true
		_car.linear_velocity += Vector3.UP * _car.specs.jump_speed
		jumped.emit()
	elif _is_jumping:
		if grounded > 0 and jump_charge * _car.specs.jump_recharge_time > 0.3:
			_is_jumping = false
		elif grounded == 0:
			_level(delta)
	_was_jump_pressed = is_pressed


func _level(delta: float) -> void:
	var tilt: Vector3 = _car.global_basis.y.cross(Vector3.UP)
	_car.angular_velocity += tilt * LEVELING * delta
	_car.angular_velocity *= exp(-SPIN_DAMPING * delta)


func _grounded_wheels() -> int:
	var count: int = 0
	for wheel: CarWheel in _car.wheels:
		if wheel.is_in_contact():
			count += 1
	return count
