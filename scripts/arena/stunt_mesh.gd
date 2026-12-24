@tool
class_name StuntMesh
extends RefCounted
## Assemble les faces d'une rampe ou d'un looping, puis en tire maillage et collision.

var _tool: SurfaceTool = SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Quatre coins dans le sens horaire, vus du côté visible.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_tool.set_color(color)
	_tool.set_normal((c - a).cross(b - a).normalized())
	for corner: Vector3 in [a, b, c, a, c, d] as Array[Vector3]:
		_tool.add_vertex(corner)


## Installe le résultat sous `body`, à la place du précédent. Rien n'est enregistré.
func install(body: Node3D) -> void:
	for child: Node in body.get_children():
		child.free()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.7
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tool.set_material(material)
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = _tool.commit()
	body.add_child(part)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var faces: ConcavePolygonShape3D = part.mesh.create_trimesh_shape()
	faces.backface_collision = true
	shape.shape = faces
	body.add_child(shape)
