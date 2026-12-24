extends "res://tests/test_case.gd"
## Arènes dessinées : pièces, contrôles, fichiers.


func test_pieces_match_their_scenes() -> void:
	for i: int in ArenaPiece.KINDS.size():
		var piece: ArenaPiece = ArenaPiece.new(i, Vector3.ZERO)
		var node: Node3D = piece.build()
		if node is ArenaObstacle:
			equal(piece.radius(), (node as ArenaObstacle).avoid_radius, piece.title())
		elif node is MovingObstacle:
			equal(piece.radius(), (node as MovingObstacle).avoid_radius, piece.title())
			equal(piece.ends()[1], (node as MovingObstacle).travel, "course : " + piece.title())
		node.free()


func test_empty_arena_is_playable() -> void:
	equal(ArenaDesign.new().problems(), PackedStringArray(), "arène vide")


func test_bad_places_are_reported() -> void:
	check(not _with([_piece("pilier", 55.0)]).problems().is_empty(), "pilier sur les départs")
	check(not _with([_piece("pilier", 0.0)]).problems().is_empty(), "pilier au centre")
	check(not _with([_piece("bloc", 20.0), _piece("bloc", 24.0)]).problems().is_empty(),
			"blocs confondus")
	equal(_with([_piece("bloc", 20.0), _piece("glace", 22.0), _piece("huile", 55.0)]).problems(),
			PackedStringArray(), "plaque sous un bloc, ou près de l'enceinte")


func test_star_is_checked_by_direction() -> void:
	var design: ArenaDesign = _with([_piece("pilier", 30.0)])
	equal(design.problems(), PackedStringArray(), "arène ronde")
	design.branches = 4
	# Une étoile est creuse entre deux branches, à 45° de la première.
	design.pieces[0].place = Vector3(30.0, 0.0, 0.0).rotated(Vector3.UP, PI / 4.0)
	check(not design.problems().is_empty(), "pilier dans le mur de l'étoile")


func test_arena_file_round_trip() -> void:
	var design: ArenaDesign = _with([_piece("scie", 20.0), _piece("turbo", -30.0)])
	design.name = "Échangée"
	design.branches = 5
	design.pieces[0].angle = 90.0
	var read: ArenaDesign = ArenaDesign.from_bytes(design.to_bytes())
	check(read != null and read.is_same(design) and read.name == design.name, "arène perdue")
	var arena: Arena = read.build()
	equal(arena.movers().size(), 1, "pièces mobiles")
	equal(arena.patches().size(), 1, "plaques")
	arena.free()


func test_bad_arena_files_are_refused() -> void:
	var values: Dictionary = {"name": "A", "radius": 60.0, "branches": 0, "pieces": []}
	check(_read(values) != null, "fichier correct refusé")
	for change: Dictionary in [
			{"name": 3}, {"name": "  "}, {"radius": INF}, {"branches": "2"}, {"pieces": 1},
			{"pieces": [["inconnue", 0.0, 0.0, 0.0]]}, {"pieces": [["bloc", NAN, 0.0, 0.0]]},
			{"pieces": [["bloc", 0.0]]}] as Array[Dictionary]:
		check(_read(values.merged(change, true)) == null, "accepté : %s" % change)


func test_library_keeps_both() -> void:
	var mine: ArenaDesign = ArenaDesign.new()
	ArenaLibrary.store(mine)
	var other: ArenaDesign = _with([_piece("bloc", 20.0)])
	check(ArenaLibrary.adopt(other), "arène non rangée")
	equal(other.name, "Mon arène 2", "nom de l'arène reçue")
	equal(ArenaLibrary.playable().size(), 2, "arènes jouables")
	for design: ArenaDesign in ArenaLibrary.all():
		ArenaLibrary.erase(design)


static func _read(values: Dictionary) -> ArenaDesign:
	return ArenaDesign.from_bytes(
			SharedData.encode(ArenaDesign.FORMAT, ArenaDesign.VERSION, values))


static func _with(pieces: Array[ArenaPiece]) -> ArenaDesign:
	var design: ArenaDesign = ArenaDesign.new()
	design.pieces = pieces
	return design


static func _piece(kind: String, x: float) -> ArenaPiece:
	return ArenaPiece.from_variant([kind, x, 0.0, 0.0])
