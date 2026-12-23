@tool
class_name Scenery
extends Node3D
## Base des décors générés : retient les emplacements, puis crée un lot par objet.
## Les nœuds créés n'ont pas de propriétaire : ils ne sont pas enregistrés dans la scène.

const GROUP: StringName = &"scenery"

## Place des tribunes, dans le repère du circuit ou de l'arène.
var stand_places: PackedVector3Array = []

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _places: Dictionary[Mesh, Array] = {}
var _colors: Dictionary[Mesh, PackedColorArray] = {}


func _init() -> void:
	add_to_group(GROUP)


func clear() -> void:
	stand_places.clear()
	_places.clear()
	_colors.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


func _place(mesh: Mesh, place: Transform3D, color: Color = Color.WHITE) -> void:
	if not _places.has(mesh):
		_places[mesh] = [] as Array[Transform3D]
		_colors[mesh] = PackedColorArray()
	_places[mesh].append(place)
	_colors[mesh].append(color)


## Tribune et ses spectateurs.
func _place_stand(stand: Mesh, spectator: Mesh, place: Transform3D, roof: Color) -> void:
	_place(stand, place, roof)
	stand_places.append(place.origin)
	for seat: Vector3 in SceneryKit.seats(_random):
		var color: Color = SceneryKit.CROWD_COLORS[
				_random.randi_range(0, SceneryKit.CROWD_COLORS.size() - 1)]
		_place(spectator, place * Transform3D(Basis.IDENTITY, seat), color)


## Crée les lots. `thinned` : objets dont le nombre dépend de la qualité graphique.
func _commit(thinned: Array[Mesh]) -> void:
	for mesh: Mesh in _places:
		if mesh in thinned:
			_shuffle(mesh)
		add_child(SceneryBatch.new(mesh, _places[mesh], _colors[mesh], mesh in thinned))
	_places.clear()
	_colors.clear()


## Mélange un lot, pour que les exemplaires masqués soient répartis partout.
func _shuffle(mesh: Mesh) -> void:
	var places: Array = _places[mesh]
	var colors: PackedColorArray = _colors[mesh]
	for i: int in range(places.size() - 1, 0, -1):
		var j: int = _random.randi_range(0, i)
		var place: Transform3D = places[i]
		places[i] = places[j]
		places[j] = place
		var color: Color = colors[i]
		colors[i] = colors[j]
		colors[j] = color
	_colors[mesh] = colors


func _pick(colors: PackedColorArray) -> Color:
	var color: Color = colors[_random.randi_range(0, colors.size() - 1)]
	return color.lightened(_random.randf_range(0.0, 0.12))
