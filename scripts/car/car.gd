class_name Car
extends VehicleBody3D
## Voiture commune au joueur et à l'IA : seul `controller` change.
##
## Repère de VehicleBody3D : avant = +Z, gauche du conducteur = +X.
## `engine_force` > 0 fait avancer, `steering` > 0 fait tourner à gauche.

signal teleported
## La voiture quitte la course.
signal retired
## La voiture est hors d'usage, mais reste sur place.
signal broke_down
## Choc : changement brutal de vitesse, dans le repère de la voiture (m/s).
signal impacted(velocity_change: Vector3)

## Au-delà de ce changement en un tick, ce n'est plus la conduite (m/s).
const IMPACT_THRESHOLD: float = 1.0

@export var specs: CarSpecs
@export var body_color: Color = Color(0.8, 0.1, 0.1)

var driver_name: String = ""
var controller: CarController
## Voiture immobilisée aux freins, commandes ignorées (grille de départ).
var is_held: bool = false
var is_retired: bool = false
var drivetrain: Drivetrain
var abs_enabled: bool = true
var traction_control_enabled: bool = true
## Vitesse le long de l'axe de la voiture (m/s), négative en marche arrière.
var forward_speed: float = 0.0
## Aspiration reçue, de 0 à 1. Fournie par la course.
var slipstream: float = 0.0

var wheels: Array[CarWheel] = []

var _paint_material: StandardMaterial3D
var _previous_velocity: Vector3 = Vector3.ZERO

@onready var damage: CarDamage = $CarDamage


## VehicleBody3D mémorise la position des roues quand elles entrent dans l'arbre,
## juste après cet appel : il faut donc les régler ici, et non dans _ready().
func _enter_tree() -> void:
	wheels = [$WheelFrontLeft, $WheelFrontRight, $WheelRearLeft, $WheelRearRight]
	for wheel: CarWheel in wheels:
		wheel.setup(specs)


func _ready() -> void:
	drivetrain = Drivetrain.new(specs)
	abs_enabled = specs.abs_enabled
	traction_control_enabled = specs.traction_control_enabled
	mass = specs.mass
	inertia = specs.inertia
	_scale_body()
	_align_body_to_center_of_mass()
	_paint()


func _physics_process(delta: float) -> void:
	forward_speed = linear_velocity.dot(global_basis.z)
	_detect_impact()
	if is_held:
		_hold(delta)
		return
	if controller:
		controller.update(self, delta)
	var throttle: float = controller.throttle if controller else 0.0
	var brake_input: float = controller.brake if controller else 0.0
	drivetrain.power_factor = damage.engine_factor()
	drivetrain.update(throttle, brake_input, forward_speed, _driven_spin(), delta)
	_update_steering(controller.steering if controller else 0.0, delta)
	_update_wheels(controller.handbrake if controller else 0.0, delta)
	_apply_aerodynamics()


## Pose la voiture, immobile, sur un point du sol. L'axe +Z du repère donne l'avant.
func place_at(ground: Transform3D) -> void:
	var up: Vector3 = ground.basis.y.normalized()
	global_transform = Transform3D(
			ground.basis.orthonormalized(),
			ground.origin + up * (specs.center_of_mass_height + 0.05))
	linear_velocity = Vector3.ZERO
	_previous_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	steering = 0.0
	drivetrain.reset()
	for wheel: CarWheel in wheels:
		wheel.reset()
	reset_physics_interpolation()
	teleported.emit()


## Immobilise la voiture pour de bon et noircit sa carrosserie.
func break_down() -> void:
	is_held = true
	_paint_material.albedo_color = body_color.darkened(0.8)
	broke_down.emit()


## Retire la voiture de la piste. Son nœud reste, pour le classement.
func retire() -> void:
	is_retired = true
	hide()
	# Désactivée, elle quitte aussi la simulation physique.
	set_deferred("process_mode", PROCESS_MODE_DISABLED)
	retired.emit()


func _detect_impact() -> void:
	var change: Vector3 = global_basis.inverse() * (linear_velocity - _previous_velocity)
	_previous_velocity = linear_velocity
	# Les atterrissages sont l'affaire de la suspension.
	change.y = 0.0
	if change.length() > IMPACT_THRESHOLD:
		impacted.emit(change)


func _hold(delta: float) -> void:
	drivetrain.update(0.0, 0.0, forward_speed, 0.0, delta)
	for wheel: CarWheel in wheels:
		wheel.update_contact(self)
		wheel.apply_torque(0.0, specs.brake_force * specs.wheel_radius, specs.wheel_inertia,
				INF, delta)


func _update_steering(steer_input: float, delta: float) -> void:
	var limit: float = specs.steer_limit(absf(forward_speed))
	# En dérapage, autorise plus d'angle pour contre-braquer.
	if forward_speed > 5.0:
		var slip_angle: float = atan2(linear_velocity.dot(global_basis.x), forward_speed)
		if slip_angle * steer_input > 0.0:
			limit = minf(limit + absf(slip_angle), deg_to_rad(specs.max_steer_angle))
	var pull: float = damage.steering_pull() if absf(forward_speed) > 2.0 else 0.0
	steering = move_toward(
			steering, steer_input * limit * damage.steering_factor() + pull,
			deg_to_rad(specs.steer_rate) * delta)


func _update_wheels(handbrake: float, delta: float) -> void:
	for wheel: CarWheel in wheels:
		wheel.update_contact(self)
	var aid_limit: float = _aid_limit()
	# Lues avant toute mise à jour, pour traiter gauche et droite à égalité.
	var front_gap: float = wheels[1].spin - wheels[0].spin
	var rear_gap: float = wheels[3].spin - wheels[2].spin
	_update_wheel(wheels[0], front_gap, handbrake, aid_limit, delta)
	_update_wheel(wheels[1], -front_gap, handbrake, aid_limit, delta)
	_update_wheel(wheels[2], rear_gap, handbrake, aid_limit, delta)
	_update_wheel(wheels[3], -rear_gap, handbrake, aid_limit, delta)


## `spin_gap` : avance en rotation de l'autre roue de l'essieu (rad/s).
func _update_wheel(
		wheel: CarWheel, spin_gap: float, handbrake: float, aid_limit: float, delta: float
) -> void:
	var brake_ratio: float = specs.front_brake_ratio if wheel.is_front \
			else 1.0 - specs.front_brake_ratio
	var brake_force: float = wheel.rolling_force() \
			+ drivetrain.brake_pedal * specs.brake_force * brake_ratio * 0.5
	var is_aided: bool = abs_enabled
	var drive_share: float = _drive_share(wheel) * 0.5
	var drive: float = 0.0
	var brake_torque: float = brake_force * specs.wheel_radius
	var spin_inertia: float = specs.wheel_inertia
	if drive_share > 0.0:
		drive = drivetrain.drive_torque * drive_share \
				+ drivetrain.differential_torque(spin_gap)
		brake_torque += drivetrain.engine_brake_torque * drive_share
		spin_inertia += drivetrain.driven_inertia * drive_share
		if absf(drive) > brake_torque:
			is_aided = traction_control_enabled
	if handbrake > 0.0 and not wheel.is_front:
		drive = 0.0
		spin_inertia = specs.wheel_inertia
		brake_torque += handbrake * specs.handbrake_force * 0.5 * specs.wheel_radius
		is_aided = false
	wheel.apply_torque(drive, brake_torque, spin_inertia, aid_limit if is_aided else INF, delta)


## Part du couple moteur reçue par l'essieu de cette roue.
func _drive_share(wheel: CarWheel) -> float:
	return specs.front_drive_ratio if wheel.is_front else 1.0 - specs.front_drive_ratio


func _driven_spin() -> float:
	return (wheels[0].spin + wheels[1].spin) * 0.5 * specs.front_drive_ratio \
			+ (wheels[2].spin + wheels[3].spin) * 0.5 * (1.0 - specs.front_drive_ratio)


## Part d'adhérence laissée à l'effort en long : diminue quand la voiture tourne.
func _aid_limit() -> float:
	var available: float = 0.0
	for wheel: CarWheel in wheels:
		available += wheel.grip * wheel.load_force
	if available < 1.0:
		return specs.aids_grip_usage
	var lateral_force: float = mass * absf(forward_speed * angular_velocity.dot(global_basis.y))
	var lateral_usage: float = minf(lateral_force / available, 0.95)
	return specs.aids_grip_usage * sqrt(1.0 - lateral_usage * lateral_usage)


func _apply_aerodynamics() -> void:
	var speed: float = linear_velocity.length()
	var drag: float = specs.drag_coefficient * (1.0 - specs.slipstream_effect * slipstream) \
			* damage.drag_factor()
	apply_central_force(-linear_velocity * speed * drag)
	var downforce: Vector3 = -global_basis.y \
			* specs.downforce_coefficient * damage.downforce_factor() \
			* forward_speed * forward_speed
	var front_z: float = specs.wheelbase * (1.0 - specs.front_weight_ratio)
	var rear_z: float = -specs.wheelbase * specs.front_weight_ratio
	apply_force(downforce * specs.front_downforce_ratio, global_basis.z * front_z)
	apply_force(downforce * (1.0 - specs.front_downforce_ratio), global_basis.z * rear_z)


## Masque les pièces que ce modèle n'a pas.
func hide_missing_parts() -> void:
	for part: String in ["Body/Paint/Wing", "Body/WingPosts"]:
		(get_node(part) as Node3D).visible = specs.has_wing


func _scale_body() -> void:
	($Body as Node3D).scale = specs.body_scale
	hide_missing_parts()
	for child: Node in get_children():
		var collision: CollisionShape3D = child as CollisionShape3D
		if collision:
			# Copie : la forme est partagée entre toutes les voitures.
			var box: BoxShape3D = collision.shape.duplicate()
			box.size *= specs.body_scale
			collision.shape = box
			collision.position *= specs.body_scale


## Dans la scène, la carrosserie est posée au sol et centrée entre les essieux.
## VehicleBody3D attend le centre de gravité à l'origine : on décale la carrosserie.
func _align_body_to_center_of_mass() -> void:
	var offset: Vector3 = Vector3(
			0.0,
			-specs.center_of_mass_height,
			specs.wheelbase * (0.5 - specs.front_weight_ratio))
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	for child: Node in get_children():
		if child is Node3D and child is not CarWheel:
			(child as Node3D).position += offset


func _paint() -> void:
	_paint_material = StandardMaterial3D.new()
	_paint_material.albedo_color = body_color
	_paint_material.metallic = 0.3
	_paint_material.roughness = 0.35
	# Une pièce dont le maillage n'a pas de matériau prend la couleur de la voiture.
	for node: Node in $Body.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		if not part.mesh.surface_get_material(0):
			part.material_override = _paint_material
