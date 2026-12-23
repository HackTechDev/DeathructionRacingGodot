class_name Dashboard
extends Control
## Compte-tours, vitesse, rapport, aspiration et état d'une voiture.

const MPS_TO_KMH: float = 3.6

var _car: Car

@onready var _tachometer: Tachometer = %Tachometer
@onready var _speed_label: Label = %SpeedLabel
@onready var _gear_label: Label = %GearLabel
@onready var _damage_indicator: DamageIndicator = %DamageIndicator
@onready var _slipstream: Label = %Slipstream
@onready var _gear_indicator: GearIndicator = %Gear


func follow(car: Car) -> void:
	_car = car
	_tachometer.max_rpm = car.specs.max_rpm
	_tachometer.red_rpm = car.specs.upshift_rpm.y
	_damage_indicator.follow(car)
	_gear_indicator.follow(car)


func _process(_delta: float) -> void:
	if not _car:
		return
	var drivetrain: Drivetrain = _car.drivetrain
	_speed_label.text = str(roundi(absf(_car.forward_speed) * MPS_TO_KMH))
	_gear_label.text = "R" if drivetrain.gear == Drivetrain.REVERSE else str(drivetrain.gear)
	_tachometer.rpm = drivetrain.rpm
	_slipstream.modulate.a = smoothstep(0.1, 0.5, _car.slipstream)
