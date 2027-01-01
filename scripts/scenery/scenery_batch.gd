@tool
class_name SceneryBatch
extends MultiMeshInstance3D
## Beaucoup d'exemplaires d'un même objet, dessinés en une fois. Leur nombre et leurs
## ombres suivent la qualité graphique.

enum View { ALWAYS, NEAR, FAR }

## Portée des modèles détaillés, de la qualité basse à la haute (m). 0 = jamais montrés.
const DETAIL_RANGES: Array[float] = [0.0, 90.0, 150.0]

## Part des exemplaires affichés, de la qualité basse à la haute.
const DENSITIES: Array[float] = [0.45, 0.8, 1.0]

## Vrai si quelques exemplaires peuvent manquer sans laisser de trou.
var _is_thinned: bool
## Modèle montré : toujours le même, seulement de près, ou seulement de loin.
var _view: View = View.ALWAYS
## Part de la portée ordinaire des détails.
var _reach: float = 1.0
## Faux pour ce qui rase le sol : son ombre coûterait plus qu'elle ne se voit.
var has_shadow: bool = true
## Maillage d'origine, qui porte sa version découpée s'il en a une.
var _mesh: Mesh


## `colors` : une teinte par exemplaire.
func _init(
		mesh: Mesh = null, places: Array[Transform3D] = [], colors: PackedColorArray = [],
		is_thinned: bool = false, view: View = View.ALWAYS, reach: float = 1.0
) -> void:
	if not mesh:
		return
	_mesh = mesh
	_is_thinned = is_thinned
	_view = view
	_reach = reach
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
	_apply_range(DETAIL_RANGES[Settings.Quality.MEDIUM])
	if Engine.is_editor_hint():
		return
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()
	if multimesh and multimesh.mesh.has_meta(SurfaceLook.LOOKS_META):
		add_to_group(SurfaceLook.GROUP)
	if _mesh and _mesh.has_meta(AlphaCutout.META):
		add_to_group(AlphaCutout.GROUP)
		apply_cutout()


func apply_look() -> void:
	SurfaceLook.refresh_mesh(multimesh.mesh)


func apply_cutout() -> void:
	multimesh.mesh = AlphaCutout.version_of(_mesh)


func apply_quality() -> void:
	var share: float = DENSITIES[Settings.quality] if _is_thinned else 1.0
	multimesh.visible_instance_count = ceili(multimesh.instance_count * share)
	_apply_range(DETAIL_RANGES[Settings.quality])
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
			if has_shadow and Settings.quality != Settings.Quality.LOW \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _apply_range(detail_range: float) -> void:
	var limit: float = detail_range * _reach
	if _view == View.NEAR:
		visible = limit > 0.0
		visibility_range_end = limit
	elif _view == View.FAR:
		visibility_range_begin = limit
