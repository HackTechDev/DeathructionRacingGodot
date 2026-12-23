class_name ReplayCamera
extends Camera3D
## Cadre un moment fort, depuis un point fixe ou en tournant autour de la voiture.

const FIXED_DISTANCE: float = 10.0
const FIXED_HEIGHT: float = 2.4
const ORBIT_DISTANCE: float = 7.0
const ORBIT_HEIGHT: float = 1.9
## Vitesse de rotation autour de la voiture (rad/s).
const ORBIT_SPEED: float = 0.22
## Largeur de scène visible autour de la voiture (m).
const FRAME_SIZE: float = 9.0
const MIN_FOV: float = 22.0
const MAX_FOV: float = 65.0
## Hauteur visée au-dessus du centre de la voiture (m).
const AIM_HEIGHT: float = 0.35

var _car: Car
var _is_orbiting: bool = false
var _angle: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## `spot` : endroit où le moment fort a lieu.
func frame(car: Car, spot: Vector3, is_orbiting: bool) -> void:
	_car = car
	_is_orbiting = is_orbiting
	var side: Vector3 = car.global_basis.x
	_angle = atan2(side.x, side.z) - 0.4
	if not is_orbiting:
		# Un peu en avant et de côté, là où la voiture arrive.
		global_position = CameraSpot.find(get_world_3d().direct_space_state, spot + Vector3.UP,
				(side + car.global_basis.z * 0.6).normalized(), FIXED_DISTANCE, FIXED_HEIGHT)
	update(0.0)


func update(delta: float) -> void:
	var target: Vector3 = _car.global_position + Vector3.UP * AIM_HEIGHT
	if _is_orbiting:
		_angle += ORBIT_SPEED * delta
		var out: Vector3 = Vector3(sin(_angle), 0.0, cos(_angle))
		global_position = CameraSpot.pull_back(get_world_3d().direct_space_state,
				target + Vector3.UP * 0.6,
				target + out * ORBIT_DISTANCE + Vector3.UP * ORBIT_HEIGHT)
	var distance: float = maxf(global_position.distance_to(target), 1.0)
	fov = clampf(rad_to_deg(2.0 * atan(FRAME_SIZE * 0.5 / distance)), MIN_FOV, MAX_FOV)
	look_at(target)
