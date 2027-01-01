@tool
class_name LeafCards
extends RefCounted
## Panneaux de feuillage d'un modèle : chacun montre une case de l'image de CutoutArt.
## Leurs normales suivent la forme d'ensemble, pour un éclairage doux.

const MAX_TILT: float = 0.55
## Panneaux par mètre carré de houppier, et leur côté en part du rayon (m).
const DENSITY: float = 1.5
const MIN_COUNT: int = 9
const SIZE_SHARE: float = 1.0
const SIZES: Vector2 = Vector2(0.55, 1.5)
## Godot borne à 1 les couleurs des sommets : `albedo_color` de `foliage.tres` rend cette marge.
const HEADROOM: float = 0.8

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _uvs: PackedVector2Array = []
var _colors: PackedColorArray = []
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = 3


## Recouvre une boule aplatie ou allongée.
func crown(radius: float, height: float, place: Vector3, light: float) -> void:
	var half: Vector3 = Vector3(radius, height * 0.5, radius)
	var size: float = clampf(radius * SIZE_SHARE, SIZES.x, SIZES.y)
	var count: int = maxi(roundi(TAU * radius * height * DENSITY / (size * size)), MIN_COUNT)
	for i: int in count:
		# Spirale de Fibonacci : des points répartis également sur la boule.
		var level: float = 1.0 - 2.0 * (i + 0.5) / count
		var angle: float = i * 2.39996
		var ring: float = sqrt(1.0 - level * level)
		var way: Vector3 = Vector3(sin(angle) * ring, level, cos(angle) * ring)
		var out: Vector3 = (way / half).normalized()
		var axis: Vector3 = Vector3(_random.randf_range(-1.0, 1.0), _random.randf_range(-1.0, 1.0),
				_random.randf_range(-1.0, 1.0)).normalized()
		var facing: Vector3 = out.rotated(axis, _random.randf_range(0.2, MAX_TILT))
		var side: Vector3 = facing.cross(Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT).normalized()
		side = side.rotated(facing, _random.randf() * TAU) * size * 0.5
		var up: Vector3 = facing.cross(side)
		var center: Vector3 = place + way * half * 0.9
		var shade: float = light * lerpf(0.7, 1.15, level * 0.5 + 0.5)
		quad(center - side - up, center + side - up, center - side + up, center + side + up,
				out, shade, CutoutArt.Cell.LEAVES)


## Panneau montrant une case entière : pied à gauche et à droite, puis tête.
func quad(
		foot_left: Vector3, foot_right: Vector3, tip_left: Vector3, tip_right: Vector3,
		normal: Vector3, light: float, cell: CutoutArt.Cell
) -> void:
	part(foot_left, foot_right, tip_left, tip_right, normal, light, cell, Rect2(0.0, 0.0, 1.0, 1.0))


## Même chose pour un morceau de case. `area` : x de gauche à droite, y du pied vers la tête.
func part(
		foot_left: Vector3, foot_right: Vector3, tip_left: Vector3, tip_right: Vector3,
		normal: Vector3, light: float, cell: CutoutArt.Cell, area: Rect2
) -> void:
	var points: Array[Vector3] = [foot_left, foot_right, tip_left, tip_right]
	@warning_ignore("integer_division")
	var corner: Vector2 = Vector2(cell % 2, cell / 2)
	var places: PackedVector2Array = [area.position, Vector2(area.end.x, area.position.y),
			Vector2(area.position.x, area.end.y), area.end]
	# Godot retourne la normale des faces vues de dos : l'endroit doit regarder dehors.
	var is_turned: bool = (tip_left - foot_left).cross(foot_right - foot_left).dot(normal) < 0.0
	for i: int in ([0, 2, 1, 1, 2, 3] if is_turned else [0, 1, 2, 1, 3, 2]) as Array[int]:
		_vertices.append(points[i])
		_normals.append(normal)
		_uvs.append((corner + Vector2(places[i].x, 1.0 - places[i].y)) * 0.5)
		_colors.append(Color(light, light, light) * HEADROOM)


func is_empty() -> bool:
	return _vertices.is_empty()


func add_to(mesh: ArrayMesh) -> void:
	if is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, CutoutArt.foliage())
