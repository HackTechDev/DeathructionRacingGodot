extends "res://tests/test_case.gd"
## Affiches d'Ocean Drive : slogans exacts, images lisibles et panneaux hors de la route.

const SLOGANS: PackedStringArray = [
	"PUT MORE IA IN YOUR LIFE",
	"TODAY IS NATIONAL TOKEN FUNDING DAY. GIVE ME YOUR TOKENS",
	"METALHORREUR CHANNEL NOW ON TV CHANNEL #1",
	"LISTEN TO METAL MUSIC ONLY",
	"NEVER END A PROJECT, IT'S USELESS",
	"VOTE FOR ME AS PRESIDENT OF IA CONSORTIUM",
]


func test_slogans_are_complete() -> void:
	for subject: int in SLOGANS.size():
		for lines: Dictionary in [PosterArt.TIGHT[subject], PosterArt.BROAD[subject]] as Array[Dictionary]:
			var text: String = " ".join(PackedStringArray(lines.keys())).replace("*", "")
			equal(text, SLOGANS[subject], "slogan")
			for letter: String in text:
				check(letter == " " or PosterLetters.GLYPHS.has(letter), "lettre « %s » absente" % letter)


## Les cornes du metal sont réservées à l'affiche sur la musique.
func test_horns_only_for_metal() -> void:
	for subject: int in PosterArt.POSES.size():
		equal(PosterArt.POSES[subject] == PosterHero.Pose.HORNS, subject == PosterArt.Subject.METAL,
				"cornes sur l'affiche %d" % subject)


## Un fond absent ou un dessin refusé laisserait un coin noir.
func test_images_are_drawn() -> void:
	for subject: int in PosterArt.Subject.values():
		for format: int in PosterArt.Format.values():
			var picture: Image = PosterArt.image(subject, format)
			equal(picture.get_size(), Vector2i(PosterArt.SIZES[format] * PosterArt.DENSITY * PosterArt.SCALE), "définition")
			check(picture.has_mipmaps(), "affiche qui scintillerait au loin")
			check(picture.get_pixel(1, 1).get_luminance() > 0.002, "fond noir, affiche %d, format %d" % [subject, format])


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
