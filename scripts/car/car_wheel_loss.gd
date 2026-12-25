class_name CarWheelLoss
extends Node
## Arrache les roues trop abîmées. Enfant d'une voiture.

signal wheel_lost

## Distance au point d'impact où une roue ne souffre plus (m).
const IMPACT_REACH: float = 1.7
const DEBRIS_LAYER: int = 4
const DEBRIS_MASS: float = 18.0
const DEBRIS_LIFETIME: float = 14.0
## Vitesse à partir de laquelle un moyeu nu fait des étincelles (m/s).
const SPARK_SPEED: float = 4.0

var _strains: Dictionary[CarWheel, float] = {}

@onready var _car: Car = get_parent()
@onready var _scratches: CarScratches = $"../CarScratches"


func _ready() -> void:
	var damage: CarDamage = $"../CarDamage"
	damage.damaged.connect(_on_damaged)
	damage.repaired.connect(restore)


func _physics_process(_delta: float) -> void:
	if absf(_car.forward_speed) < SPARK_SPEED:
		return
	for wheel: CarWheel in _car.wheels:
		if wheel.is_torn and wheel.is_in_contact():
			_scratches.spark_at(wheel.get_contact_point())


## Nombre de roues perdues.
func lost_count() -> int:
	return _car.wheels.filter(func(wheel: CarWheel) -> bool: return wheel.is_torn).size()


## Remonte les quatre roues.
func restore() -> void:
	_strains.clear()
	for wheel: CarWheel in _car.wheels:
		wheel.restore()


func _on_damaged(amount: float, _direction: Vector3) -> void:
	for wheel: CarWheel in _car.wheels:
		if wheel.is_torn:
			continue
		var gap: Vector3 = wheel.position - _car.contact_point
		var share: float = 1.0 - Vector2(gap.x, gap.z).length() / IMPACT_REACH
		if share <= 0.0:
			continue
		_strains[wheel] = _strains.get(wheel, 0.0) + amount * share
		if _strains[wheel] >= _car.specs.wheel_strength:
			_throw(wheel)
			wheel.tear_off()
			wheel_lost.emit()


## Remplace la roue par un débris qui roule, sans effet sur les voitures.
func _throw(wheel: CarWheel) -> void:
	var specs: CarSpecs = _car.specs
	var debris: RigidBody3D = RigidBody3D.new()
	debris.mass = DEBRIS_MASS
	debris.collision_layer = DEBRIS_LAYER
	debris.collision_mask = 1
	var cylinder: CylinderShape3D = CylinderShape3D.new()
	cylinder.radius = specs.wheel_radius
	cylinder.height = specs.tire_width.x if wheel.is_front else specs.tire_width.y
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = cylinder
	shape.rotation.z = PI * 0.5
	debris.add_child(shape)
	for part: Node in wheel.get_children():
		debris.add_child(part.duplicate(0))
	_car.get_parent().add_child(debris)
	debris.global_transform = wheel.global_transform.orthonormalized()
	Remains.pull_out(debris, shape, _car.global_position)
	var outward: Vector3 = _car.global_basis.x * signf(wheel.position.x)
	debris.linear_velocity = _car.linear_velocity * 1.05 \
			+ outward * randf_range(1.5, 3.5) + Vector3.UP * randf_range(2.0, 4.5)
	Remains.bounce_off_walls(debris, _car.global_position)
	debris.angular_velocity = _car.global_basis.x * _car.forward_speed / specs.wheel_radius
	debris.reset_physics_interpolation()
	Remains.leave(debris, DEBRIS_LIFETIME)
