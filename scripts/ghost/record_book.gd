class_name RecordBook
extends RefCounted
## Meilleur tour de chaque voiture sur chaque circuit, conservé entre les parties. Chaque
## style de conduite a les siens.

const FOLDER: String = "user://records/"
## À augmenter si le format du fichier change : les anciens records sont alors ignorés.
const VERSION: int = 1


## Renvoie null s'il n'y a pas de record, ou s'il a été établi sur un autre tracé.
static func load_record(track_id: String, signature: int, car_id: String) -> LapRecording:
	var path: String = _path(track_id, car_id)
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		return null
	var data: Dictionary = {}
	# Sans objets : un fichier modifié ne peut pas exécuter de code.
	var content: Variant = file.get_var() if file.get_length() > 8 else null
	if content is Dictionary:
		data = content
	if data.get("version") != VERSION or data.get("signature") != signature \
			or data.get("lap_time") is not float \
			or data.get("samples") is not PackedFloat32Array:
		return null
	var recording: LapRecording = LapRecording.new()
	recording.lap_time = data["lap_time"]
	recording.samples = data["samples"]
	return recording if recording.is_valid() else null


static func save_record(
		track_id: String, signature: int, car_id: String, recording: LapRecording
) -> void:
	var path: String = _path(track_id, car_id)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		push_warning("Record non enregistré : %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var({
		"version": VERSION,
		"signature": signature,
		"lap_time": recording.lap_time,
		"samples": recording.samples,
	})


## Nom court d'un circuit ou d'une voiture, tiré de son fichier. Une voiture réglée par
## le joueur garde le nom de son modèle.
static func id_of(resource: Resource) -> String:
	var specs: CarSpecs = resource as CarSpecs
	if specs and specs.model:
		resource = specs.model
	return resource.resource_path.get_file().get_basename().validate_filename()


static func _path(track_id: String, car_id: String) -> String:
	return "%s%s%s_%s.lap" % [
			FOLDER, DrivingStyle.RECORD_FOLDERS[DrivingStyle.choice], track_id, car_id]
