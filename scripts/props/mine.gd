class_name Mine
extends Area3D
## Mine posée par une voiture : souffle et abîme celles qui la touchent.

const LIFETIME: float = 25.0
## Le poseur a le temps de s'éloigner (s).
const ARMING_TIME: float = 1.2
const TRIGGER_RADIUS: float = 1.9
const BLAST_RADIUS: float = 9.0
const BLAST_STRENGTH: float = 9.0
const DAMAGE: float = 0.07
const BLINK: float = 0.4

var _author: Car
var _age: float = 0.0
var _light: MeshInstance3D


func _init(author: Car) -> void:
	_author = author


func _ready() -> void:
	collision_layer = 0
	collision_mask = Pickup.CAR_LAYER
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = TRIGGER_RADIUS
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = sphere
	add_child(shape)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.5
	disc.height = 0.22
	_add_part(disc, 0.11, Color(0.12, 0.13, 0.12), false)
	var lamp: SphereMesh = SphereMesh.new()
	lamp.radius = 0.14
	lamp.height = 0.28
	_light = _add_part(lamp, 0.26, Color(1.0, 0.1, 0.05), true)


func _add_part(mesh: Mesh, height: float, color: Color, is_lit: bool) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	if is_lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position.y = height
	add_child(part)
	return part


func _physics_process(delta: float) -> void:
	_age += delta
	_light.visible = fposmod(_age, BLINK) < BLINK * 0.5
	if _age > LIFETIME:
		queue_free()
	else:
		for body: Node3D in get_overlapping_bodies():
			if body is Car and (body != _author or _age > ARMING_TIME):
				_explode(body as Car)
				return


func _explode(victim: Car) -> void:
	Shockwave.burst(_author, global_position, BLAST_RADIUS, BLAST_STRENGTH,
			Color(1.0, 0.5, 0.1))
	if victim == _author:
		victim.linear_velocity += Vector3.UP * BLAST_STRENGTH * 0.4
	victim.take_bullet(_author, global_position, DAMAGE)
	queue_free()
