class_name BallGoal
extends Node3D
## But du Bagnole-ball : cage aux couleurs d'une équipe, ouverte vers +Z.

const WIDTH: float = 22.0
const HEIGHT: float = 5.5
const DEPTH: float = 4.0
const POST: float = 0.35


func build(color: Color) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	add_child(body)
	for side: float in [1.0, -1.0] as Array[float]:
		_add_box(body, Vector3(POST, HEIGHT, POST),
				Vector3(side * WIDTH * 0.5, HEIGHT * 0.5, 0.0), color)
		_add_box(body, Vector3(0.12, HEIGHT, DEPTH),
				Vector3(side * WIDTH * 0.5, HEIGHT * 0.5, -DEPTH * 0.5), Color(color, 0.25))
	_add_box(body, Vector3(WIDTH + POST, POST, POST), Vector3(0.0, HEIGHT, 0.0), color)
	_add_box(body, Vector3(WIDTH, HEIGHT, 0.12), Vector3(0.0, HEIGHT * 0.5, -DEPTH),
			Color(color, 0.25))


## Vrai si un ballon, à cette place du monde, a franchi la ligne.
func contains(place: Vector3) -> bool:
	var local: Vector3 = to_local(place)
	return absf(local.x) < WIDTH * 0.5 and local.y < HEIGHT and local.z < -0.4 \
			and local.z > -DEPTH - 2.0


func _add_box(body: StaticBody3D, size: Vector3, place: Vector3, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = material
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = box
	part.position = place
	body.add_child(part)
	var form: BoxShape3D = BoxShape3D.new()
	form.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = form
	shape.position = place
	body.add_child(shape)
