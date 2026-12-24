class_name CarGadget
extends Node3D
## Arme choisie à l'atelier : bidon d'huile, mines ou harpon. Enfant d'une voiture.
## Les pilotes automatiques s'en servent seuls, dès qu'une occasion se présente.

enum Kind { NONE, OIL, MINE, HARPOON }

const NAMES: PackedStringArray = ["Aucune", "Bidon d'huile", "Mines", "Harpon"]
## Temps de recharge de chaque arme (s).
const RELOAD_TIMES: Array[float] = [1.0, 9.0, 8.0, 7.0]
## Distance derrière la voiture où tombent l'huile et les mines (m).
const DROP_DISTANCE: float = 4.5
## Harpon : angle (radians), portée (m), durée et force de traction (m/s²).
const HOOK_ANGLE: float = 0.2
const HOOK_RANGE: float = 32.0
const HOOK_TIME: float = 1.5
const HOOK_PULL: float = 13.0
const HOOK_MIN_DISTANCE: float = 5.0
## Une IA se sert de son arme contre une voiture à ces distances (m).
const DROP_CHANCE: Vector2 = Vector2(5.0, 18.0)
const DROP_ANGLE: float = 0.3
const HOOK_CHANCE: Vector2 = Vector2(9.0, 26.0)
## Délai entre deux coups d'œil d'une IA (s).
const LOOK_INTERVAL: float = 0.3

var kind: Kind = Kind.NONE
## De 0 à 1 (prête).
var charge: float = 1.0
## Voitures à épargner.
var allies: Array[Car] = []

var _look_timer: float = 0.0
var _hooked: Car
var _hook_timer: float = 0.0
var _rope: MeshInstance3D

@onready var _car: Car = get_parent()


func _ready() -> void:
	install(kind)


func install(new_kind: Kind) -> void:
	kind = new_kind
	set_physics_process(kind != Kind.NONE)


func has_weapon() -> bool:
	return kind != Kind.NONE


func _physics_process(delta: float) -> void:
	if _car.is_held:
		_release()
		return
	charge = minf(charge + delta / RELOAD_TIMES[kind], 1.0)
	if _hooked:
		_pull(delta)
	if charge >= 1.0 and _is_wanted(delta):
		_use()


func _is_wanted(delta: float) -> bool:
	if _car.controller is PlayerController:
		return _car.controller.gadget
	_look_timer -= delta
	if _look_timer > 0.0:
		return false
	_look_timer = LOOK_INTERVAL
	if kind == Kind.HARPOON:
		return _find_target(1.0, HOOK_ANGLE * 0.6, HOOK_CHANCE) != null
	return _find_target(-1.0, DROP_ANGLE, DROP_CHANCE) != null


## Voiture la plus proche, devant (1) ou derrière (-1), dans un cône et à ces distances.
func _find_target(side: float, angle: float, distances: Vector2) -> Car:
	var best: Car = null
	var best_distance: float = distances.y
	for node: Node in get_tree().get_nodes_in_group(Car.GROUP):
		var other: Car = node as Car
		if other == _car or other in allies or other.is_held or other.is_retired:
			continue
		var gap: Vector3 = other.global_position - _car.global_position
		var distance: float = gap.length()
		if distance > distances.x and distance < best_distance \
				and (_car.global_basis.z * side).angle_to(gap) < angle:
			best = other
			best_distance = distance
	return best


func _use() -> void:
	if kind == Kind.HARPOON:
		var target: Car = _find_target(1.0, HOOK_ANGLE, Vector2(0.0, HOOK_RANGE))
		if not target:
			return
		_hook(target)
	elif not _drop():
		return
	charge = 0.0


## Pose l'huile ou la mine au sol, derrière la voiture. Faux s'il n'y a pas de sol.
func _drop() -> bool:
	var above: Vector3 = _car.global_position - _car.global_basis.z * DROP_DISTANCE + Vector3.UP
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			above, above + Vector3.DOWN * 5.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var item: Node3D = OilSpill.new() if kind == Kind.OIL else Mine.new(_car)
	_car.get_parent().add_child(item)
	var normal: Vector3 = hit["normal"]
	item.global_transform = Transform3D(
			Basis(Quaternion(Vector3.UP, normal)), hit["position"])
	return true


func _hook(target: Car) -> void:
	_hooked = target
	_hook_timer = HOOK_TIME
	if not _rope:
		_rope = MeshInstance3D.new()
		_rope.top_level = true
		_rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.07, 0.07, 1.0)
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(0.95, 0.75, 0.2)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		box.material = material
		_rope.mesh = box
		add_child(_rope)
	_rope.show()
	target.shoved.emit(_car)


## Rapproche les deux voitures, la plus lourde bougeant le moins.
func _pull(delta: float) -> void:
	_hook_timer -= delta
	var gap: Vector3 = _hooked.global_position - _car.global_position
	if _hook_timer <= 0.0 or gap.length() < HOOK_MIN_DISTANCE or _hooked.is_retired \
			or gap.length() > HOOK_RANGE * 1.3:
		_release()
		return
	var force: Vector3 = gap.normalized() * HOOK_PULL * minf(_car.mass, _hooked.mass)
	_car.apply_central_force(force * 0.5)
	_hooked.apply_central_force(-force)


func _release() -> void:
	_hooked = null
	if _rope:
		_rope.hide()


func _process(_delta: float) -> void:
	if not _hooked:
		return
	var start: Vector3 = _car.global_position + _car.global_basis * Vector3(0.0, 0.6, 1.8)
	var gap: Vector3 = _hooked.global_position + Vector3.UP * 0.6 - start
	if gap.length() > 0.5:
		_rope.global_transform = Transform3D(
				Basis.looking_at(gap).scaled_local(Vector3(1.0, 1.0, gap.length())),
				start + gap * 0.5)
