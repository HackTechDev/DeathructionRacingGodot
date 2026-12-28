class_name PlayerFolder
extends RefCounted
## Dossiers où le joueur range ses radios et ses affiches. Leur contenu vient de l'extérieur : il est limité, et ne fait lire que des fichiers de ces dossiers.

const NAME: String = "Deathruction Racing"
const MAX_LENGTH: int = 1_000_000


## Un navigateur n'a pas accès aux dossiers du joueur.
static func is_available() -> bool:
	return not OS.has_feature("web")


## Dans un dossier du système, sinon dans les données du jeu.
static func locate(system: OS.SystemDir, fallback: String) -> String:
	var parent: String = OS.get_system_dir(system)
	return parent.path_join(NAME) if parent else ProjectSettings.globalize_path("user://" + fallback)


## À côté de l'exécutable, ou à la racine du projet quand Godot le lance.
static func beside_game(folder: String) -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://" + folder)
	return OS.get_executable_path().get_base_dir().path_join(folder)


## Crée le dossier et un fichier à compléter, sans toucher à ce qui existe.
static func prepare(place: String, file_name: String, template: String) -> Error:
	var error: Error = DirAccess.make_dir_recursive_absolute(place)
	var path: String = place.path_join(file_name)
	if error != OK or FileAccess.file_exists(path):
		return error
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(template)
	return OK


## Contenu d'un fichier JSON, ou null avec un message dans `problems`.
static func read_json(path: String, problems: PackedStringArray) -> Variant:
	var title: String = path.get_file()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > MAX_LENGTH:
		problems.append("%s ne peut pas être lu" % title)
		return null
	var json: JSON = JSON.new()
	# Le Bloc-notes de Windows ajoute parfois une marque invisible au début.
	if json.parse(file.get_as_text().trim_prefix("\uFEFF")) != OK:
		problems.append("%s : erreur vers la ligne %d" % [title, json.get_error_line() + 1])
		return null
	return json.data


## Chemin complet d'un fichier du dossier, ou rien. Un fichier reçu d'un ami ne mène pas ailleurs.
static func find(path: String, place: String, extensions: PackedStringArray) -> String:
	var inside: String = path.replace("\\", "/").simplify_path()
	if inside.is_absolute_path() or inside.begins_with("..") \
			or not inside.get_extension().to_lower() in extensions:
		return ""
	var full: String = place.path_join(inside)
	return full if FileAccess.file_exists(full) else ""
