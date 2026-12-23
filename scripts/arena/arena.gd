@tool
class_name Arena
extends Node3D
## Arène ronde : sol plat, enceinte et obstacles.
##
## Pour l'éditer : changer le rayon dans l'inspecteur, et déplacer, dupliquer ou supprimer
## les enfants de `Obstacles`. Le sol et l'enceinte sont générés, donc pas enregistrés.

const WALL_SEGMENTS: int = 48
const WALL_THICKNESS: float = 1.0
const GROUND_DEPTH: float = 10.0
## Distance des départs à l'enceinte (m).
const SPAWN_MARGIN: float = 14.0

@export var display_name: String = "Arène"
@export_multiline var description: String = ""
@export_range(30.0, 200.0, 1.0, "suffix:m") var radius: float = 60.0: set = _set_radius
@export_range(0.5, 6.0, 0.1, "suffix:m") var wall_height: float = 1.6: set = _set_wall_height
@export var wall_colors: PackedColorArray = [Color(0.75, 0.16, 0.1), Color(0.85, 0.85, 0.85)]
@export var ground_material: Material

var _is_rebuild_queued: bool = false

@onready var _ground: SurfaceBody = $Ground
@onready var _walls: StaticBody3D = $Walls
@onready var _obstacles: Node3D = $Obstacles


func _ready() -> void:
	_rebuild()


## Départ n° `index` sur `count`, réparti sur le pourtour et tourné vers le centre.
func spawn_transform(index: int, count: int) -> Transform3D:
	var outward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * index / count)
	return global_transform * Transform3D(
			Basis.looking_at(outward), outward * (radius - SPAWN_MARGIN))


func obstacles() -> Array[ArenaObstacle]:
	var result: Array[ArenaObstacle] = []
	for child: Node in _obstacles.get_children():
		if child is ArenaObstacle:
			result.append(child as ArenaObstacle)
	return result


## Empreinte de l'arène : elle change si les temps ne sont plus comparables.
## Utilisable avant que l'arène soit dans la scène.
func signature() -> int:
	var layout: Array = [radius]
	for child: Node in $Obstacles.get_children():
		if child is ArenaObstacle:
			var obstacle: ArenaObstacle = child
			layout.append_array([obstacle.transform, obstacle.avoid_radius])
	return hash(layout)


## Contour, pour les cartes.
func outline() -> PackedVector3Array:
	var points: PackedVector3Array = []
	for i: int in WALL_SEGMENTS:
		points.append(Vector3.BACK.rotated(Vector3.UP, TAU * i / WALL_SEGMENTS) * radius)
	return points


func _rebuild() -> void:
	_is_rebuild_queued = false
	for body: Node in [_ground, _walls]:
		for child: Node in body.get_children():
			child.free()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius + WALL_THICKNESS
	disc.bottom_radius = disc.top_radius
	disc.height = 0.2
	disc.radial_segments = WALL_SEGMENTS
	disc.material = ground_material
	var side: float = disc.top_radius * 2.0 + 20.0
	_add_part(_ground, disc, Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.1))
	_add_shape(_ground, Vector3(side, GROUND_DEPTH, side),
			Transform3D(Basis.IDENTITY, Vector3.DOWN * GROUND_DEPTH * 0.5))
	_build_walls()


func _build_walls() -> void:
	var middle: float = radius + WALL_THICKNESS * 0.5
	# Un peu long, pour que les panneaux se recouvrent aux angles.
	var length: float = 2.0 * (radius + WALL_THICKNESS) * tan(PI / WALL_SEGMENTS)
	var size: Vector3 = Vector3(length, wall_height, WALL_THICKNESS)
	var meshes: Array[BoxMesh] = []
	for color: Color in wall_colors:
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		var box: BoxMesh = BoxMesh.new()
		box.size = size
		box.material = material
		meshes.append(box)
	for i: int in WALL_SEGMENTS:
		var turn: Basis = Basis(Vector3.UP, TAU * i / WALL_SEGMENTS)
		var place: Transform3D = Transform3D(
				turn, turn * Vector3(0.0, wall_height * 0.5, middle))
		if not meshes.is_empty():
			_add_part(_walls, meshes[i % meshes.size()], place)
		_add_shape(_walls, size, place)


## Sans propriétaire, ces nœuds ne sont pas enregistrés dans la scène.
func _add_part(body: Node3D, mesh: Mesh, place: Transform3D) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.transform = place
	body.add_child(part)


func _add_shape(body: Node3D, size: Vector3, place: Transform3D) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.transform = place
	body.add_child(shape)


func _queue_rebuild() -> void:
	if is_node_ready() and not _is_rebuild_queued:
		_is_rebuild_queued = true
		_rebuild.call_deferred()


func _set_radius(value: float) -> void:
	radius = value
	_queue_rebuild()


func _set_wall_height(value: float) -> void:
	wall_height = value
	_queue_rebuild()
