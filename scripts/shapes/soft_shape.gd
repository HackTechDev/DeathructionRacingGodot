class_name SoftShape
extends RefCounted
## Version adoucie des formes de base, pour l'affichage. Les scènes gardent leurs boîtes et
## leurs cylindres, faciles à régler ; chaque forme n'est calculée qu'une fois.

## Un cylindre assez gros est arrondi au bord, et compte au moins autant de côtés.
const MIN_CYLINDER: float = 0.02
const SIDES: int = 20
const LARGE_RADIUS: float = 0.05
const SMALL_SIDES: int = 10
## Arrondi du bord : part du rayon et de la hauteur, et maximum (m).
const RIM_SHARE: float = 0.22
const MAX_RIM: float = 0.022

static var _known: Dictionary[Mesh, Mesh] = {}


## Le maillage adouci, ou celui d'origine si rien n'est à adoucir.
static func of(mesh: Mesh) -> Mesh:
	if not _known.has(mesh):
		var box: TaperedBoxMesh = mesh as TaperedBoxMesh
		_known[mesh] = box.bend.apply(_soften(mesh)) if box and box.bend else _soften(mesh)
	return _known[mesh]


## Maillage fait de triangles sans index, prêt à être réuni à d'autres.
static func mesh_of(
		vertices: PackedVector3Array, normals: PackedVector3Array, material: Material
) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	mesh.set_meta(MeshMerger.ARRAYS_META, [vertices, normals])
	return mesh


static func _soften(mesh: Mesh) -> Mesh:
	if CrumpledMesh.can_crumple(mesh):
		var box: SoftBox = SoftBox.new(SoftBox.corners_of(mesh))
		if box.is_sharp():
			return mesh
		var vertices: PackedVector3Array = []
		var normals: PackedVector3Array = []
		for index: int in box.triangles:
			vertices.append(box.points[index])
			normals.append(box.normals[index])
		return mesh_of(vertices, normals, mesh.surface_get_material(0))
	var cylinder: CylinderMesh = mesh as CylinderMesh
	if cylinder and minf(cylinder.top_radius, cylinder.bottom_radius) >= MIN_CYLINDER \
			and cylinder.cap_top and cylinder.cap_bottom:
		return _soften_cylinder(cylinder)
	return mesh


static func _soften_cylinder(mesh: CylinderMesh) -> Mesh:
	var half: float = mesh.height * 0.5
	var top: float = mesh.top_radius
	var bottom: float = mesh.bottom_radius
	var rim: float = minf(minf(minf(top, bottom), mesh.height) * RIM_SHARE, MAX_RIM)
	var side: Vector2 = Vector2(mesh.height, bottom - top).normalized()
	var profile: PackedVector2Array = [
		Vector2(0.0, half), Vector2(top - rim, half), Vector2(top, half - rim),
		Vector2(bottom, -half + rim), Vector2(bottom - rim, -half), Vector2(0.0, -half)]
	var up: Vector2 = Vector2(0.0, 1.0)
	var slopes: PackedVector2Array = [up, up, side, side, -up, -up]
	var count: int = maxi(mesh.radial_segments,
			SIDES if maxf(top, bottom) >= LARGE_RADIUS else SMALL_SIDES)
	var arrays: Array = Lathe.turn(profile, slopes, count)
	return mesh_of(arrays[0], arrays[1], mesh.material)
