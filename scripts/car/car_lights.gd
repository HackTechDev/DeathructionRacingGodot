class_name CarLights
extends Node3D
## Phares allumés la nuit, et feux arrière qui s'illuminent au freinage. Enfant d'une voiture.

const TAIL: StandardMaterial3D = preload("res://resources/materials/tail.tres")
const TAIL_ENERGY: float = 0.6
const BRAKE_ENERGY: float = 5.0
## Appui sur la pédale à partir duquel les feux s'allument.
const BRAKE_THRESHOLD: float = 0.05
## Appel de phares : durée et éclat.
const FLASH_TIME: float = 0.55
const FLASH_ENERGY: float = 26.0

## Le rendu des navigateurs n'accepte que quelques lumières par objet, et la route est un seul
## objet : seule la voiture du joueur éclaire vraiment.
var _has_few_lights: bool = \
		RenderingServer.get_current_rendering_method() == "gl_compatibility"
var _is_player: bool = false
var _is_night: bool = true
var _tail: StandardMaterial3D = TAIL.duplicate()
var _beam: SpotLight3D
var _glow: OmniLight3D
var _lamps: Array[Node3D] = []
var _flash_timer: float = 0.0

@onready var _car: Car = get_parent()


func _ready() -> void:
	_tail.emission_energy_multiplier = TAIL_ENERGY
	($"../CarBatch" as CarBatch).replace_material(TAIL, _tail)
	add_to_group(Daylight.NIGHT_GROUP)
	if Daylight.current and Daylight.current.is_night:
		_switch_on()


## La nuit peut tomber en route, et le jour revenir.
func apply_night(is_night: bool) -> void:
	_is_night = is_night
	if is_night and not _beam:
		_switch_on()


## Deux coups de pleins phares, de jour comme de nuit.
func flash() -> void:
	_flash_timer = FLASH_TIME
	if not _beam:
		_switch_on()


func _switch_on() -> void:
	var body: Node3D = $"../Body"
	for path: NodePath in [^"HeadlightLeft", ^"HeadlightRight"] as Array[NodePath]:
		if body.has_node(path):
			_lamps.append(body.get_node(path))
	_beam = SpotLight3D.new()
	_beam.position = Vector3(0.0, 0.35, 2.3)
	_beam.rotation_degrees = Vector3(-7.0, 180.0, 0.0)
	_beam.light_color = Color(1.0, 0.95, 0.82)
	_beam.light_energy = 9.0
	_beam.spot_range = 55.0
	_beam.spot_angle = 34.0
	_beam.spot_attenuation = 0.7
	_beam.distance_fade_enabled = true
	_beam.distance_fade_begin = 110.0
	_beam.distance_fade_length = 40.0
	add_child(_beam)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0.0, 0.4, -2.5)
	_glow.light_color = Color(1.0, 0.1, 0.05)
	_glow.omni_range = 5.0
	_glow.distance_fade_enabled = true
	_glow.distance_fade_begin = 40.0
	add_child(_glow)


func _process(delta: float) -> void:
	var is_braking: bool = _car.controller != null and not _car.is_held \
			and _car.drivetrain.brake_pedal > BRAKE_THRESHOLD
	_tail.emission_energy_multiplier = BRAKE_ENERGY if is_braking else TAIL_ENERGY
	if not _beam:
		return
	_flash_timer -= delta
	var is_flashing: bool = _flash_timer > 0.0 and fmod(_flash_timer, 0.28) > 0.1
	if not _is_player and _car.controller is PlayerController:
		_is_player = true
		# Ses phares seulement, seules lampes dont les ombres se voient assez pour leur coût.
		if not _has_few_lights:
			Sun.lend_shadows(_beam, Settings.Quality.HIGH)
	if (_has_few_lights and not _is_player) or (not _is_night and not is_flashing):
		_beam.hide()
		_glow.hide()
		return
	_glow.show()
	_glow.light_energy = 1.6 if is_braking else 0.2
	var working: int = 0
	for lamp: Node3D in _lamps:
		working += int(_car.batch.is_attached(lamp))
	_beam.visible = working > 0 and _car.damage.health() > 0.0
	_beam.light_energy = FLASH_ENERGY if is_flashing else 9.0 * working
