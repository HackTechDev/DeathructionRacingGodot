class_name GhostFile
extends RefCounted
## Fantômes échangés entre joueurs : un tour enregistré, dans un fichier.

const FOLDER: String = "user://rivals/"
const EXTENSION: String = "lap"
const VERSION: int = 1
const FORMAT: String = "deathruction-ghost"
## Un tour très long n'atteint pas cette taille (octets).
const MAX_SIZE: int = 4_000_000


static func encode(
		recording: LapRecording, track_id: String, signature: int, car_id: String
) -> PackedByteArray:
	return var_to_bytes({
		"format": FORMAT, "version": VERSION, "track": track_id, "signature": signature,
		"car": car_id, "lap_time": recording.lap_time, "samples": recording.samples,
	})


static func file_name(track_id: String, car_id: String) -> String:
	return "fantome_%s_%s.%s" % [track_id, car_id, EXTENSION]


## Contenu vérifié d'un fichier reçu, ou un dictionnaire vide s'il n'est pas correct.
static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 16 or bytes.size() > MAX_SIZE or bytes.decode_u32(0) != TYPE_DICTIONARY:
		return {}
	# Sans objets : un fichier modifié ne peut pas exécuter de code.
	var content: Variant = bytes_to_var(bytes)
	if content is not Dictionary:
		return {}
	var data: Dictionary = content
	if data.get("format") != FORMAT or data.get("version") != VERSION \
			or not _is_name(data.get("track")) or not _is_name(data.get("car")) \
			or data.get("signature") is not int or not _recording_of(data):
		return {}
	return data


## Range un fantôme reçu : il remplace le précédent rival de ce circuit et de cette voiture.
static func store(data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(_path(data["track"], data["car"]), FileAccess.WRITE)
	if file:
		file.store_buffer(var_to_bytes(data))
	else:
		push_warning("Fantôme non enregistré : %s" % error_string(FileAccess.get_open_error()))


## Fantôme reçu pour ce circuit et cette voiture, ou null.
static func load_rival(track_id: String, signature: int, car_id: String) -> LapRecording:
	var path: String = _path(track_id, car_id)
	if not FileAccess.file_exists(path):
		return null
	var data: Dictionary = decode(FileAccess.get_file_as_bytes(path))
	return _recording_of(data) if data.get("signature") == signature else null


static func _recording_of(data: Dictionary) -> LapRecording:
	if data.get("lap_time") is not float or data.get("samples") is not PackedFloat32Array:
		return null
	var recording: LapRecording = LapRecording.new()
	recording.lap_time = data["lap_time"]
	recording.samples = data["samples"]
	return recording if recording.is_valid() else null


## Nom simple, qui ne peut pas désigner un autre dossier.
static func _is_name(value: Variant) -> bool:
	return value is String and not (value as String).is_empty() \
			and (value as String).length() < 80 \
			and (value as String).validate_filename() == value and not (value as String).contains("..")


static func _path(track_id: String, car_id: String) -> String:
	return "%s%s_%s.%s" % [FOLDER, track_id, car_id, EXTENSION]
