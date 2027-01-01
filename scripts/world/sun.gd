class_name Sun
extends DirectionalLight3D
## Soleil et ses ombres, qui suivent la qualité graphique choisie. Dit aussi aux autres
## lumières si elles peuvent porter des ombres.

const TITLE: String = "Ombres"
const LOW_TITLE: String = "Ombres (aucune en qualité basse)"
const LAMP_GROUP: StringName = &"shadow_lamps"
const LAMP_QUALITY_META: StringName = &"shadow_quality"
## Réglages des lampes : elles éclairent de près, leurs ombres sont donc plus précises (m).
const LAMP_BIAS: float = 0.04
const LAMP_NORMAL_BIAS: float = 1.0

static var has_shadows: bool = true

@export_group("Ombres")
## Distance où les ombres s'effacent, en qualité moyenne puis haute (m).
@export var medium_distance: float = 120.0
@export var high_distance: float = 180.0
## Fond une cascade dans la suivante : plus doux, mais plus lent.
@export var blends_cascades_in_high: bool = true


func _ready() -> void:
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()


func apply_quality() -> void:
	var is_low: bool = Settings.quality == Settings.Quality.LOW
	GraphicsDebug.declare(KEY_3, LOW_TITLE if is_low else TITLE, switch)


func switch(is_on: bool) -> void:
	has_shadows = is_on
	var is_high: bool = Settings.quality == Settings.Quality.HIGH
	shadow_enabled = is_on and Settings.quality != Settings.Quality.LOW
	directional_shadow_max_distance = high_distance if is_high else medium_distance
	directional_shadow_blend_splits = is_high and blends_cascades_in_high
	for lamp: Node in get_tree().get_nodes_in_group(LAMP_GROUP):
		_refresh_lamp(lamp as Light3D)


## À réserver aux lampes dont les ombres se voient : chacune redessine la scène.
## `from` : qualité à partir de laquelle cette lampe porte des ombres.
static func lend_shadows(lamp: Light3D, from: Settings.Quality) -> void:
	lamp.shadow_bias = LAMP_BIAS
	lamp.shadow_normal_bias = LAMP_NORMAL_BIAS
	lamp.set_meta(LAMP_QUALITY_META, from)
	lamp.add_to_group(LAMP_GROUP)
	_refresh_lamp(lamp)


static func _refresh_lamp(lamp: Light3D) -> void:
	lamp.shadow_enabled = has_shadows and Settings.quality >= int(lamp.get_meta(LAMP_QUALITY_META))
