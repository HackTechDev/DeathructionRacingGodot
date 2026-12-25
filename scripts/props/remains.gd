class_name Remains
extends RefCounted
## Sort des débris : ils s'effacent, ou restent jusqu'à la fin sur une piste piégée.

const WORLD_LAYER: int = 1
const CAR_LAYER: int = 2
## Distance à laquelle un mur renvoie les débris qui partent vers lui (m).
const BOUNCE_REACH: float = 4.0
## Au-delà, les plus anciens disparaissent, pour ménager l'ordinateur.
const MAX_DEBRIS: int = 90

## Vrai sur une piste piégée.
static var are_lasting: bool = false

static var _debris: Array[RigidBody3D] = []


## À appeler au début de chaque partie.
static func reset(lasting: bool) -> void:
	are_lasting = lasting
	_debris.clear()


## Ramène devant l'obstacle un débris né dans un mur ou derrière. `from` : point de la
## voiture resté du bon côté. À appeler une fois le débris placé.
static func pull_out(debris: RigidBody3D, shape: CollisionShape3D, from: Vector3) -> void:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape.shape
	query.collision_mask = WORLD_LAYER
	var target: Transform3D = debris.global_transform * shape.transform
	query.motion = target.origin - from
	query.transform = Transform3D(target.basis, from)
	var travel: PackedFloat32Array = \
			debris.get_world_3d().direct_space_state.cast_motion(query)
	debris.global_position -= query.motion * (1.0 - travel[0])


## Renvoie vers la piste un débris lancé vers un mur tout proche, au lieu de le laisser
## sauter par-dessus. À appeler une fois sa vitesse réglée.
static func bounce_off_walls(debris: RigidBody3D, from: Vector3) -> void:
	var heading: Vector3 = debris.linear_velocity.slide(Vector3.UP).normalized()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, from + heading * BOUNCE_REACH, WORLD_LAYER)
	var hit: Dictionary = debris.get_world_3d().direct_space_state.intersect_ray(query)
	if hit and absf((hit["normal"] as Vector3).y) < 0.5:
		debris.linear_velocity = debris.linear_velocity.bounce(hit["normal"])


## Confie un débris qui vient d'entrer dans la scène. `lifetime` : durée ordinaire (s).
static func leave(debris: RigidBody3D, lifetime: float) -> void:
	# Les murs sont minces : sans suivi continu, un débris rapide les traverse.
	debris.continuous_cd = true
	if not are_lasting:
		debris.create_tween().tween_callback(debris.queue_free).set_delay(lifetime)
		return
	# Ceux qui restent gênent les voitures.
	debris.collision_mask |= CAR_LAYER
	_debris.append(debris)
	if _debris.size() > MAX_DEBRIS:
		var oldest: Variant = _debris.pop_front()
		if is_instance_valid(oldest):
			(oldest as RigidBody3D).queue_free()
