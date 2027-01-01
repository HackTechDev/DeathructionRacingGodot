@tool
class_name TrackStrip
extends RefCounted
## Construit un maillage en extrudant un profil le long du circuit.

## Côté intérieur d'un virage, part maximale du rayon qu'une bande peut occuper.
const MAX_RADIUS_SHARE: float = 0.85


## `profile` : points (écart latéral, hauteur), de gauche à droite ; gauche = positif.
## `color_at` : Callable(index: int) -> Color, couleur du tronçon.
## UV et UV2 : x = écart latéral (m), y = distance depuis le départ (m). Sur une face
## verticale, x = distance et y = hauteur vers le bas. Les tangentes servent aux normal maps.
## `is_skipped` : Callable(index: int) -> bool, tronçons laissés ouverts.
## `first` et `count` limitent la bande à quelques tronçons ; sinon elle fait tout le tour.
static func build(
		line: TrackLine, profile: PackedVector2Array, color_at: Callable,
		first: int = 0, count: int = 0, is_skipped: Callable = Callable()
) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(first, first + (count if count > 0 else line.count)):
		if is_skipped.is_valid() and is_skipped.call(i):
			continue
		tool.set_color(color_at.call(i))
		for j: int in profile.size() - 1:
			_add_quad(tool, line, i, profile[j], profile[j + 1])
	return tool.commit()


## Le même profil, de l'autre côté de la piste.
static func mirrored(profile: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for point: Vector2 in profile:
		result.append(Vector2(-point.x, point.y))
	result.reverse()
	return result


static func _add_quad(tool: SurfaceTool, line: TrackLine, i: int, a: Vector2, b: Vector2) -> void:
	var near_a: Vector3 = _point(line, i, a)
	var near_b: Vector3 = _point(line, i, b)
	var far_a: Vector3 = _point(line, i + 1, a)
	var far_b: Vector3 = _point(line, i + 1, b)
	var near_v: float = i * line.spacing
	var far_v: float = (i + 1) * line.spacing
	var normal: Vector3 = (near_b - near_a).cross(far_a - near_a).normalized()
	tool.set_normal(normal)
	var along: Vector3 = (far_a - near_a).normalized()
	if absf(a.y - b.y) > absf(a.x - b.x):
		tool.set_tangent(tangent_of(normal, along, Vector3.UP))
		_add_vertex(tool, near_a, near_v, -a.y)
		_add_vertex(tool, far_a, far_v, -a.y)
		_add_vertex(tool, near_b, near_v, -b.y)
		_add_vertex(tool, near_b, near_v, -b.y)
		_add_vertex(tool, far_a, far_v, -a.y)
		_add_vertex(tool, far_b, far_v, -b.y)
		return
	tool.set_tangent(tangent_of(normal, (near_b - near_a) * signf(b.x - a.x), -along))
	_add_vertex(tool, near_a, a.x, near_v)
	_add_vertex(tool, far_a, a.x, far_v)
	_add_vertex(tool, near_b, b.x, near_v)
	_add_vertex(tool, near_b, b.x, near_v)
	_add_vertex(tool, far_a, a.x, far_v)
	_add_vertex(tool, far_b, b.x, far_v)


## Tangente d'une face : `across` est le sens où U croît, `up` celui où V décroît, car le
## vert d'une normal map OpenGL pointe vers le haut de l'image.
static func tangent_of(normal: Vector3, across: Vector3, up: Vector3) -> Plane:
	var tangent: Vector3 = across.slide(normal).normalized()
	return Plane(tangent, signf(normal.cross(tangent).dot(up)))


static func _add_vertex(tool: SurfaceTool, vertex: Vector3, u: float, v: float) -> void:
	tool.set_uv(Vector2(u, v))
	tool.set_uv2(Vector2(u, v))
	tool.add_vertex(vertex)


static func point_beside(line: TrackLine, index: int, side: float) -> Vector3:
	return _point(line, index, Vector2(side, 0.0))


static func _point(line: TrackLine, index: int, point: Vector2) -> Vector3:
	var i: int = posmod(index, line.count)
	var lateral: float = point.x
	var toward_center: float = line.curvatures[i] * signf(lateral)
	if toward_center > 0.0:
		lateral = signf(lateral) * minf(absf(lateral), MAX_RADIUS_SHARE / toward_center)
	var left: Vector3 = Vector3.UP.cross(line.tangents[i]).normalized()
	if line.banks[i] != 0.0:
		left = left * cos(line.banks[i]) + Vector3.DOWN * sin(line.banks[i])
	return line.positions[i] + left * lateral + Vector3.UP * point.y


## Talus du bord `edge` (m, signé) jusqu'au terrain, à y = 0. `slope` : largeur par mètre.
static func build_embankment(line: TrackLine, edge: float, slope: float, color: Color) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(color)
	tool.set_tangent(Plane(Vector3.RIGHT, 1.0))
	for i: int in line.count:
		var tops: Array[Vector3] = [_point(line, i, Vector2(edge, 0.0)), _point(line, i + 1, Vector2(edge, 0.0))]
		if tops[0].y < 0.05 and tops[1].y < 0.05:
			continue
		var feet: Array[Vector3] = []
		for k: int in 2:
			var left: Vector3 = Vector3.UP.cross(line.tangents[posmod(i + k, line.count)]).normalized()
			feet.append(tops[k] + left * signf(edge) * maxf(tops[k].y, 0.0) * slope)
			feet[k].y = -0.05
		var corners: Array[Vector3] = [tops[0], tops[1], feet[0], feet[0], tops[1], feet[1]]
		if edge < 0.0:
			corners = [tops[0], feet[0], tops[1], tops[1], feet[0], feet[1]]
		tool.set_normal((corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized())
		for corner: Vector3 in corners:
			_add_vertex(tool, corner, corner.x, corner.z)
	return tool.commit()
