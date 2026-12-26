class_name RadioConverter
extends RefCounted
## Extrait le son des MP4 du joueur, que Godot ne sait pas lire, avec le ffmpeg installé sur
## l'ordinateur. Le résultat est gardé : l'attente n'a lieu qu'au premier passage.

const EXTENSIONS: PackedStringArray = ["mp4", "m4a"]
const CACHE: String = "user://radio_cache"
## Place que la réserve peut prendre, et taille d'un morceau (octets).
const MAX_CACHE: int = 1_000_000_000
const MAX_LENGTH: int = 300_000_000
const POLL_TIME: int = 30

## Une autre station a été choisie : inutile de finir.
var is_cancelled: bool = false


static func handles(path: String) -> bool:
	return path.get_extension().to_lower() in EXTENSIONS


## Chemin de ffmpeg, ou rien. Cherché à la main : lancer un programme absent est une erreur.
static func program(folders: String = OS.get_environment("PATH")) -> String:
	var is_windows: bool = OS.get_name() == "Windows"
	for folder: String in folders.split(";" if is_windows else ":", false):
		var path: String = folder.path_join("ffmpeg.exe" if is_windows else "ffmpeg")
		if folder.is_absolute_path() and FileAccess.file_exists(path):
			return path
	return ""


## Le nom change si le fichier du joueur est remplacé.
static func cached_path(path: String) -> String:
	var version: String = "%s|%d" % [path, FileAccess.get_modified_time(path)]
	return CACHE.path_join(version.md5_text() + ".mp3")


## MP3 tiré de ce fichier, ou rien. Dure quelques secondes : à appeler hors du fil principal.
func convert_file(path: String) -> String:
	var target: String = cached_path(path)
	if FileAccess.file_exists(target):
		return target
	var ffmpeg: String = program()
	if ffmpeg.is_empty() or DirAccess.make_dir_recursive_absolute(CACHE) != OK:
		return ""
	# Un fichier inachevé ne doit jamais passer pour un morceau.
	var draft: String = target + ".part"
	# Format imposé et fichiers seulement : un faux MP4 ne mène pas ffmpeg ailleurs.
	var pid: int = OS.create_process(ffmpeg, ["-nostdin", "-v", "quiet", "-y",
			"-protocol_whitelist", "file", "-f", "mov", "-i", "file:" + path,
			"-map", "0:a:0", "-vn", "-map_metadata", "-1", "-c:a", "libmp3lame", "-b:a", "192k",
			"-fs", str(MAX_LENGTH), "-f", "mp3", "file:" + ProjectSettings.globalize_path(draft)])
	if pid <= 0:
		return ""
	while OS.is_process_running(pid):
		if is_cancelled:
			OS.kill(pid)
			break
		OS.delay_msec(POLL_TIME)
	if is_cancelled or OS.get_process_exit_code(pid) != 0 \
			or DirAccess.rename_absolute(draft, target) != OK:
		if FileAccess.file_exists(draft):
			DirAccess.remove_absolute(draft)
		return ""
	trim(MAX_CACHE, target)
	return target


## Efface les plus anciens morceaux de la réserve quand elle déborde.
static func trim(limit: int, kept: String) -> void:
	var paths: Array[String] = []
	var total: int = 0
	for file: String in DirAccess.get_files_at(CACHE):
		if file.get_extension() == "mp3":
			paths.append(CACHE.path_join(file))
			total += FileAccess.get_size(paths[-1])
	paths.sort_custom(func(a: String, b: String) -> bool:
		return FileAccess.get_modified_time(a) < FileAccess.get_modified_time(b))
	for path: String in paths:
		if total <= limit:
			return
		if path != kept:
			total -= FileAccess.get_size(path)
			DirAccess.remove_absolute(path)
