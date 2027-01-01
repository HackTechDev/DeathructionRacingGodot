class_name TireSmoke
extends Node
## Fumée des pneus qui glissent, ou poussière selon le revêtement. Enfant d'une voiture.

const FAINT_SLIDE: float = 2.5
const FULL_SLIDE: float = 11.0
## Gerbe d'eau soulevée sur sol mouillé, entre ces vitesses (m/s).
const SPRAY_SPEEDS: Vector2 = Vector2(7.0, 32.0)
const SPRAY_STRENGTH: float = 0.3
const SPRAY_COLOR: Color = Color(0.72, 0.77, 0.82)
## Nuage soulevé sur la terre ou la neige, même sans glisser, entre ces vitesses (m/s).
const DUST_SPEEDS: Vector2 = Vector2(4.0, 26.0)
const DUST_STRENGTH: float = 0.5
## Taille des bouffées : fumée, puis poussière.
const PUFF_SCALES: Vector2 = Vector2(0.6, 1.0)
const DUST_SCALES: Vector2 = Vector2(1.2, 2.6)
## Marge autour de la traînée (m), puis part de sa longueur ajoutée pour les virages.
const PUFF_MARGIN: float = 3.0
const TURN_MARGIN: float = 0.15
const DEFAULT_COLOR: Color = Color(0.85, 0.85, 0.87)

@export var puff_scene: PackedScene
## Bouffées soignées : voir `ParticleLook`.
@export var rich_scene: PackedScene

var _puffs: Array[GPUParticles3D] = []

@onready var _car: Car = get_parent()


func _ready() -> void:
	add_to_group(ParticleLook.GROUP)
	apply_particles()
	_car.retired.connect(_hide_puffs)


## Refait les bouffées, selon l'aspect et la qualité du moment.
func apply_particles() -> void:
	for puff: GPUParticles3D in _puffs:
		puff.queue_free()
	_puffs.clear()
	if ParticleLook.look == ParticleLook.Look.NONE:
		return
	var is_rich: bool = ParticleLook.look == ParticleLook.Look.RICH
	for wheel: CarWheel in _car.wheels:
		var puff: GPUParticles3D = (rich_scene if is_rich else puff_scene).instantiate()
		if is_rich:
			puff.amount = ParticleLook.smoke_amount
		puff.top_level = true
		# Copie : la couleur change selon le sol de chaque roue.
		puff.process_material = puff.process_material.duplicate()
		add_child(puff)
		_puffs.append(puff)


func _hide_puffs() -> void:
	for puff: GPUParticles3D in _puffs:
		puff.hide()


func _physics_process(_delta: float) -> void:
	for i: int in _puffs.size():
		_update_puff(_puffs[i], _car.wheels[i])


func _update_puff(puff: GPUParticles3D, wheel: CarWheel) -> void:
	var strength: float = smoothstep(FAINT_SLIDE, FULL_SLIDE, wheel.slide_speed)
	var spray: float = CarWheel.wetness * SPRAY_STRENGTH * smoothstep(
			SPRAY_SPEEDS.x, SPRAY_SPEEDS.y, absf(_car.forward_speed))
	# Une terre détrempée ne poudroie plus.
	var dust: float = 0.0
	if wheel.surface and wheel.surface.is_loose:
		dust = DUST_STRENGTH * (1.0 - CarWheel.wetness) * smoothstep(
				DUST_SPEEDS.x, DUST_SPEEDS.y, absf(_car.forward_speed))
	var is_spray: bool = spray > maxf(strength, dust)
	strength = maxf(maxf(strength, spray), dust)
	var was_emitting: bool = puff.emitting
	puff.emitting = strength > 0.02 and wheel.is_in_contact()
	if not puff.emitting:
		return
	puff.global_position = wheel.get_contact_point()
	if not was_emitting:
		# Sans quoi elle glisserait depuis la dernière trace.
		puff.reset_physics_interpolation()
	if ParticleLook.look == ParticleLook.Look.RICH:
		puff.visibility_aabb = _trail_box(puff.lifetime)
	puff.amount_ratio = maxf(strength, 0.15)
	var material: ParticleProcessMaterial = puff.process_material
	var scales: Vector2 = DUST_SCALES if dust > 0.0 else PUFF_SCALES
	material.scale_min = scales.x
	material.scale_max = scales.y
	var color: Color = wheel.surface.smoke_color if wheel.surface else DEFAULT_COLOR
	if is_spray:
		color = SPRAY_COLOR
	var light: float = Daylight.current.smoke_light if Daylight.current else 1.0
	material.color = Color(color * light, 1.0)


## Volume de la traînée, derrière la roue. Trop petit, la fumée disparaîtrait dès que la
## roue sort de l'écran ; trop grand, elle serait calculée pour rien.
func _trail_box(lifetime: float) -> AABB:
	var trail: Vector3 = -_car.linear_velocity * lifetime
	return AABB().expand(trail).grow(PUFF_MARGIN + trail.length() * TURN_MARGIN)
