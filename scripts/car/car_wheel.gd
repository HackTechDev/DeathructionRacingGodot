class_name CarWheel
extends VehicleWheel3D
## Une roue : estime sa charge et partage l'adhérence entre l'effort en long et en travers.
##
## Particularités de VehicleWheel3D (source de Godot 4.7) :
## - `engine_force` est en newtons, mais `brake` est une impulsion par tick (N·s) ;
## - `brake` est ignoré dès que `engine_force` n'est pas nul ;
## - l'effort longitudinal ne compte que pour moitié dans la limite d'adhérence ;
## - l'écrasement de la suspension est sous-évalué d'un facteur `_ray_scale`, car le rayon
##   lancé (repos + 2 rayons de roue) est plus long que la longueur prise en compte.

## Compense le facteur 0,5 du moteur : 1 - 0,5².
const LONGITUDINAL_CORRECTION: float = 0.75

@export var is_front: bool = false

## Charge verticale (N).
var load_force: float = 0.0
## Revêtement sous la roue, null si inconnu ou en l'air.
var surface: SurfaceType
## Adhérence du pneu sur ce revêtement, avant partage entre long et travers.
var grip: float = 1.0
## Effort longitudinal demandé / disponible. Au-delà de 1, la roue glisse.
var grip_demand: float = 0.0
## Effort longitudinal réellement transmis (N), signé.
var applied_force: float = 0.0

var _specs: CarSpecs
var _tire_grip: float = 1.0
var _hard_point: Vector3
var _stiffness: float = 0.0
var _ray_scale: float = 1.0
## Écrasement réel de la suspension (m).
var _compression: float = 0.0


## Le moteur dessine la roue trop bas, pour la même raison. Il réécrit `position`
## à chaque image et ne la relit jamais : la correction ne s'accumule pas.
func _process(_delta: float) -> void:
	position.y += _compression * (1.0 - _ray_scale)


## Place et règle la roue, avant son entrée dans l'arbre. L'origine de la voiture est son centre de gravité.
func setup(specs: CarSpecs) -> void:
	_specs = specs
	_stiffness = specs.front_stiffness if is_front else specs.rear_stiffness
	var axle_weight: float = specs.front_weight_ratio if is_front \
			else 1.0 - specs.front_weight_ratio
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var sag: float = gravity * axle_weight * 0.5 / _stiffness
	var axle_z: float = specs.wheelbase * (1.0 - axle_weight)
	_hard_point = Vector3(
			signf(position.x) * specs.track_width * 0.5,
			specs.wheel_radius - specs.center_of_mass_height + specs.suspension_rest_length - sag,
			axle_z if is_front else -axle_z)
	position = _hard_point
	use_as_steering = is_front
	use_as_traction = not is_front
	wheel_radius = specs.wheel_radius
	wheel_rest_length = specs.suspension_rest_length
	_ray_scale = (wheel_rest_length + wheel_radius) / (wheel_rest_length + 2.0 * wheel_radius)
	suspension_travel = specs.suspension_travel * _ray_scale
	suspension_stiffness = _stiffness / _ray_scale
	suspension_max_force = specs.mass * 40.0
	damping_compression = specs.compression_damping * sqrt(_stiffness)
	damping_relaxation = specs.rebound_damping * sqrt(_stiffness)
	wheel_roll_influence = specs.front_softness if is_front else specs.rear_softness
	_tire_grip = specs.front_grip if is_front else specs.rear_grip
	grip = _tire_grip
	wheel_friction_slip = grip
	var tire_mesh: CylinderMesh = ($Tire as MeshInstance3D).mesh
	tire_mesh.top_radius = specs.wheel_radius
	tire_mesh.bottom_radius = specs.wheel_radius


## Lit le revêtement touché par cette roue.
func update_surface() -> void:
	var ground: SurfaceBody = get_contact_body() as SurfaceBody
	surface = ground.surface if ground else null
	grip = _tire_grip * (surface.grip if surface else 1.0)


## Résistance au roulement (N), plus forte hors piste.
func rolling_force() -> float:
	var factor: float = surface.rolling_resistance if surface else 1.0
	return load_force * _specs.rolling_resistance * factor


## Recalcule la charge comme le fait le moteur, qui ne l'expose pas.
func update_load(car: RigidBody3D) -> void:
	if not is_in_contact():
		load_force = 0.0
		_compression = 0.0
		return
	var xform: Transform3D = car.global_transform
	var contact: Vector3 = get_contact_point()
	var length: float = (xform * _hard_point - contact).dot(xform.basis.y) - wheel_radius
	_compression = clampf(wheel_rest_length - length, 0.0, _specs.suspension_travel)
	var velocity: Vector3 = car.linear_velocity \
			+ car.angular_velocity.cross(contact - xform.origin)
	var rebound_speed: float = velocity.dot(get_contact_normal())
	var damping: float = damping_compression if rebound_speed < 0.0 else damping_relaxation
	var acceleration: float = _stiffness * _compression - damping * rebound_speed
	load_force = clampf(acceleration * car.mass, 0.0, suspension_max_force)


## Applique moteur (signé) et frein (positif), en N.
## `aid_limit` est la part d'adhérence autorisée par l'ABS ou l'antipatinage (INF = sans aide).
## `max_brake` évite que le frein n'inverse la vitesse à l'arrêt.
func apply_forces(
		drive: float, brake_force: float, aid_limit: float, max_brake: float, delta: float
) -> void:
	var available: float = grip * load_force
	var braking: bool = brake_force >= absf(drive)
	var demand: float = brake_force - absf(drive) if braking else absf(drive) - brake_force
	# Sans aide, ne pas multiplier : roue en l'air, 0 × INF donnerait NaN.
	if is_finite(aid_limit):
		demand = minf(demand, available * aid_limit)
	grip_demand = demand / available if available > 1.0 else 0.0

	var force: float = demand
	if grip_demand > 1.0:
		force = available * _specs.slide_grip
		wheel_friction_slip = grip * _specs.slide_side_grip
	else:
		var side_share: float = sqrt(1.0 - LONGITUDINAL_CORRECTION * grip_demand * grip_demand)
		wheel_friction_slip = grip * maxf(side_share, _specs.slide_side_grip)

	if braking:
		force = minf(force, max_brake)
		engine_force = 0.0
		brake = force * delta
		applied_force = -force
	else:
		brake = 0.0
		engine_force = force * signf(drive)
		applied_force = engine_force
