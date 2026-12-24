class_name CarFire
extends Node3D
## Flammes d'une voiture en feu. Enfant d'une voiture.

const LIGHT_ENERGY: float = 2.5

@onready var _damage: CarDamage = $"../CarDamage"
@onready var _flames: GPUParticles3D = $Flames
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	var body: CarBody = $"../Body"
	# Après la mise à l'échelle de la carrosserie, faite par la voiture.
	(func() -> void: position = body.transform * body.engine_position).call_deferred()
	_damage.caught_fire.connect(set_burning.bind(true))
	_damage.repaired.connect(set_burning.bind(false))
	_damage.extinguished.connect(set_burning.bind(false))
	set_burning(false)


func _process(_delta: float) -> void:
	var time: float = Time.get_ticks_msec() / 1000.0
	_light.light_energy = LIGHT_ENERGY * (0.8 + 0.12 * sin(time * 23.0) + 0.08 * sin(time * 37.0))


func is_burning() -> bool:
	return _light.visible


func set_burning(burning: bool) -> void:
	_flames.emitting = burning
	_light.visible = burning
	set_process(burning)
