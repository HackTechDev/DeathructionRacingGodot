@tool
class_name ChainFence
extends RefCounted
## Grillage de protection devant une tribune. Purement visuel : le mur arrête les voitures.

const HEIGHT: float = 3.4
## Bas du grillage, caché par le mur (m).
const FOOT: float = 0.3
const POSTS: int = 4
const STEEL: Color = Color(0.5, 0.52, 0.55)
const WIRE_COLOR: Color = Color(0.78, 0.8, 0.83)

static var _module: ArrayMesh


## Module large de `width` mètres. Vide sans la découpe : le grillage n'existe qu'avec elle.
static func module(width: float) -> ArrayMesh:
	if not _module:
		_module = ArrayMesh.new()
		_module.set_meta(AlphaCutout.META, _build(width))
	return _module


static func _build(width: float) -> ArrayMesh:
	var model: SceneryModel = SceneryModel.new()
	for i: int in POSTS:
		var x: float = (float(i) / POSTS - 0.5) * width
		model.tube(0.045, 0.045, HEIGHT, 6, Vector3(x, HEIGHT * 0.5, -0.05), STEEL)
	model.box(Vector3(width, 0.05, 0.05), Vector3(0.0, HEIGHT, -0.05), STEEL)
	var mesh: ArrayMesh = model.build()
	var pane: PlaneMesh = PlaneMesh.new()
	pane.orientation = PlaneMesh.FACE_Z
	pane.size = Vector2(width, HEIGHT - FOOT)
	pane.center_offset = Vector3(0.0, (HEIGHT + FOOT) * 0.5, 0.0)
	var arrays: Array = pane.get_mesh_arrays()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = []
	for i: int in uvs.size():
		uvs[i] *= pane.size / CutoutArt.FENCE_TILE
		colors.append(WIRE_COLOR)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(1, CutoutArt.fence())
	return mesh
