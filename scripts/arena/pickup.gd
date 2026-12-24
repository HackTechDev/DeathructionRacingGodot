class_name Pickup
extends Area3D
## Bonus flottant, pris par la première voiture qui passe. Il revient plus tard, avec un
## autre effet.

signal taken(car: Car, text: String)

enum Kind { REPAIR, TURBO, SHIELD, SHOCKWAVE }

const NAMES: Array[String] = ["Réparation", "Turbo", "Bouclier", "Onde de choc"]
const COLORS: Array[Color] = [
	Color(0.2, 0.9, 0.35), Color(1.0, 0.55, 0.1), Color(0.3, 0.7, 1.0), Color(0.95, 0.25, 0.85),
]
const CAR_LAYER: int = 2
const RADIUS: float = 2.2
const RETURN_DELAY: float = 12.0
const REPAIRED_SHARE: float = 0.4
const TURBO_TIME: float = 2.5
const SHIELD_TIME: float = 7.0
const SPIN: float = 1.8

var kind: Kind = Kind.REPAIR
var is_available: bool = true

var _material: StandardMaterial3D = StandardMaterial3D.new()
var _icon: MeshInstance3D = MeshInstance3D.new()
var _return_timer: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = CAR_LAYER
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = RADIUS
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = sphere
	shape.position.y = 1.0
	add_child(shape)
	_material.emission_enabled = true
	_material.emission_energy_multiplier = 0.7
	_icon.material_override = _material
	_icon.position.y = 1.3
	add_child(_icon)
	_choose_kind()


func _physics_process(delta: float) -> void:
	_icon.rotate_y(SPIN * delta)
	_icon.position.y = 1.3 + 0.18 * sin(Time.get_ticks_msec() / 320.0)
	if not is_available:
		_return_timer -= delta
		if _return_timer <= 0.0:
			_choose_kind()
			is_available = true
			show()
		return
	for body: Node3D in get_overlapping_bodies():
		var car: Car = body as Car
		if car and not car.is_held:
			_give_to(car)
			return


func _choose_kind() -> void:
	kind = randi_range(0, Kind.size() - 1) as Kind
	_material.albedo_color = COLORS[kind]
	_material.emission = COLORS[kind]
	_icon.mesh = _shape_of(kind)


## Une forme par effet, reconnaissable sans la couleur.
func _shape_of(wanted: Kind) -> Mesh:
	match wanted:
		Kind.REPAIR:
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3.ONE * 1.1
			return box
		Kind.TURBO:
			var cone: CylinderMesh = CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.75
			cone.height = 1.5
			return cone
		Kind.SHIELD:
			var ball: SphereMesh = SphereMesh.new()
			ball.radius = 0.75
			ball.height = 1.5
			return ball
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.45
	ring.outer_radius = 0.95
	return ring


func _give_to(car: Car) -> void:
	is_available = false
	_return_timer = RETURN_DELAY
	hide()
	match kind:
		Kind.REPAIR:
			car.damage.mend(REPAIRED_SHARE)
		Kind.TURBO:
			car.perks.start_turbo(TURBO_TIME)
		Kind.SHIELD:
			car.perks.start_shield(SHIELD_TIME)
		Kind.SHOCKWAVE:
			Shockwave.burst(car, car.global_position)
	taken.emit(car, NAMES[kind])
