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


func _body_of(specs: CarSpecs) -> CarBody:
	var scene: PackedScene = specs.body_scene
	if not scene:
		scene = load("res://scenes/bodies/berline.tscn")
	return scene.instantiate()
