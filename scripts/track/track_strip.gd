@tool
class_name TrackStrip
extends RefCounted
## Construit un maillage en extrudant un profil le long du circuit.

## Côté intérieur d'un virage, part maximale du rayon qu'une bande peut occuper.
const MAX_RADIUS_SHARE: float = 0.85


## `profile` : points (écart latéral, hauteur), de gauche à droite ; gauche = positif.
## `color_at` : Callable(index: int) -> Color, couleur du tronçon.
## UV : x = écart latéral (m), y = distance depuis le départ (m).
## `first` et `count` limitent la bande à quelques tronçons ; sinon elle fait tout le tour.
static func build(
		line: TrackLine, profile: PackedVector2Array, color_at: Callable,
		first: int = 0, count: int = 0
) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(first, first + (count if count > 0 else line.count)):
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
	tool.set_normal((near_b - near_a).cross(far_a - near_a).normalized())
	_add_vertex(tool, near_a, a.x, near_v)
	_add_vertex(tool, far_a, a.x, far_v)
	_add_vertex(tool, near_b, b.x, near_v)
	_add_vertex(tool, near_b, b.x, near_v)
	_add_vertex(tool, far_a, a.x, far_v)
	_add_vertex(tool, far_b, b.x, far_v)


static func _add_vertex(tool: SurfaceTool, vertex: Vector3, u: float, v: float) -> void:
	tool.set_uv(Vector2(u, v))
	tool.add_vertex(vertex)


static func _point(line: TrackLine, index: int, point: Vector2) -> Vector3:
	var i: int = posmod(index, line.count)
	var lateral: float = point.x
	var toward_center: float = line.curvatures[i] * signf(lateral)
	if toward_center > 0.0:
		lateral = signf(lateral) * minf(absf(lateral), MAX_RADIUS_SHARE / toward_center)
	var left: Vector3 = Vector3.UP.cross(line.tangents[i]).normalized()
	return line.positions[i] + left * lateral + Vector3.UP * point.y
