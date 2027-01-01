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
## Portée des détails des petites variantes, et distance où elles disparaissent (m).
const SMALL_REACH: float = 0.8
const SMALL_RANGE: float = 420.0
## Les spectateurs, petits et nombreux, se simplifient plus tôt.
const CROWD_REACH: float = 0.7
## Écart entre une tribune et son grillage (m).
const FENCE_GAP: float = 1.2

## Place des tribunes, dans le repère du circuit ou de l'arène.
var stand_places: PackedVector3Array = []

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _places: Dictionary[Mesh, Array] = {}
var _colors: Dictionary[Mesh, PackedColorArray] = {}
## Modèle simple qui remplace au loin un modèle détaillé, et part de la portée des détails.
var _simple: Dictionary[Mesh, Mesh] = {}
var _reaches: Dictionary[Mesh, float] = {}
## Côté des zones propre à un modèle (m).
var _cell_sizes: Dictionary[Mesh, float] = {}
## Modèles simples communs à plusieurs modèles détaillés : dessinés ensemble au loin.
var _far_places: Dictionary[Mesh, Array] = {}
var _far_colors: Dictionary[Mesh, PackedColorArray] = {}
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
	_cell_sizes.clear()
	_far_places.clear()
	_far_colors.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


## Renvoie le modèle détaillé, à donner à `_place`.
func _pair(detailed: Mesh, simple: Mesh, reach: float = 1.0) -> Mesh:
	_simple[detailed] = simple
	_reaches[detailed] = reach
	return detailed


## Un des nombreux modèles détaillés qui se ressemblent de loin : tous y partagent `simple`.
func _variant(detailed: Mesh, simple: Mesh, cell: float) -> Mesh:
	_reaches[detailed] = SMALL_REACH
	_simple[detailed] = null
	_cell_sizes[detailed] = cell
	if simple:
		_cell_sizes[simple] = cell
		if not _far_places.has(simple):
			_far_places[simple] = [] as Array[Transform3D]
			_far_colors[simple] = PackedColorArray()
	return detailed


## Pose une variante, et son modèle simple au loin.
func _place_variant(detailed: Mesh, simple: Mesh, cell: float, place: Transform3D, color: Color) -> void:
	_place(_variant(detailed, simple, cell), place, color)
	if simple:
		_far_places[simple].append(place)
		_far_colors[simple].append(color)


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


## Tribune, ses spectateurs et son grillage.
func _place_stand(stand: Mesh, spectator: Mesh, place: Transform3D, roof: Color) -> void:
	_place(stand, place, roof)
	stand_places.append(place.origin)
	_place(_pair(ChainFence.module(SceneryKit.STAND_WIDTH), null), place.translated_local(Vector3.BACK * FENCE_GAP))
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
	for mesh: Mesh in _far_places:
		for lot: Array in _split(_far_places[mesh], _far_colors[mesh], _cell_sizes[mesh]):
			var batch: SceneryBatch = SceneryBatch.new(mesh, lot[0], lot[1], false, SceneryBatch.View.FAR, SMALL_REACH)
			batch.visibility_range_end = SMALL_RANGE
			add_child(batch)
	_places.clear()
	_colors.clear()


## Range des exemplaires par zone : places et teintes de chacune.
func _split(places: Array[Transform3D], colors: PackedColorArray, size: float) -> Array[Array]:
	var cells: Dictionary[Vector2i, Array] = {}
	for i: int in places.size():
		var spot: Vector3 = places[i].origin / size
		var cell: Vector2i = Vector2i(floori(spot.x), floori(spot.z))
		if not cells.has(cell):
			cells[cell] = [[] as Array[Transform3D], PackedColorArray()]
		cells[cell][0].append(places[i])
		cells[cell][1].append(colors[i])
	var lots: Array[Array] = []
	lots.assign(cells.values())
	return lots


func _add_batches(mesh: Mesh, is_thinned: bool) -> void:
	var size: float = FAR_CELL if _backdrops.has(mesh) else _cell_sizes.get(mesh, CELL)
	for lot: Array in _split(_places[mesh], _colors[mesh], size):
		var places: Array[Transform3D] = lot[0]
		var colors: PackedColorArray = lot[1]
		if not _simple.has(mesh):
			add_child(SceneryBatch.new(mesh, places, colors, is_thinned))
			continue
		var batch: SceneryBatch = SceneryBatch.new(mesh, places, colors, is_thinned,
				SceneryBatch.View.NEAR, _reaches[mesh])
		add_child(batch)
		_on_batch(batch.multimesh, mesh, places, colors)
		if _simple[mesh]:
			add_child(SceneryBatch.new(_simple[mesh], places, colors, is_thinned,
					SceneryBatch.View.FAR, _reaches[mesh]))


## Un lot de modèles détaillés vient d'être créé.
func _on_batch(
		_batch: MultiMesh, _mesh: Mesh, _spots: Array[Transform3D], _tints: PackedColorArray
) -> void:
	pass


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
