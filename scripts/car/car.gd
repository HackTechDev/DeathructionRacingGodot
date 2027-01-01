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
## Une voiture hors d'usage est réparée.
signal recovered
## Choc : changement brutal de vitesse, dans le repère de la voiture (m/s).
signal impacted(velocity_change: Vector3)
## Frottement contre un obstacle : distance (m) et côté, dans le repère de la voiture.
signal scraped(distance: float, direction: Vector3)

## Une autre voiture lui tire dessus. `amount` : dégâts à venir.
signal shot(attacker: Car, amount: float)

## Une autre voiture la bouscule à distance : onde de choc, mine ou harpon. Les dégâts qui
## suivent lui sont dus.
signal shoved(attacker: Car)

## Groupe de toutes les voitures.
const GROUP: StringName = &"cars"
## Retenue d'une voiture abîmée : par m/s de trop (1/s), et la plus forte (m/s²).
const DAMAGE_HOLD: Vector2 = Vector2(0.5, 5.0)
const GRAVITY: float = 9.8
const WINDOW: Material = preload("res://resources/materials/window.tres")
## Vitesse sous laquelle l'aide au virage ne sert à rien (m/s).
const TURN_ASSIST_MIN_SPEED: float = 3.0
## Vitesses entre lesquelles la rotation visée passe de sa marge basse à la haute (m/s).
const TURN_ASSIST_MARGIN_SPEEDS: Vector2 = Vector2(14.0, 28.0)
## Une fois le virage pris, la marge se réduit entre ces angles de glisse (rad) : sinon la
## glisse grandirait jusqu'à couper l'aide.
const TURN_ASSIST_SETTLING: Vector2 = Vector2(0.05, 0.18)
## Angles de glisse entre lesquels l'aide au virage s'efface (rad).
const TURN_ASSIST_SLIP: Vector2 = Vector2(0.14, 0.35)
## Vitesse sous laquelle l'aide au freinage s'efface, pour ne pas trembler à l'arrêt (m/s).
const BRAKE_ASSIST_FADE_SPEED: float = 2.0
## Les règles d'une partie ne multiplient pas les dégâts des balles au-delà de ceci.
const MAX_BULLET_INTENSITY: float = 1.5
## Braquer à l'opposé d'un mur qu'on longe en écarte le nez : sans cette aide, l'arrière bute
## dessus et la voiture reste collée. Poussée (m/s²), appliquée en avant du centre de gravité
## (part de l'empattement), et temps où elle dure après le contact (s).
const WALL_ESCAPE: float = 5.0
const WALL_ESCAPE_LEVER: float = 0.25
const WALL_ESCAPE_TIME: float = 1.5
## Part de l'adhérence perdue hors de la route que les pneus retrouvent alors, et temps où elle
## repart (s).
const WALL_ESCAPE_BITE: float = 0.8
const WALL_ESCAPE_FADE: float = 0.5
## L'aide continue tant que le mur est à cette distance du flanc (m) : une voiture lourde
## s'en écarte moins vite, et y reviendrait.
const WALL_ESCAPE_REACH: float = 1.5
const WALL_LAYER: int = 1
const WALL_ESCAPE_MIN_SPEED: float = 4.0
## Au-delà de cet angle avec le mur, la voiture en sort toute seule (rad).
const WALL_ESCAPE_ANGLE: float = 0.4
## Au-delà de ce changement en un tick, ce n'est plus la conduite (m/s).
const IMPACT_THRESHOLD: float = 1.0
## Vitesse de glissement à partir de laquelle la tôle s'use (m/s).
const SCRAPE_SPEED: float = 2.0
## Une bande de turbo ne pousse plus au-delà (m/s).
const MAX_PUSHED_SPEED: float = 52.0
## Les frottements sont regroupés sur cette durée (s).
const SCRAPE_INTERVAL: float = 0.25

@export var specs: CarSpecs
@export var body_color: Color = Color(0.8, 0.1, 0.1)

## Bandes, numéro et jantes. À donner avant l'entrée dans la scène.
var livery: CarLivery = CarLivery.new()
var driver_name: String = ""
var controller: CarController
## Voiture immobilisée aux freins, commandes ignorées (grille de départ).
var is_held: bool = false
## Gomme des pneus montés.
var compound: PitOrder.Compound = PitOrder.Compound.MEDIUM
var is_retired: bool = false
var drivetrain: Drivetrain
var abs_enabled: bool = true
var traction_control_enabled: bool = true
## Vitesse le long de l'axe de la voiture (m/s), négative en marche arrière.
var forward_speed: float = 0.0
## Aspiration reçue, de 0 à 1. Fournie par la course.
var slipstream: float = 0.0

var wheels: Array[CarWheel] = []

## Dernier point touché, dans le repère de la voiture.
var contact_point: Vector3 = Vector3.ZERO
## Vrai si la carrosserie touche un mur ou un obstacle fixe.
var touches_wall: bool = false
## Direction qui s'écarte du mur longé, et temps d'aide restant (s).
var _wall_normal: Vector3 = Vector3.ZERO
var _wall_timer: float = 0.0

## Peinture, noircie quand la voiture est hors d'usage.
var paint_color: Color:
	get:
		return _paint_material.albedo_color
	set(value):
		_paint_material.albedo_color = value

var _scrape_distance: float = 0.0
var _scrape_timer: float = 0.0
var _paint_material: StandardMaterial3D
var _window_material: StandardMaterial3D
var _previous_velocity: Vector3 = Vector3.ZERO
## Temps restant avant que le moteur reparte (s).
var _stall_timer: float = 0.0

@onready var damage: CarDamage = $CarDamage
@onready var wheel_loss: CarWheelLoss = $CarWheelLoss
@onready var wreckage: CarWreckage = $CarWreckage
@onready var crumple: CarCrumple = $CarCrumple
@onready var fire: CarFire = $CarFire
@onready var boost: CarBoost = $CarBoost
@onready var gun: CarGun = $CarGun
@onready var ram: CarRam = $CarRam
@onready var perks: CarPerks = $CarPerks
@onready var gadget: CarGadget = $CarGadget
@onready var batch: CarBatch = $CarBatch
@onready var mud: CarMud = $CarMud
@onready var _decals: CarDecals = $CarDecals


## VehicleBody3D mémorise la position des roues quand elles entrent dans l'arbre,
## juste après cet appel : il faut donc les régler ici, et non dans _ready().
func _enter_tree() -> void:
	_install_body()
	wheels = [$WheelFrontLeft, $WheelFrontRight, $WheelRearLeft, $WheelRearRight]
	for wheel: CarWheel in wheels:
		wheel.setup(specs)


func _ready() -> void:
	add_to_group(GROUP)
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
	drivetrain.is_manual = controller != null and controller.is_manual
	if drivetrain.is_manual and controller.shift != 0:
		drivetrain.shift(controller.shift)
	_stall_timer = maxf(_stall_timer - delta, 0.0)
	drivetrain.power_factor = damage.engine_factor(forward_speed) if _stall_timer <= 0.0 else 0.0
	drivetrain.update(throttle, brake_input, forward_speed, _driven_spin(), delta)
	_update_steering(controller.steering if controller else 0.0, delta)
	_update_wheels(controller.handbrake if controller else 0.0, delta)
	_apply_turn_assist(controller.handbrake if controller else 0.0)
	_apply_brake_assist()
	_apply_wall_escape(controller.steering if controller else 0.0, delta)
	_apply_aerodynamics()
	_apply_surface_push()


## Relève les contacts de la carrosserie, juste avant _physics_process().
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	touches_wall = false
	var slide: float = 0.0
	var point: Vector3 = Vector3.ZERO
	var count: int = 0
	for i: int in state.get_contact_count():
		var normal: Vector3 = state.get_contact_local_normal(i)
		# Le sol, sous une voiture retournée, n'est pas un obstacle.
		if absf(normal.y) > 0.7:
			continue
		var velocity: Vector3 = state.get_contact_local_velocity_at_position(i) \
				- state.get_contact_collider_velocity_at_position(i)
		slide = maxf(slide, velocity.slide(normal).length())
		point += to_local(state.get_contact_local_position(i))
		if state.get_contact_collider_object(i) is StaticBody3D:
			touches_wall = true
			_note_wall(normal, state.get_contact_local_position(i))
		count += 1
	if count > 0:
		contact_point = point / count
		if slide > SCRAPE_SPEED:
			_scrape_distance += slide * state.step
	_scrape_timer -= state.step
	if _scrape_timer <= 0.0:
		_scrape_timer = SCRAPE_INTERVAL
		if _scrape_distance > 0.0:
			scraped.emit(_scrape_distance, _side_of(contact_point))
			_scrape_distance = 0.0


## Retient un mur longé ; un choc de face n'en est pas un.
func _note_wall(normal: Vector3, place: Vector3) -> void:
	var away: Vector3 = normal if normal.dot(global_position - place) > 0.0 else -normal
	if absf(away.dot(global_basis.x)) > 0.7:
		_wall_normal = away
		_wall_timer = WALL_ESCAPE_TIME


## Suit le mur qu'on vient de quitter, tant qu'il reste tout près.
func _watch_wall() -> void:
	var reach: float = ($BodyShape.shape as BoxShape3D).size.x * 0.5 + WALL_ESCAPE_REACH
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			global_position, global_position - _wall_normal * reach, WALL_LAYER)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider is StaticBody3D:
		_note_wall(hit.normal, hit.position)


func _apply_wall_escape(steer_input: float, delta: float) -> void:
	_wall_timer = maxf(_wall_timer - delta, 0.0)
	for wheel: CarWheel in wheels:
		wheel.bite = 0.0
	var effort: float = steer_input * signf(_wall_normal.dot(global_basis.x))
	if _wall_timer <= 0.0 or effort <= 0.0 or forward_speed < WALL_ESCAPE_MIN_SPEED:
		return
	if not wheels.any(func(wheel: CarWheel) -> bool: return wheel.is_in_contact()):
		return
	_watch_wall()
	var angle: float = asin(clampf(global_basis.z.dot(_wall_normal), -1.0, 1.0))
	var share: float = effort * clampf(1.0 - angle / WALL_ESCAPE_ANGLE, 0.0, 1.0)
	# Dans l'herbe d'un virage rapide, la poussée seule laisserait la voiture revenir au mur.
	for wheel: CarWheel in wheels:
		wheel.bite = WALL_ESCAPE_BITE * effort * minf(_wall_timer / WALL_ESCAPE_FADE, 1.0)
	apply_force(_wall_normal * mass * WALL_ESCAPE * share,
			global_basis.z * specs.wheelbase * WALL_ESCAPE_LEVER)


## Face de la voiture la plus proche d'un point : avant, arrière, gauche ou droite.
func _side_of(point: Vector3) -> Vector3:
	var half_width: float = specs.track_width * 0.5
	var half_length: float = specs.wheelbase * 0.8
	if absf(point.x) / half_width > absf(point.z) / half_length:
		return Vector3(signf(point.x), 0.0, 0.0)
	return Vector3(0.0, 0.0, signf(point.z))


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
	_stall_timer = 0.0
	_wall_timer = 0.0
	drivetrain.reset()
	for wheel: CarWheel in wheels:
		wheel.reset()
	reset_physics_interpolation()
	teleported.emit()


## Change la vitesse (m/s) sans que cela passe pour un choc, qui abîmerait la voiture.
func thrust(change: Vector3) -> void:
	linear_velocity += change
	_previous_velocity += change


## Coupe le moteur pendant ce temps (s).
func stall(duration: float) -> void:
	_stall_timer = maxf(_stall_timer, duration)


## Usure du pneu le plus abîmé, de 0 à 1.
func tire_wear() -> float:
	var worst: float = 0.0
	for wheel: CarWheel in wheels:
		worst = maxf(worst, wheel.wear)
	return worst


## Part d'adhérence que la météo laisse à ses pneus.
func weather_grip() -> float:
	return CarWheel.weather_grip(compound)


func set_tire_wear_rate(rate: float) -> void:
	for wheel: CarWheel in wheels:
		wheel.wear_rate = rate


func renew_tires(new_compound: PitOrder.Compound = PitOrder.Compound.MEDIUM) -> void:
	compound = new_compound
	for wheel: CarWheel in wheels:
		wheel.wear = 0.0
		wheel.compound = compound
	wheel_loss.restore()


## Encaisse une balle. `place` : dans le repère du monde.
func take_bullet(attacker: Car, place: Vector3, bullet_damage: float) -> void:
	contact_point = to_local(place)
	var amount: float = bullet_damage * minf(damage.intensity, MAX_BULLET_INTENSITY) \
			* specs.fragility / CarDamage.USUAL_FRAGILITY
	shot.emit(attacker, amount)
	damage.receive(amount, _side_of(contact_point))


## Immobilise la voiture pour de bon et noircit sa carrosserie.
func break_down() -> void:
	is_held = true
	paint_color = body_color.darkened(0.8)
	broke_down.emit()


## Répare une voiture hors d'usage.
func recover() -> void:
	is_held = false
	paint_color = body_color
	damage.repair()
	recovered.emit()


## Fumée, feu, turbo et tirs animés même quand le jeu est en pause, pour les ralentis.
func set_effects_always_active(active: bool) -> void:
	wreckage.set_always_active(active)
	fire.process_mode = PROCESS_MODE_ALWAYS if active else PROCESS_MODE_INHERIT
	boost.set_always_active(active)
	gun.set_always_active(active)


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
	var rate: float = DrivingStyle.current.steer_rate * (controller.steering_speed if controller else 1.0)
	steering = move_toward(
			steering, steer_input * limit * damage.steering_factor() + pull,
			deg_to_rad(rate) * delta)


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
		return DrivingStyle.current.aids_grip_usage
	var lateral_force: float = mass * absf(forward_speed * angular_velocity.dot(global_basis.y))
	var lateral_usage: float = minf(lateral_force / available, 0.95)
	return DrivingStyle.current.aids_grip_usage * sqrt(1.0 - lateral_usage * lateral_usage)


## Amène la rotation à celle que demandent les roues avant, dans la limite des pneus.
## S'efface au frein à main et en glisse, pour laisser déraper.
func _apply_turn_assist(handbrake: float) -> void:
	if forward_speed < TURN_ASSIST_MIN_SPEED or handbrake > 0.1:
		return
	var grip: float = 0.0
	for wheel: CarWheel in wheels:
		if wheel.is_in_contact():
			grip += wheel.grip * 0.25
	var slip_angle: float = absf(atan2(linear_velocity.dot(global_basis.x), forward_speed))
	var hold: float = 1.0 - smoothstep(TURN_ASSIST_SLIP.x, TURN_ASSIST_SLIP.y, slip_angle)
	var style: DrivingStyle = DrivingStyle.current
	var margin: float = lerpf(style.turn_margins.x, style.turn_margins.y, smoothstep(
			TURN_ASSIST_MARGIN_SPEEDS.x, TURN_ASSIST_MARGIN_SPEEDS.y, forward_speed))
	margin = lerpf(margin, style.settled_margin, smoothstep(
			TURN_ASSIST_SETTLING.x, TURN_ASSIST_SETTLING.y, slip_angle))
	var most: float = margin * grip * GRAVITY / forward_speed
	var wanted: float = clampf(
			forward_speed * tan(steering) / specs.wheelbase, -most, most)
	var gap: float = wanted - angular_velocity.dot(global_basis.y)
	# Pas plus que ce que les pneus d'un essieu pourraient fournir.
	var strongest: float = grip * mass * GRAVITY * specs.wheelbase * 0.25
	apply_torque(global_basis.y * hold * clampf(
			gap * specs.inertia.y * style.turn_assist, -strongest, strongest))


## Freinage arcade : ralentit la voiture au-delà de ce que tiennent les pneus.
func _apply_brake_assist() -> void:
	var strength: float = DrivingStyle.current.brake_assist * drivetrain.brake_pedal
	var speed: float = linear_velocity.length()
	if strength <= 0.0 or speed < 0.1:
		return
	var grounded: float = 0.0
	for wheel: CarWheel in wheels:
		if wheel.is_in_contact():
			grounded += 0.25
	var fade: float = minf(speed / BRAKE_ASSIST_FADE_SPEED, 1.0)
	apply_central_force(-linear_velocity / speed * mass * strength * grounded * fade)


func _apply_aerodynamics() -> void:
	var speed: float = linear_velocity.length()
	var drag: float = specs.drag_coefficient * (1.0 - specs.slipstream_effect * slipstream) \
			* damage.drag_factor()
	apply_central_force(-linear_velocity * speed * drag)
	var excess: float = speed - damage.speed_limit()
	if excess > 0.0:
		apply_central_force(-linear_velocity.normalized() * mass
				* minf(excess * DAMAGE_HOLD.x, DAMAGE_HOLD.y))
	var downforce: Vector3 = -global_basis.y \
			* specs.downforce_coefficient * damage.downforce_factor() \
			* forward_speed * forward_speed
	var front_z: float = specs.wheelbase * (1.0 - specs.front_weight_ratio)
	var rear_z: float = -specs.wheelbase * specs.front_weight_ratio
	apply_force(downforce * specs.front_downforce_ratio, global_basis.z * front_z)
	apply_force(downforce * (1.0 - specs.front_downforce_ratio), global_basis.z * rear_z)


## Bandes de turbo : le revêtement pousse la voiture, dans la limite du raisonnable.
func _apply_surface_push() -> void:
	if forward_speed < 1.0 or forward_speed > MAX_PUSHED_SPEED:
		return
	var push: float = 0.0
	for wheel: CarWheel in wheels:
		if wheel.surface:
			push = maxf(push, wheel.surface.push)
	if push > 0.0:
		apply_central_force(global_basis.z * mass * push)


## Remplace la carrosserie de la scène par celle du modèle, avant que ses dégâts la lisent.
func _install_body() -> void:
	var body: CarBody = $Body
	if specs.body_scene and body.scene_file_path != specs.body_scene.resource_path:
		remove_child(body)
		body.free()
		body = specs.body_scene.instantiate()
		body.name = "Body"
		add_child(body)
		move_child(body, 0)
	var is_new: bool = not body.has_meta(CarTrim.DRESSED_META)
	CarTrim.dress(body, specs)
	if is_new:
		CarInterior.dress(body)
		PanelBend.shape_body(body, specs.resource_path)


## Masque les pièces que ce modèle n'a pas.
func hide_missing_parts() -> void:
	for part: String in ["Body/Paint/Wing", "Body/WingPosts"]:
		(get_node(part) as Node3D).visible = specs.has_wing


func _scale_body() -> void:
	var body: CarBody = $Body
	body.scale = specs.body_scale
	body.position.y = body.lift
	hide_missing_parts()
	var cabin: CollisionShape3D = $CabinShape
	cabin.shape = cabin.shape.duplicate()
	(cabin.shape as BoxShape3D).size = body.cabin_size
	cabin.position = body.cabin_center
	var hull: CollisionShape3D = $BodyShape
	hull.shape = hull.shape.duplicate()
	(hull.shape as BoxShape3D).size.z = body.reach.x + body.reach.y
	hull.position.z = (body.reach.x - body.reach.y) * 0.5
	for child: Node in get_children():
		var collision: CollisionShape3D = child as CollisionShape3D
		if collision:
			# Copie : la forme est partagée entre toutes les voitures.
			var box: BoxShape3D = collision.shape.duplicate()
			box.size *= specs.body_scale
			collision.shape = box
			collision.position = collision.position * specs.body_scale + Vector3.UP * body.lift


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
	_park_body()


## La carrosserie, cachée, ne sert que de référence : ses centaines de pièces restent sur
## place, dans le repère de la voiture, au lieu de la suivre à chaque pas de physique.
func _park_body() -> void:
	var body: CarBody = $Body
	var rest: Transform3D = body.transform
	body.top_level = true
	body.transform = rest


## Place dans le monde d'une pièce de la carrosserie.
func pose_of(piece: Node3D) -> Transform3D:
	return global_transform * piece.global_transform


## Repeint la voiture, si elle n'est pas hors d'usage.
func repaint(new_livery: CarLivery) -> void:
	livery = new_livery
	body_color = livery.color
	paint_color = body_color
	livery.apply_finish(_paint_material)
	_window_material.albedo_color = CarLivery.WINDOWS[livery.window]
	_show_livery()


## Peinture et vitres suivent le choix des matériaux, réalistes ou d'origine.
func apply_look() -> void:
	livery.apply_finish(_paint_material)
	for property: StringName in [&"metallic", &"roughness", &"metallic_specular"] as Array[StringName]:
		_window_material.set(property, WINDOW.get(property))


func _show_livery() -> void:
	_decals.position = Vector3.ZERO
	_decals.show_livery(livery, $Body as CarBody, wheels)


func _paint() -> void:
	add_to_group(SurfaceLook.GROUP)
	add_to_group(Clearcoat.GROUP)
	_paint_material = StandardMaterial3D.new()
	_paint_material.albedo_color = body_color
	livery.apply_finish(_paint_material)
	_window_material = WINDOW.duplicate()
	_window_material.albedo_color = CarLivery.WINDOWS[livery.window]
	# Une pièce dont le maillage n'a pas de matériau prend la couleur de la voiture.
	for node: Node in $Body.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		if part.mesh and not part.mesh.surface_get_material(0):
			part.material_override = _paint_material
		elif part.mesh and WINDOW in [part.material_override, part.mesh.surface_get_material(0)]:
			part.material_override = _window_material
	for node: Node in $Body/Paint.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers |= CarDecals.PAINT_LAYER
	batch.refresh()
	batch.flush()
	_show_livery()
