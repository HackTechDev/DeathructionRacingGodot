@tool
class_name SurfaceLook
extends Node
## Matériaux réalistes de la route, des voitures et des bâtiments, ou ceux d'origine.
## Les valeurs réalistes sont dans `resources/materials/` et `CarLivery.REAL_FINISHES`.

const TITLE: String = "Matériaux réalistes"
## Nœuds à rhabiller : par leur méthode `apply_look`, sinon par `dress`.
const GROUP: StringName = &"surface_look"
const LOOKS_META: StringName = &"looks"
## Valeurs d'origine des matériaux que plusieurs objets partagent.
const PLAIN_VALUES: Dictionary[String, Dictionary] = {
	"res://resources/materials/glass.tres": {
		"metallic": 0.5, "roughness": 0.12, "metallic_specular": 0.5},
	"res://resources/materials/window.tres": {
		"metallic": 0.5, "roughness": 0.08, "metallic_specular": 0.5},
	"res://resources/materials/rubber.tres": {
		"albedo_color": Color(0.08, 0.08, 0.09), "roughness": 1.0, "metallic_specular": 0.5},
}

static var is_realistic: bool = true
## Valeurs des fichiers, relevées avant tout changement.
static var _real_values: Dictionary[String, Dictionary] = {}

var _shared: Array[Material] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for path: String in PLAIN_VALUES:
		var material: Material = load(path)
		_shared.append(material)
		if not _real_values.has(path):
			var values: Dictionary = {}
			for property: String in PLAIN_VALUES[path]:
				values[property] = material.get(property)
			_real_values[path] = values
	GraphicsDebug.declare(KEY_2, TITLE, switch)


func switch(is_on: bool) -> void:
	is_realistic = is_on
	for material: Material in _shared:
		var values: Dictionary = (_real_values if is_on else PLAIN_VALUES)[material.resource_path]
		for property: String in values:
			material.set(property, values[property])
	# Les façades de la ville gardent leur shader : fenêtres et néons suivent la nuit.
	RenderingServer.global_shader_parameter_set(&"realistic", float(is_on))
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node.has_method(&"apply_look"):
			node.call(&"apply_look")
		else:
			_dress_now(node as MeshInstance3D)


## Donne à un objet ses deux matériaux ; celui du moment est posé tout de suite.
## Sans matériau d'origine, l'objet n'existe que dans la version réaliste.
static func dress(part: MeshInstance3D, plain: Material, realistic: Material) -> void:
	# L'éditeur enregistrerait ces matériaux dans la scène.
	if Engine.is_editor_hint():
		part.material_override = plain
		return
	part.set_meta(LOOKS_META, [plain, realistic])
	part.add_to_group(GROUP)
	_dress_now(part)


static func plain_of(part: MeshInstance3D) -> Material:
	return part.get_meta(LOOKS_META)[0] if part.has_meta(LOOKS_META) else part.material_override


## Même chose pour les surfaces d'un maillage : `looks` contient une paire par surface.
static func dress_mesh(mesh: Mesh, looks: Array[Array]) -> void:
	mesh.set_meta(LOOKS_META, looks)
	refresh_mesh(mesh)


static func refresh_mesh(mesh: Mesh) -> void:
	var looks: Array = mesh.get_meta(LOOKS_META)
	for surface: int in looks.size():
		mesh.surface_set_material(surface, looks[surface][int(is_realistic)])


static func _dress_now(part: MeshInstance3D) -> void:
	var looks: Array = part.get_meta(LOOKS_META)
	part.material_override = looks[int(is_realistic)]
	if not looks[0]:
		part.visible = is_realistic
