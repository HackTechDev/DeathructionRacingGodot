extends "res://tests/test_case.gd"
## Vidéo : le fichier AVI a la structure attendue, et ses tailles sont complétées.


func test_avi_structure() -> void:
	var path: String = "user://essai.avi"
	var writer: AviWriter = AviWriter.new()
	check(writer.open(path, Vector2i(64, 48), 25, 44100), "fichier non créé")
	var encoder: ClipEncoder = ClipEncoder.new()
	encoder.start(writer, Vector2i(64, 48))
	for i: int in 5:
		var step: ClipEncoder.Step = ClipEncoder.Step.new()
		step.image = Image.create_empty(128, 96, false, Image.FORMAT_RGBA8)
		step.image.fill(Color.from_hsv(i / 5.0, 1.0, 1.0))
		step.repeats = 2
		step.silence = 100 if i == 0 else 0
		step.sound.resize(1764)
		encoder.push(step)
	equal(encoder.finish(), OK, "écriture")
	equal(writer.frame_count, 10, "images")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	equal(bytes.slice(0, 4).get_string_from_ascii(), "RIFF", "en-tête")
	equal(bytes.decode_u32(4), bytes.size() - 8, "taille du fichier")
	# LIST hdrl, puis LIST movi juste après.
	var movie: int = 20 + bytes.decode_u32(16)
	equal(bytes.slice(movie + 8, movie + 12).get_string_from_ascii(), "movi", "place des images")
	var index: int = movie + 8 + bytes.decode_u32(movie + 4)
	equal(bytes.slice(index, index + 4).get_string_from_ascii(), "idx1", "place de l'index")
	equal(bytes.decode_u32(index + 4), 15 * 16, "taille de l'index")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
