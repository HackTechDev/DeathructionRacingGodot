class_name MeshMerger
extends RefCounted
## Réunit plusieurs pièces en un seul maillage, dessiné en une fois.

## Donnée jointe à un maillage construit par code, pour ne pas le relire sur la carte
## graphique : ses tableaux, sans index.
const ARRAYS_META: StringName = &"flat_arrays"

## Sommets et normales de chaque maillage d'origine, sans index. Ces maillages sont
## partagés entre les voitures.
static var _known: Dictionary[Mesh, Array] = {}

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []


## `pose` : place de la pièce dans le maillage réuni.
func add(mesh: Mesh, pose: Transform3D) -> void:
	var arrays: Array = arrays_of(mesh)
	_vertices.append_array(pose * (arrays[0] as PackedVector3Array))
	# Une pièce étirée penche ses normales dans l'autre sens.
	var tilt: Transform3D = Transform3D(pose.basis.inverse().transposed(), Vector3.ZERO)
	_normals.append_array(tilt * (arrays[1] as PackedVector3Array))


## Sommets et normales réunis.
func flat() -> Array:
	return [_vertices, _normals]


func build() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	if _vertices.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Sommets et normales d'un maillage, trois par triangle.
static func arrays_of(mesh: Mesh) -> Array:
	if mesh.has_meta(ARRAYS_META):
		return mesh.get_meta(ARRAYS_META)
	if not _known.has(mesh):
		_known[mesh] = _flatten(mesh)
	return _known[mesh]


static func _flatten(mesh: Mesh) -> Array:
	var arrays: Array = (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh \
			else mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] == null:
		return [vertices, normals]
	var flat_vertices: PackedVector3Array = []
	var flat_normals: PackedVector3Array = []
	for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		flat_vertices.append(vertices[index])
		flat_normals.append(normals[index])
	return [flat_vertices, flat_normals]
