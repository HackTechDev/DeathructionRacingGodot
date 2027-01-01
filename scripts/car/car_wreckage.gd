class_name CarWreckage
extends Node
## Aspect des dégâts : pièces déplacées, puis détachées, fumée du moteur.
## Enfant d'une voiture.

## Pièces de chaque zone, dans l'ordre de CarDamage.Zone, avec les dégâts qui les arrachent.
## Une pièce peut souffrir de deux côtés : les ailes, par exemple.
const PARTS: Array[Dictionary] = [
	{
		"Splitter": 0.2, "HeadlightLeft": 0.3, "HeadlightRight": 0.3, "Paint/Nose": 0.6,
		"Windshield": 0.7, "Paint/FenderFrontLeft": 0.8, "Paint/FenderFrontRight": 0.8,
		"Paint/Hood": 0.9,
	},
	{
		"TailLightLeft": 0.25, "TailLightRight": 0.25, "WingPosts": 0.45, "Paint/Wing": 0.45,
		"RearWindow": 0.6, "Paint/Tail": 0.7, "Paint/FenderRearLeft": 0.85,
		"Paint/FenderRearRight": 0.85, "Paint/Trunk": 0.9,
	},
	{
		"Paint/MirrorLeft": 0.08, "WindowFrontLeft": 0.25, "WindowRearLeft": 0.25,
		"Paint/SkirtLeft": 0.35, "Paint/DoorFrontLeft": 0.55, "Paint/DoorRearLeft": 0.55,
		"Paint/FenderFrontLeft": 0.7, "Paint/FenderRearLeft": 0.7,
	},
	{
		"Paint/MirrorRight": 0.08, "WindowFrontRight": 0.25, "WindowRearRight": 0.25,
		"Paint/SkirtRight": 0.35, "Paint/DoorFrontRight": 0.55, "Paint/DoorRearRight": 0.55,
		"Paint/FenderFrontRight": 0.7, "Paint/FenderRearRight": 0.7,
	},
]
## Pièces montées sur une charnière, à leur bord avant.
const DOORS: PackedStringArray = [
	"Paint/DoorFrontLeft", "Paint/DoorFrontRight", "Paint/DoorRearLeft", "Paint/DoorRearRight",
]
## Une portière s'entrouvre à cette part des dégâts qui l'arrachent.
const DOOR_OPENING_SHARE: float = 0.55
const DOOR_ANGLE: float = 0.45
## Distance au point d'impact où une pièce ne reçoit plus que le minimum (m).
const IMPACT_REACH: float = 1.7
const MIN_SHARE: float = 0.25
const DEBRIS_LAYER: int = 4
const WORLD_LAYER: int = 1
const DEBRIS_MASS: float = 8.0
const DEBRIS_LIFETIME: float = 10.0
## Déplacement et rotation maximaux d'une pièce encore attachée.
const MAX_DENT: float = 0.06
const MAX_TWIST: float = 0.16
const SMOKE_START: float = 0.5
const SMOKE_COLOR: Color = Color(0.12, 0.12, 0.13)

@export var smoke_scene: PackedScene

var _rest_poses: Dictionary[MeshInstance3D, Transform3D] = {}
## Place de chaque pièce le long de la voiture (m).
var _places: Dictionary[MeshInstance3D, float] = {}
## Dégâts propres à chaque pièce : les plus proches du choc souffrent davantage.
var _strains: Dictionary[MeshInstance3D, float] = {}
## Pièces de cette carrosserie : celles de PARTS qu'elle montre, et les siennes.
var _parts: Array[Dictionary] = []
## Portières à entrouvrir dès que la place le permet, et portières déjà ouvertes.
var _loose_doors: Array[MeshInstance3D] = []
var _open_doors: Array[MeshInstance3D] = []
var _smoke: GPUParticles3D

@onready var _car: Car = get_parent()
@onready var _body: CarBody = $"../Body"
@onready var _damage: CarDamage = $"../CarDamage"


func _ready() -> void:
	_list_parts()
	_smoke = smoke_scene.instantiate()
	_smoke.process_material = _smoke.process_material.duplicate()
	(_smoke.process_material as ParticleProcessMaterial).color = SMOKE_COLOR
	# Le feu est déjà placé sur le moteur.
	$"../CarFire".add_child(_smoke)
	_damage.battered.connect(_on_battered)
	_damage.repaired.connect(_on_repaired)


## Contre un mur, une portière reste fermée ; déjà ouverte, elle est arrachée.
func _physics_process(_delta: float) -> void:
	for part: MeshInstance3D in _open_doors.duplicate():
		if not part.visible:
			_open_doors.erase(part)
		elif _is_door_blocked(part):
			_open_doors.erase(part)
			_detach(part, Vector3(signf(_rest_poses[part].origin.x), 0.0, 0.0))
			_car.batch.refresh()
	for part: MeshInstance3D in _loose_doors.duplicate():
		if not part.visible:
			_loose_doors.erase(part)
		elif not _is_door_blocked(part):
			_loose_doors.erase(part)
			_open_doors.append(part)
			part.transform = _opened(part)
			_car.batch.refresh()


## Pièces que les dégâts peuvent déplacer ou arracher.
func parts() -> Array[MeshInstance3D]:
	return _rest_poses.keys()


func is_smoking() -> bool:
	return _smoke.emitting


func show_smoke(shown: bool) -> void:
	_smoke.emitting = shown


## Fumée active même quand le jeu est en pause, pour les ralentis.
func set_always_active(active: bool) -> void:
	_smoke.process_mode = Node.PROCESS_MODE_ALWAYS if active else Node.PROCESS_MODE_INHERIT


func _list_parts() -> void:
	var extras: Array[Dictionary] = _body.extra_parts()
	for zone: int in PARTS.size():
		var candidates: Dictionary = PARTS[zone].merged(extras[zone], true)
		var kept: Dictionary = {}
		for path: String in candidates:
			var part: MeshInstance3D = _body.get_node(path)
			if part.visible:
				kept[path] = candidates[path]
				_rest_poses[part] = part.transform
				_places[part] = _body.to_local(part.global_position).z * _body.scale.z
		_parts.append(kept)


func _on_battered(amount: float, direction: Vector3) -> void:
	for zone: int in _parts.size():
		var exposure: float = direction.dot(CarDamage.DIRECTIONS[zone])
		if exposure <= 0.1:
			continue
		for path: String in _parts[zone]:
			var part: MeshInstance3D = _body.get_node(path)
			if not part.visible or not _is_mount_present(part):
				continue
			var received: float = amount * exposure * exposure * _share_of(part)
			_strains[part] = _strains.get(part, 0.0) + received
			var resistance: float = _parts[zone][path]
			if _strains[part] >= resistance:
				_detach(part, direction)
				continue
			# Une pièce posée sur une autre suit déjà la tôle de celle-ci.
			if not part.get_parent() is MeshInstance3D:
				_dent(part, direction, received)
			if DOORS.has(path) and _strains[part] > resistance * DOOR_OPENING_SHARE:
				if part not in _open_doors and part not in _loose_doors:
					_loose_doors.append(part)
	var front: float = _damage.levels[CarDamage.Zone.FRONT]
	_smoke.emitting = front > SMOKE_START or _damage.health() <= 0.0
	_smoke.amount_ratio = clampf(front, 0.2, 1.0)


## Faux si la pièce est partie avec celle qui la porte.
func _is_mount_present(part: MeshInstance3D) -> bool:
	var mount: Node3D = part.get_parent()
	# La carrosserie entière est toujours masquée : CarBatch la dessine.
	return mount == _body or mount.visible


## Part du choc reçue selon la distance, le long de la voiture, au point d'impact.
func _share_of(part: MeshInstance3D) -> float:
	var gap: float = absf(_places[part] - _car.contact_point.z)
	return lerpf(1.2, MIN_SHARE, clampf(gap / IMPACT_REACH, 0.0, 1.0))


## Place d'une portière entrouverte autour de sa charnière.
func _opened(part: MeshInstance3D) -> Transform3D:
	var rest: Transform3D = _rest_poses[part]
	var turn: Basis = Basis(Vector3.UP, -signf(rest.origin.x) * DOOR_ANGLE)
	var pivot: Vector3 = Vector3(0.0, 0.0, part.get_aabb().size.z * 0.5)
	return Transform3D(turn, rest.origin + pivot - turn * pivot)


## Vrai si un mur occupe la place de la portière ouverte.
func _is_door_blocked(part: MeshInstance3D) -> bool:
	var mount: Node3D = part.get_parent()
	var opened: Transform3D = _opened(part)
	var edge: Vector3 = opened * Vector3(0.0, 0.0, -part.get_aabb().size.z * 0.5)
	var inside: Vector3 = Vector3(0.0, edge.y, edge.z)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			_car.pose_of(mount) * inside, _car.pose_of(mount) * edge, WORLD_LAYER)
	return not _car.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _on_repaired() -> void:
	_strains.clear()
	_loose_doors.clear()
	_open_doors.clear()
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
	var pose: Transform3D = _car.pose_of(part)
	var size_ratio: Vector3 = pose.basis.get_scale()
	# Avec ses enfants : les détails partent avec la pièce.
	var mesh: MeshInstance3D = part.duplicate(0)
	mesh.visible = true
	# Seule la voiture entière est dessinée adoucie : sa pièce doit garder le même aspect.
	mesh.mesh = SoftShape.of(mesh.mesh)
	for detail: Node in mesh.find_children("*", "MeshInstance3D", true, false):
		(detail as MeshInstance3D).mesh = SoftShape.of((detail as MeshInstance3D).mesh)
	mesh.transform = Transform3D(Basis.from_scale(size_ratio), Vector3.ZERO)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = part.get_aabb().size * size_ratio
	shape.shape = box
	debris.add_child(mesh)
	debris.add_child(shape)
	_car.get_parent().add_child(debris)
	debris.global_transform = pose.orthonormalized()
	Remains.pull_out(debris, shape, _car.global_position)
	debris.linear_velocity = _car.linear_velocity * 0.8 \
			+ _car.global_basis * direction * randf_range(1.0, 3.0) \
			+ Vector3.UP * randf_range(2.0, 4.0)
	Remains.bounce_off_walls(debris, _car.global_position)
	debris.angular_velocity = Vector3(
			randf_range(-6.0, 6.0), randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	debris.reset_physics_interpolation()
	Remains.leave(debris, DEBRIS_LIFETIME)
