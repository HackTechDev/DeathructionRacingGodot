class_name ArenaBall
extends RigidBody3D
## Ballon géant du Bagnole-ball. Une voiture qui le frappe le relance un peu plus fort.

const RADIUS: float = 1.8
const MASS: float = 90.0
const LAYER_CARS: int = 2
const LAYER_WORLD: int = 1
## Élan ajouté par une frappe, en part de la vitesse de la voiture.
const KICK: float = 0.6
const KICK_LIFT: float = 0.12
const KICK_INTERVAL: float = 0.35
const MAX_SPEED: float = 38.0

## Dernière voiture à l'avoir touché.
var last_car: Car

var _kick_timer: float = 0.0


func _init() -> void:
	mass = MASS
	collision_layer = LAYER_CARS
	collision_mask = LAYER_WORLD | LAYER_CARS
	contact_monitor = true
	max_contacts_reported = 6
	linear_damp = 0.12
	angular_damp = 0.3
	continuous_cd = true
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.65
	physics_material_override.friction = 0.5
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = RADIUS
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = sphere
	add_child(shape)
	_add_looks()


## Ballon blanc à pastilles noires.
func _add_looks() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = RADIUS
	ball.height = RADIUS * 2.0
	ball.radial_segments = 28
	ball.rings = 14
	_add_part(ball, Transform3D.IDENTITY, Color(0.95, 0.95, 0.93))
	var patch: CylinderMesh = CylinderMesh.new()
	patch.top_radius = 0.5
	patch.bottom_radius = 0.62
	patch.height = 0.12
	patch.radial_segments = 5
	for direction: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT,
			Vector3.FORWARD, Vector3.BACK, Vector3.ONE, -Vector3.ONE, Vector3(1.0, 1.0, -1.0),
			Vector3(-1.0, -1.0, 1.0), Vector3(1.0, -1.0, 1.0), Vector3(-1.0, 1.0, -1.0),
			Vector3(-1.0, 1.0, 1.0), Vector3(1.0, -1.0, -1.0)] as Array[Vector3]:
		var out: Vector3 = direction.normalized()
		var facing: Basis = Basis(Quaternion(Vector3.UP, out)) if out != Vector3.DOWN \
				else Basis(Vector3.RIGHT, PI)
		_add_part(patch, Transform3D(facing, out * (RADIUS - 0.04)), Color(0.07, 0.07, 0.08))


func _add_part(mesh: Mesh, place: Transform3D, color: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.5
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.transform = place
	part.material_override = material
	add_child(part)


## Repose le ballon, immobile, au-dessus d'un point du sol.
func drop_at(place: Vector3) -> void:
	global_position = place + Vector3.UP * (RADIUS + 3.0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	last_car = null
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_kick_timer -= delta
	linear_velocity = linear_velocity.limit_length(MAX_SPEED)
	for body: Node3D in get_colliding_bodies():
		var car: Car = body as Car
		if not car:
			continue
		last_car = car
		if _kick_timer > 0.0:
			continue
		var away: Vector3 = car.global_position.direction_to(global_position)
		var speed: float = maxf(car.linear_velocity.dot(away), 0.0)
		if speed > 2.0:
			_kick_timer = KICK_INTERVAL
			away.y = 0.0
			apply_central_impulse(
					(away.normalized() * KICK + Vector3.UP * KICK_LIFT) * speed * mass)
