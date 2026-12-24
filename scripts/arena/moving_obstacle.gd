@tool
class_name MovingObstacle
extends AnimatableBody3D
## Obstacle qui va et vient dans une arène : boule de démolition, scie ou presse.
## Sa place ne dépend que du temps écoulé : les IA peuvent donc prévoir où il sera.

## Demi-course, de part et d'autre de sa place dans la scène (m).
@export var travel: Vector3 = Vector3(10.0, 0.0, 0.0)
## Durée d'un aller-retour.
@export_range(1.0, 30.0, 0.1, "suffix:s") var period: float = 6.0
## Décalage de départ, en part d'aller-retour.
@export_range(0.0, 1.0, 0.05) var phase: float = 0.0
## Hauteur gagnée aux deux bouts, comme un balancier.
@export_range(0.0, 10.0, 0.1, "suffix:m") var lift: float = 0.0
## 0 = va-et-vient régulier ; plus haut = attend, puis frappe d'un coup.
@export_range(0.0, 0.8, 0.05) var hesitation: float = 0.0
## Rotation du nœud `Spinner` (rad/s).
@export var spin: float = 0.0
## Dégâts par seconde infligés à une voiture qui le touche.
@export_range(0.0, 3.0, 0.05) var cutting: float = 0.0
@export_range(0.5, 10.0, 0.1, "suffix:m") var avoid_radius: float = 2.5

var _clock: float = 0.0
var _home: Transform3D

@onready var _spinner: Node3D = get_node_or_null(^"Spinner")


func _ready() -> void:
	_home = transform
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(delta: float) -> void:
	_clock += delta
	transform = Transform3D(_home.basis, _place_at(_clock))
	if _spinner:
		_spinner.rotate_object_local(Vector3.RIGHT, spin * delta)
	if cutting > 0.0:
		_cut(delta)


## Place dans le repère du parent, dans `delay` secondes.
func place_in(delay: float) -> Vector3:
	return _place_at(_clock + delay)


func _place_at(time: float) -> Vector3:
	var cycle: float = fposmod(time / period + phase, 1.0)
	# Aller sur la première moitié, retour sur la seconde.
	var way: float = cycle * 2.0 if cycle < 0.5 else 2.0 - cycle * 2.0
	way = clampf(inverse_lerp(hesitation, 1.0, way), 0.0, 1.0)
	var swing: float = -cos(way * PI)
	return _home * (travel * swing + Vector3.UP * lift * swing * swing)


func _cut(delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(Car.GROUP):
		var car: Car = node as Car
		if not car.is_held and self in car.get_colliding_bodies():
			var toward: Vector3 = car.to_local(global_position)
			toward.y = 0.0
			car.damage.receive(cutting * delta, toward.normalized())
