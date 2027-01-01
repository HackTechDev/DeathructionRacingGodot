class_name ClipRecorder
extends CanvasLayer
## Filme la partie : une touche commence, la même arrête. La vidéo, son compris, va dans le
## dossier Vidéos. Quitter la partie termine aussi l'enregistrement.

const FPS: int = 25
## Hauteur maximale de la vidéo (pixels).
const MAX_HEIGHT: int = 720
## Images en attente au-delà desquelles on en saute, sur une machine lente.
const MAX_BACKLOG: int = 6
## Limites d'une séquence : durée (s) et taille du fichier (octets).
const MAX_DURATION: float = 600.0
const MAX_LENGTH: int = 1_800_000_000
## Retard du son comblé par du silence (s) : le jeu était figé.
const SOUND_GAP: float = 0.3
const SOUND_BUFFER: float = 1.0
const MESSAGE_TIME: float = 6.0
const FOLDER: String = "Deathruction Racing"

var is_recording: bool = false
## Dernière vidéo écrite.
var last_path: String = ""

var _encoder: ClipEncoder
var _capture: AudioEffectCapture
var _size: Vector2i
var _start: int = 0
var _frames: int = 0
var _samples: int = 0
## Images demandées à la carte graphique et pas encore reçues.
var _awaited: int = 0
var _label: Label = Label.new()
var _message_timer: float = 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_label)
	_label.add_theme_font_size_override(&"font_size", 16)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 10)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	RenderingServer.frame_post_draw.connect(_grab)


func _exit_tree() -> void:
	RenderingServer.frame_post_draw.disconnect(_grab)
	stop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("record_clip"):
		if is_recording:
			stop()
		else:
			start()
		get_viewport().set_input_as_handled()


func start() -> void:
	# Ni fil d'exécution ni dossier dans un navigateur.
	if OS.has_feature("web"):
		_say("Enregistrement vidéo indisponible dans le navigateur")
		return
	var view: Vector2i = get_tree().root.get_texture().get_size()
	var share: float = minf(float(MAX_HEIGHT) / view.y, 1.0)
	# Le JPEG préfère des côtés pairs.
	_size = Vector2i(roundi(view.x * share * 0.5) * 2, roundi(view.y * share * 0.5) * 2)
	last_path = _new_path()
	var writer: AviWriter = AviWriter.new()
	if not writer.open(last_path, _size, FPS, roundi(AudioServer.get_mix_rate())):
		_say("Vidéo non enregistrée : %s" % error_string(FileAccess.get_open_error()))
		return
	_encoder = ClipEncoder.new()
	_encoder.start(writer, _size)
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = SOUND_BUFFER
	AudioServer.add_bus_effect(0, _capture)
	_start = Time.get_ticks_usec()
	_frames = 0
	_samples = 0
	_awaited = 0
	is_recording = true


func stop() -> void:
	if not is_recording:
		return
	is_recording = false
	for i: int in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i) == _capture:
			AudioServer.remove_bus_effect(0, i)
	var error: Error = _encoder.finish()
	_encoder = null
	_say("Vidéo enregistrée :\n%s" % last_path if error == OK
			else "Vidéo incomplète : %s" % error_string(error))


func _process(delta: float) -> void:
	if is_recording:
		var elapsed: int = floori(_elapsed())
		_label.text = "● %d:%02d" % [floori(elapsed / 60.0), elapsed % 60]
		_label.modulate = Color(1.0, 0.3, 0.25)
		_label.show()
		if elapsed >= MAX_DURATION or _encoder.length() > MAX_LENGTH:
			stop()
		return
	_message_timer -= delta
	_label.visible = _message_timer > 0.0


## Une image du jeu vient d'être dessinée : elle est gardée si la vidéo en attend une.
func _grab() -> void:
	if not is_recording:
		return
	var elapsed: float = _elapsed()
	var due: int = floori(elapsed * FPS) + 1 - _frames
	if due < 1 or _encoder.backlog() + _awaited > MAX_BACKLOG:
		return
	var step: ClipEncoder.Step = ClipEncoder.Step.new()
	# Le jeu va parfois moins vite que la vidéo : l'image reste alors plus longtemps.
	step.repeats = due
	step.sound = _capture.get_buffer(_capture.get_frames_available())
	var rate: float = AudioServer.get_mix_rate()
	var missing: int = floori(elapsed * rate) - _samples - step.sound.size()
	if missing > SOUND_GAP * rate:
		step.silence = missing
	_samples += step.sound.size() + step.silence
	_frames += due
	_read_screen(step)


## Demande l'image à la carte graphique sans l'attendre : elle arrive quelques images plus tard.
func _read_screen(step: ClipEncoder.Step) -> void:
	var texture: ViewportTexture = get_tree().root.get_texture()
	var device: Object = _rendering_device()
	if device:
		var source: RID = RenderingServer.texture_get_rd_texture(texture.get_rid())
		var rgba8: int = ClassDB.class_get_integer_constant(
				&"RenderingDevice", &"DATA_FORMAT_R8G8B8A8_UNORM")
		if device.call(&"texture_get_format", source).format == rgba8:
			var error: Error = device.call(&"texture_get_data_async",
					source, 0, _on_screen_read.bind(step, _encoder, texture.get_size()))
			if error == OK:
				_awaited += 1
				return
	step.image = texture.get_image()
	_encoder.push(step)


## Nul sans Vulkan. La version web de Godot 4.8 ignore jusqu'au nom de `RenderingDevice` :
## l'écrire ici empêcherait tout le jeu de s'y compiler.
func _rendering_device() -> Object:
	var server: Object = Engine.get_singleton(&"RenderingServer")
	return server.call(&"get_rendering_device") if server.has_method(&"get_rendering_device") else null


func _on_screen_read(data: PackedByteArray, step: ClipEncoder.Step, encoder: ClipEncoder, size: Vector2i) -> void:
	# Arrivée après la fin, ou pendant la séquence suivante : sans objet.
	if encoder != _encoder:
		return
	_awaited -= 1
	step.image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
	encoder.push(step)


func _elapsed() -> float:
	return (Time.get_ticks_usec() - _start) / 1000000.0


func _say(text: String) -> void:
	_label.text = text
	_label.modulate = Color.WHITE
	_message_timer = MESSAGE_TIME


## Dans le dossier Vidéos, sinon dans les données du jeu.
func _new_path() -> String:
	var folder: String = OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
	folder = folder.path_join(FOLDER) if folder else ""
	if not folder or DirAccess.make_dir_recursive_absolute(folder) != OK:
		folder = ProjectSettings.globalize_path("user://videos")
		DirAccess.make_dir_recursive_absolute(folder)
	var stamp: String = Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	return folder.path_join("video_%s_%03d.avi" % [stamp, Time.get_ticks_msec() % 1000])
