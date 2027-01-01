@tool
class_name AlphaCutout
extends Node
## Feuillage et grillages découpés dans des images à transparence, ou modèles d'origine.
## Le seuil de découpe se règle dans `foliage.tres` et `fence.tres`.

const TITLE: String = "Feuillage et grillages découpés"
const GROUP: StringName = &"alpha_cutout"
## Version découpée d'un maillage, rangée dans celui d'origine.
const META: StringName = &"cutout"

static var is_on: bool = true


func _ready() -> void:
	if not Engine.is_editor_hint():
		GraphicsDebug.declare(KEY_5, TITLE, switch)


func switch(is_wanted: bool) -> void:
	is_on = is_wanted
	get_tree().call_group(GROUP, &"apply_cutout")


## Maillage à montrer en ce moment à la place de `mesh`.
static func version_of(mesh: Mesh) -> Mesh:
	return mesh.get_meta(META) if is_on and mesh.has_meta(META) else mesh
