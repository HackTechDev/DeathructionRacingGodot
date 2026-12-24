class_name ArenaLibrary
extends RefCounted
## Arènes du joueur, rangées dans son dossier.

const FOLDER: String = "user://arenas/"


## Toutes les arènes lisibles, brouillons compris, par ordre alphabétique.
static func all() -> Array[ArenaDesign]:
	var result: Array[ArenaDesign] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return result
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != ArenaDesign.EXTENSION:
			continue
		var design: ArenaDesign = _read(FOLDER + file)
		if design:
			result.append(design)
	result.sort_custom(func(a: ArenaDesign, b: ArenaDesign) -> bool:
		return a.name.naturalnocasecmp_to(b.name) < 0)
	return result


## Celles où l'on peut jouer.
static func playable() -> Array[ArenaDesign]:
	return all().filter(func(design: ArenaDesign) -> bool: return design.problems().is_empty())


static func store(design: ArenaDesign) -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(_path(design), FileAccess.WRITE)
	if not file:
		push_warning("Arène non enregistrée : %s" % error_string(FileAccess.get_open_error()))
		return false
	return file.store_buffer(design.to_bytes())


## Range une arène reçue. Si elle porte le nom d'une autre, elle est numérotée.
static func adopt(design: ArenaDesign) -> bool:
	var title: String = design.name
	var number: int = 2
	while contains(design):
		var existing: ArenaDesign = _read(_path(design))
		if existing and existing.is_same(design):
			return true
		design.name = "%s %d" % [title.left(ArenaDesign.MAX_NAME - 4), number]
		number += 1
	return store(design)


static func contains(design: ArenaDesign) -> bool:
	return FileAccess.file_exists(_path(design))


static func erase(design: ArenaDesign) -> void:
	if contains(design):
		DirAccess.remove_absolute(_path(design))


static func _read(path: String) -> ArenaDesign:
	return ArenaDesign.from_bytes(FileAccess.get_file_as_bytes(path))


static func _path(design: ArenaDesign) -> String:
	return "%s%s.%s" % [FOLDER, design.id(), ArenaDesign.EXTENSION]
