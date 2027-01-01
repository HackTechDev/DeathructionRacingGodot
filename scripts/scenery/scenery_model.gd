@tool
class_name SceneryModel
extends RefCounted
## Assemble un objet du décor en une seule surface, donc en un seul appel de dessin.

## TINTED prend la teinte de l'exemplaire ; SKIN n'existe que pour les spectateurs.
## NIGHT_LAMP ne s'allume que la nuit, vitre sombre le jour.
## Les suivantes demandent la matière de la ville (`city.gdshader`) : mur-rideau, façade à
## fenêtres, puis tube au néon fixe ou clignotant.
enum Finish { PAINT, TINTED, LAMP, GLASS, SKIN, NIGHT_LAMP, CURTAIN, ROOMS, NEON, BLINK }

const SHADER: Shader = preload("res://resources/scenery/painted.gdshader")

## Part du volume d'un houppier que garde son cœur plein, sous les panneaux de feuilles.
const CORE: float = 0.78
const CORE_LIGHT: float = 0.6

static var _material: ShaderMaterial

## Panneaux de la version découpée, null dans la version d'origine.
var leaves: LeafCards

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _paints: PackedVector2Array = []
var _finishes: PackedVector2Array = []


## `turn` : rotation autour de X, Y et Z (rad).
func box(
		size: Vector3, place: Vector3, color: Color, finish: Finish = Finish.PAINT,
		turn: Vector3 = Vector3.ZERO
) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	add(mesh.get_mesh_arrays(), Transform3D(Basis.from_euler(turn), place), color, finish)


## Cylindre ou cône, debout sauf si `turn` le couche.
func tube(
		bottom: float, top: float, height: float, sides: int, place: Vector3, color: Color,
		finish: Finish = Finish.PAINT, turn: Vector3 = Vector3.ZERO
) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.cap_top = top > 0.0
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	add(mesh.get_mesh_arrays(), Transform3D(Basis.from_euler(turn), place), color, finish)


## Barre à section carrée entre deux points.
func beam(
		from: Vector3, to: Vector3, thickness: float, color: Color, finish: Finish = Finish.PAINT
) -> void:
	var along: Vector3 = (to - from).normalized()
	var side: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT)
	side = side.normalized()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(thickness, from.distance_to(to), thickness)
	add(mesh.get_mesh_arrays(), Transform3D(
			Basis(side, along, side.cross(along)), (from + to) * 0.5), color, finish)


func ball(
		radius: float, height: float, sides: int, place: Vector3, color: Color,
		finish: Finish = Finish.PAINT
) -> void:
	add(_sphere(radius, height, sides), Transform3D(Basis.IDENTITY, place), color, finish)


## Boule bosselée à facettes, plus claire vers le haut : feuillage ou rocher.
## `bumps` : part du rayon que creusent les bosses.
func lump(
		radius: float, height: float, sides: int, place: Vector3, color: Color,
		bumps: float, finish: Finish = Finish.TINTED
) -> void:
	var arrays: Array = _sphere(radius, height, sides)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		var way: Vector3 = points[i] * 4.0 / radius + place * 2.3
		points[i] *= 1.0 + bumps * sin(way.x) * sin(way.y * 0.9 + 1.0) * sin(way.z * 1.1 + 2.0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i: int in range(0, indices.size(), 3):
		var corners: PackedVector3Array = [
			points[indices[i]], points[indices[i + 1]], points[indices[i + 2]]]
		var middle: Vector3 = (corners[0] + corners[1] + corners[2]) / 3.0
		face(place + corners[0], place + corners[1], place + corners[2], middle,
				_shade(color, lerpf(0.7, 1.15, clampf(middle.y / height + 0.5, 0.0, 1.0))), finish)


## Houppier : boule à facettes, ou cœur sombre sous des panneaux de feuilles.
func crown(
		radius: float, height: float, sides: int, place: Vector3, color: Color, bumps: float
) -> void:
	if not leaves:
		lump(radius, height, sides, place, color, bumps)
		return
	lump(radius * CORE, height * CORE, sides, place, _shade(color, CORE_LIGHT), bumps)
	leaves.crown(radius, height, place, color.g)


## Construit un modèle, et range avec lui sa version découpée s'il a du feuillage.
## `fill` : Callable(model: SceneryModel).
static func build_pair(fill: Callable) -> ArrayMesh:
	var plain: SceneryModel = SceneryModel.new()
	fill.call(plain)
	var mesh: ArrayMesh = plain.build()
	# L'éditeur ne montre que les modèles d'origine.
	if Engine.is_editor_hint():
		return mesh
	var cut: SceneryModel = SceneryModel.new()
	cut.leaves = LeafCards.new()
	fill.call(cut)
	if not cut.leaves.is_empty():
		mesh.set_meta(AlphaCutout.META, cut.build())
	return mesh


## Triangle à plat, visible du côté `outward`. Ignoré s'il n'a pas de surface.
func face(
		a: Vector3, b: Vector3, c: Vector3, outward: Vector3, color: Color,
		finish: Finish = Finish.PAINT
) -> void:
	var normal: Vector3 = (c - a).cross(b - a)
	if normal.length_squared() < 1e-10:
		return
	if normal.dot(outward) < 0.0:
		var other: Vector3 = b
		b = c
		c = other
		normal = -normal
	normal = normal.normalized()
	for corner: Vector3 in [a, b, c] as Array[Vector3]:
		_append(corner, normal, color, finish)


## Ajoute les tableaux d'un maillage.
func add(arrays: Array, place: Transform3D, color: Color, finish: Finish) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_INDEX] == null:
		for i: int in points.size():
			_append(place * points[i], place.basis * normals[i], color, finish)
		return
	for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		_append(place * points[i], place.basis * normals[i], color, finish)


## Ajoute un modèle entier, déplacé ou réduit.
func add_model(other: SceneryModel, place: Transform3D) -> void:
	for i: int in other._vertices.size():
		_vertices.append(place * other._vertices[i])
		_normals.append((place.basis * other._normals[i]).normalized())
	_paints.append_array(other._paints)
	_finishes.append_array(other._finishes)


## `material` remplace la peinture ordinaire du décor.
func build(material: Material = null) -> ArrayMesh:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _paints
	arrays[Mesh.ARRAY_TEX_UV2] = _finishes
	var mesh: ArrayMesh = ArrayMesh.new()
	if not _vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material if material else _material)
	if leaves:
		leaves.add_to(mesh)
	return mesh


func _append(point: Vector3, normal: Vector3, color: Color, finish: Finish) -> void:
	_vertices.append(point)
	_normals.append(normal)
	_paints.append(Vector2(color.r, color.g))
	_finishes.append(Vector2(color.b, finish))


static func _sphere(radius: float, height: float, sides: int) -> Array:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	@warning_ignore("integer_division")
	mesh.rings = maxi(sides / 2, 2)
	return mesh.get_mesh_arrays()


static func _shade(color: Color, light: float) -> Color:
	return Color(color.r * light, color.g * light, color.b * light)
