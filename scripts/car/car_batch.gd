class_name CarBatch
extends Node3D
## Dessine la carrosserie en un maillage par matériau, au lieu d'une centaine de pièces.
## Enfant d'une voiture.
##
## Les pièces de `Body` restent la référence : dégâts, rayures et ralentis les déplacent,
## les masquent ou les froissent. Elles ne sont plus dessinées elles-mêmes ; après chaque
## changement, `refresh` reconstruit les maillages réunis.

## La boue ne couvre pas les vitres : le pilote doit voir la route.
const GLASS: Material = preload("res://resources/materials/glass.tres")
## Temps minimal entre deux reconstructions, pendant une suite de chocs (ms).
const INTERVAL: int = 100
## Couche des voitures, à la place de la première : les sondes de reflets l'ignorent.
const CAR_LAYER: int = 1 << 10

## Dernière image où une voiture a été reconstruite : une seule par image, pour qu'un
## carambolage ne saccade pas.
static var _busy_frame: int = -1

## Maillages affichés, selon le matériau et la couche de rendu des pièces.
var _body_meshes: Dictionary[Array, MeshInstance3D] = {}
var _barrel_meshes: Dictionary[Array, MeshInstance3D] = {}
var _scratch_meshes: Dictionary[Array, MeshInstance3D] = {}
## Matériaux propres à cette voiture, à la place de ceux que les modèles partagent.
var _replacements: Dictionary[Material, Material] = {}
## Couche posée par-dessus toute la carrosserie, ou null.
var _cover: Material
var _is_body_dirty: bool = false
var _last_build: int = -INTERVAL
## Pièces réunies pendant la reconstruction, avec leur place.
var _found: Dictionary[Array, MeshMerger] = {}
var _found_scratches: Dictionary[Array, MeshMerger] = {}
var _barrels: Node3D
var _barrel_holder: Node3D = Node3D.new()

@onready var _body: CarBody = $"../Body"


func _ready() -> void:
	# Un ralenti change l'aspect des voitures pendant que la partie est en pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	add_child(_barrel_holder)
	if _body.gun_barrels:
		_barrels = _body.get_node(_body.gun_barrels)
	_body.hide()
	var damage: CarDamage = $"../CarDamage"
	damage.battered.connect(refresh.unbind(2))
	damage.repaired.connect(refresh)


func _process(_delta: float) -> void:
	var frame: int = Engine.get_process_frames()
	if frame != _busy_frame and Time.get_ticks_msec() - _last_build >= INTERVAL:
		_busy_frame = frame
		flush()


## À appeler avant le premier affichage.
func replace_material(shared: Material, own: Material) -> void:
	_replacements[shared] = own


## Pose une couche transparente sur toute la carrosserie, hors vitres et rayures.
func cover(material: Material) -> void:
	_cover = material
	for key: Array in _body_meshes:
		if key[0] != GLASS:
			_body_meshes[key].material_overlay = material


## À appeler quand une pièce a changé : tout est reconstruit dès que possible.
func refresh() -> void:
	_is_body_dirty = true
	set_process(true)


## À appeler quand seules des rayures ont changé.
func refresh_scratches() -> void:
	set_process(true)


## Reconstruit tout de suite, si nécessaire.
func flush() -> void:
	if not is_processing():
		return
	set_process(false)
	_last_build = Time.get_ticks_msec()
	transform = _body.transform
	_found.clear()
	_found_scratches.clear()
	_collect(_body, Transform3D.IDENTITY)
	if _is_body_dirty:
		_is_body_dirty = false
		_show(_body_meshes, _found, self)
		_rebuild_barrels()
	_show(_scratch_meshes, _found_scratches, self)


## Suit la rotation des canons de la mitrailleuse.
func turn_barrels() -> void:
	_barrel_holder.transform = pose_in_body(_barrels)


## Vrai si la pièce et celles qui la portent sont encore sur la voiture.
func is_attached(piece: Node3D) -> bool:
	var node: Node3D = piece
	while node != _body:
		if not node.visible:
			return false
		node = node.get_parent_node_3d()
	return true


func pose_in_body(piece: Node3D) -> Transform3D:
	var pose: Transform3D = Transform3D.IDENTITY
	var node: Node3D = piece
	while node != _body:
		pose = node.transform * pose
		node = node.get_parent_node_3d()
	return pose


## Parcourt les pièces visibles sous `parent`. Les canons, mobiles, sont mis à part.
func _collect(parent: Node3D, pose: Transform3D) -> void:
	for child: Node in parent.get_children():
		var node: Node3D = child as Node3D
		if not node or not node.visible or node == _barrels or node.is_queued_for_deletion():
			continue
		var place: Transform3D = pose * node.transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			if node.has_meta(CarScratches.SCRATCH_META):
				_add(_found_scratches, node as MeshInstance3D, place)
				continue
			if _is_body_dirty:
				_add(_found, node as MeshInstance3D, place)
		if node.get_child_count() > 0:
			_collect(node, place)


func _add(
		groups: Dictionary[Array, MeshMerger], piece: MeshInstance3D, place: Transform3D
) -> void:
	var material: Material = piece.material_override
	if not material:
		material = piece.mesh.surface_get_material(0)
	var key: Array = [material, piece.layers, piece.cast_shadow]
	if not groups.has(key):
		groups[key] = MeshMerger.new()
	groups[key].add(SoftShape.of(piece.mesh), place)


func _show(
		shown: Dictionary[Array, MeshInstance3D], groups: Dictionary[Array, MeshMerger],
		holder: Node3D
) -> void:
	for key: Array in shown:
		if not groups.has(key):
			shown[key].mesh = null
	for key: Array in groups:
		if not shown.has(key):
			var instance: MeshInstance3D = MeshInstance3D.new()
			instance.material_override = _replacements.get(key[0], key[0])
			if shown == _body_meshes and key[0] != GLASS:
				instance.material_overlay = _cover
			# Les vitres gardent leur couche : la caméra intérieure ne les voit pas.
			instance.layers = (key[1] & ~1) | CAR_LAYER if key[1] & 1 else key[1]
			instance.cast_shadow = key[2]
			holder.add_child(instance)
			shown[key] = instance
		shown[key].mesh = groups[key].build()


func _rebuild_barrels() -> void:
	if not _barrels:
		return
	_barrel_holder.visible = is_attached(_barrels)
	turn_barrels()
	if _barrel_meshes.is_empty():
		_found.clear()
		_collect_barrels()
		_show(_barrel_meshes, _found, _barrel_holder)


func _collect_barrels() -> void:
	if _barrels is MeshInstance3D:
		_add(_found, _barrels as MeshInstance3D, Transform3D.IDENTITY)
	for node: Node in _barrels.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node
		_add(_found, piece, pose_in_body(_barrels).affine_inverse() * pose_in_body(piece))
