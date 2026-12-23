class_name CarShowcase
extends Node3D
## Présente une voiture dans le menu, la caméra tournant autour.

const TURN_SPEED: float = 0.35
const LENGTH_MARGIN: float = 1.08

@export var car_scene: PackedScene

var _car: Car

@onready var _pivot: Node3D = $Pivot


func _process(delta: float) -> void:
	_pivot.rotate_y(TURN_SPEED * delta)


func show_sky(preset: SkyPreset) -> void:
	($Environment as Daylight).apply(preset)


func show_car(specs: CarSpecs, livery: CarLivery) -> void:
	if _car:
		_car.queue_free()
	_car = car_scene.instantiate()
	_car.specs = specs
	_car.livery = livery
	_car.body_color = livery.color
	_car.is_held = true
	# Le menu reste silencieux.
	_car.get_node("CarAudio").free()
	add_child(_car)
	_car.place_at(Transform3D.IDENTITY)
	# Recule la caméra pour les voitures longues.
	_pivot.scale = Vector3.ONE * maxf(1.0, specs.body_scale.z * LENGTH_MARGIN)


func repaint(livery: CarLivery) -> void:
	_car.repaint(livery)
