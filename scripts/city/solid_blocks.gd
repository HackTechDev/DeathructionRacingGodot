@tool
class_name SolidBlocks
extends RefCounted
## Volumes simples qui rendent solide un décor nombreux : un seul maillage pour tous.

var _tool: SurfaceTool = SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Boîte posée sur l'origine de `place`.
func add(place: Transform3D, size: Vector3) -> void:
	for turn: int in 4:
		var out: Vector3 = Vector3.BACK.rotated(Vector3.UP, turn * PI * 0.5)
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn * PI * 0.5)
		_add_face(place, (out - side) * 0.5, (out + side) * 0.5, (out - side) * 0.5 + Vector3.UP,
				(out + side) * 0.5 + Vector3.UP, size)
	_add_face(place, Vector3(-0.5, 1.0, 0.5), Vector3(0.5, 1.0, 0.5), Vector3(-0.5, 1.0, -0.5),
			Vector3(0.5, 1.0, -0.5), size)


func build() -> ArrayMesh:
	return _tool.commit()


## Coins vus de l'extérieur : bas gauche, bas droite, haut gauche, haut droite.
func _add_face(place: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, size: Vector3) -> void:
	for corner: Vector3 in [a, c, b, b, c, d] as Array[Vector3]:
		_tool.add_vertex(place * (corner * size))
