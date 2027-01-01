class_name PanelBend
extends RefCounted
## Galbe de la carrosserie, vu depuis le repère d'une de ses pièces.

## Plus long côté d'un triangle galbé (m) : au-delà, la courbe se verrait en facettes.
const MAX_EDGE: float = 0.3

## Pièces déjà galbées, partagées entre les voitures du même modèle.
static var _known: Dictionary[String, Mesh] = {}

var _shape: BodyShape
## Pose de la pièce dans la carrosserie, et son inverse.
var _pose: Transform3D
var _back: Transform3D


func _init(shape: BodyShape, pose: Transform3D) -> void:
	_shape = shape
	_pose = pose
	_back = pose.affine_inverse()


## Galbe toutes les pièces visibles du dehors. À appeler avant que les dégâts ne les
## relèvent. `model` distingue les voitures qui partagent une carrosserie.
static func shape_body(body: CarBody, model: String) -> void:
	if not body.shape:
		return
	for child: Node in body.get_children():
		if child.name != &"Interior":
			_shape_tree(body, child, Transform3D.IDENTITY, model + "/")


static func _shape_tree(body: CarBody, node: Node, parent: Transform3D, path: String) -> void:
	var pose: Transform3D = parent
	if node is Node3D:
		pose = parent * (node as Node3D).transform
	path += str(node.name)
	var part: MeshInstance3D = node as MeshInstance3D
	if part and part.mesh:
		if not _known.has(path):
			_known[path] = _bent(part.mesh, PanelBend.new(body.shape, pose))
		part.mesh = _known[path]
	for child: Node in node.get_children():
		_shape_tree(body, child, pose, path + "/")


## Une boîte reste une boîte, pour pouvoir se froisser : elle garde son galbe à part.
static func _bent(mesh: Mesh, bend: PanelBend) -> Mesh:
	if not CrumpledMesh.can_crumple(mesh):
		return bend.apply(SoftShape.of(mesh))
	var box: TaperedBoxMesh = TaperedBoxMesh.new()
	if mesh is TaperedBoxMesh:
		var tapered: TaperedBoxMesh = mesh
		box.bottom_size = tapered.bottom_size
		box.top_size = tapered.top_size
		box.top_offset = tapered.top_offset
		box.height = tapered.height
	else:
		var size: Vector3 = (mesh as BoxMesh).size
		box.bottom_size = Vector2(size.x, size.z)
		box.top_size = box.bottom_size
		box.height = size.y
	box.material = (mesh as PrimitiveMesh).material
	box.bend = bend
	return box


func place(point: Vector3) -> Vector3:
	return _back * _shape.bend(_pose * point)


func normal_at(point: Vector3, normal: Vector3) -> Vector3:
	return (_back.basis * _shape.bend_normal(_pose * point, _pose.basis * normal)).normalized()


## Copie galbée d'un maillage, assez découpée pour suivre la courbe.
func apply(mesh: Mesh) -> Mesh:
	var flat: Array = MeshMerger.arrays_of(mesh)
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var source: PackedVector3Array = flat[0]
	var source_normals: PackedVector3Array = flat[1]
	for i: int in range(0, source.size(), 3):
		_split(source.slice(i, i + 3), source_normals.slice(i, i + 3), vertices, normals)
	# Un sommet revient dans plusieurs triangles : ne le calculer qu'une fois.
	var done: Dictionary[Array, Array] = {}
	for i: int in vertices.size():
		var key: Array = [vertices[i], normals[i]]
		if not done.has(key):
			done[key] = [place(vertices[i]), normal_at(vertices[i], normals[i])]
		vertices[i] = done[key][0]
		normals[i] = done[key][1]
	return SoftShape.mesh_of(vertices, normals, mesh.surface_get_material(0))


## Coupe le plus long côté en deux, jusqu'à ce qu'il soit assez court. Deux triangles
## voisins coupent leur côté commun au même endroit : la tôle reste fermée.
func _split(
		points: PackedVector3Array, slopes: PackedVector3Array,
		vertices: PackedVector3Array, normals: PackedVector3Array
) -> void:
	var stack: Array[Array] = [[points, slopes]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var p: PackedVector3Array = item[0]
		var n: PackedVector3Array = item[1]
		var longest: int = 0
		for side: int in 3:
			if p[side].distance_squared_to(p[(side + 1) % 3]) \
					> p[longest].distance_squared_to(p[(longest + 1) % 3]):
				longest = side
		var a: int = longest
		var b: int = (longest + 1) % 3
		var c: int = (longest + 2) % 3
		if p[a].distance_to(p[b]) <= MAX_EDGE:
			vertices.append_array(p)
			normals.append_array(n)
			continue
		var middle: Vector3 = (p[a] + p[b]) * 0.5
		var slope: Vector3 = (n[a] + n[b]).normalized()
		stack.append([PackedVector3Array([p[a], middle, p[c]]), PackedVector3Array([n[a], slope, n[c]])])
		stack.append([PackedVector3Array([middle, p[b], p[c]]), PackedVector3Array([slope, n[b], n[c]])])
