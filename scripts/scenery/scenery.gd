@tool
class_name Scenery
extends Node3D
## Base des décors générés : retient les emplacements, puis crée un lot par objet.
## Les nœuds créés n'ont pas de propriétaire : ils ne sont pas enregistrés dans la scène.

const GROUP: StringName = &"scenery"
## Côté des zones : un lot par zone, pour ne dessiner que celles qui sont à l'écran (m).
const CELL: float = 64.0
## Côté des zones des objets toujours lointains : moins de lots à dessiner (m).
const FAR_CELL: float = 320.0
## Les spectateurs, petits et nombreux, se simplifient plus tôt.
const CROWD_REACH: float = 0.7

## Place des tribunes, dans le repère du circuit ou de l'arène.
var stand_places: PackedVector3Array = []

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _places: Dictionary[Mesh, Array] = {}
var _colors: Dictionary[Mesh, PackedColorArray] = {}
## Modèle simple qui remplace au loin un modèle détaillé, et part de la portée des détails.
var _simple: Dictionary[Mesh, Mesh] = {}
var _reaches: Dictionary[Mesh, float] = {}
## Modèles qu'on ne voit jamais de près.
var _backdrops: Dictionary[Mesh, bool] = {}


func _init() -> void:
	add_to_group(GROUP)


func clear() -> void:
	stand_places.clear()
	_places.clear()
	_colors.clear()
	_simple.clear()
	_reaches.clear()
	_backdrops.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


## Renvoie le modèle détaillé, à donner à `_place`.
func _pair(detailed: Mesh, simple: Mesh, reach: float = 1.0) -> Mesh:
	_simple[detailed] = simple
	_reaches[detailed] = reach
	return detailed


## Renvoie le modèle, regroupé par grandes zones.
func _backdrop(mesh: Mesh) -> Mesh:
	_backdrops[mesh] = true
	return mesh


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


## Crée les lots, zone par zone. `thinned` : objets dont le nombre dépend de la qualité graphique.
func _commit(thinned: Array[Mesh]) -> void:
	for mesh: Mesh in _places:
		if mesh in thinned:
			_shuffle(mesh)
		_add_batches(mesh, mesh in thinned)
	_places.clear()
	_colors.clear()


func _add_batches(mesh: Mesh, is_thinned: bool) -> void:
	var cells: Dictionary[Vector2i, PackedInt32Array] = {}
	var size: float = FAR_CELL if _backdrops.has(mesh) else CELL
	for i: int in _places[mesh].size():
		var spot: Vector3 = (_places[mesh][i] as Transform3D).origin / size
		cells.get_or_add(Vector2i(floori(spot.x), floori(spot.z)), PackedInt32Array()).append(i)
	for cell: Vector2i in cells:
		var places: Array[Transform3D] = []
		var colors: PackedColorArray = []
		for i: int in cells[cell]:
			places.append(_places[mesh][i])
			colors.append(_colors[mesh][i])
		if not _simple.has(mesh):
			add_child(SceneryBatch.new(mesh, places, colors, is_thinned))
			continue
		add_child(SceneryBatch.new(mesh, places, colors, is_thinned,
				SceneryBatch.View.NEAR, _reaches[mesh]))
		if _simple[mesh]:
			add_child(SceneryBatch.new(_simple[mesh], places, colors, is_thinned,
					SceneryBatch.View.FAR, _reaches[mesh]))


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
