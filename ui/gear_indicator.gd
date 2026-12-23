class_name GearIndicator
extends PanelContainer
## Jauges de l'équipement d'une voiture : turbo, saut et mitrailleuse. Caché sans équipement.

const READY_COLOR: Color = Color(0.45, 0.85, 1.0)
const WAITING_COLOR: Color = Color(1.0, 1.0, 1.0, 0.45)
const HEAT_COLOR: Color = Color(1.0, 0.6, 0.15)
const OVERHEAT_COLOR: Color = Color(0.95, 0.15, 0.1)

var _car: Car

@onready var _boost_bar: ProgressBar = %BoostBar
@onready var _jump_bar: ProgressBar = %JumpBar
@onready var _gun_bar: ProgressBar = %GunBar


func follow(car: Car) -> void:
	_car = car
	(%BoostRow as Control).visible = car.boost.has_boost()
	(%JumpRow as Control).visible = car.boost.has_jump()
	(%GunRow as Control).visible = car.specs.bullet_damage > 0.0
	visible = car.boost.has_boost() or car.boost.has_jump() or car.specs.bullet_damage > 0.0


func _process(_delta: float) -> void:
	if not _car or not visible:
		return
	_boost_bar.value = _car.boost.charge
	_boost_bar.modulate = READY_COLOR
	_jump_bar.value = _car.boost.jump_charge
	_jump_bar.modulate = READY_COLOR if _car.boost.jump_charge >= 1.0 else WAITING_COLOR
	_gun_bar.value = _car.gun.heat
	_gun_bar.modulate = OVERHEAT_COLOR if _car.gun.is_overheated else HEAT_COLOR
	(%GunRow as Control).modulate.a = 1.0 if _car.gun.is_working() else 0.25
