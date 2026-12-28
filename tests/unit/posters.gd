extends "res://tests/test_case.gd"
## Affiches d'Ocean Drive : slogans exacts, images lisibles et panneaux hors de la route.

const PLACE: String = "user://test_affiches"
const SLOGANS: PackedStringArray = [
	"PUT MORE IA IN YOUR LIFE",
	"TODAY IS NATIONAL TOKEN FUNDING DAY. GIVE ME YOUR TOKENS",
	"METALHORREUR CHANNEL NOW ON TV CHANNEL #1",
	"LISTEN TO METAL MUSIC ONLY",
	"NEVER END A PROJECT, IT'S USELESS",
	"VOTE FOR ME AS PRESIDENT OF IA CONSORTIUM",
]


func test_slogans_are_complete() -> void:
	var library: PosterLibrary = _supplied(PosterLibrary.Choice.SAM)
	equal(library.designs.size(), SLOGANS.size(), "affiches de Sam")
	for i: int in library.designs.size():
		for lines: PackedStringArray in [library.designs[i].lines, library.designs[i].broad_lines] as Array[PackedStringArray]:
			equal(" ".join(lines).replace("*", ""), SLOGANS[i], "slogan")


## Les cornes du metal sont réservées à l'affiche sur la musique.
func test_horns_only_for_metal() -> void:
	for design: PosterDesign in _supplied(PosterLibrary.Choice.SAM).designs:
		equal(design.pose == PosterHero.Pose.HORNS, design.decor == PosterDesign.Decor.METAL, "cornes")


## Un fond absent ou un dessin refusé laisserait un coin noir.
func test_images_are_drawn() -> void:
	for choice: PosterLibrary.Choice in [PosterLibrary.Choice.MIAMI, PosterLibrary.Choice.SAM] as Array[PosterLibrary.Choice]:
		var library: PosterLibrary = _supplied(choice)
		equal(library.problems, PackedStringArray(), "soucis")
		check(library.signs.size() == 12 and library.banner_colors.size() == 2, "enseignes ou bannières")
		for design: PosterDesign in library.designs:
			for format: PosterArt.Format in PosterArt.Format.values() as Array[PosterArt.Format]:
				var picture: Image = PosterArt.image(design, format)
				equal(picture.get_size(), Vector2i(PosterArt.SIZES[format] * PosterArt.DENSITY * PosterArt.SCALE), "définition")
				check(picture.has_mipmaps(), "affiche qui scintillerait au loin")
				check(picture.get_pixel(1, 1).get_luminance() > 0.002, "fond noir, affiche %s, format %d" % [design.lines, format])


func test_every_sign_can_be_drawn() -> void:
	equal(PosterLetters.clean(" l’été, cœur "), "L'ÉTÉ, COEUR", "texte nettoyé")
	equal(PosterLetters.unknown_letter("ÀÇÉ 0123456789 ?!-:&%$€/#'.,"), "", "signe absent")
	equal(PosterLetters.unknown_letter("A@B"), "@", "signe inconnu")
	for letter: String in PosterLetters.ACCENTED:
		check(PosterLetters.GLYPHS.has(PosterLetters.ACCENTED[letter][0])
				and PosterLetters.ACCENTS.has(PosterLetters.ACCENTED[letter][1]), "accent de %s" % letter)


func test_player_file_is_checked() -> void:
	var good: PosterLibrary = _read(PosterLibrary.TEMPLATE)
	check(good.problems.is_empty() and good.designs.size() == 1 and good.signs.size() == 3, "modèle refusé : %s" % good.problems)
	equal(good.designs[0].decor, PosterDesign.Decor.TRIBUNE, "décor de la pose")
	equal(_read("{}").problems.size(), 0, "fichier vide")
	for text: String in ["{", "[]", "{\"affiches\": 3}"] as Array[String]:
		equal(_read(text).problems.size(), 1, text)
	for entry: String in ["3", "{}", "{\"texte\": []}", "{\"texte\": [\"*\"]}", "{\"texte\": [\"A@B\"]}",
			"{\"texte\": [\"A\"], \"pose\": \"assis\"}", "{\"texte\": [\"A\"], \"decor\": \"lune\"}",
			"{\"texte\": [\"A\"], \"fond\": \"rouge\\\"/><x\"}", "{\"texte\": [\"A\",\"A\",\"A\",\"A\",\"A\",\"A\",\"A\"]}",
			"{\"texte\": [\"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\"]}", "{\"image\": \"absente.png\"}"] as Array[String]:
		var library: PosterLibrary = _read("{\"affiches\": [%s, {\"texte\": [\"OK\"]}]}" % entry)
		check(library.problems.size() == 1 and library.designs.size() == 1, "%s : %s" % [entry, library.problems])
	var many: PackedStringArray = []
	many.resize(20)
	many.fill("{\"texte\": [\"OK\"]}")
	equal(_read("{\"affiches\": [%s]}" % ",".join(many)).designs.size(), PosterLibrary.MAX_DESIGNS, "trop d'affiches")
	equal(_read("{\"enseignes\": [\"\", \"beaucoup trop long\", \"été\"]}").signs, PackedStringArray(["ÉTÉ"]), "enseignes")


func test_player_pictures() -> void:
	var source: Image = Image.create_empty(60, 40, false, Image.FORMAT_RGB8)
	source.fill(Color.GREEN)
	DirAccess.make_dir_recursive_absolute(PLACE)
	source.save_png(PLACE.path_join("a.png"))
	source.save_jpg(PLACE.path_join("b.jpg"))
	source.save_png("user://dehors.png")
	# Une image géante annoncée par un tout petit fichier.
	var giant: PackedByteArray = FileAccess.get_file_as_bytes(PLACE.path_join("a.png"))
	giant[16] = 0x7F
	FileAccess.open(PLACE.path_join("geante.png"), FileAccess.WRITE).store_buffer(giant)
	FileAccess.open(PLACE.path_join("fausse.jpg"), FileAccess.WRITE).store_string("pas une image")
	var library: PosterLibrary = _read(JSON.stringify({"affiches": ["a.png", "b.jpg", "../dehors.png", "geante.png", "fausse.jpg"]
			.map(func(file: String) -> Dictionary: return {"image": file})}))
	equal(library.designs.size(), 2, "images acceptées")
	equal(library.problems.size(), 3, "images refusées : %s" % library.problems)
	for design: PosterDesign in library.designs:
		var picture: Image = PosterArt.image(design, PosterArt.Format.WIDE)
		equal(picture.get_size(), Vector2i(1536, 576), "définition")
		check(picture.get_pixel(5, 5).g > 0.9 and picture.get_pixel(1530, 570).g > 0.9, "image mal cadrée")


func test_choice_is_restored() -> void:
	var before: PosterLibrary.Choice = PosterLibrary.choice
	PosterLibrary.restore(PosterLibrary.Choice.MIAMI)
	equal(PosterLibrary.choice, PosterLibrary.Choice.MIAMI, "choix gardé")
	PosterLibrary.restore(99)
	equal(PosterLibrary.choice, PosterLibrary.Choice.MIAMI, "choix inconnu")
	PosterLibrary.choice = before


func test_panels_stay_beside_the_road() -> void:
	var track: CityTrack = (load("res://scenes/tracks/ocean_drive.tscn") as PackedScene).instantiate()
	var line: TrackLine = TrackLine.new((track.get_node(^"Centerline") as Path3D).curve, track.segment_length, true)
	track.line = line
	var wall: float = track.wall_distance() + Track.WALL_THICKNESS
	var scenery: CityScenery = CityScenery.new()
	scenery.streets = track.streets()
	scenery.build(line, wall, null)
	var count: int = 0
	for child: Node in scenery.get_children():
		var batch: SceneryBatch = child as SceneryBatch
		if not batch or batch.multimesh.mesh is not QuadMesh:
			continue
		var half: float = (batch.multimesh.mesh as QuadMesh).size.x * 0.5
		for i: int in batch.multimesh.instance_count:
			var place: Transform3D = batch.multimesh.get_instance_transform(i)
			count += 1
			for side: float in [half, -half] as Array[float]:
				var edge: Vector3 = place * Vector3(side, 0.0, 0.0)
				check(scenery.streets.distance_to_line(edge) > wall, "affiche au-dessus de la route en %s" % edge)
				check(scenery.streets.distance_to(edge) > CityStreets.HALF_WIDTH, "affiche dans une rue en %s" % edge)
	# Deux faces par panneau, plus les façades.
	check(count > 160, "%d affiches seulement" % count)
	# Sans campagne, plus une seule.
	scenery.propaganda = false
	scenery.build(line, wall, null)
	for child: Node in scenery.get_children():
		var batch: SceneryBatch = child as SceneryBatch
		check(not batch or batch.multimesh.mesh is not QuadMesh, "affiche malgré le réglage")
	scenery.free()
	track.free()


func _supplied(choice: PosterLibrary.Choice) -> PosterLibrary:
	return PosterLibrary.read(PosterLibrary.SUPPLIED[choice])


func _read(text: String) -> PosterLibrary:
	DirAccess.make_dir_recursive_absolute(PLACE)
	FileAccess.open(PLACE.path_join(PosterLibrary.FILE), FileAccess.WRITE).store_string(text)
	return PosterLibrary.read(PLACE.path_join(PosterLibrary.FILE))
