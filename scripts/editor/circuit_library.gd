class_name CircuitLibrary
extends RefCounted
## Circuits du joueur, rangés dans son dossier.

const FOLDER: String = "user://circuits/"
const EXTENSION: String = "cfg"


## Tous les circuits lisibles, brouillons compris, par ordre alphabétique.
static func all() -> Array[CircuitDesign]:
	var result: Array[CircuitDesign] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return result
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != EXTENSION:
			continue
		var design: CircuitDesign = CircuitDesign.from_file(FOLDER + file)
		if design:
			result.append(design)
	result.sort_custom(func(a: CircuitDesign, b: CircuitDesign) -> bool:
		return a.name.naturalnocasecmp_to(b.name) < 0)
	return result


## Ceux sur lesquels on peut courir.
static func playable() -> Array[CircuitDesign]:
	return all().filter(func(design: CircuitDesign) -> bool: return design.problems().is_empty())


static func store(design: CircuitDesign) -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var error: Error = design.to_file(_path(design))
	if error != OK:
		push_warning("Circuit non enregistré : %s" % error_string(error))
	return error == OK


## Range un circuit reçu. S'il porte le nom d'un autre, il est numéroté.
static func adopt(design: CircuitDesign) -> bool:
	var title: String = design.name
	var number: int = 2
	while contains(design):
		var existing: CircuitDesign = CircuitDesign.from_file(_path(design))
		if existing and existing.is_same(design):
			return true
		design.name = "%s %d" % [title.left(CircuitDesign.MAX_NAME - 4), number]
		number += 1
	return store(design)


static func contains(design: CircuitDesign) -> bool:
	return FileAccess.file_exists(_path(design))


static func erase(design: CircuitDesign) -> void:
	if contains(design):
		DirAccess.remove_absolute(_path(design))


static func _path(design: CircuitDesign) -> String:
	return "%s%s.%s" % [FOLDER, design.id(), EXTENSION]
