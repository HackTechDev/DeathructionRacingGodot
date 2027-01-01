class_name ReplayDebris
extends Node3D
## Pièce arrachée pendant un ralenti. La physique du jeu est en pause : sa chute est
## calculée ici.

const GRAVITY: float = 9.8
const BOUNCE: float = 0.35

var _velocity: Vector3
var _spin: Vector3
var _floor: float


## `pose` : place de la pièce dans le monde.
func throw(part: MeshInstance3D, pose: Transform3D, velocity: Vector3, ground: float) -> void:
	var copy: MeshInstance3D = part.duplicate(0)
	copy.visible = true
	copy.transform = Transform3D(Basis.from_scale(pose.basis.get_scale()), Vector3.ZERO)
	add_child(copy)
	global_transform = pose.orthonormalized()
	_floor = ground + 0.12
	_velocity = velocity * 0.85 + Vector3(
			randf_range(-2.5, 2.5), randf_range(2.0, 4.5), randf_range(-2.5, 2.5))
	_spin = Vector3(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))


## `delta` : temps du film, donc ralenti.
func advance(delta: float) -> void:
	_velocity.y -= GRAVITY * delta
	global_position += _velocity * delta
	if _spin.length_squared() > 0.01:
		rotate(_spin.normalized(), _spin.length() * delta)
	if global_position.y < _floor:
		global_position.y = _floor
		_velocity = Vector3(_velocity.x * 0.7, absf(_velocity.y) * BOUNCE, _velocity.z * 0.7)
		_spin *= 0.5
