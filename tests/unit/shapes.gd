extends "res://tests/test_case.gd"
## Formes adoucies des carrosseries.

const HELMET_RADIUS: float = 0.125


func test_soft_box_keeps_its_size() -> void:
	for size: Vector3 in [Vector3(1.3, 0.4, 4.0), Vector3(0.5, 0.05, 0.3)] as Array[Vector3]:
		var box: BoxMesh = BoxMesh.new()
		box.size = size
		var soft: Mesh = SoftShape.of(box)
		check(soft != box, "boîte restée vive")
		check(soft.get_aabb().size.is_equal_approx(size), "taille changée : %s" % soft.get_aabb())


## Un sommet partagé et des faces tournées vers l'extérieur : la forme n'a ni trou ni envers.
func test_soft_box_is_closed() -> void:
	var mesh: TaperedBoxMesh = TaperedBoxMesh.new()
	mesh.bottom_size = Vector2(1.8, 0.4)
	mesh.top_size = Vector2(1.6, 0.3)
	mesh.top_offset = Vector2(0.0, -0.05)
	mesh.height = 0.34
	for cells: Vector3i in [Vector3i.ONE, Vector3i(6, 2, 3)] as Array[Vector3i]:
		var box: SoftBox = SoftBox.new(SoftBox.corners_of(mesh), cells)
		var edges: Dictionary[Vector2i, int] = {}
		for i: int in range(0, box.triangles.size(), 3):
			for side: int in 3:
				var from: int = box.triangles[i + side]
				var to: int = box.triangles[i + (side + 1) % 3]
				edges[Vector2i(from, to)] = edges.get(Vector2i(from, to), 0) + 1
		var is_closed: bool = true
		for edge: Vector2i in edges:
			is_closed = is_closed and edges[edge] == 1 and edges.has(Vector2i(edge.y, edge.x))
		check(is_closed, "arête ouverte ou retournée, %s" % cells)


func test_degenerate_box_stays_sharp() -> void:
	var wedge: TaperedBoxMesh = TaperedBoxMesh.new()
	wedge.top_size = Vector2(1.0, 0.0)
	equal(SoftShape.of(wedge), wedge, "coin sans épaisseur")


## Une bosse déforme la tôle, et le reste garde sa place.
func test_dent_starts_from_the_soft_shape() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.4, 0.2, 1.4)
	var sheet: CrumpledMesh = CrumpledMesh.new(box)
	check(sheet.build().get_aabb().size.is_equal_approx(box.size), "tôle intacte déformée")
	check(sheet.dent(Vector3(0.7, 0.0, 0.7), Vector3(-0.2, 0.0, 0.0), 0.5), "choc sans effet")
	check(sheet.offset_at(Vector3(0.7, 0.0, 0.7)).x < 0.0, "tôle non enfoncée")
	equal(sheet.offset_at(Vector3(-0.7, 0.0, -0.7)), Vector3.ZERO, "tôle déplacée au loin")


func test_every_car_is_dressed() -> void:
	for specs: CarSpecs in Catalog.cars():
		var body: CarBody = specs.body_scene.instantiate() if specs.body_scene \
				else (load("res://scenes/bodies/berline.tscn") as PackedScene).instantiate()
		CarTrim.dress(body, specs)
		var count: int = body.find_children("Trim*", "MeshInstance3D", true, false).size()
		check(count >= 5, "%s : %d finitions" % [specs.display_name, count])
		for path: String in body.riveted_parts:
			check(body.has_node(path), "%s : %s absente" % [specs.display_name, path])
		CarTrim.dress(body, specs)
		equal(body.find_children("Trim*", "MeshInstance3D", true, false).size(), count,
				"%s : finitions en double" % specs.display_name)
		body.free()


## Le galbe garde les côtés symétriques et les flancs au-dessus des roues, et la tôle
## froissée part de la même forme que la tôle affichée.
func test_body_shape_bends_every_panel_alike() -> void:
	var shape: BodyShape = BodyShape.new()
	for point: Vector3 in [Vector3(0.8, 0.5, 2.1), Vector3(0.6, 0.9, -1.0), Vector3(0.3, 1.25, 0.0)] as Array[Vector3]:
		var mirror: Vector3 = Vector3(-1.0, 1.0, 1.0)
		check((shape.bend(point) * mirror).is_equal_approx(shape.bend(point * mirror)), "galbe de travers en %s" % point)
		check(shape.bend(point).distance_to(point) < 0.25, "galbe excessif en %s" % point)
	check(shape.bend(Vector3(0.9, 0.5, 2.1)).z < shape.bend(Vector3(0.0, 0.5, 2.1)).z, "nez sans arrondi")
	var box: TaperedBoxMesh = TaperedBoxMesh.new()
	box.bottom_size = Vector2(1.7, 0.4)
	box.top_size = Vector2(1.6, 0.3)
	box.height = 0.34
	box.bend = PanelBend.new(shape, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, 1.97)))
	var shown: AABB = SoftShape.of(box).get_aabb()
	var sheet: AABB = CrumpledMesh.new(box).build().get_aabb()
	check(shown.position.distance_to(sheet.position) < 0.02 and shown.end.distance_to(sheet.end) < 0.02,
			"tôle froissée décalée : %s, %s" % [shown, sheet])
	var edges: Dictionary[Array, int] = {}
	var corners: PackedVector3Array = MeshMerger.arrays_of(SoftShape.of(box))[0]
	for i: int in range(0, corners.size(), 3):
		for side: int in 3:
			var key: Array = [corners[i + side].snapped(Vector3.ONE * 0.00001),
					corners[i + (side + 1) % 3].snapped(Vector3.ONE * 0.00001)]
			edges[key] = edges.get(key, 0) + 1
	var is_closed: bool = true
	for edge: Array in edges:
		is_closed = is_closed and edges.has([edge[1], edge[0]])
	check(is_closed, "tôle galbée percée")


## Un toit abaissé par le galbe laisse la place du casque, et l'aileron ne bouge pas avec lui.
func test_lowered_roof_clears_the_driver() -> void:
	for specs: CarSpecs in Catalog.cars():
		if not specs.body_scene:
			continue
		var body: CarBody = specs.body_scene.instantiate()
		if body.shape and (body.get_node("Interior") as Node3D).visible:
			var roof: MeshInstance3D = body.get_node("Paint/Roof")
			var under: Vector3 = roof.position + Vector3.UP * roof.mesh.get_aabb().position.y
			under.x = body.cockpit_eye.x
			under.z = body.cockpit_eye.z
			check(body.shape.bend(under).y > body.cockpit_eye.y + HELMET_RADIUS,
					"%s : casque dans le toit" % specs.display_name)
			var low: BodyShape = body.shape.duplicate()
			low.roof_drop += 0.1
			var wing: Vector3 = Vector3(0.5, 1.14, -2.0)
			equal(low.bend(wing), body.shape.bend(wing), "aileron abaissé avec le toit")
		body.free()
