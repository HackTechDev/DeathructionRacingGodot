@tool
class_name TaperedBoxMesh
extends PrimitiveMesh
## Boîte dont le dessus a sa propre taille et son propre décalage : capot, vitrage, pare-chocs.

## Quatre coins par face, dans le sens horaire vu de l'extérieur. 0-3 dessous, 4-7 dessus.
const FACE_CORNERS: PackedInt32Array = [
	4, 5, 6, 7,  3, 2, 1, 0,  7, 6, 2, 3,  5, 4, 0, 1,  6, 5, 1, 2,  4, 7, 3, 0,
]

@export var bottom_size: Vector2 = Vector2.ONE: set = _set_bottom_size
@export var top_size: Vector2 = Vector2.ONE: set = _set_top_size
@export var top_offset: Vector2 = Vector2.ZERO: set = _set_top_offset
@export_range(0.001, 10.0, 0.001, "or_greater") var height: float = 1.0: set = _set_height

## Galbe de la carrosserie, appliqué à l'affichage par SoftShape. Null = boîte droite.
var bend: PanelBend


func _create_mesh_array() -> Array:
	var corners: PackedVector3Array = []
	corners.append_array(ring(bottom_size, Vector2.ZERO, -height * 0.5))
	corners.append_array(ring(top_size, top_offset, height * 0.5))
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var tangents: PackedFloat32Array = []
	var uvs: PackedVector2Array = []
	var indices: PackedInt32Array = []
	for start: int in range(0, FACE_CORNERS.size(), 4):
		var face: PackedInt32Array = FACE_CORNERS.slice(start, start + 4)
		var first: int = vertices.size()
		var along: Vector3 = corners[face[1]] - corners[face[0]]
		# Les diagonales restent valables même si un côté est réduit à un point.
		var normal: Vector3 = (corners[face[3]] - corners[face[1]]).cross(
				corners[face[2]] - corners[face[0]]).normalized()
		var tangent: Vector3 = along.normalized()
		for i: int in 4:
			vertices.append(corners[face[i]])
			normals.append(normal)
			tangents.append_array([tangent.x, tangent.y, tangent.z, 1.0])
			uvs.append(Vector2(float(i == 1 or i == 2), float(i >= 2)))
		indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## Quatre coins d'un rectangle horizontal.
static func ring(size: Vector2, offset: Vector2, y: float) -> PackedVector3Array:
	var half: Vector2 = size * 0.5
	return [
		Vector3(offset.x - half.x, y, offset.y - half.y),
		Vector3(offset.x + half.x, y, offset.y - half.y),
		Vector3(offset.x + half.x, y, offset.y + half.y),
		Vector3(offset.x - half.x, y, offset.y + half.y),
	]


func _set_bottom_size(value: Vector2) -> void:
	bottom_size = value
	request_update()


func _set_top_size(value: Vector2) -> void:
	top_size = value
	request_update()


func _set_top_offset(value: Vector2) -> void:
	top_offset = value
	request_update()


func _set_height(value: float) -> void:
	height = value
	request_update()
