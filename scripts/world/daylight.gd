class_name Daylight
extends Node3D
## Applique un moment de la journée au ciel et au soleil.

## Ciel de la partie en cours, consulté par les voitures.
static var current: SkyPreset

## Ciel montré tant qu'aucun autre n'est demandé.
@export var preset: SkyPreset

@onready var _sun: DirectionalLight3D = $Sun
@onready var _environment: Environment = ($WorldEnvironment as WorldEnvironment).environment


func _ready() -> void:
	apply(preset)


## Sans effet si `wanted` est vide.
func apply(wanted: SkyPreset) -> void:
	if not wanted:
		return
	preset = wanted
	current = preset
	CarWheel.wetness = preset.wetness
	_sun.rotation_degrees = Vector3(-preset.sun_elevation, preset.sun_azimuth, 0.0)
	_sun.light_color = preset.sun_color
	_sun.light_energy = preset.sun_energy
	var sky: ProceduralSkyMaterial = _environment.sky.sky_material
	sky.sky_top_color = preset.sky_top_color
	sky.sky_horizon_color = preset.sky_horizon_color
	sky.ground_horizon_color = preset.ground_horizon_color
	sky.ground_bottom_color = preset.ground_bottom_color
	_environment.background_energy_multiplier = preset.sky_energy
	_environment.fog_enabled = preset.fog_density > 0.0
	_environment.fog_density = preset.fog_density
	_environment.fog_light_color = preset.fog_color
