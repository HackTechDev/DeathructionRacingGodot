class_name SpikeStrip
extends Area3D
## Bande de clous lâchée sur la route : elle crève les pneus et ralentit qui passe dessus.

const LIFETIME: float = 18.0
## Le poseur a le temps de s'éloigner (s).
const ARMING_TIME: float = 0.8
const SIZE: Vector2 = Vector2(5.0, 1.2)
const SPIKE_COUNT: int = 40
## Part de la vitesse perdue, et dégâts.
const SPEED_LOSS: float = 0.25
const DAMAGE: float = 0.03

var _author: Car
var _age: float = 0.0
var _victims: Array[Car] = []


func _init(author: Car) -> void:
	_author = author


func _ready() -> void:
	collision_layer = 0
	collision_mask = Pickup.CAR_LAYER
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(SIZE.x, 1.0, SIZE.y)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.5
	add_child(shape)
	_add_spikes()


func _add_spikes() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.75, 0.77, 0.8)
	material.metallic = 0.7
	material.roughness = 0.3
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.07
	cone.height = 0.2
	cone.radial_segments = 5
	cone.rings = 0
	cone.material = material
	var spikes: MultiMesh = MultiMesh.new()
	spikes.transform_format = MultiMesh.TRANSFORM_3D
	spikes.mesh = cone
	spikes.instance_count = SPIKE_COUNT
	for i: int in SPIKE_COUNT:
		var place: Vector3 = Vector3(
				randf_range(-0.5, 0.5) * SIZE.x, 0.1, randf_range(-0.5, 0.5) * SIZE.y)
		spikes.set_instance_transform(i, Transform3D(Basis.IDENTITY, place))
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = spikes
	add_child(view)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		queue_free()
	else:
		for body: Node3D in get_overlapping_bodies():
			if body is Car and body not in _victims \
					and (body != _author or _age > ARMING_TIME):
				_puncture(body as Car)


func _puncture(car: Car) -> void:
	_victims.append(car)
	for wheel: CarWheel in car.wheels:
		wheel.wear = 1.0
	car.thrust(-car.linear_velocity * SPEED_LOSS)
	car.take_bullet(_author, global_position, DAMAGE)
