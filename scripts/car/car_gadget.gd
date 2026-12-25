class_name CarGadget
extends Node3D
## Arme choisie à l'atelier : bidon d'huile, mines, harpon, bélier ou arme propre au modèle. Enfant d'une voiture.
## Les pilotes automatiques s'en servent seuls, dès qu'une occasion se présente.

## Enregistrés par leur rang : ajouter à la fin.
enum Kind { NONE, OIL, MINE, HARPOON, HOUSE, RAM }

const NAMES: PackedStringArray = ["Aucune", "Bidon d'huile", "Mines", "Harpon", "Maison", "Bélier"]
## Temps de recharge de chaque arme (s).
const RELOAD_TIMES: Array[float] = [1.0, 9.0, 8.0, 7.0, 1.0, 1.0]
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
var _hook_pull: float = HOOK_PULL
var _house: HouseWeapon
var _rope: MeshInstance3D

@onready var _car: Car = get_parent()


func _ready() -> void:
	install(kind)


func install(new_kind: Kind) -> void:
	kind = new_kind
	_house = HouseWeapon.new(self, _car) if kind == Kind.HOUSE else null
	if kind == Kind.RAM:
		_car.ram.mount()
	set_physics_process(has_weapon())


func has_weapon() -> bool:
	return kind != Kind.NONE and (not _house or _house.kind != HouseWeapon.Kind.NONE)


## Nom de l'arme montée, sans majuscule.
func title() -> String:
	return HouseWeapon.NAMES[_house.kind] if _house else NAMES[kind].to_lower()


func reload_time() -> float:
	return HouseWeapon.RELOAD_TIMES[_house.kind] if _house else RELOAD_TIMES[kind]


func _physics_process(delta: float) -> void:
	if _car.is_held:
		_release()
		if _house:
			_house.stop()
		return
	charge = minf(charge + delta / reload_time(), 1.0)
	if _house:
		_house.update(delta)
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
	if _house:
		return _house.is_tempting()
	if kind == Kind.RAM:
		return _car.ram.side_in_reach() != 0
	if kind == Kind.HARPOON:
		return find_target(1.0, HOOK_ANGLE * 0.6, HOOK_CHANCE) != null
	return find_target(-1.0, DROP_ANGLE, DROP_CHANCE) != null


## Voiture la plus proche, devant (1) ou derrière (-1), dans un cône et à ces distances.
func find_target(side: float, angle: float, distances: Vector2) -> Car:
	var best: Car = null
	var best_distance: float = INF
	for other: Car in targets(side, angle, distances):
		var distance: float = other.global_position.distance_to(_car.global_position)
		if distance < best_distance:
			best = other
			best_distance = distance
	return best


## Toutes les voitures adverses dans ce cône.
func targets(side: float, angle: float, distances: Vector2) -> Array[Car]:
	var result: Array[Car] = []
	for node: Node in get_tree().get_nodes_in_group(Car.GROUP):
		var other: Car = node as Car
		if other == _car or other in allies or other.is_held or other.is_retired:
			continue
		var gap: Vector3 = other.global_position - _car.global_position
		var distance: float = gap.length()
		if distance > distances.x and distance < distances.y \
				and (_car.global_basis.z * side).angle_to(gap) <= angle:
			result.append(other)
	return result


func _use() -> void:
	var is_used: bool
	match kind:
		Kind.HOUSE:
			is_used = _house.use()
		Kind.HARPOON:
			is_used = hook(HOOK_PULL, HOOK_TIME)
		Kind.RAM:
			# Sa propre jauge tient la recharge. Il sort du côté où il y a quelqu'un.
			var side: int = _car.ram.side_in_reach()
			if side != 0:
				_car.ram.launch(side)
			is_used = false
		Kind.OIL:
			is_used = lay(OilSpill.new())
		_:
			is_used = lay(Mine.new(_car))
	if is_used:
		charge = 0.0


## Pose un objet au sol, derrière la voiture, décalé vers la gauche (m).
## Faux s'il n'y a pas de sol : l'objet est alors perdu.
func lay(item: Node3D, side: float = 0.0) -> bool:
	var above: Vector3 = _car.global_position - _car.global_basis.z * DROP_DISTANCE \
			+ _car.global_basis.x * side + Vector3.UP
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			above, above + Vector3.DOWN * 5.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		item.free()
		return false
	_car.get_parent().add_child(item)
	var normal: Vector3 = hit["normal"]
	# À plat sur le sol, et en travers de la route.
	var across: Vector3 = (_car.global_basis.x - normal * _car.global_basis.x.dot(normal)).normalized()
	item.global_transform = Transform3D(
			Basis(across, normal, across.cross(normal)), hit["position"])
	return true


## Accroche la voiture de devant. Faux s'il n'y en a pas à portée.
func hook(pull: float, duration: float) -> bool:
	var target: Car = find_target(1.0, HOOK_ANGLE, Vector2(0.0, HOOK_RANGE))
	if not target:
		return false
	_hooked = target
	_hook_pull = pull
	_hook_timer = duration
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
	return true


## Rapproche les deux voitures, la plus lourde bougeant le moins.
func _pull(delta: float) -> void:
	_hook_timer -= delta
	var gap: Vector3 = _hooked.global_position - _car.global_position
	if _hook_timer <= 0.0 or gap.length() < HOOK_MIN_DISTANCE or _hooked.is_retired \
			or gap.length() > HOOK_RANGE * 1.3:
		_release()
		return
	var force: Vector3 = gap.normalized() * _hook_pull * minf(_car.mass, _hooked.mass)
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
