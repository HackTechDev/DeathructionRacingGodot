extends "res://tests/test_case.gd"
## Radios du joueur : lecture de radios.json et des MP3.

const PLACE: String = "user://test_radios"
## Trame MP3 silencieuse : 128 kbit/s, 44,1 kHz.
const FRAME_HEADER: PackedByteArray = [0xFF, 0xFB, 0x90, 0x00]
const FRAME_LENGTH: int = 417


func test_stations_are_read_and_sorted() -> void:
	_write_mp3("a/un.mp3")
	_write_mp3("a/Deux.MP3")
	var library: RadioLibrary = _read("""\uFEFF{"radios": [
		{"nom": "Garage", "frequence": 95.5, "fichiers": ["a/un.mp3", "a\\\\Deux.MP3"]},
		{"nom": "Tôle FM", "fréquence": "87,6", "fichiers": ["./a/un.mp3"]}]}""")
	equal(library.problems, PackedStringArray(), "problèmes")
	equal(library.stations.size(), 2, "radios")
	equal(library.stations[0].files.size(), 2, "morceaux")
	var music: MusicPlayer = MusicPlayer.new()
	music.tune = MusicBank.Tune.TROPIC
	var radio: CarRadio = CarRadio.new(music, library)
	var titles: Array = radio.stations.map(func(station: RadioStation) -> String: return station.title)
	equal(titles, ["Tôle FM", "Néon FM", "Radio Lagune", "Garage", "Tropique", "Chrome 104", "Nuit blanche"], "ordre")
	equal(radio.stations[radio.station].title, "Tropique", "station du départ")
	equal(radio.stations[3].label(), "Garage  95.5", "affichage")
	radio.free()
	music.free()


func test_mistakes_are_told() -> void:
	_write_mp3("a/un.mp3")
	for text: String in ["", "{", "[1]", "{}", "{\"radios\": 3}",
			"{\"radios\": [{\"frequence\": 95, \"fichiers\": [\"a/un.mp3\"]}]}",
			"{\"radios\": [{\"nom\": \"X\", \"fichiers\": [\"a/un.mp3\"]}]}",
			"{\"radios\": [{\"nom\": \"X\", \"frequence\": 95}]}",
			"{\"radios\": [{\"nom\": \"X\", \"frequence\": 95, \"fichiers\": [\"b.mp3\", {}]}]}"] as Array[String]:
		var library: RadioLibrary = _read(text)
		check(library.stations.is_empty() and library.problems.size() == 1, "%s : %s" % [text, library.problems])
	equal(_read("{\"radios\": []}").problems.size(), 0, "liste vide")


## Un radios.json reçu d'un ami ne fait lire que des MP3 de ce dossier.
func test_files_stay_inside_the_folder() -> void:
	_write_mp3("a/un.mp3")
	_write_mp3("../dehors.mp3")
	var outside: String = ProjectSettings.globalize_path("user://dehors.mp3")
	for path: String in ["../dehors.mp3", "a/../../dehors.mp3", outside, "user://dehors.mp3", "radios.json"] as Array[String]:
		var library: RadioLibrary = _read(JSON.stringify({"radios": [
				{"nom": "X", "frequence": 95.5, "fichiers": [path, "a/un.mp3"]}]}))
		equal(library.stations[0].files.size(), 1, path)
		equal(library.problems.size(), 1, path)


func test_only_real_mp3_are_played() -> void:
	_write_mp3("vrai.mp3")
	_write("faux.mp3", "ceci n'est pas de la musique".to_utf8_buffer())
	_write("vide.mp3", PackedByteArray())
	var result: Array[AudioStreamMP3] = []
	for file: String in ["faux.mp3", "vide.mp3", "absent.mp3"] as Array[String]:
		RadioPlaylist._read(PLACE.path_join(file), result)
		check(result.is_empty(), "%s accepté" % file)
	RadioPlaylist._read(PLACE.path_join("vrai.mp3"), result)
	check(result.size() == 1 and result[0].get_length() > 0.5, "vrai MP3 refusé")


func test_program_is_searched_in_the_path() -> void:
	equal(RadioConverter.program(""), "", "sans PATH")
	equal(RadioConverter.program("/dossier/absent"), "", "ffmpeg absent")


## Sans ffmpeg sur la machine, il n'y a rien à vérifier.
func test_mp4_sound_is_extracted_and_kept() -> void:
	var ffmpeg: String = RadioConverter.program()
	if ffmpeg.is_empty():
		return
	_write_mp3("film.mp3")
	var movie: String = ProjectSettings.globalize_path(PLACE.path_join("l'été.MP4"))
	OS.execute(ffmpeg, ["-v", "quiet", "-y", "-i", ProjectSettings.globalize_path(PLACE.path_join("film.mp3")),
			"-c:a", "aac", "-f", "mp4", movie])
	equal(_read("{\"radios\": [{\"nom\": \"X\", \"frequence\": 95, \"fichiers\": [\"l'été.MP4\"]}]}").stations.size(), 1, "MP4 refusé")
	var cancelled: RadioConverter = RadioConverter.new()
	cancelled.is_cancelled = true
	equal(cancelled.convert_file(movie), "", "abandon")
	equal(DirAccess.get_files_at(RadioConverter.CACHE).size(), 0, "restes d'un abandon")
	var result: Array[AudioStreamMP3] = []
	RadioPlaylist._read(movie, result)
	check(result.size() == 1 and result[0].get_length() > 0.5, "son du MP4 illisible")
	check(FileAccess.file_exists(RadioConverter.cached_path(movie)), "son non gardé")
	_write("faux.mp4", "pas un film".to_utf8_buffer())
	equal(RadioConverter.new().convert_file(ProjectSettings.globalize_path(PLACE.path_join("faux.mp4"))), "", "faux MP4")
	RadioConverter.trim(0, "")
	equal(DirAccess.get_files_at(RadioConverter.CACHE).size(), 0, "réserve non vidée")


func test_folder_is_in_the_game() -> void:
	equal(RadioLibrary.folder(), ProjectSettings.globalize_path("res://").path_join("radios"), "dossier")
	check(FileAccess.file_exists("res://radios/.gdignore"), "Godot importerait les morceaux")


func test_folder_is_prepared_once() -> void:
	var place: String = PLACE.path_join("neuf")
	DirAccess.remove_absolute(place.path_join(RadioLibrary.FILE))
	equal(PlayerFolder.prepare(place, RadioLibrary.FILE, RadioLibrary.TEMPLATE), OK, "création")
	var library: RadioLibrary = RadioLibrary.read(place)
	check(library.problems.is_empty() and library.stations.is_empty(), "modèle refusé : %s" % library.problems)
	_write("neuf/radios.json", "à moi".to_utf8_buffer())
	PlayerFolder.prepare(place, RadioLibrary.FILE, RadioLibrary.TEMPLATE)
	equal(FileAccess.get_file_as_string(place.path_join(RadioLibrary.FILE)), "à moi", "fichier du joueur")


func _read(text: String) -> RadioLibrary:
	_write(RadioLibrary.FILE, text.to_utf8_buffer())
	return RadioLibrary.read(PLACE)


func _write_mp3(file: String) -> void:
	var frame: PackedByteArray = FRAME_HEADER.duplicate()
	frame.resize(FRAME_LENGTH)
	var bytes: PackedByteArray = []
	for i: int in 40:
		bytes.append_array(frame)
	_write(file, bytes)


func _write(file: String, bytes: PackedByteArray) -> void:
	var path: String = PLACE.path_join(file).simplify_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
