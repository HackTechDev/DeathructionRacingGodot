class_name LightGlow
extends Node
## Halo des phares, des feux arrière et des néons. Le Glow ne retient que ce qui dépasse
## `threshold` : ces lampes sont poussées au-delà, et rien d'autre n'y arrive.

const TITLE: String = "Halo des phares et néons"
const LOW_TITLE: String = "Phares et néons (sans halo en qualité basse)"
## Obscurité à partir de laquelle le seuil est celui de la nuit.
const DUSK: float = 0.2

static var is_on: bool = true

@export_group("Glow")
## Luminosité à partir de laquelle une zone brille. Le soleil peint dans le ciel approche 12.
@export_range(1.0, 40.0, 0.5) var threshold: float = 14.0
## Même seuil la nuit : rien d'autre n'est aussi vif, et un halo plus doux suffit.
@export_range(1.0, 40.0, 0.5) var night_threshold: float = 4.0
@export_range(0.0, 4.0, 0.05) var intensity: float = 0.6
@export_range(0.0, 2.0, 0.05) var strength: float = 1.0
## Plafond : une lampe très vive ne doit pas noyer l'écran.
@export_range(1.0, 100.0, 1.0) var luminance_cap: float = 24.0
@export_group("Néons")
## Éclat des néons de la ville, par rapport à celui d'origine.
@export_range(1.0, 40.0, 0.5) var neon_boost: float = 12.0

var _environment: Environment
var _darkness: float = 0.0


## `environment` n'appartient qu'à cette partie : il sera modifié.
func setup(environment: Environment) -> void:
	_environment = environment
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()


func apply_quality() -> void:
	var is_low: bool = Settings.quality == Settings.Quality.LOW
	GraphicsDebug.declare(KEY_7, LOW_TITLE if is_low else TITLE, switch)


## De 0 (jour) à 1 (nuit noire).
func set_darkness(darkness: float) -> void:
	_darkness = darkness
	_environment.glow_hdr_threshold = lerpf(threshold, night_threshold, smoothstep(0.0, DUSK, darkness))


func switch(is_wanted: bool) -> void:
	is_on = is_wanted
	# Le Glow coûte plusieurs millisecondes par image.
	_environment.glow_enabled = is_on and Settings.quality != Settings.Quality.LOW
	set_darkness(_darkness)
	_environment.glow_hdr_luminance_cap = luminance_cap
	_environment.glow_intensity = intensity
	_environment.glow_strength = strength
	# Le bloom ferait briller toute l'image.
	_environment.glow_bloom = 0.0
	_environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	RenderingServer.global_shader_parameter_set(&"neon_boost", neon_boost if is_on else 1.0)
