extends "res://tests/test_case.gd"
## Circuits livrés, dessinés, croisés et partagés.


func test_shipped_tracks_are_sound() -> void:
	for scene: PackedScene in Catalog.tracks():
		var track: Track = scene.instantiate()
		var line: TrackLine = _line_of(track)
		var crossings: Array[TrackCrossing] = TrackCrossing.find(line)
		var half: float = track.road_width * 0.5
		var wall: float = half + track.curb_width + track.runoff_width
		equal(TrackTools.find_problems(line, half, wall, crossings), PackedStringArray(),
				track.display_name)
		equal(crossings.size(), 1 if track.display_name == "Huit" else 0,
				"croisements de %s" % track.display_name)
		if track.pit_length > 0.0:
			equal(TrackTools.find_pit_problems(line, track.pit_start, track.pit_length),
					PackedStringArray(), "stands de %s" % track.display_name)
		track.free()


## Les côtes montent, restent au-dessus du sol, et leur retour fictif ne les gêne pas.
func test_climbs_are_sound() -> void:
	check(not Catalog.climbs().is_empty(), "aucune côte")
	for scene: PackedScene in Catalog.climbs():
		var track: Track = scene.instantiate()
		var line: TrackLine = _line_of(track)
		var title: String = track.display_name
		var wall: float = track.road_width * 0.5 + track.curb_width + track.runoff_width
		check(track.is_climb() and track.pit_length == 0.0, "%s n'est pas une côte" % title)
		equal(TrackTools.find_problems(line, track.road_width * 0.5, wall), PackedStringArray(),
				title)
		check(line.position_at(line.course).y > 50.0, "%s ne monte pas" % title)
		check(line.length - line.course > TrackLine.END_ROOM + TrackLine.START_ROOM + 200.0,
				"%s : retour trop court" % title)
		for i: int in line.count:
			if line.has_road(i * line.spacing):
				check(line.positions[i].y > -0.03, "%s sous le sol à %d m" % [title, i * line.spacing])
		var medals: MedalTimes = MedalTimes.new(
				line, 5.0, load("res://resources/cars/sprint.tres"), track.road_grip())
		check(medals.times[0] > 25.0 and medals.times[2] < 120.0, "%s : %s" % [title, medals.text()])
		track.free()


func test_crossing_needs_acceptance() -> void:
	var track: Track = (load("res://scenes/tracks/huit.tscn") as PackedScene).instantiate()
	check(not TrackTools.find_problems(_line_of(track), 6.0, 13.0).is_empty(),
			"un tracé qui se recoupe doit être refusé sans croisement")
	track.free()


func test_random_tracks_do_not_cross() -> void:
	for number: int in [1, 7, 42, 1234] as Array[int]:
		var track: Track = TrackGenerator.generate(number)
		check(TrackCrossing.find(_line_of(track)).is_empty(), "circuit n° %d croisé" % number)
		track.free()


func test_design_rejects_relief_at_crossing() -> void:
	var design: CircuitDesign = _figure_eight()
	equal(design.problems(), PackedStringArray(), "huit plat")
	design.points[7].y = 6.0
	check(not design.problems().is_empty(), "huit en relief accepté")


func test_circuit_file_round_trip() -> void:
	var design: CircuitDesign = _figure_eight()
	design.name = "Échangé"
	design.is_desert = true
	design.surface = CircuitDesign.Surface.DIRT
	var read: CircuitDesign = CircuitDesign.from_bytes(design.to_bytes())
	check(read != null and read.is_same(design) and read.name == design.name, "circuit perdu")


func test_bad_circuit_files_are_refused() -> void:
	var good: PackedByteArray = CircuitDesign.new().to_bytes()
	var far: CircuitDesign = CircuitDesign.new()
	far.points[2] = Vector3(NAN, 0.0, 0.0)
	var few: CircuitDesign = CircuitDesign.new()
	few.points = [Vector3.ZERO]
	# Godot signale aussi ces fichiers : c'est attendu ici.
	Engine.print_error_messages = false
	for bytes: PackedByteArray in [
			PackedByteArray(), "bonjour à tous, ceci est du texte".to_utf8_buffer(),
			good.slice(0, 40), ArenaDesign.new().to_bytes(), far.to_bytes(), few.to_bytes(),
			var_to_bytes({"format": CircuitDesign.FORMAT}),
	] as Array[PackedByteArray]:
		check(CircuitDesign.from_bytes(bytes) == null, "fichier accepté : %d octets" % bytes.size())
	Engine.print_error_messages = true


func test_objects_are_never_decoded() -> void:
	var bytes: PackedByteArray = var_to_bytes_with_objects({
			"format": CircuitDesign.FORMAT, "version": CircuitDesign.VERSION,
			"name": Resource.new(), "points": CircuitDesign.new().points})
	Engine.print_error_messages = false
	check(CircuitDesign.from_bytes(bytes) == null, "objet décodé")
	Engine.print_error_messages = true


func test_received_circuit_keeps_both() -> void:
	var mine: CircuitDesign = CircuitDesign.new()
	mine.name = "Commun"
	CircuitLibrary.store(mine)
	var same: CircuitDesign = mine.copy()
	check(CircuitLibrary.adopt(same) and same.name == "Commun", "doublon renommé")
	var other: CircuitDesign = _figure_eight()
	other.name = "Commun"
	check(CircuitLibrary.adopt(other), "circuit non rangé")
	equal(other.name, "Commun 2", "nom du circuit reçu")
	equal(CircuitLibrary.all().size(), 2, "circuits rangés")
	for design: CircuitDesign in CircuitLibrary.all():
		CircuitLibrary.erase(design)


## Sur la terre, les pilotes et les médailles visent une allure plus basse.
func test_dirt_is_slower() -> void:
	var track: Track = (load("res://scenes/tracks/rallye.tscn") as PackedScene).instantiate()
	check(track.road_grip() < 0.9, "la terre adhère comme du bitume")
	var specs: CarSpecs = load("res://resources/cars/rallye.tres")
	var line: TrackLine = _line_of(track)
	var on_dirt: MedalTimes = MedalTimes.new(line, 5.0, specs, track.road_grip())
	check(on_dirt.times[0] > MedalTimes.new(line, 5.0, specs).times[0], "médailles inchangées")
	var before: int = track.signature()
	track.road_surface = null
	check(track.signature() != before, "le revêtement ne change pas la signature")
	track.free()


## Le copilote annonce les épingles avant d'y arriver, du bon côté.
func test_copilot_reads_the_road() -> void:
	var track: Track = (load("res://scenes/tracks/rallye.tscn") as PackedScene).instantiate()
	var line: TrackLine = _line_of(track)
	var copilot: Copilot = Copilot.new(line)
	var hairpins: int = 0
	for note: Copilot.Note in copilot.notes:
		if note.side == 0:
			continue
		hairpins += int(note.kind == Copilot.Kind.HAIRPIN)
		var span: float = fposmod(note.end - note.start, line.length)
		check(line.curvature_at(note.start + span * 0.5) * note.side >= 0.0,
				"%s à %d m : mauvais côté" % [note.text(), roundi(note.start)])
		check(copilot.next_note(note.start - 20.0, 25.0) != null, "virage jamais annoncé")
	check(hairpins >= 3, "%d épingles seulement" % hairpins)
	equal(copilot.announcement(copilot.notes[0], copilot.notes[0].start - 80.0).contains("80 m"),
			true, "distance annoncée")
	track.free()


func test_drawn_surfaces() -> void:
	var signatures: Dictionary[int, bool] = {}
	for surface: int in CircuitDesign.Surface.values():
		var design: CircuitDesign = CircuitDesign.new()
		design.surface = surface as CircuitDesign.Surface
		var track: Track = design.build()
		equal(track.is_loose(), surface != CircuitDesign.Surface.ASPHALT,
				CircuitDesign.SURFACE_NAMES[surface])
		signatures[track.signature()] = true
		track.free()
	equal(signatures.size(), CircuitDesign.Surface.size(), "records mêlés entre revêtements")
	# Un ancien fichier, ou un rang inconnu, donne du bitume.
	var values: Dictionary = CircuitDesign.new()._values()
	values.erase("surface")
	equal(CircuitDesign._from_values(values).surface, CircuitDesign.Surface.ASPHALT, "ancien fichier")
	values["surface"] = 99
	equal(CircuitDesign._from_values(values).surface, CircuitDesign.Surface.ASPHALT, "rang inconnu")


static func _line_of(track: Track) -> TrackLine:
	return TrackLine.new((track.get_node("Centerline") as Path3D).curve,
			track.segment_length, track.has_relief, track.course_length)


## Les points du circuit livré.
static func _figure_eight() -> CircuitDesign:
	var track: Track = (load("res://scenes/tracks/huit.tscn") as PackedScene).instantiate()
	var curve: Curve3D = (track.get_node("Centerline") as Path3D).curve
	var design: CircuitDesign = CircuitDesign.new()
	design.points.clear()
	for i: int in curve.point_count:
		design.points.append(curve.get_point_position(i))
	track.free()
	return design
