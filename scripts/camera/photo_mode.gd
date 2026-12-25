class_name PhotoMode
extends Node
## Caméra libre et capture d'image, pendant que le jeu est arrêté.

signal closed

const MOVE_SPEED: float = 7.0
const FAST_FACTOR: float = 4.0
const MOUSE_SENSITIVITY: float = 0.0022
const STICK_SPEED: float = 1.8
const STICK_DEADZONE: float = 0.15
const MAX_PITCH: float = 1.5
const FOV_RANGE: Vector2 = Vector2(12.0, 95.0)
const FOV_STEP: float = 1.08
## Hauteur minimale, pour ne pas passer sous la piste (m).
const MIN_HEIGHT: float = 0.25
## Distance maximale au point de départ (m).
const MAX_DISTANCE: float = 150.0
const FOLDER: String = "Deathruction Racing"
const HELP: String = "Souris : regarder    Molette : zoom    Accélérer, freiner, tourner : se déplacer\n" \
		+ "Sauter / changer de vue : monter, descendre    Turbo : plus vite\n" \
		+ "Rapport supérieur ou inférieur : filtre    Entrée ou clic : photo    Échap : revenir"
const FILTERS: PackedStringArray = [
	"Aucun", "Néon", "Carte postale", "Noir et blanc", "Sépia", "Cassette vidéo", "Cinéma"]

var _start: Vector3
var _previous_camera: Camera3D
var _hidden_layers: Array[CanvasLayer] = []
var _is_saving: bool = false
var _filter: int = 0

@onready var _camera: Camera3D = $Camera
@onready var _screen: CanvasLayer = $Screen
@onready var _filter_layer: CanvasLayer = $FilterLayer
@onready var _help: Label = %Help
@onready var _flash: ColorRect = %Flash


func _ready() -> void:
	_screen.hide()
	_set_active(false)


func open() -> void:
	_previous_camera = get_viewport().get_camera_3d()
	_camera.global_transform = _previous_camera.global_transform.orthonormalized()
	_camera.fov = _previous_camera.fov
	_start = _camera.global_position
	_hidden_layers.clear()
	for node: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var layer: CanvasLayer = node as CanvasLayer
		if layer != _screen and layer != _filter_layer and layer.visible:
			_hidden_layers.append(layer)
			layer.hide()
	_show_filter()
	_flash.modulate.a = 0.0
	_screen.show()
	_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_active(true)


func close() -> void:
	_set_active(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_screen.hide()
	_filter_layer.hide()
	for layer: CanvasLayer in _hidden_layers:
		layer.show()
	_previous_camera.make_current()
	closed.emit()


func _process(delta: float) -> void:
	var look: Vector2 = Vector2(
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if look.length() > STICK_DEADZONE:
		_turn(look * STICK_SPEED * delta)
	var move: Vector3 = Vector3(
			Input.get_axis(&"steer_left", &"steer_right"),
			Input.get_axis(&"change_view", &"jump"),
			Input.get_axis(&"throttle", &"brake"))
	var speed: float = MOVE_SPEED * (FAST_FACTOR if Input.is_action_pressed(&"boost") else 1.0)
	var place: Vector3 = _camera.global_position \
			+ _camera.global_basis * move.limit_length() * speed * delta
	place = _start + (place - _start).limit_length(MAX_DISTANCE)
	place.y = maxf(place.y, MIN_HEIGHT)
	_camera.global_position = place


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close.call_deferred()
	elif event.is_action_pressed("ui_accept"):
		_take_photo()
	elif event.is_action_pressed("shift_up"):
		_filter = (_filter + 1) % FILTERS.size()
		_show_filter()
	elif event.is_action_pressed("shift_down"):
		_filter = posmod(_filter - 1, FILTERS.size())
		_show_filter()
	elif event is InputEventMouseMotion:
		_turn((event as InputEventMouseMotion).screen_relative * MOUSE_SENSITIVITY)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				_take_photo()
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(1.0 / FOV_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(FOV_STEP)
	# Rien ne passe aux écrans cachés dessous.
	get_viewport().set_input_as_handled()


func _show_filter() -> void:
	_filter_layer.visible = _filter > 0
	(($FilterLayer/Filter as ColorRect).material as ShaderMaterial).set_shader_parameter("filter", _filter)
	_help.text = "%s\nFiltre : %s" % [HELP, FILTERS[_filter]]


func _set_active(is_active: bool) -> void:
	set_process(is_active)
	set_process_unhandled_input(is_active)


func _turn(amount: Vector2) -> void:
	# Au zoom, un même geste tourne moins.
	var share: float = _camera.fov / FOV_RANGE.y
	_camera.rotation = Vector3(
			clampf(_camera.rotation.x - amount.y * share, -MAX_PITCH, MAX_PITCH),
			_camera.rotation.y - amount.x * share, 0.0)


func _zoom(factor: float) -> void:
	_camera.fov = clampf(_camera.fov * factor, FOV_RANGE.x, FOV_RANGE.y)


func _take_photo() -> void:
	if _is_saving:
		return
	_is_saving = true
	_screen.hide()
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_is_saving = false
	# Le mode a pu être fermé pendant l'attente.
	if is_processing():
		_screen.show()
	_help.text = _download(image) if OS.has_feature("web") else _save(image)
	_flash.modulate.a = 0.8
	create_tween().tween_property(_flash, ^"modulate:a", 0.0, 0.35)


func _save(image: Image) -> String:
	var path: String = _new_path()
	var error: Error = image.save_png(path)
	return "Photo enregistrée :\n%s" % path if error == OK \
			else "Photo non enregistrée : %s" % error_string(error)


func _download(image: Image) -> String:
	JavaScriptBridge.download_buffer(image.save_png_to_buffer(), _file_name(), "image/png")
	return "Photo envoyée au navigateur :\nvoir les téléchargements"


func _file_name() -> String:
	var stamp: String = Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	return "photo_%s_%03d.png" % [stamp, Time.get_ticks_msec() % 1000]


## Dans le dossier Images, sinon dans les données du jeu.
func _new_path() -> String:
	var folder: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	folder = folder.path_join(FOLDER) if folder else ""
	if not folder or DirAccess.make_dir_recursive_absolute(folder) != OK:
		folder = ProjectSettings.globalize_path("user://photos")
		DirAccess.make_dir_recursive_absolute(folder)
	return folder.path_join(_file_name())
