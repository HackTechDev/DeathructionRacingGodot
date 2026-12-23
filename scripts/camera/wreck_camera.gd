class_name WreckCamera
extends Camera3D
## Bref ralenti et plan large quand une voiture est détruite près du joueur.

const SLOW_MOTION: float = 0.3
## Durée réelle de l'effet (s).
const DURATION: float = 1.3
## Répit réel entre deux effets (s).
const COOLDOWN: float = 6.0
const MAX_PLAYER_DISTANCE: float = 30.0
const DISTANCE: float = 9.0
const HEIGHT: float = 3.0
const WALL_MARGIN: float = 0.6

## Faux pour garder la vue du joueur en toutes circonstances.
static var is_wanted: bool = true

var _player: Car
var _subject: Car
var _return_camera: Camera3D
var _last_time: float = -COOLDOWN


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


func _on_wrecked(car: Car) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if not is_wanted or now - _last_time < COOLDOWN \
			or car.global_position.distance_to(_player.global_position) > MAX_PLAYER_DISTANCE:
		return
	_last_time = now
	_subject = car
	_return_camera = get_viewport().get_camera_3d()
	global_position = _choose_place(car)
	look_at(car.global_position)
	make_current()
	Engine.time_scale = SLOW_MOTION
	await get_tree().create_timer(DURATION, false, false, true).timeout
	stop()


## Rend la vue au joueur, tout de suite.
func stop() -> void:
	if not _subject:
		return
	_subject = null
	Engine.time_scale = 1.0
	_return_camera.make_current()


## De côté, là où aucun mur ne cache la voiture.
func _choose_place(car: Car) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var best_distance: float = -1.0
	var from: Vector3 = car.global_position + Vector3.UP
	var travel: Vector3 = car.linear_velocity * 0.3
	travel.y = 0.0
	for i: int in 6:
		var side: Vector3 = car.global_basis.x.rotated(Vector3.UP, TAU * i / 6.0)
		side.y = 0.0
		var wanted: Vector3 = from + travel + side.normalized() * DISTANCE + Vector3.UP * HEIGHT
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				from, wanted, 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		var place: Vector3 = wanted
		if hit:
			place = (hit["position"] as Vector3).move_toward(from, WALL_MARGIN)
		var distance: float = from.distance_to(place)
		if distance > best_distance + 0.5:
			best = place
			best_distance = distance
	return best
