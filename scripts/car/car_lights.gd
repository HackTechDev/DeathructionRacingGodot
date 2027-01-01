class_name CarLights
extends Node3D
## Phares allumés la nuit, et feux arrière qui s'illuminent au freinage. Enfant d'une voiture.
## Avec l'effet LightGlow, ampoules et feux sont assez vifs pour être entourés d'un halo.

const TAIL: StandardMaterial3D = preload("res://resources/materials/tail.tres")
const LAMP: StandardMaterial3D = preload("res://resources/materials/lamp.tres")
## Débuts des noms des feux arrière, troisième feu stop compris.
const TAIL_NAMES: Array[String] = ["TailLight", "Stop", "HighStop", "RainLight", "Light", "PanelBar"]
## Projecteurs tournés vers l'arrière : un halo éblouirait le joueur, qui les a sous les yeux.
const WORK_NAME: String = "Work"
## Éclats d'origine, sans halo.
const PLAIN_TAIL: float = 0.6
const PLAIN_BRAKE: float = 5.0
const PLAIN_LAMP: float = 1.0
## Éclat du faisceau d'un phare.
const BEAM_ENERGY: float = 9.0
## Appui sur la pédale à partir duquel les feux s'allument.
const BRAKE_THRESHOLD: float = 0.05
## Appel de phares : durée, et éclat des deux phares réunis.
const FLASH_TIME: float = 0.55
const FLASH_ENERGY: float = 26.0
## Départ du faisceau unique, et écart d'un faisceau à son phare (m).
const CENTER: Vector3 = Vector3(0.0, 0.35, 2.3)
const LENS_GAP: float = 0.12

@export_group("Éclat avec halo")
## Ampoules des phares, le jour puis la nuit. Éteintes si la voiture est détruite.
@export_range(0.0, 60.0, 0.5) var lamp_day: float = 20.0
@export_range(0.0, 60.0, 0.5) var lamp_night: float = 24.0
## Feux arrière : le jour, la nuit, puis au freinage.
@export_range(0.0, 60.0, 0.1) var tail_day: float = 0.6
@export_range(0.0, 60.0, 0.1) var tail_night: float = 8.0
@export_range(0.0, 60.0, 0.1) var tail_brake: float = 36.0
@export_group("Faisceaux")
## Reflet des phares sur la route : trop fort, une chaussée mouillée aurait aussi son halo.
@export_range(0.0, 1.0, 0.05) var beam_specular: float = 0.3

## Le rendu des navigateurs n'accepte que quelques lumières par objet, et la route est un seul
## objet : seule la voiture du joueur éclaire vraiment, d'un seul faisceau.
var _has_few_lights: bool = \
		RenderingServer.get_current_rendering_method() == "gl_compatibility"
var _is_player: bool = false
var _is_night: bool = false
var _tail: StandardMaterial3D = TAIL.duplicate()
var _lamp: StandardMaterial3D = LAMP.duplicate()
## Phares de la voiture, avec le faisceau de chacun.
var _lamps: Array[Node3D] = []
var _beams: Array[SpotLight3D] = []
var _glow: OmniLight3D
var _flash_timer: float = 0.0

@onready var _car: Car = get_parent()
@onready var _body: Node3D = $"../Body"


func _ready() -> void:
	_tail.emission_energy_multiplier = PLAIN_TAIL
	var batch: CarBatch = $"../CarBatch"
	_sort_lights()
	batch.replace_material(LAMP, _lamp)
	add_to_group(Daylight.NIGHT_GROUP)
	apply_night(Daylight.current != null and Daylight.current.is_night)


## La nuit peut tomber en route, et le jour revenir.
func apply_night(is_night: bool) -> void:
	_is_night = is_night
	if is_night and _beams.is_empty():
		_switch_on()


## Deux coups de pleins phares, de jour comme de nuit.
func flash() -> void:
	_flash_timer = FLASH_TIME
	if _beams.is_empty():
		_switch_on()


func _switch_on() -> void:
	for path: NodePath in [^"HeadlightLeft", ^"HeadlightRight"] as Array[NodePath]:
		if not _body.has_node(path):
			continue
		_lamps.append(_body.get_node(path))
		_beams.append(_create_beam())
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0.0, 0.4, -2.5)
	_glow.light_color = Color(1.0, 0.1, 0.05)
	_glow.omni_range = 5.0
	LightHaze.tune(_glow, LightHaze.Kind.NONE)
	_glow.distance_fade_enabled = true
	_glow.distance_fade_begin = 40.0
	add_child(_glow)


func _create_beam() -> SpotLight3D:
	var beam: SpotLight3D = SpotLight3D.new()
	beam.rotation_degrees = Vector3(-7.0, 180.0, 0.0)
	beam.light_color = Color(1.0, 0.95, 0.82)
	beam.spot_range = 55.0
	LightHaze.tune(beam, LightHaze.Kind.HEADLIGHT)
	beam.spot_angle = 34.0
	beam.spot_attenuation = 0.7
	beam.distance_fade_enabled = true
	beam.distance_fade_begin = 110.0
	beam.distance_fade_length = 40.0
	add_child(beam)
	return beam


func _process(delta: float) -> void:
	var is_braking: bool = _car.controller != null and not _car.is_held \
			and _car.drivetrain.brake_pedal > BRAKE_THRESHOLD
	_flash_timer -= delta
	var is_flashing: bool = _flash_timer > 0.0 and fmod(_flash_timer, 0.28) > 0.1
	var is_alive: bool = _car.damage.health() > 0.0
	_light_lenses(is_braking, is_flashing, is_alive)
	if _beams.is_empty():
		return
	if not _is_player and _car.controller is PlayerController:
		_is_player = true
		# Ses phares seulement, seules lampes dont les ombres se voient assez pour leur coût.
		if not _has_few_lights:
			for beam: SpotLight3D in _beams:
				Sun.lend_shadows(beam, Settings.Quality.HIGH)
	var is_lit: bool = (_is_night or is_flashing) and (_is_player or not _has_few_lights)
	_glow.visible = is_lit
	_glow.light_energy = 1.6 if is_braking else 0.2
	_light_road(is_lit and is_alive, FLASH_ENERGY if is_flashing else BEAM_ENERGY * _beams.size())


## Câbles, sangles et liserés rouges partagent le matériau des feux : ils ne s'allument pas.
func _sort_lights() -> void:
	var work: StandardMaterial3D = LAMP.duplicate()
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node
		if piece.mesh and TAIL in [piece.material_override, piece.mesh.surface_get_material(0)] \
				and TAIL_NAMES.any(func(start: String) -> bool: return piece.name.begins_with(start)):
			piece.material_override = _tail
		elif piece.mesh and piece.name.begins_with(WORK_NAME) \
				and LAMP in [piece.material_override, piece.mesh.surface_get_material(0)]:
			piece.material_override = work


## Ampoules et feux arrière.
func _light_lenses(is_braking: bool, is_flashing: bool, is_alive: bool) -> void:
	var tail: float = PLAIN_BRAKE if is_braking else PLAIN_TAIL
	var lamp: float = PLAIN_LAMP
	if LightGlow.is_on:
		tail = tail_night if _is_night else tail_day
		if is_braking:
			tail = tail_brake
		lamp = lamp_night if _is_night or is_flashing else lamp_day
		if not is_alive:
			lamp = 0.0
	_tail.emission_energy_multiplier = tail
	_lamp.emission_energy_multiplier = lamp


## `energy` : éclat des deux phares réunis. Un phare arraché n'éclaire plus.
func _light_road(is_lit: bool, energy: float) -> void:
	var share: float = energy / _beams.size()
	var is_split: bool = LightGlow.is_on and not _has_few_lights
	var total: float = 0.0
	for i: int in _beams.size():
		var works: bool = is_lit and _car.batch.is_attached(_lamps[i])
		total += share if works else 0.0
		_beams[i].position = _lens_place(_lamps[i]) if is_split else CENTER
		_beams[i].light_energy = share
		_beams[i].light_specular = beam_specular if LightGlow.is_on else 0.5
		_beams[i].visible = works and is_split
	if not is_split:
		_beams[0].light_energy = total
		_beams[0].visible = total > 0.0


## Juste devant un phare. Recalculé, car la carrosserie change d'échelle après `_ready`.
func _lens_place(lamp: Node3D) -> Vector3:
	return _body.transform * _car.batch.pose_in_body(lamp).origin - position + Vector3.BACK * LENS_GAP
