class_name TireSmoke
extends Node
## Fumée des pneus qui glissent, ou poussière selon le revêtement. Enfant d'une voiture.

const FAINT_SLIDE: float = 2.5
const FULL_SLIDE: float = 11.0
## Gerbe d'eau soulevée sur sol mouillé, entre ces vitesses (m/s).
const SPRAY_SPEEDS: Vector2 = Vector2(7.0, 32.0)
const SPRAY_STRENGTH: float = 0.3
const SPRAY_COLOR: Color = Color(0.72, 0.77, 0.82)
const DEFAULT_COLOR: Color = Color(0.85, 0.85, 0.87)

@export var puff_scene: PackedScene

var _puffs: Array[GPUParticles3D] = []

@onready var _car: Car = get_parent()


func _ready() -> void:
	for wheel: CarWheel in _car.wheels:
		var puff: GPUParticles3D = puff_scene.instantiate()
		puff.top_level = true
		# Copie : la couleur change selon le sol de chaque roue.
		puff.process_material = puff.process_material.duplicate()
		add_child(puff)
		_puffs.append(puff)
		_car.retired.connect(puff.hide)


func _physics_process(_delta: float) -> void:
	for i: int in _puffs.size():
		_update_puff(_puffs[i], _car.wheels[i])


func _update_puff(puff: GPUParticles3D, wheel: CarWheel) -> void:
	var strength: float = smoothstep(FAINT_SLIDE, FULL_SLIDE, wheel.slide_speed)
	var spray: float = CarWheel.wetness * SPRAY_STRENGTH * smoothstep(
			SPRAY_SPEEDS.x, SPRAY_SPEEDS.y, absf(_car.forward_speed))
	var is_spray: bool = spray > strength
	strength = maxf(strength, spray)
	puff.emitting = strength > 0.02 and wheel.is_in_contact()
	if not puff.emitting:
		return
	puff.global_position = wheel.get_contact_point()
	puff.amount_ratio = maxf(strength, 0.15)
	var material: ParticleProcessMaterial = puff.process_material
	var color: Color = wheel.surface.smoke_color if wheel.surface else DEFAULT_COLOR
	if is_spray:
		color = SPRAY_COLOR
	var light: float = Daylight.current.smoke_light if Daylight.current else 1.0
	material.color = Color(color * light, 1.0)
