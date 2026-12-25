class_name CarMud
extends Node
## Salit la carrosserie sur un sol meuble. La pluie la rince, un arrêt aux stands la lave.
## Enfant d'une voiture.

## Distance sur la terre qui couvre la voiture (m). Une terre mouillée salit plus vite.
const FULL_DISTANCE: float = 1100.0
const WET_FACTOR: float = 2.0
## Temps pour rincer une voiture sous la pluie battante, hors de la terre (s).
const RINSE_TIME: float = 70.0
const MIN_SPEED: float = 3.0
## La boue est plus sombre que la poussière du même sol.
const DARKENING: float = 0.35
## Changement assez grand pour être montré.
const VISIBLE_STEP: float = 0.01

## De 0 (propre) à 1.
var level: float = 0.0

var _shown_level: float = 0.0
var _material: ShaderMaterial
var _surface: SurfaceType

@onready var _car: Car = get_parent()


func _physics_process(delta: float) -> void:
	var surface: SurfaceType = _loose_surface()
	if surface:
		var speed: float = absf(_car.forward_speed)
		if speed > MIN_SPEED:
			var wetness: float = lerpf(1.0, WET_FACTOR, CarWheel.wetness)
			level = minf(level + speed * delta / FULL_DISTANCE * wetness, 1.0)
			_surface = surface
	elif level > 0.0:
		level = maxf(level - CarWheel.wetness * delta / RINSE_TIME, 0.0)
	if absf(level - _shown_level) >= VISIBLE_STEP:
		_show()


func wash() -> void:
	level = 0.0
	_show()


## Sol meuble sous l'une des roues, ou null.
func _loose_surface() -> SurfaceType:
	for wheel: CarWheel in _car.wheels:
		if wheel.surface and wheel.surface.is_loose and wheel.is_in_contact():
			return wheel.surface
	return null


func _show() -> void:
	_shown_level = level
	if not _material:
		if level <= 0.0:
			return
		_material = ShaderMaterial.new()
		_material.shader = preload("res://resources/materials/mud.gdshader")
		_car.batch.cover(_material)
	_material.set_shader_parameter("level", level)
	if _surface:
		_material.set_shader_parameter("mud", _surface.smoke_color.darkened(DARKENING))
