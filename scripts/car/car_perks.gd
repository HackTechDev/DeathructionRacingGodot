class_name CarPerks
extends Node3D
## Effets passagers d'un bonus : bouclier et poussée de turbo. Enfant d'une voiture.

const TURBO_ACCELERATION: float = 15.0
const TURBO_MAX_SPEED: float = 55.0
## Le bouclier clignote avant de céder (s).
const WARNING_TIME: float = 1.5

var shield_time: float = 0.0
var turbo_time: float = 0.0

@onready var _car: Car = get_parent()
@onready var _bubble: MeshInstance3D = $Bubble


func _ready() -> void:
	_bubble.hide()
	set_physics_process(false)


func start_shield(duration: float) -> void:
	shield_time = maxf(shield_time, duration)
	set_physics_process(true)


func start_turbo(duration: float) -> void:
	turbo_time = maxf(turbo_time, duration)
	set_physics_process(true)


## Vrai tant qu'aucun choc n'abîme la voiture.
func is_shielded() -> bool:
	return shield_time > 0.0


func _physics_process(delta: float) -> void:
	shield_time -= delta
	turbo_time -= delta
	_bubble.visible = is_shielded() \
			and (shield_time > WARNING_TIME or fposmod(shield_time, 0.3) < 0.18)
	if turbo_time > 0.0 and not _car.is_held and _car.forward_speed < TURBO_MAX_SPEED:
		_car.apply_central_force(_car.global_basis.z * _car.mass * TURBO_ACCELERATION)
	if shield_time <= 0.0 and turbo_time <= 0.0:
		_bubble.hide()
		set_physics_process(false)
