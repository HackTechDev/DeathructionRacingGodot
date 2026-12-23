class_name Cockpit
extends Node3D
## Tableau de bord et volant, visibles seulement depuis l'habitacle.

## Tours de volant par rapport à l'angle des roues.
const WHEEL_RATIO: float = 7.0

var _car: Car

@onready var _wheel: Node3D = $SteeringWheel


## `eye` : position des yeux dans le repère de la voiture.
func setup(car: Car, eye: Vector3) -> void:
	_car = car
	position = eye


func _process(_delta: float) -> void:
	if visible:
		_wheel.rotation.z = -_car.steering * WHEEL_RATIO
