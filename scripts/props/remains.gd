class_name Remains
extends RefCounted
## Sort des débris : ils s'effacent, ou restent jusqu'à la fin sur une piste piégée.

const CAR_LAYER: int = 2
## Au-delà, les plus anciens disparaissent, pour ménager l'ordinateur.
const MAX_DEBRIS: int = 90

## Vrai sur une piste piégée.
static var are_lasting: bool = false

static var _debris: Array[RigidBody3D] = []


## À appeler au début de chaque partie.
static func reset(lasting: bool) -> void:
	are_lasting = lasting
	_debris.clear()


## Confie un débris qui vient d'entrer dans la scène. `lifetime` : durée ordinaire (s).
static func leave(debris: RigidBody3D, lifetime: float) -> void:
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
