class_name RadioPlaylist
extends AudioStreamPlayer
## Joue les morceaux d'une radio du joueur, l'un après l'autre. Chacun est lu en arrière-plan :
## ouvrir un long morceau figerait la course.

## La station n'a aucun fichier lisible.
signal failed(station: RadioStation)
## Le son d'un MP4 doit d'abord être extrait.
signal preparing(station: RadioStation)

const MAX_LENGTH: int = 300_000_000

var station: RadioStation

## Un fil à part : la composition des musiques du jeu occupe longtemps les tâches partagées.
var _reader: Thread
var _converter: RadioConverter
## Reçoit le morceau lu : [AudioStreamMP3], ou rien s'il est illisible.
var _loaded: Array[AudioStreamMP3] = []
## Une autre station a été choisie pendant la lecture du fichier.
var _is_stale: bool = false
## Morceaux illisibles de suite.
var _failures: int = 0


func _init(level: float) -> void:
	bus = &"Musique"
	volume_db = level
	# Comme la musique du jeu, la radio continue pendant la pause.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	finished.connect(_play_next)
	set_process(false)


func _exit_tree() -> void:
	if _reader:
		_converter.is_cancelled = true
		_reader.wait_to_finish()
		_reader = null
	stop()


func tune_in(wanted: RadioStation) -> void:
	leave()
	station = wanted
	_failures = 0
	_load()


## Coupe la station, qui reprendra au même endroit.
func leave() -> void:
	if station and playing:
		station.position = get_playback_position()
	stop()
	station = null
	_is_stale = _reader != null
	if _is_stale:
		_converter.is_cancelled = true


func _process(_delta: float) -> void:
	if _reader.is_alive():
		return
	_reader.wait_to_finish()
	_reader = null
	set_process(false)
	var was_stale: bool = _is_stale
	_is_stale = false
	if not station:
		return
	if was_stale:
		_load()
	elif _loaded.is_empty():
		_skip()
	else:
		_failures = 0
		stream = _loaded[0]
		if SoundBank.is_audible:
			play(station.position if station.position < stream.get_length() else 0.0)


func _load() -> void:
	# Un seul fichier à la fois : le choix le plus récent attend la fin du précédent.
	if _reader:
		return
	_loaded = []
	var path: String = station.files[station.track]
	_converter = RadioConverter.new()
	_reader = Thread.new()
	_reader.start(_read.bind(path, _loaded, _converter))
	if RadioConverter.handles(path) and not FileAccess.file_exists(RadioConverter.cached_path(path)):
		preparing.emit(station)
	set_process(true)


func _play_next() -> void:
	if station:
		_advance()
		_load()


func _skip() -> void:
	_failures += 1
	if _failures >= station.files.size():
		var silent: RadioStation = station
		station = null
		failed.emit(silent)
		return
	_advance()
	_load()


func _advance() -> void:
	station.track = (station.track + 1) % station.files.size()
	station.position = 0.0


static func _read(
		path: String, result: Array[AudioStreamMP3], converter: RadioConverter = RadioConverter.new()
) -> void:
	var source: String = converter.convert_file(path) if RadioConverter.handles(path) else path
	var file: FileAccess = FileAccess.open(source, FileAccess.READ) if source else null
	if not file or file.get_length() > MAX_LENGTH or not _is_mp3(file.get_buffer(3)):
		return
	file.seek(0)
	var music: AudioStreamMP3 = AudioStreamMP3.new()
	music.data = file.get_buffer(file.get_length())
	if music.get_length() > 0.0:
		result.append(music)


## Un MP3 commence par ses étiquettes, ou par le motif de sa première trame.
static func _is_mp3(start: PackedByteArray) -> bool:
	return start.size() == 3 and (start.get_string_from_ascii() == "ID3"
			or (start[0] == 0xFF and start[1] & 0xE0 == 0xE0))
