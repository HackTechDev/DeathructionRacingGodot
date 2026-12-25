class_name CarShowcase
extends Node3D
## Présente une voiture dans le menu, la caméra tournant autour.
##
## À la souris, hors des panneaux : la molette zoome, le bouton droit fait tourner la caméra,
## et le gauche arrête ou relance la rotation automatique.

const TURN_SPEED: float = 0.35
const LENGTH_MARGIN: float = 1.08
## Distances de la caméra : au départ, puis de la plus proche à la plus lointaine (m).
const START_DISTANCE: float = 8.87
const DISTANCES: Vector2 = Vector2(3.0, 12.0)
## Distance gardée à chaque cran de molette, et vivacité du zoom (par seconde).
const ZOOM_STEP: float = 0.88
const ZOOM_RATE: float = 10.0
## Hauteur visée, de loin puis de près (m).
const AIM_HEIGHTS: Vector2 = Vector2(0.245, 0.6)
## Angle de la caméra au-dessus de l'horizon : au départ, puis limites (rad).
const START_PITCH: float = 0.2455
const PITCHES: Vector2 = Vector2(0.0, 1.35)
## Rotation à la souris (rad par pixel).
const DRAG_SPEED: float = 0.007

@export var car_scene: PackedScene

var _car: Car
var _is_turning: bool = true
var _is_dragging: bool = false
var _distance: float = START_DISTANCE
var _wanted_distance: float = START_DISTANCE
var _pitch: float = START_PITCH

@onready var _pivot: Node3D = $Pivot
@onready var _camera: Camera3D = $Pivot/Camera
## Décalage de la voiture à l'écran, à côté du menu, à la distance de départ (m).
@onready var _offsets: Vector2 = Vector2(_camera.h_offset, _camera.v_offset)


func _process(delta: float) -> void:
	if _is_turning and not _is_dragging:
		_pivot.rotate_y(TURN_SPEED * delta)
	_distance = lerpf(_distance, _wanted_distance, 1.0 - exp(-ZOOM_RATE * delta))
	_place_camera()


## Suit la souris même au-dessus des panneaux, une fois la rotation commencée.
func _input(event: InputEvent) -> void:
	if not _is_dragging:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion:
		# Le bouton a pu être relâché hors de la fenêtre.
		_is_dragging = motion.button_mask & MOUSE_BUTTON_MASK_RIGHT != 0
	if motion and _is_dragging:
		_pivot.rotate_y(-motion.relative.x * DRAG_SPEED)
		_pitch = clampf(_pitch + motion.relative.y * DRAG_SPEED, PITCHES.x, PITCHES.y)
		get_viewport().set_input_as_handled()
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_RIGHT and not click.pressed:
		_is_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	# Les panneaux laissent passer la molette : elle n'y zoome pas.
	if not click or not click.pressed or get_viewport().gui_get_hovered_control():
		return
	match click.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_zoom(ZOOM_STEP)
		MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / ZOOM_STEP)
		MOUSE_BUTTON_RIGHT:
			_is_dragging = true
		MOUSE_BUTTON_LEFT:
			_is_turning = not _is_turning


func show_sky(preset: SkyPreset) -> void:
	($Environment as Daylight).apply(preset)


func show_car(specs: CarSpecs, livery: CarLivery) -> void:
	if _car:
		_car.queue_free()
	_car = car_scene.instantiate()
	_car.specs = specs
	_car.livery = livery
	_car.body_color = livery.color
	_car.is_held = true
	# Le menu reste silencieux.
	_car.get_node("CarAudio").free()
	add_child(_car)
	_car.place_at(Transform3D.IDENTITY)
	# Recule la caméra pour les voitures longues.
	_pivot.scale = Vector3.ONE * maxf(1.0, specs.body_scale.z * LENGTH_MARGIN)


func repaint(livery: CarLivery) -> void:
	_car.repaint(livery)


func _zoom(factor: float) -> void:
	_wanted_distance = clampf(_wanted_distance * factor, DISTANCES.x, DISTANCES.y)


func _place_camera() -> void:
	var closeness: float = clampf(
			inverse_lerp(START_DISTANCE, DISTANCES.x, _distance), 0.0, 1.0)
	var aim: Vector3 = Vector3.UP * lerpf(AIM_HEIGHTS.x, AIM_HEIGHTS.y, closeness)
	var pose: Basis = Basis(Vector3.RIGHT, -_pitch)
	_camera.transform = Transform3D(pose, aim + pose.z * _distance)
	# La voiture garde sa place à l'écran, de près comme de loin.
	var share: float = _distance / START_DISTANCE
	_camera.h_offset = _offsets.x * share
	_camera.v_offset = _offsets.y * share
