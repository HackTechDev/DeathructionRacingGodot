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

## Tôles galbées au repos, partagées entre les voitures du même modèle : points et normales.
static var _bent_rests: Dictionary[Mesh, Array] = {}

var _rest: PackedVector3Array = []
var _rest_normals: PackedVector3Array = []
var _points: PackedVector3Array = []
var _triangles: PackedInt32Array = []
var _material: Material
## Vrai si les arêtes ne sont pas arrondies : leurs normales ne servent à rien.
var _is_sharp: bool = false


static func can_crumple(mesh: Mesh) -> bool:
	return mesh is TaperedBoxMesh or mesh is BoxMesh


func _init(mesh: Mesh) -> void:
	_material = mesh.surface_get_material(0)
	var corners: PackedVector3Array = SoftBox.corners_of(mesh)
	var box: SoftBox = SoftBox.new(corners, _cells_of(corners))
	_rest = box.points
	_rest_normals = box.normals
	_triangles = box.triangles
	_is_sharp = box.is_sharp()
	_bend_rest(mesh as TaperedBoxMesh)
	_points = _rest.duplicate()


## La tôle intacte suit déjà le galbe de la carrosserie.
func _bend_rest(box: TaperedBoxMesh) -> void:
	if not box or not box.bend:
		return
	if not _bent_rests.has(box):
		for i: int in _rest.size():
			_rest_normals[i] = box.bend.normal_at(_rest[i], _rest_normals[i])
			_rest[i] = box.bend.place(_rest[i])
		_bent_rests[box] = [_rest, _rest_normals]
	_rest = _bent_rests[box][0]
	_rest_normals = _bent_rests[box][1]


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


## Maillage dans l'état actuel : facettes planes là où la tôle a plié, lisse ailleurs.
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
		for corner: int in 3:
			var index: int = _triangles[i + corner]
			var is_smooth: bool = not _is_sharp and _points[index] == _rest[index]
			normals[i + corner] = _rest_normals[index] if is_smooth else normal
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	mesh.set_meta(MeshMerger.ARRAYS_META, [vertices, normals])
	return mesh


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
