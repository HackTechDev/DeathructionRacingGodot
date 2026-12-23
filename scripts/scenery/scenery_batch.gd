@tool
class_name SceneryBatch
extends MultiMeshInstance3D
## Beaucoup d'exemplaires d'un même objet, dessinés en une fois. Leur nombre et leurs
## ombres suivent la qualité graphique.

## Part des exemplaires affichés, de la qualité basse à la haute.
const DENSITIES: Array[float] = [0.45, 0.8, 1.0]

## Vrai si quelques exemplaires peuvent manquer sans laisser de trou.
var _is_thinned: bool


## `colors` : une teinte par exemplaire.
func _init(
		mesh: Mesh = null, places: Array[Transform3D] = [], colors: PackedColorArray = [],
		is_thinned: bool = false
) -> void:
	if not mesh:
		return
	_is_thinned = is_thinned
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i: int in places.size():
		multimesh.set_instance_transform(i, places[i])
		multimesh.set_instance_color(i, colors[i])
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()


func apply_quality() -> void:
	var share: float = DENSITIES[Settings.quality] if _is_thinned else 1.0
	multimesh.visible_instance_count = ceili(multimesh.instance_count * share)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
			if Settings.quality == Settings.Quality.HIGH \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
