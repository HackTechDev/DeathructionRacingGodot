class_name SoftBox
extends RefCounted
## Boîte, droite ou évasée, aux arêtes et aux coins arrondis. Les normales sont continues
## d'une face à l'autre : la lumière glisse sur l'arête au lieu de la couper.

## Rayon des arêtes : part du plus petit côté, et limites (m). Un détail trop fin reste vif.
const RADIUS_SHARE: float = 0.3
const MAX_RADIUS: float = 0.06
## Un montant, bien plus haut que large, s'allonge d'un arrondi à chaque bout : il doit
## encore toucher le toit.
const POST_RATIO: float = 3.5
const MIN_RADIUS: float = 0.005
## À partir de ce rayon, l'arrondi a deux facettes au lieu d'une (m).
const FINE_RADIUS: float = 0.032
## Coins de chaque face, dans l'ordre de TaperedBoxMesh.
const FACE_CORNERS: PackedInt32Array = TaperedBoxMesh.FACE_CORNERS
## Axes de la boîte (0 = x, 1 = y, 2 = z) le long des deux côtés de chaque face.
const FACE_AXES: Array[Vector2i] = [
	Vector2i(0, 2), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 1), Vector2i(2, 1), Vector2i(2, 1),
]
## Faces qui se rejoignent à chaque coin.
const CORNER_FACES: Array[Vector3i] = [
	Vector3i(1, 3, 5), Vector3i(1, 3, 4), Vector3i(1, 2, 4), Vector3i(1, 2, 5),
	Vector3i(0, 3, 5), Vector3i(0, 3, 4), Vector3i(0, 2, 4), Vector3i(0, 2, 5),
]
## Arêtes : deux coins, puis les deux faces voisines, puis l'axe. À plat, cinq par cinq.
const EDGES: PackedInt32Array = [
	0, 1, 1, 3, 0,  1, 2, 1, 4, 2,  2, 3, 1, 2, 0,  3, 0, 1, 5, 2,
	4, 5, 0, 3, 0,  5, 6, 0, 4, 2,  6, 7, 0, 2, 0,  7, 4, 0, 5, 2,
	0, 4, 3, 5, 1,  1, 5, 3, 4, 1,  2, 6, 2, 4, 1,  3, 7, 2, 5, 1,
]
const EDGE_SIZE: int = 5

var points: PackedVector3Array = []
var normals: PackedVector3Array = []
var triangles: PackedInt32Array = []

var _corners: PackedVector3Array
var _face_normals: PackedVector3Array = []
## Coins de la boîte rentrée de `_radius`, autour de laquelle roule l'arrondi.
var _inner: PackedVector3Array = []
var _radius: float = 0.0
var _cells: Vector3i
## Un sommet commun à deux faces est partagé : la tôle ne s'ouvre pas aux arêtes.
var _known: Dictionary[Vector3i, int] = {}


## `cells` : nombre de facettes le long de chaque axe.
func _init(corners: PackedVector3Array, cells: Vector3i = Vector3i.ONE) -> void:
	_corners = corners
	_cells = cells
	for face: int in 6:
		_face_normals.append((_corner(face, 3) - _corner(face, 1)).cross(
				_corner(face, 2) - _corner(face, 0)).normalized())
	_choose_radius()
	_lengthen_post()
	for face: int in 6:
		_add_face(face)
	if _radius > 0.0:
		for edge: int in range(0, EDGES.size(), EDGE_SIZE):
			_add_edge(edge)
		for corner: int in 8:
			_add_corner(corner)


## Coins d'une boîte droite ou évasée, dans l'ordre de TaperedBoxMesh.
static func corners_of(mesh: Mesh) -> PackedVector3Array:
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


## Vrai si aucun arrondi ne tient dans cette boîte.
func is_sharp() -> bool:
	return _radius <= 0.0


func _corner(face: int, index: int) -> Vector3:
	return _corners[FACE_CORNERS[face * 4 + index]]


## Le plus grand arrondi qui tienne dans la boîte, ou aucun.
func _choose_radius() -> void:
	var smallest: float = INF
	for edge: int in range(0, EDGES.size(), EDGE_SIZE):
		smallest = minf(smallest, _corners[EDGES[edge]].distance_to(_corners[EDGES[edge + 1]]))
	var radius: float = minf(smallest * RADIUS_SHARE, MAX_RADIUS)
	while radius >= MIN_RADIUS:
		if _shrink(radius):
			_radius = radius
			return
		radius *= 0.5
	_inner = _corners


func _lengthen_post() -> void:
	var width: float = minf(_corners[0].distance_to(_corners[1]), _corners[1].distance_to(_corners[2]))
	var height: float = _corners[0].distance_to(_corners[4])
	if height < width * POST_RATIO:
		return
	for i: int in 4:
		var stretch: Vector3 = (_inner[i + 4] - _inner[i]).normalized() * _radius
		_inner[i] -= stretch
		_inner[i + 4] += stretch


## Rentre chaque face de `radius`. Renvoie faux si la boîte se retourne.
func _shrink(radius: float) -> bool:
	_inner = []
	for corner: int in 8:
		var faces: Vector3i = CORNER_FACES[corner]
		var planes: Basis = Basis(_face_normals[faces.x], _face_normals[faces.y],
				_face_normals[faces.z]).transposed()
		if absf(planes.determinant()) < 0.1:
			return false
		_inner.append(_corners[corner] - planes.inverse() * Vector3.ONE * radius)
	for edge: int in range(0, EDGES.size(), EDGE_SIZE):
		if (_inner[EDGES[edge + 1]] - _inner[EDGES[edge]]).dot(
				_corners[EDGES[edge + 1]] - _corners[EDGES[edge]]) <= 0.0:
			return false
	return true


func _add_face(face: int) -> void:
	var normal: Vector3 = _face_normals[face]
	var places: PackedVector3Array = []
	for index: int in 4:
		places.append(_inner[FACE_CORNERS[face * 4 + index]])
	var columns: int = _cells[FACE_AXES[face].x]
	var rows: int = _cells[FACE_AXES[face].y]
	var grid: PackedInt32Array = []
	for row: int in rows + 1:
		for column: int in columns + 1:
			var u: float = float(column) / columns
			var v: float = float(row) / rows
			grid.append(_point(places[0].lerp(places[1], u).lerp(
					places[3].lerp(places[2], u), v), normal))
	_add_grid(grid, columns, rows, normal)


## `edge` : place de l'arête dans EDGES.
func _add_edge(edge: int) -> void:
	var first: Vector3 = _face_normals[EDGES[edge + 2]]
	var second: Vector3 = _face_normals[EDGES[edge + 3]]
	var columns: int = _cells[EDGES[edge + 4]]
	var rows: int = _steps()
	var grid: PackedInt32Array = []
	for row: int in rows + 1:
		var normal: Vector3 = first.lerp(second, float(row) / rows).normalized()
		for column: int in columns + 1:
			grid.append(_point(
					_inner[EDGES[edge]].lerp(_inner[EDGES[edge + 1]], float(column) / columns), normal))
	_add_grid(grid, columns, rows, first + second)


func _add_corner(corner: int) -> void:
	var faces: Vector3i = CORNER_FACES[corner]
	var place: Vector3 = _inner[corner]
	var sides: PackedVector3Array = [
		_face_normals[faces.x], _face_normals[faces.y], _face_normals[faces.z]]
	var out: Vector3 = sides[0] + sides[1] + sides[2]
	var tips: PackedInt32Array = []
	var middles: PackedInt32Array = []
	for i: int in 3:
		tips.append(_point(place, sides[i]))
		if _steps() > 1:
			middles.append(_point(place, (sides[i] + sides[(i + 1) % 3]).normalized()))
	if _steps() == 1:
		_add_triangle(tips[0], tips[1], tips[2], out)
		return
	_add_triangle(middles[0], middles[1], middles[2], out)
	for i: int in 3:
		_add_triangle(tips[i], middles[i], middles[(i + 2) % 3], out)


func _steps() -> int:
	return 2 if _radius >= FINE_RADIUS else 1


## Sommet à `_radius` de la boîte rentrée, dans la direction `normal`.
func _point(place: Vector3, normal: Vector3) -> int:
	var point: Vector3 = place + normal * _radius
	var key: Vector3i = Vector3i((point * 5000.0).round())
	if _known.has(key):
		return _known[key]
	_known[key] = points.size()
	points.append(point)
	normals.append(normal)
	return points.size() - 1


func _add_grid(grid: PackedInt32Array, columns: int, rows: int, out: Vector3) -> void:
	for row: int in rows:
		for column: int in columns:
			var i: int = row * (columns + 1) + column
			var below: int = i + columns + 1
			_add_triangle(grid[i], grid[i + 1], grid[below + 1], out)
			_add_triangle(grid[i], grid[below + 1], grid[below], out)


## `out` : côté visible, qui fixe le sens des sommets.
func _add_triangle(a: int, b: int, c: int, out: Vector3) -> void:
	var facing: Vector3 = (points[c] - points[a]).cross(points[b] - points[a])
	if facing.dot(out) >= 0.0:
		triangles.append_array([a, b, c])
	else:
		triangles.append_array([a, c, b])
