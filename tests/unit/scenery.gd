extends "res://tests/test_case.gd"
## Décors : modèles détaillés complets, assez légers, et remplacés par les simples au loin.

## Triangles d'un modèle répété des centaines de fois, puis d'une construction.
const MAX_REPEATED: int = 700
const MAX_BUILT: int = 2500


func test_detailed_models_stay_light() -> void:
	for mesh: ArrayMesh in [SceneryNature.conifer(), SceneryNature.leafy_tree(),
			SceneryNature.cactus(), SceneryNature.rock(), SceneryNature.tuft(),
			SceneryNature.bush(), SceneryWorks.spectator()] as Array[ArrayMesh]:
		_check_model(mesh, MAX_REPEATED)
	for mesh: ArrayMesh in [SceneryNature.mesa(), SceneryWorks.grandstand(),
			SceneryWorks.garage(13.4), SceneryWorks.billboard(), SceneryWorks.floodlight(),
			SceneryWorks.rooftop()] as Array[ArrayMesh]:
		_check_model(mesh, MAX_BUILT)


func _check_model(mesh: ArrayMesh, limit: int) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	@warning_ignore("integer_division")
	var count: int = points.size() / 3
	check(count > 20 and count <= limit, "modèle de %d triangles" % count)
	check(points.find(Vector3.INF) < 0 and mesh.get_aabb().position.y > -1.0, "modèle sous le sol")


## Le modèle simple prend le relais là où s'arrête le modèle détaillé.
func test_simple_model_takes_over() -> void:
	var quality: Settings.Quality = Settings.quality
	var places: Array[Transform3D] = [Transform3D.IDENTITY]
	var near: SceneryBatch = SceneryBatch.new(
			SceneryNature.rock(), places, [Color.WHITE], false, SceneryBatch.View.NEAR)
	var far: SceneryBatch = SceneryBatch.new(
			SceneryKit.rock(), places, [Color.WHITE], false, SceneryBatch.View.FAR)
	for level: Settings.Quality in [Settings.Quality.LOW, Settings.Quality.HIGH] as Array[Settings.Quality]:
		Settings.quality = level
		near.apply_quality()
		far.apply_quality()
		equal(near.visibility_range_end, far.visibility_range_begin, "relais des modèles")
		equal(near.visible, level != Settings.Quality.LOW, "détails en qualité basse")
	Settings.quality = quality
	near.free()
	far.free()


## Un objet destructible garde sa taille une fois habillé.
func test_props_keep_their_size() -> void:
	for id: String in ["caisse", "pneus", "cone", "barriere", "chevron"]:
		var prop: Breakable = (load("res://scenes/props/%s.tscn" % id) as PackedScene).instantiate()
		check(prop.look != PropLook.Kind.PLAIN, "%s sans détails" % id)
		var before: Array[AABB] = []
		for piece: MeshInstance3D in prop.pieces():
			before.append(piece.get_aabb())
		PropLook.dress(prop.pieces(), prop.look)
		for i: int in before.size():
			var size: Vector3 = prop.pieces()[i].get_aabb().size
			check(size.x < before[i].size.x + 0.2 and size.y < before[i].size.y + 0.1,
					"%s, morceau %d : %s au lieu de %s" % [id, i, size, before[i].size])
		prop.free()
