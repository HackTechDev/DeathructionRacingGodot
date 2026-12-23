class_name CrumpledMesh
extends RefCounted
## Tôle déformable : copie découpée en petites facettes d'une boîte, droite ou évasée.
## Chaque choc enfonce les sommets proches et produit un nouveau maillage, sans toucher
## aux précédents : les ralentis peuvent donc les remontrer.

## Taille visée des facettes (m), et nombre maximal par côté d'une face.
const CELL_SIZE: float = 0.24
const MAX_CELLS: int = 6
## Enfoncement total maximal d'un sommet (m).
const MAX_DEPTH: float = 0.32
## Irrégularité des plis, en part de l'enfoncement.
const ROUGHNESS: float = 0.55

## Coins de chaque face, dans l'ordre de TaperedBoxMesh.
const FACE_CORNERS: PackedInt32Array = TaperedBoxMesh.FACE_CORNERS
## Axes de la boîte (0 = x, 1 = y, 2 = z) le long des deux côtés de chaque face.
const FACE_AXES: Array[Vector2i] = [
	Vector2i(0, 2), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 1),
]

var _rest: PackedVector3Array = []
var _points: PackedVector3Array = []
var _triangles: PackedInt32Array = []
var _material: Material


static func can_crumple(mesh: Mesh) -> bool:
	return mesh is TaperedBoxMesh or mesh is BoxMesh


func _init(mesh: Mesh) -> void:
	_material = mesh.surface_get_material(0)
	var corners: PackedVector3Array = _corners_of(mesh)
	# Les sommets communs à deux faces sont partagés : la tôle ne s'ouvre pas aux arêtes.
	var known: Dictionary[Vector3i, int] = {}
	var cells: Vector3i = _cells_of(corners)
	for face: int in FACE_AXES.size():
		var axes: Vector2i = FACE_AXES[face]
		_add_face(corners, FACE_CORNERS.slice(face * 4, face * 4 + 4),
				cells[axes.x], cells[axes.y], known)
	_points = _rest.duplicate()


## Enfonce la tôle autour de `center`, dans la direction `push` (repère de la pièce, m).
## `reach` : rayon touché. Renvoie faux si aucun sommet n'est à portée.
func dent(center: Vector3, push: Vector3, reach: float) -> bool:
	var has_moved: bool = false
	var depth: float = push.length()
	for i: int in _points.size():
		var share: float = 1.0 - _rest[i].distance_to(center) / reach
		if share <= 0.0:
			continue
		has_moved = true
		var folds: Vector3 = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * depth
		var offset: Vector3 = _points[i] - _rest[i] \
				+ (push + folds * ROUGHNESS * 2.0) * smoothstep(0.0, 0.7, share)
		_points[i] = _rest[i] + offset.limit_length(MAX_DEPTH)
	return has_moved


## Déplacement de la tôle au point d'origine le plus proche.
func offset_at(place: Vector3) -> Vector3:
	var nearest: int = 0
	var smallest_gap: float = INF
	for i: int in _rest.size():
		var gap: float = _rest[i].distance_squared_to(place)
		if gap < smallest_gap:
			smallest_gap = gap
			nearest = i
	return _points[nearest] - _rest[nearest]


## Maillage à facettes planes, dans l'état actuel.
func build() -> ArrayMesh:
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	vertices.resize(_triangles.size())
	normals.resize(_triangles.size())
	for i: int in range(0, _triangles.size(), 3):
		var a: Vector3 = _points[_triangles[i]]
		var b: Vector3 = _points[_triangles[i + 1]]
		var c: Vector3 = _points[_triangles[i + 2]]
		var normal: Vector3 = (c - a).cross(b - a).normalized()
		vertices[i] = a
		vertices[i + 1] = b
		vertices[i + 2] = c
		normals[i] = normal
		normals[i + 1] = normal
		normals[i + 2] = normal
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	mesh.set_meta(MeshMerger.ARRAYS_META, [vertices, normals])
	return mesh


func _corners_of(mesh: Mesh) -> PackedVector3Array:
	var bottom: Vector2
	var top: Vector2
	var offset: Vector2 = Vector2.ZERO
	var height: float
	if mesh is TaperedBoxMesh:
		var tapered: TaperedBoxMesh = mesh
		bottom = tapered.bottom_size
		top = tapered.top_size
		offset = tapered.top_offset
		height = tapered.height
	else:
		var size: Vector3 = (mesh as BoxMesh).size
		bottom = Vector2(size.x, size.z)
		top = bottom
		height = size.y
	var corners: PackedVector3Array = TaperedBoxMesh.ring(bottom, Vector2.ZERO, -height * 0.5)
	corners.append_array(TaperedBoxMesh.ring(top, offset, height * 0.5))
	return corners


func _add_face(
		corners: PackedVector3Array, face: PackedInt32Array, columns: int, rows: int,
		known: Dictionary[Vector3i, int]
) -> void:
	var a: Vector3 = corners[face[0]]
	var b: Vector3 = corners[face[1]]
	var c: Vector3 = corners[face[2]]
	var d: Vector3 = corners[face[3]]
	var grid: PackedInt32Array = []
	for row: int in rows + 1:
		for column: int in columns + 1:
			var u: float = float(column) / columns
			var v: float = float(row) / rows
			var point: Vector3 = a.lerp(b, u).lerp(d.lerp(c, u), v)
			var key: Vector3i = Vector3i((point * 1000.0).round())
			if not known.has(key):
				known[key] = _rest.size()
				_rest.append(point)
			grid.append(known[key])
	for row: int in rows:
		for column: int in columns:
			var i: int = row * (columns + 1) + column
			var below: int = i + columns + 1
			_triangles.append_array([
				grid[i], grid[i + 1], grid[below + 1], grid[i], grid[below + 1], grid[below]])


## Nombre de facettes le long de chaque axe. Commun à toutes les faces, pour que leurs
## bords restent jointifs.
func _cells_of(corners: PackedVector3Array) -> Vector3i:
	var low: Vector3 = corners[0]
	var high: Vector3 = corners[0]
	for corner: Vector3 in corners:
		low = low.min(corner)
		high = high.max(corner)
	var cells: Vector3i = Vector3i(((high - low) / CELL_SIZE).ceil())
	return cells.clampi(1, MAX_CELLS)
