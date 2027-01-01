extends "res://tests/test_case.gd"
## Modèles de voitures : leurs carrosseries respectent ce que les dégâts attendent.


## Les rayures se posent sur la face inclinée d'un TaperedBoxMesh.
func test_scratched_parts_have_tapered_meshes() -> void:
	for specs: CarSpecs in Catalog.cars():
		var body: CarBody = _body_of(specs)
		for part_name: String in CarScratches.LEFT_PARTS + CarScratches.RIGHT_PARTS:
			var part: MeshInstance3D = body.get_node("Paint/" + part_name)
			check(not part.visible or part.mesh is TaperedBoxMesh,
					"%s : %s" % [specs.display_name, part_name])
		body.free()


func test_extra_parts_exist() -> void:
	for specs: CarSpecs in Catalog.cars():
		var body: CarBody = _body_of(specs)
		var paths: PackedStringArray = body.see_through_parts.duplicate()
		for parts: Dictionary in body.extra_parts():
			paths.append_array(PackedStringArray(parts.keys()))
		for path: String in paths:
			check(body.get_node_or_null(path) is MeshInstance3D,
					"%s : %s absente" % [specs.display_name, path])
		body.free()


## La sculpture du pneu ne doit ni flotter ni s'enfoncer dans le sol.
func test_tires_match_wheel_radius() -> void:
	var material: Material = StandardMaterial3D.new()
	for specs: CarSpecs in Catalog.cars():
		var size: Vector3 = WheelArt.tire(specs.wheel_radius, 0.24, material).get_aabb().size
		check(absf(maxf(size.x, size.z) * 0.5 - specs.wheel_radius) < 0.005,
				"%s : rayon du pneu" % specs.display_name)
		check(size.y <= 0.241, "%s : largeur du pneu" % specs.display_name)


## Le pilote doit avoir la tête sous le toit, là où la caméra d'habitacle le remplace.
func test_driver_sits_at_cockpit_eye() -> void:
	for specs: CarSpecs in Catalog.cars():
		var body: CarBody = _body_of(specs)
		var interior: Node3D = body.get_node("Interior")
		var driver: Node3D = interior.get_node("Driver")
		check(not interior.visible or driver.position.is_equal_approx(body.cockpit_eye),
				"%s : place du pilote" % specs.display_name)
		body.free()


## Une pièce ajoutée sous un nom que porte déjà la carrosserie héritée reste orpheline.
func test_part_names_do_not_clash() -> void:
	for specs: CarSpecs in Catalog.cars():
		var before: int = Node.get_orphan_node_ids().size()
		_body_of(specs).free()
		equal(Node.get_orphan_node_ids().size(), before,
				"%s : pièces orphelines" % specs.display_name)


func test_factory_color_until_painted() -> void:
	var specs: CarSpecs = load("res://resources/cars/intercepteur.tres")
	equal(Settings.load_livery(specs).color, specs.factory_color, "couleur d'origine")
	var painted: CarLivery = CarLivery.new()
	painted.color = Color.BLUE
	Settings.store_livery(RecordBook.id_of(specs), painted)
	equal(Settings.load_livery(specs).color, Color.BLUE, "couleur de l'atelier")
	Settings.store_livery(RecordBook.id_of(specs), specs.factory_livery())


func test_window_tint_is_kept() -> void:
	equal(CarLivery.WINDOWS.size(), CarLivery.WINDOW_NAMES.size(), "noms des vitres")
	var livery: CarLivery = CarLivery.new()
	livery.window = 3
	equal(CarLivery.from_dictionary(livery.to_dictionary()).window, 3, "vitres oubliées")
	equal(CarLivery.from_dictionary({"window": 99}).window, CarLivery.WINDOWS.size() - 1,
			"teinte inconnue")
	equal(CarLivery.from_dictionary({"window": "x"}).window, 0, "teinte illisible")


func _body_of(specs: CarSpecs) -> CarBody:
	var scene: PackedScene = specs.body_scene
	if not scene:
		scene = load("res://scenes/bodies/berline.tscn")
	return scene.instantiate()


## Les pièces cachées restent sur place, mais se retrouvent dans le monde.
func test_body_pieces_follow_only_on_demand() -> void:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
	var nose: MeshInstance3D = car.get_node("Body/Paint/Nose")
	var rest: Transform3D = nose.global_transform
	car.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(30.0, 2.0, -8.0))
	equal(nose.global_transform, rest, "pièce cachée déplacée avec la voiture")
	var place: Vector3 = car.pose_of(nose).origin
	check(place.x > 31.5 and absf(place.z + 8.0) < 0.1, "nez mal placé : %s" % place)
	car.contact_point = Vector3(0.0, 0.0, 2.2)
	car.damage.battered.emit(0.3, Vector3(0.0, 0.0, 1.0))
	check(nose.mesh is ArrayMesh, "nez intact après un choc loin de l'origine")
	car.queue_free()


## Le volant sort du plancher et reste devant les compteurs ; un habitacle fermé est garni.
func test_interiors_are_furnished() -> void:
	for specs: CarSpecs in Catalog.cars():
		var body: CarBody = _body_of(specs)
		var is_furnished: bool = CarInterior.has_dash(body)
		CarInterior.dress(body)
		var interior: Node = body.get_node("Interior")
		equal(interior.find_children("Lining*", "MeshInstance3D", false, false).size() > 0, is_furnished,
				"%s : garnitures" % specs.display_name)
		for part: MeshInstance3D in interior.find_children("Lining*", "MeshInstance3D", false, false):
			check(part.mesh.surface_get_material(0) != null, "%s : garniture peinte" % specs.display_name)
		if is_furnished:
			var wheel: Vector3 = (interior.get_node("Wheel") as Node3D).position
			check(wheel.z < (interior.get_node("Dials") as Node3D).position.z, "%s : volant dans la planche" % specs.display_name)
			check(wheel.y > (interior.get_node("Deck") as Node3D).position.y, "%s : volant sous le plancher" % specs.display_name)
		body.free()


func test_needles_turn_clockwise() -> void:
	check(Cockpit.needle_angle(0.0) > 0.0, "aiguille au repos à droite")
	equal(Cockpit.needle_angle(0.5), 0.0, "mi-course")
	equal(Cockpit.needle_angle(3.0), Cockpit.needle_angle(1.0), "aiguille au-delà du cadran")
