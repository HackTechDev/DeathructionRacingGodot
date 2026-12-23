class_name CarCrumple
extends Node
## Froisse la tôle là où la voiture est touchée. Enfant d'une voiture.

## Dégâts sous lesquels la tôle ne plie pas : les frottements ne font que rayer.
const MIN_AMOUNT: float = 0.025
## Enfoncement selon les dégâts du choc (m).
const BASE_DEPTH: float = 0.05
const DEPTH_PER_DAMAGE: float = 0.45
const MAX_DEPTH: float = 0.26
## Rayon touché autour du point d'impact (m).
const REACH: float = 0.95
## Un long choc ne froisse qu'une fois par intervalle (s).
const INTERVAL: float = 0.12

## Panneaux de la carrosserie et leur maillage intact.
var _originals: Dictionary[MeshInstance3D, Mesh] = {}
## Poignées, joints et autres détails posés sur chaque panneau, et leur place d'origine.
var _details: Dictionary[MeshInstance3D, Array] = {}
var _detail_rests: Dictionary[Node3D, Vector3] = {}
var _crumpled: Dictionary[MeshInstance3D, CrumpledMesh] = {}
var _timer: float = 0.0

@onready var _car: Car = get_parent()


func _ready() -> void:
	_list_panels($"../Body")
	var damage: CarDamage = $"../CarDamage"
	damage.battered.connect(_on_battered)
	damage.repaired.connect(_restore)


func _physics_process(delta: float) -> void:
	_timer -= delta


func panels() -> Array[MeshInstance3D]:
	return _originals.keys()


## Maillage d'un panneau avant tout choc.
func original_mesh(panel: MeshInstance3D) -> Mesh:
	return _originals.get(panel, panel.mesh)


## Enfoncement de la tôle en un point du panneau d'origine.
func offset_at(panel: MeshInstance3D, place: Vector3) -> Vector3:
	return _crumpled[panel].offset_at(place) if _crumpled.has(panel) else Vector3.ZERO


## Aspect d'un panneau, à rendre plus tard à `show_state`.
func state_of(panel: MeshInstance3D) -> Array:
	var places: PackedVector3Array = []
	for detail: Node3D in _details[panel]:
		places.append(detail.position)
	return [panel.mesh, places]


func show_state(panel: MeshInstance3D, state: Array) -> void:
	panel.mesh = state[0]
	var places: PackedVector3Array = state[1]
	for i: int in places.size():
		(_details[panel][i] as Node3D).position = places[i]


func _list_panels(parent: Node) -> void:
	for child: Node in parent.get_children():
		var panel: MeshInstance3D = child as MeshInstance3D
		if not panel:
			_list_panels(child)
		elif CrumpledMesh.can_crumple(panel.mesh):
			_originals[panel] = panel.mesh
			_details[panel] = panel.get_children().filter(
					func(node: Node) -> bool: return node is Node3D)
			for detail: Node3D in _details[panel]:
				_detail_rests[detail] = detail.position


func _on_battered(amount: float, direction: Vector3) -> void:
	if amount < MIN_AMOUNT or _timer > 0.0:
		return
	_timer = INTERVAL
	var depth: float = minf(BASE_DEPTH + amount * DEPTH_PER_DAMAGE, MAX_DEPTH)
	var center: Vector3 = _car.to_global(_car.contact_point)
	var push: Vector3 = _car.global_basis * -direction * depth
	for panel: MeshInstance3D in _originals:
		if panel.visible:
			_crumple(panel, center, push)


## `center` et `push` : dans le repère du monde.
func _crumple(panel: MeshInstance3D, center: Vector3, push: Vector3) -> void:
	var to_panel: Transform3D = panel.global_transform.affine_inverse()
	var local_center: Vector3 = to_panel * center
	var bounds: AABB = panel.get_aabb()
	var closest: Vector3 = local_center.clamp(bounds.position, bounds.end)
	if closest.distance_to(local_center) > REACH:
		return
	if not _crumpled.has(panel):
		_crumpled[panel] = CrumpledMesh.new(_originals[panel])
	if not _crumpled[panel].dent(local_center, to_panel.basis * push, REACH):
		return
	panel.mesh = _crumpled[panel].build()
	for detail: Node3D in _details[panel]:
		var rest: Vector3 = _detail_rests[detail]
		detail.position = rest + _crumpled[panel].offset_at(rest)


func _restore() -> void:
	for panel: MeshInstance3D in _crumpled:
		panel.mesh = _originals[panel]
		for detail: Node3D in _details[panel]:
			detail.position = _detail_rests[detail]
	_crumpled.clear()
