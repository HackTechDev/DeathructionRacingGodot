class_name CarWheel
extends VehicleWheel3D
## Une roue : charge, rotation propre, et effort du pneu selon son glissement.
##
## VehicleBody3D garde la suspension et l'effort latéral, mais sa roue suit toujours le sol.
## On simule donc ici la rotation, et l'effort en long obtenu lui est donné en newtons.
##
## Particularités de VehicleWheel3D (source de Godot 4.7) :
## - l'effort longitudinal ne compte que pour moitié dans la limite d'adhérence ;
## - l'écrasement de la suspension est sous-évalué d'un facteur `_ray_scale`, car le rayon
##   lancé (repos + 2 rayons de roue) est plus long que la longueur prise en compte.

## Compense le facteur 0,5 du moteur : 1 - 0,5².
## Pièces de même couleur que la jante.
const RIM_PARTS: Array[NodePath] = [^"Spoke1", ^"Spoke2", ^"Spoke3", ^"Hub"]
const LONGITUDINAL_CORRECTION: float = 0.75
## Vitesse plancher du calcul de glissement, pour rester stable à l'arrêt (m/s).
const SLIP_SPEED_FLOOR: float = 3.0
## Glissement, en multiples du pic, où le pneu a perdu toute l'adhérence qu'il peut perdre.
const FULL_SLIDE: float = 5.0
const SOLVER_STEPS: int = 14
## Roue arrachée : le moyeu frotte le sol.
const TORN_RADIUS_SHARE: float = 0.4
const TORN_GRIP: float = 0.4
## Adhérence perdue par un pneu complètement usé.
const WORN_GRIP_LOSS: float = 0.3
## Usure par mètre roulé, et par mètre de gomme frottée sur le sol, sous charge normale.
const ROLLING_WEAR: float = 0.00002
const SCRUB_WEAR: float = 0.0006

## Adhérence perdue sous la pluie battante.
const WET_GRIP_LOSS: float = 0.27
## La même avec des pneus pluie, qui s'usent aussi moins vite sur un sol mouillé.
const RAIN_TIRE_GRIP_LOSS: float = 0.05
const RAIN_TIRE_WET_WEAR: float = 0.4

## Pluie, de 0 à 1. La même pour toutes les voitures.
static var wetness: float = 0.0

@export var is_front: bool = false

## Charge verticale (N).
var load_force: float = 0.0
## Revêtement sous la roue, null si inconnu ou en l'air.
var surface: SurfaceType
## Adhérence du pneu sur ce revêtement, avant partage entre long et travers.
var grip: float = 1.0
## Vitesse de rotation (rad/s), positive vers l'avant.
var spin: float = 0.0
## Écart relatif entre la vitesse du pneu et celle du sol : négatif au blocage.
var slip_ratio: float = 0.0
## Effort longitudinal transmis au sol (N), signé.
var applied_force: float = 0.0
## Vitesse à laquelle la gomme frotte sur le sol (m/s), nulle si le pneu adhère.
var slide_speed: float = 0.0

## Arrachée par un choc : le moyeu traîne au sol et n'avance ni ne freine plus.
var is_torn: bool = false

## Usure du pneu, de 0 (neuf) à 1.
var wear: float = 0.0
## Effets de la gomme montée.
var compound_grip: float = 1.0
var compound_wear: float = 1.0
var has_rain_tire: bool = false
## Multiplie l'usure. 0 = pneus inusables.
var wear_rate: float = 0.0

var _specs: CarSpecs
var _tire_grip: float = 1.0
var _hard_point: Vector3
var _stiffness: float = 0.0
## Charge à l'arrêt (N).
var _nominal_load: float = 1.0
var _ray_scale: float = 1.0
## Écrasement réel de la suspension (m).
var _compression: float = 0.0
## Vitesse du sol sous la roue, dans son axe puis en travers (m/s).
var _rolling_speed: float = 0.0
var _side_speed: float = 0.0
var _angle: float = 0.0


## Le moteur réécrit la transformation à chaque image et ne la relit jamais : on corrige
## la hauteur, sous-évaluée, et on remplace la rotation par celle qui est simulée.
func _process(delta: float) -> void:
	position.y += _compression * (1.0 - _ray_scale)
	_angle = fposmod(_angle + spin * delta, TAU)
	basis = Basis(Vector3.UP, steering) * Basis(Vector3.RIGHT, _angle)


## Place et règle la roue, avant son entrée dans l'arbre. L'origine de la voiture est
## son centre de gravité.
func setup(specs: CarSpecs) -> void:
	_specs = specs
	_stiffness = specs.front_stiffness if is_front else specs.rear_stiffness
	var axle_weight: float = specs.front_weight_ratio if is_front \
			else 1.0 - specs.front_weight_ratio
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	_nominal_load = gravity * axle_weight * 0.5 * specs.mass
	var sag: float = gravity * axle_weight * 0.5 / _stiffness
	var axle_z: float = specs.wheelbase * (1.0 - axle_weight)
	_hard_point = Vector3(
			signf(position.x) * specs.track_width * 0.5,
			specs.wheel_radius - specs.center_of_mass_height + specs.suspension_rest_length - sag,
			axle_z if is_front else -axle_z)
	position = _hard_point
	use_as_steering = is_front
	wheel_rest_length = specs.suspension_rest_length
	_set_radius(specs.wheel_radius)
	suspension_max_force = specs.mass * 40.0
	damping_compression = specs.compression_damping * sqrt(_stiffness)
	damping_relaxation = specs.rebound_damping * sqrt(_stiffness)
	wheel_roll_influence = specs.front_softness if is_front else specs.rear_softness
	_tire_grip = specs.front_grip if is_front else specs.rear_grip
	grip = _tire_grip
	wheel_friction_slip = grip
	_merge_rim()
	# Copie : le maillage est partagé entre toutes les voitures.
	var tire: MeshInstance3D = $Tire
	var tire_mesh: CylinderMesh = tire.mesh.duplicate()
	tire.mesh = tire_mesh
	tire_mesh.top_radius = specs.wheel_radius
	tire_mesh.bottom_radius = specs.wheel_radius
	var width: float = specs.tire_width.x if is_front else specs.tire_width.y
	var stretch: Basis = Basis.from_scale(Vector3(width / tire_mesh.height, 1.0, 1.0))
	for part: Node in get_children():
		(part as Node3D).transform.basis = stretch * (part as Node3D).basis


## Réunit la jante, ses branches et le moyeu, pour les dessiner en une fois.
func _merge_rim() -> void:
	if not has_node(RIM_PARTS[0]):
		return
	var rim: MeshInstance3D = $Rim
	var merger: MeshMerger = MeshMerger.new()
	merger.add(rim.mesh, Transform3D.IDENTITY)
	for path: NodePath in RIM_PARTS:
		var part: MeshInstance3D = get_node(path)
		merger.add(part.mesh, rim.transform.affine_inverse() * part.transform)
		part.free()
	var material: Material = rim.mesh.surface_get_material(0)
	rim.mesh = merger.build()
	rim.mesh.surface_set_material(0, material)


## Le rayon peut changer en cours de route : la suspension s'y adapte.
func _set_radius(radius: float) -> void:
	wheel_radius = radius
	_ray_scale = (wheel_rest_length + wheel_radius) / (wheel_rest_length + 2.0 * wheel_radius)
	suspension_travel = _specs.suspension_travel * _ray_scale
	suspension_stiffness = _stiffness / _ray_scale


func tear_off() -> void:
	is_torn = true
	_set_radius(_specs.wheel_radius * TORN_RADIUS_SHARE)
	show_parts(false)
	reset()


func restore() -> void:
	if not is_torn:
		return
	is_torn = false
	_set_radius(_specs.wheel_radius)
	show_parts(true)


func are_parts_visible() -> bool:
	return (get_child(0) as Node3D).visible


## Pose d'un ralenti : distance roulée (m) et braquage (rad).
func pose(rolled: float, steer: float) -> void:
	basis = Basis(Vector3.UP, steer) * Basis(Vector3.RIGHT, rolled / _specs.wheel_radius)


func show_parts(shown: bool) -> void:
	for part: Node in get_children():
		(part as Node3D).visible = shown


func reset() -> void:
	spin = 0.0
	slip_ratio = 0.0
	slide_speed = 0.0


## Lit l'état du contact : revêtement, charge et vitesse du sol.
func update_contact(car: RigidBody3D) -> void:
	var ground: SurfaceBody = get_contact_body() as SurfaceBody
	surface = ground.surface if ground else null
	grip = TORN_GRIP if is_torn else _tire_grip * (surface.grip if surface else 1.0) \
			* (1.0 - WORN_GRIP_LOSS * wear) * compound_grip \
			* weather_grip(has_rain_tire)
	var xform: Transform3D = car.global_transform
	if not is_in_contact():
		load_force = 0.0
		_compression = 0.0
		_rolling_speed = car.linear_velocity.dot(xform.basis.z)
		_side_speed = 0.0
		return
	var contact: Vector3 = get_contact_point()
	var velocity: Vector3 = car.linear_velocity \
			+ car.angular_velocity.cross(contact - xform.origin)
	var forward: Vector3 = xform.basis.z.rotated(xform.basis.y.normalized(), steering)
	_rolling_speed = velocity.dot(forward)
	_side_speed = velocity.dot(xform.basis.y.cross(forward))
	_update_load(xform, contact, velocity.dot(get_contact_normal()), car.mass)


## Part d'adhérence que laisse la météo.
static func weather_grip(on_rain_tires: bool = false) -> float:
	return 1.0 - (RAIN_TIRE_GRIP_LOSS if on_rain_tires else WET_GRIP_LOSS) * wetness


## Résistance au roulement (N), plus forte hors piste.
func rolling_force() -> float:
	var factor: float = surface.rolling_resistance if surface else 1.0
	return load_force * _specs.rolling_resistance * factor


## Applique le couple moteur (signé) et le couple de frein (positif), en N·m.
## `inertia` : roue et part du moteur entraînée avec elle (kg·m²).
## `aid_limit` : part d'adhérence autorisée par l'ABS ou l'antipatinage (INF = sans aide).
func apply_torque(
		drive: float, brake_torque: float, inertia: float, aid_limit: float, delta: float
) -> void:
	if is_torn:
		drive = 0.0
		brake_torque = INF
		aid_limit = INF
	# Sans aide, ne pas multiplier : roue en l'air, 0 × INF donnerait NaN.
	if is_finite(aid_limit):
		var allowed: float = grip * load_force * aid_limit * wheel_radius
		if absf(slip_ratio) > _specs.tire_peak_slip * 1.5:
			allowed *= 0.4
		drive = clampf(drive, -allowed - brake_torque, allowed + brake_torque)
		brake_torque = minf(brake_torque, allowed + absf(drive))
	spin = _solve_spin(drive, brake_torque, inertia / delta)
	applied_force = _tire_force(spin)
	slip_ratio = _slip_at(spin)
	_share_grip()
	_wear_down(delta)
	brake = 0.0
	engine_force = applied_force


## La gomme s'use en roulant, et bien plus en glissant, même légèrement.
func _wear_down(delta: float) -> void:
	if wear_rate <= 0.0 or is_torn or load_force <= 0.0:
		return
	var scrub: float = Vector2(spin * wheel_radius - _rolling_speed, _side_speed).length()
	var load_share: float = load_force / _nominal_load
	var rain_care: float = lerpf(1.0, RAIN_TIRE_WET_WEAR, wetness) if has_rain_tire else 1.0
	wear = minf(wear + (absf(_rolling_speed) * ROLLING_WEAR + scrub * SCRUB_WEAR)
			* load_share * wear_rate * compound_wear * rain_care * delta, 1.0)


## Reproduit la charge calculée par le moteur, qui ne l'expose pas.
func _update_load(xform: Transform3D, contact: Vector3, rebound: float, mass: float) -> void:
	var length: float = (xform * _hard_point - contact).dot(xform.basis.y) - wheel_radius
	_compression = clampf(wheel_rest_length - length, 0.0, _specs.suspension_travel)
	var damping: float = damping_compression if rebound < 0.0 else damping_relaxation
	load_force = clampf(
			(_stiffness * _compression - damping * rebound) * mass, 0.0, suspension_max_force)


## Rotation à la fin du tick, où couples et réaction du sol s'équilibrent. Résolution
## implicite par dichotomie : le pneu est trop raide pour un calcul direct.
func _solve_spin(drive: float, brake_torque: float, inertia_rate: float) -> float:
	if is_inf(brake_torque):
		return 0.0
	var free_spin: float = spin + drive / inertia_rate
	# Couple que le frein doit retenir pour garder la roue bloquée.
	var push: float = inertia_rate * free_spin - wheel_radius * _tire_force(0.0)
	if absf(push) <= brake_torque:
		return 0.0
	var direction: float = signf(push)
	free_spin -= direction * brake_torque / inertia_rate
	var reach: float = wheel_radius * grip * load_force / inertia_rate + 0.01
	var low: float = free_spin - reach
	var high: float = free_spin + reach
	for step: int in SOLVER_STEPS:
		var middle: float = (low + high) * 0.5
		if inertia_rate * (middle - free_spin) + wheel_radius * _tire_force(middle) > 0.0:
			high = middle
		else:
			low = middle
	var result: float = (low + high) * 0.5
	return result if result * direction > 0.0 else 0.0


func _slip_at(wheel_spin: float) -> float:
	return (wheel_spin * wheel_radius - _rolling_speed) \
			/ maxf(absf(_rolling_speed), SLIP_SPEED_FLOOR)


## Effort du pneu : monte jusqu'au pic, puis retombe quand la gomme glisse.
func _tire_force(wheel_spin: float) -> float:
	var slip: float = _slip_at(wheel_spin)
	var amount: float = absf(slip) / _specs.tire_peak_slip
	var share: float = amount * (2.0 - amount) if amount < 1.0 \
			else lerpf(1.0, _specs.slide_grip, _slide_share(amount))
	return signf(slip) * share * grip * load_force


## 0 au pic d'adhérence, 1 en glissement complet.
func _slide_share(amount: float) -> float:
	return clampf((amount - 1.0) / (FULL_SLIDE - 1.0), 0.0, 1.0)


## Laisse à l'effort latéral ce que l'effort en long n'utilise pas, et mesure la glisse.
func _share_grip() -> void:
	if is_torn:
		wheel_friction_slip = grip
		slide_speed = 0.0
		return
	var available: float = grip * load_force
	if available < 1.0:
		slide_speed = 0.0
		return
	var usage: float = minf(absf(applied_force) / available, 1.0)
	var slide: float = _slide_share(absf(slip_ratio) / _specs.tire_peak_slip)
	var side_share: float = sqrt(1.0 - LONGITUDINAL_CORRECTION * usage * usage)
	side_share = maxf(side_share, _specs.slide_side_grip)
	wheel_friction_slip = grip * lerpf(side_share, _specs.slide_side_grip, slide)

	var long_slide: float = 0.0
	if slide > 0.0:
		long_slide = spin * wheel_radius - _rolling_speed
	var side_slide: float = _side_speed if get_skidinfo() < 0.9 else 0.0
	slide_speed = Vector2(long_slide, side_slide).length()
