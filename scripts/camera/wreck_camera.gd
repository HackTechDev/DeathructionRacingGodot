class_name WreckCamera
extends Camera3D
## Bref ralenti et plan large quand une voiture est détruite près du joueur.

const SLOW_MOTION: float = 0.3
## Durée réelle de l'effet (s).
const DURATION: float = 1.3
## La même pour une voiture écrasée contre un mur, plus brève et plus lente.
const SLAM_DURATION: float = 0.9
const SLAM_SLOW_MOTION: float = 0.2
## Répit réel entre deux effets (s).
const COOLDOWN: float = 6.0
const MAX_PLAYER_DISTANCE: float = 30.0
const DISTANCE: float = 9.0
const HEIGHT: float = 3.0

## Faux pour garder la vue du joueur en toutes circonstances.
static var is_wanted: bool = true

var _player: Car
var _subject: Car
var _return_camera: Camera3D
var _last_time: float = -COOLDOWN
## Seul le dernier effet lancé rend la vue.
var _shot: int = 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func follow(player: Car) -> void:
	_player = player


## Surveille une voiture.
func watch(car: Car) -> void:
	car.damage.wrecked.connect(_on_wrecked.bind(car))


func _process(_delta: float) -> void:
	if _subject:
		look_at(_subject.get_global_transform_interpolated().origin)


## Voiture que le joueur vient d'envoyer contre un mur.
func show_slam(car: Car) -> void:
	_show(car, SLAM_SLOW_MOTION, SLAM_DURATION)


func _on_wrecked(car: Car) -> void:
	_show(car, SLOW_MOTION, DURATION)


func _show(car: Car, slow_motion: float, duration: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if not is_wanted or now - _last_time < COOLDOWN \
			or car.global_position.distance_to(_player.global_position) > MAX_PLAYER_DISTANCE:
		return
	_last_time = now
	_subject = car
	_return_camera = get_viewport().get_camera_3d()
	var travel: Vector3 = car.linear_velocity * 0.3
	travel.y = 0.0
	global_position = CameraSpot.find(get_world_3d().direct_space_state,
			car.global_position + Vector3.UP + travel, car.global_basis.x, DISTANCE, HEIGHT)
	look_at(car.global_position)
	make_current()
	Engine.time_scale = slow_motion
	_shot += 1
	var shot: int = _shot
	await get_tree().create_timer(duration, false, false, true).timeout
	if shot == _shot:
		stop()


## Rend la vue au joueur, tout de suite.
func stop() -> void:
	if not _subject:
		return
	_subject = null
	Engine.time_scale = 1.0
	_return_camera.make_current()
