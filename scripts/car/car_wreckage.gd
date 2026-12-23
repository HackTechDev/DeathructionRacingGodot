class_name CarWreckage
extends Node
## Aspect des dégâts : tôle froissée, pièces qui se détachent, fumée du moteur.
## Enfant d'une voiture.

## Pièces de chaque zone, dans l'ordre de CarDamage.Zone, avec les dégâts qui les arrachent.
const PARTS: Array[Dictionary] = [
	{
		"Splitter": 0.2, "HeadlightLeft": 0.3, "HeadlightRight": 0.35,
		"Paint/Nose": 0.6, "Paint/FendersFront": 0.85,
	},
	{
		"TailLightLeft": 0.25, "TailLightRight": 0.3, "WingPosts": 0.45, "Paint/Wing": 0.45,
		"Paint/Tail": 0.7, "Paint/FendersRear": 0.9,
	},
	{"Paint/SideLeft": 0.55},
	{"Paint/SideRight": 0.55},
]
const DEBRIS_LAYER: int = 4
const WORLD_LAYER: int = 1
const DEBRIS_MASS: float = 8.0
const DEBRIS_LIFETIME: float = 10.0
## Déplacement et rotation maximaux d'une pièce encore attachée.
const MAX_DENT: float = 0.14
const MAX_TWIST: float = 0.3
const SMOKE_START: float = 0.5
const SMOKE_COLOR: Color = Color(0.12, 0.12, 0.13)

@export var smoke_scene: PackedScene

var _rest_poses: Dictionary[MeshInstance3D, Transform3D] = {}
var _smoke: GPUParticles3D

@onready var _car: Car = get_parent()
@onready var _body: Node3D = $"../Body"
@onready var _damage: CarDamage = $"../CarDamage"


func _ready() -> void:
	for zone: Dictionary in PARTS:
		for path: String in zone:
			var part: MeshInstance3D = _body.get_node(path)
			_rest_poses[part] = part.transform
	_smoke = smoke_scene.instantiate()
	_smoke.process_material = _smoke.process_material.duplicate()
	(_smoke.process_material as ParticleProcessMaterial).color = SMOKE_COLOR
	_smoke.position = Vector3(0.0, 0.85, 1.5)
	_body.add_child(_smoke)
	_damage.damaged.connect(_on_damaged)
	_damage.repaired.connect(_on_repaired)


func _on_damaged(amount: float, direction: Vector3) -> void:
	for zone: int in PARTS.size():
		var exposure: float = direction.dot(CarDamage.DIRECTIONS[zone])
		if exposure <= 0.1:
			continue
		for path: String in PARTS[zone]:
			var part: MeshInstance3D = _body.get_node(path)
			if not part.visible:
				continue
			if _damage.levels[zone] >= PARTS[zone][path]:
				_detach(part, direction)
			else:
				_dent(part, direction, amount * exposure)
	var front: float = _damage.levels[CarDamage.Zone.FRONT]
	_smoke.emitting = front > SMOKE_START or _damage.health() <= 0.0
	_smoke.amount_ratio = clampf(front, 0.2, 1.0)


func _on_repaired() -> void:
	for part: MeshInstance3D in _rest_poses:
		part.transform = _rest_poses[part]
		part.visible = true
	_car.hide_missing_parts()
	_smoke.emitting = false


func _dent(part: MeshInstance3D, direction: Vector3, amount: float) -> void:
	var rest: Transform3D = _rest_poses[part]
	var push: Vector3 = -direction * minf(amount * 0.35, MAX_DENT)
	var offset: Vector3 = (part.position - rest.origin + push).limit_length(MAX_DENT)
	var twist: float = minf(amount * 0.8, MAX_TWIST)
	var angles: Vector3 = part.rotation - rest.basis.get_euler() + Vector3(
			randf_range(-twist, twist), randf_range(-twist, twist) * 0.4,
			randf_range(-twist, twist) * 0.4)
	part.position = rest.origin + offset
	part.rotation = rest.basis.get_euler() + angles.limit_length(MAX_TWIST)


## Remplace la pièce par un débris libre, sans effet sur les voitures.
func _detach(part: MeshInstance3D, direction: Vector3) -> void:
	part.visible = false
	var debris: RigidBody3D = RigidBody3D.new()
	debris.mass = DEBRIS_MASS
	debris.collision_layer = DEBRIS_LAYER
	debris.collision_mask = WORLD_LAYER
	var pose: Transform3D = part.global_transform
	var size_ratio: Vector3 = pose.basis.get_scale()
	# Avec ses enfants : les détails partent avec la pièce.
	var mesh: MeshInstance3D = part.duplicate(0)
	mesh.visible = true
	mesh.transform = Transform3D(Basis.from_scale(size_ratio), Vector3.ZERO)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = part.get_aabb().size * size_ratio
	shape.shape = box
	debris.add_child(mesh)
	debris.add_child(shape)
	_car.get_parent().add_child(debris)
	debris.global_transform = pose.orthonormalized()
	debris.linear_velocity = _car.linear_velocity * 0.8 \
			+ _car.global_basis * direction * randf_range(1.0, 3.0) \
			+ Vector3.UP * randf_range(2.0, 4.0)
	debris.angular_velocity = Vector3(
			randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	debris.reset_physics_interpolation()
	debris.create_tween().tween_callback(debris.queue_free).set_delay(DEBRIS_LIFETIME)
