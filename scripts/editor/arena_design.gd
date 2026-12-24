class_name ArenaDesign
extends RefCounted
## Arène dessinée par le joueur : une enceinte et des pièces posées dedans.

const BASE_SCENE: String = "res://scenes/arena/vide.tscn"
const MAX_NAME: int = 24
const MAX_PIECES: int = 40
const RADII: Vector2 = Vector2(40.0, 120.0)
const MAX_BRANCHES: int = 8
## Une étoile à une ou deux branches n'a pas de sens.
const MIN_BRANCHES: int = 3
## Place laissée devant l'enceinte, où partent les voitures (m).
const START_BAND: float = Arena.SPAWN_MARGIN + 4.0
## Le ballon part du centre (m).
const CENTER_ROOM: float = 3.0
const ID_PREFIX: String = "arene-"
## Fichier à partager.
const EXTENSION: String = "arena"
const FORMAT: String = "deathruction-arena"
const VERSION: int = 1

var name: String = "Mon arène"
var radius: float = 60.0
## Branches de l'étoile, 0 pour une arène ronde.
var branches: int = 0
var pieces: Array[ArenaPiece] = []


func id() -> String:
	var text: String = name.strip_edges().to_lower().replace(" ", "-").replace(".", "-")
	return ID_PREFIX + text.validate_filename()


func copy() -> ArenaDesign:
	var result: ArenaDesign = ArenaDesign.new()
	result.name = name
	result.radius = radius
	result.branches = branches
	for piece: ArenaPiece in pieces:
		result.pieces.append(piece.copy())
	return result


func is_same(other: ArenaDesign) -> bool:
	var mine: Dictionary = _values()
	mine["name"] = other.name
	return mine == other._values()


## Construit l'arène, sans la poser dans la scène.
func build() -> Arena:
	var arena: Arena = _enclosure()
	for piece: ArenaPiece in pieces:
		arena.get_node(piece.group()).add_child(piece.build())
	return arena


## Contour de l'enceinte.
func outline() -> PackedVector3Array:
	var arena: Arena = _enclosure()
	var result: PackedVector3Array = arena.outline()
	arena.free()
	return result


## Ce qui empêche de jouer, en clair. Vide si l'arène est bonne.
func problems() -> PackedStringArray:
	var result: PackedStringArray = []
	var arena: Arena = _enclosure()
	for i: int in pieces.size():
		var piece: ArenaPiece = pieces[i]
		var is_flat: bool = piece.group() == ArenaPiece.PATCH
		var needed: float = piece.radius() + (0.0 if is_flat else START_BAND)
		for end: Vector3 in piece.ends():
			if arena.wall_margin(end) < needed:
				_add_once(result, "%s trop près de l'enceinte%s." % [piece.title(),
						"" if is_flat else ", où partent les voitures"])
		if is_flat:
			continue
		if _gap_to_center(piece) < piece.radius() + CENTER_ROOM:
			_add_once(result, "%s au centre : laissez-le libre pour le ballon." % piece.title())
		for j: int in range(i + 1, pieces.size()):
			var other: ArenaPiece = pieces[j]
			if other.group() != ArenaPiece.PATCH and _overlap(piece, other):
				_add_once(result, "%s et %s se touchent." % [
						piece.title(), other.title().to_lower()])
	arena.free()
	return result


func to_bytes() -> PackedByteArray:
	return SharedData.encode(FORMAT, VERSION, _values())


## Renvoie null si ce n'est pas une arène lisible.
static func from_bytes(bytes: PackedByteArray) -> ArenaDesign:
	var values: Dictionary = SharedData.decode(bytes, FORMAT, VERSION)
	var title: Variant = values.get("name")
	var saved_radius: Variant = values.get("radius")
	var saved_branches: Variant = values.get("branches")
	var saved_pieces: Variant = values.get("pieces")
	if title is not String or (title as String).strip_escapes().strip_edges().is_empty() \
			or saved_radius is not float or not is_finite(saved_radius as float) \
			or saved_branches is not int or saved_pieces is not Array \
			or (saved_pieces as Array).size() > MAX_PIECES:
		return null
	var result: ArenaDesign = ArenaDesign.new()
	result.name = (title as String).strip_escapes().strip_edges().left(MAX_NAME)
	result.radius = clampf(saved_radius, RADII.x, RADII.y)
	result.branches = valid_branches(saved_branches)
	for value: Variant in saved_pieces as Array:
		var piece: ArenaPiece = ArenaPiece.from_variant(value)
		if not piece:
			return null
		piece.place = clamped(piece.place)
		result.pieces.append(piece)
	return result


static func clamped(place: Vector3) -> Vector3:
	return Vector3(place.x, 0.0, place.z).limit_length(RADII.y)


static func valid_branches(count: int) -> int:
	return 0 if count < MIN_BRANCHES else mini(count, MAX_BRANCHES)


func _values() -> Dictionary:
	var list: Array = []
	for piece: ArenaPiece in pieces:
		list.append(piece.to_array())
	return {"name": name, "radius": radius, "branches": branches, "pieces": list}


func _enclosure() -> Arena:
	var arena: Arena = (load(BASE_SCENE) as PackedScene).instantiate()
	arena.display_name = name
	arena.description = "Une de vos arènes."
	arena.radius = radius
	arena.branches = branches
	return arena


func _add_once(list: PackedStringArray, text: String) -> void:
	if not list.has(text):
		list.append(text)


func _gap_to_center(piece: ArenaPiece) -> float:
	var ends: PackedVector3Array = piece.ends()
	return Geometry3D.get_closest_point_to_segment(Vector3.ZERO, ends[0], ends[1]).length()


## Les pièces mobiles comptent sur toute leur course. Le petit décor peut se serrer.
func _overlap(a: ArenaPiece, b: ArenaPiece) -> bool:
	if a.group() == ArenaPiece.PROP and b.group() == ArenaPiece.PROP:
		return false
	var first: PackedVector3Array = a.ends()
	var second: PackedVector3Array = b.ends()
	var closest: PackedVector3Array = Geometry3D.get_closest_points_between_segments(
			first[0], first[1], second[0], second[1])
	return closest[0].distance_to(closest[1]) < a.radius() + b.radius()
