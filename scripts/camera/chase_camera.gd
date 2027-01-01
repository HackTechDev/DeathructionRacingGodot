class_name ChaseCamera
extends Camera3D
## Caméra du joueur : poursuite, capot ou habitacle, avec un regard vers l'arrière.
##
## En poursuite, elle ne suit que le cap et la hauteur lissés de la voiture, jamais son
## tangage ni son roulis : la suspension ne la fait pas trembler.

enum View { CHASE, HOOD, COCKPIT }

## Vitrage de la voiture suivie, que la caméra ignore depuis l'habitacle.
const GLASS_LAYER: int = 2
const GLASS_PARTS: PackedStringArray = [
	"Cabin", "Windshield", "RearWindow", "WindowFrontLeft", "WindowFrontRight",
	"WindowRearLeft", "WindowRearRight",
]
const SEATED_PARTS: PackedStringArray = ["Interior/Driver", "Interior/SeatLeft", "Interior/Wheel"]
## Recul par m/s² d'accélération (part de la distance), et ses bornes : la caméra s'éloigne
## quand la voiture accélère, se rapproche quand elle freine.
const SURGE_PER_ACCELERATION: float = 0.012
const SURGE_LIMITS: Vector2 = Vector2(-0.1, 0.15)
const SURGE_RESPONSE: float = 4.0
## Vitesses où le tremblement commence, puis atteint son maximum (m/s).
const SHAKE_SPEEDS: Vector2 = Vector2(30.0, 55.0)
const SHAKE_AMPLITUDE: float = 0.04
## Vitesses où les traits de vitesse apparaissent, puis atteignent leur maximum (m/s).
const SPEED_LINE_SPEEDS: Vector2 = Vector2(25.0, 50.0)

## Vue choisie, conservée d'une partie à l'autre.
static var view: View = View.CHASE

@export var target: Car
@export_range(0.0, 20.0, 0.5, "suffix:m") var look_ahead: float = 6.0
@export_range(0.0, 3.0, 0.1, "suffix:m") var look_height: float = 0.8
@export var cockpit_scene: PackedScene
@export_group("Lissage")
@export var heading_response: float = 6.0
@export var height_response: float = 6.0
@export var zoom_response: float = 3.0
@export_group("Obstacles")
@export_flags_3d_physics var obstacle_mask: int = 1
@export_range(0.1, 1.0, 0.05, "suffix:m") var probe_radius: float = 0.35

var _heading: float = 0.0
var _base_height: float = 0.0
## Part de la distance libre d'obstacle, entre la voiture et la caméra.
var _free_ratio: float = 1.0
## Recul propre au modèle suivi.
var _scale: float = 1.0
var _cockpit: Cockpit
var _is_looking_back: bool = false
var _ratio: float = 1.0
var _probe: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
## Recul dû à l'accélération, lissé (part de la distance).
var _surge: float = 0.0
var _last_speed: float = 0.0
var _speed_lines: SpeedLines = SpeedLines.new()
var _motion: CameraMotion = CameraMotion.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_speed_lines)
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = probe_radius
	_probe.shape = sphere
	_probe.collision_mask = obstacle_mask
	if target:
		follow(target)


## Change de voiture suivie.
func follow(car: Car) -> void:
	if target and target.teleported.is_connected(snap):
		target.teleported.disconnect(snap)
		target.impacted.disconnect(_motion.hit)
	target = car
	target.teleported.connect(snap)
	target.impacted.connect(_motion.hit)
	_scale = (target.get_node("Body") as CarBody).chase_scale
	_install_cockpit()
	snap()


## Prépare la voiture à être vue de l'intérieur.
func _install_cockpit() -> void:
	if _cockpit:
		_cockpit.queue_free()
	var body: CarBody = target.get_node("Body")
	for path: String in GLASS_PARTS + body.see_through_parts:
		(body.get_node(path) as MeshInstance3D).layers = GLASS_LAYER
	# Le pilote et son siège gêneraient la vue, et le volant de la caméra tourne.
	for path: String in SEATED_PARTS:
		for node: Node in body.get_node(path).find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).layers = GLASS_LAYER
	target.batch.refresh()
	_cockpit = cockpit_scene.instantiate()
	target.add_child(_cockpit)
	_cockpit.setup(target)
	_apply_view()


func _apply_view() -> void:
	var is_inside: bool = view == View.COCKPIT and not _is_looking_back
	_cockpit.visible = is_inside
	set_cull_mask_value(GLASS_LAYER, not is_inside)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("change_view"):
		view = wrapi(view + 1, 0, View.size()) as View
		_apply_view()


## Rejoint immédiatement sa position derrière la voiture.
func snap() -> void:
	_heading = _target_heading(target.global_transform)
	_base_height = target.global_position.y
	_ratio = 1.0
	_free_ratio = 1.0
	_surge = 0.0
	_motion.reset()
	_last_speed = target.forward_speed
	fov = DrivingStyle.current.fov_range.x


func _physics_process(delta: float) -> void:
	if not target:
		return
	var acceleration: float = (target.forward_speed - _last_speed) / delta
	_last_speed = target.forward_speed
	var wanted_surge: float = clampf(
			acceleration * SURGE_PER_ACCELERATION, SURGE_LIMITS.x, SURGE_LIMITS.y)
	if not DrivingStyle.current.has_speed_effects:
		wanted_surge = 0.0
	_surge = lerpf(_surge, wanted_surge, _smoothing(SURGE_RESPONSE, delta))
	var pivot: Vector3 = _pivot(target.global_position)
	_probe.transform = Transform3D(Basis.IDENTITY, pivot)
	_probe.motion = _offset()
	_free_ratio = get_world_3d().direct_space_state.cast_motion(_probe)[0]


func _process(delta: float) -> void:
	if not target:
		return
	var xform: Transform3D = target.get_global_transform_interpolated()
	_heading = lerp_angle(_heading, _target_heading(xform), _smoothing(heading_response, delta))
	_motion.follow(target, delta)
	_base_height = lerpf(_base_height, xform.origin.y, _smoothing(height_response, delta))
	# Se rapproche aussitôt devant un obstacle, recule en douceur ensuite.
	_update_look_back()
	_ratio = minf(_free_ratio, lerpf(_ratio, _free_ratio, _smoothing(zoom_response, delta)))

	_update_fov(delta)
	var speed: float = target.linear_velocity.length()
	# Une autre caméra peut avoir pris la vue, comme au ralenti d'une épave.
	var has_lines: bool = view == View.CHASE and is_current() \
			and DrivingStyle.current.has_speed_effects
	_speed_lines.intensity = smoothstep(SPEED_LINE_SPEEDS.x, SPEED_LINE_SPEEDS.y, speed) \
			if has_lines else 0.0
	if view != View.CHASE:
		_follow_from_body(xform)
		return
	var pivot: Vector3 = _pivot(xform.origin)
	var strength: float = CameraMotion.strength()
	var look: float = 0.0 if _is_looking_back else _motion.look * strength
	var look_target: Vector3 = pivot + _direction().rotated(Vector3.UP, look) * look_ahead
	look_target.y = _base_height + look_height
	look_at_from_position(
			pivot + _offset() * _ratio * (1.0 + _surge) + _shake(speed), look_target)
	if strength > 0.0:
		translate_object_local(_motion.shift() * strength * _ratio)
		rotate_object_local(Vector3.BACK, _motion.tilt() * strength)


## Vue fixée à la carrosserie : capot, habitacle ou lunette arrière.
func _follow_from_body(xform: Transform3D) -> void:
	var body: CarBody = target.get_node("Body")
	var eye: Vector3 = body.cockpit_eye if view == View.COCKPIT else body.hood_eye
	if _is_looking_back:
		eye = body.rear_eye
	# La caméra regarde vers -Z, l'avant de la voiture est +Z.
	var facing: Basis = Basis.IDENTITY if _is_looking_back else Basis(Vector3.UP, PI)
	global_transform = xform.orthonormalized() \
			* Transform3D(facing, body.transform * eye)


func _update_look_back() -> void:
	var wanted: bool = Input.is_action_pressed("look_back")
	if wanted != _is_looking_back:
		_is_looking_back = wanted
		_apply_view()


func _update_fov(delta: float) -> void:
	var style: DrivingStyle = DrivingStyle.current
	var speed_ratio: float = clampf(
			target.linear_velocity.length() / style.max_fov_speed, 0.0, 1.0)
	fov = lerpf(fov, lerpf(style.fov_range.x, style.fov_range.y, speed_ratio), _smoothing(zoom_response, delta))


## Léger tremblement à haute vitesse : des sinus de fréquences sans rapport, pour qu'il ne
## paraisse pas régulier.
func _shake(speed: float) -> Vector3:
	var amount: float = SHAKE_AMPLITUDE * smoothstep(SHAKE_SPEEDS.x, SHAKE_SPEEDS.y, speed)
	if amount <= 0.0 or not DrivingStyle.current.has_speed_effects:
		return Vector3.ZERO
	var time: float = Time.get_ticks_msec() * 0.001
	return Vector3(
			sin(time * 31.0) + sin(time * 47.3) * 0.5,
			sin(time * 37.7) + sin(time * 53.1) * 0.5,
			0.0) * amount


func _pivot(car_position: Vector3) -> Vector3:
	return Vector3(car_position.x, _base_height + 1.0, car_position.z)


func _offset() -> Vector3:
	var style: DrivingStyle = DrivingStyle.current
	var retreat: float = 1.0 + _motion.retreat() * CameraMotion.strength()
	return (-_direction() * style.camera_distance * retreat
			+ Vector3.UP * (style.camera_height - 1.0)) * _scale


func _direction() -> Vector3:
	var heading: float = _heading + (PI if _is_looking_back
			else _motion.slide * CameraMotion.strength())
	return Vector3(sin(heading), 0.0, cos(heading))


func _target_heading(xform: Transform3D) -> float:
	var forward: Vector3 = xform.basis.z
	# Voiture à la verticale : son cap n'a plus de sens, on garde le précédent.
	if Vector2(forward.x, forward.z).length() < 0.2:
		return _heading
	return atan2(forward.x, forward.z)


func _smoothing(response: float, delta: float) -> float:
	return 1.0 - exp(-response * delta)
