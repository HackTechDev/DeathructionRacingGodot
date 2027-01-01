class_name Daylight
extends Node3D
## Applique un moment de la journée au ciel et au soleil.

## Lampes prévenues quand la nuit tombe ou finit : `apply_night(is_night)`.
const NIGHT_GROUP: StringName = &"night"

## Ciel de la partie en cours, consulté par les voitures.
static var current: SkyPreset

## Ciel montré tant qu'aucun autre n'est demandé.
@export var preset: SkyPreset

@onready var _sun: DirectionalLight3D = $Sun
@onready var _world: WorldEnvironment = $WorldEnvironment
@onready var _image: ImageLighting = $ImageLighting
@onready var _glow: LightGlow = $LightGlow
@onready var _wet: WetReflections = $WetReflections
@onready var _haze: LightHaze = $LightHaze
## Copie pour cette partie seulement : celui de la scène est partagé.
@onready var _environment: Environment = _world.environment.duplicate_deep()
## Ciel dont les couleurs suivent `preset`.
@onready var _sky_material: Material = _environment.sky.sky_material


func _ready() -> void:
	_world.environment = _environment
	_image.setup(_environment)
	_glow.setup(_environment)
	_wet.setup(_environment)
	_haze.setup(_environment, _sun)
	apply(preset)


## Pose les sondes de reflets de ce circuit.
func follow_track(track: Track) -> void:
	_wet.follow_track(track)


## Remplace le ciel.
func use_sky(material: ShaderMaterial) -> void:
	_sky_material = material
	_image.keep_sky(material)
	# Ce ciel change sans cesse, et ses reflets sont à refaire à chaque fois.
	_environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	# La brume garde ses distances avec le ciel, sinon elle le cacherait.
	_environment.fog_sky_affect = 0.0
	_environment.fog_aerial_perspective = 0.4
	apply(preset)


## Sans effet si `wanted` est vide.
func apply(wanted: SkyPreset) -> void:
	if not wanted:
		return
	var was_night: bool = current != null and current.is_night
	preset = wanted
	current = preset
	CarWheel.wetness = preset.wetness
	_sun.rotation_degrees = Vector3(-preset.sun_elevation, preset.sun_azimuth, 0.0)
	_sun.light_color = preset.sun_color
	_sun.light_energy = preset.sun_energy
	for color: StringName in [&"sky_top_color", &"sky_horizon_color", &"ground_horizon_color",
			&"ground_bottom_color"] as Array[StringName]:
		_paint_sky(color, preset.get(color))
	_paint_sky(&"stars", preset.stars)
	_environment.background_energy_multiplier = preset.sky_energy
	_environment.fog_enabled = preset.fog_density > 0.0
	_environment.fog_density = preset.fog_density
	_environment.fog_light_color = preset.fog_color
	_image.show_sky(preset)
	_glow.set_darkness(preset.darkness())
	_wet.show_sky(preset)
	_haze.set_darkness(preset.darkness())
	RenderingServer.global_shader_parameter_set(&"night", preset.darkness())
	if preset.is_night != was_night:
		get_tree().call_group(NIGHT_GROUP, &"apply_night", preset.is_night)


func _paint_sky(property: StringName, value: Variant) -> void:
	if _sky_material is ShaderMaterial:
		(_sky_material as ShaderMaterial).set_shader_parameter(property, value)
	elif property in _sky_material:
		_sky_material.set(property, value)
