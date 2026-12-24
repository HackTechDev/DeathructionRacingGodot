@tool
class_name Arena
extends Node3D
## Arène ronde ou en étoile : sol plat, enceinte et obstacles.
##
## Pour l'éditer : changer le rayon ou les branches dans l'inspecteur, et déplacer, dupliquer ou supprimer
## les enfants de `Obstacles`. Le sol et l'enceinte sont générés, donc pas enregistrés.

const WALL_SEGMENTS: int = 48
const SEGMENTS_PER_BRANCH: int = 16
const WALL_THICKNESS: float = 1.0
const GROUND_DEPTH: float = 10.0
## Distance des départs à l'enceinte (m).
const SPAWN_MARGIN: float = 14.0

@export var display_name: String = "Arène"
@export_multiline var description: String = ""
@export_range(30.0, 200.0, 1.0, "suffix:m") var radius: float = 60.0: set = _set_radius
## Nombre de branches de l'étoile. 0 = arène ronde.
@export_range(0, 8) var branches: int = 0: set = _set_branches
## Creux entre les branches, en part du rayon.
@export_range(0.0, 0.7, 0.05) var branch_depth: float = 0.4: set = _set_branch_depth
@export_range(0.5, 6.0, 0.1, "suffix:m") var wall_height: float = 1.6: set = _set_wall_height
@export var wall_colors: PackedColorArray = [Color(0.75, 0.16, 0.1), Color(0.85, 0.85, 0.85)]
@export var ground_material: Material
## Gradins et mâts d'éclairage autour de l'enceinte.
@export var has_scenery: bool = true: set = _set_has_scenery

var _is_rebuild_queued: bool = false
var _scenery: ArenaScenery

@onready var _ground: SurfaceBody = $Ground
@onready var _walls: StaticBody3D = $Walls
@onready var _obstacles: Node3D = $Obstacles


func _ready() -> void:
	_rebuild()


## Départ n° `index` sur `count`, réparti sur le pourtour et tourné vers le centre.
func spawn_transform(index: int, count: int) -> Transform3D:
	var outward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * index / count)
	return global_transform * Transform3D(
			Basis.looking_at(outward), outward * (extent_towards(outward) - SPAWN_MARGIN))


## Distance du centre à l'enceinte dans la direction d'un point du repère de l'arène.
func extent_towards(place: Vector3) -> float:
	return _extent_at(atan2(place.x, place.z))


## Distance libre entre un point du repère de l'arène et l'enceinte, négative au-delà.
func wall_margin(place: Vector3) -> float:
	var angle: float = atan2(place.x, place.z)
	var extent: float = _extent_at(angle)
	var gap: float = extent - Vector2(place.x, place.z).length()
	if branches == 0:
		return gap
	# Une paroi oblique est plus proche que sa distance mesurée vers le centre.
	var slope: float = radius * branch_depth * 0.5 * branches * sin(branches * angle) / extent
	return gap / sqrt(1.0 + slope * slope)


func obstacles() -> Array[ArenaObstacle]:
	var result: Array[ArenaObstacle] = []
	for child: Node in _obstacles.get_children():
		if child is ArenaObstacle:
			result.append(child as ArenaObstacle)
	return result


## Plaques au sol : huile, glace, bandes de turbo.
func patches() -> Array[GroundPatch]:
	var result: Array[GroundPatch] = []
	for child: Node in _children_of(^"Patches"):
		if child is GroundPatch:
			result.append(child as GroundPatch)
	return result


## Boules, scies et presses.
func movers() -> Array[MovingObstacle]:
	var result: Array[MovingObstacle] = []
	for child: Node in _children_of(^"Movers"):
		if child is MovingObstacle:
			result.append(child as MovingObstacle)
	return result


## Enfants d'un nœud que toutes les arènes n'ont pas.
func _children_of(path: NodePath) -> Array[Node]:
	return get_node(path).get_children() if has_node(path) else [] as Array[Node]


## Empreinte de l'arène : elle change si les temps ne sont plus comparables.
## Utilisable avant que l'arène soit dans la scène.
func signature() -> int:
	var layout: Array = [radius]
	if branches > 0:
		layout.append_array([branches, branch_depth])
	for child: Node in $Obstacles.get_children():
		if child is ArenaObstacle:
			var obstacle: ArenaObstacle = child
			layout.append_array([obstacle.transform, obstacle.avoid_radius])
	for patch: GroundPatch in patches():
		layout.append_array([patch.transform, patch.size, patch.surface.resource_path])
	for mover: MovingObstacle in movers():
		layout.append_array([mover.transform, mover.travel, mover.period, mover.scene_file_path])
	return hash(layout)


## Contour, pour les cartes.
func outline() -> PackedVector3Array:
	var points: PackedVector3Array = []
	for i: int in _segment_count():
		var angle: float = TAU * i / _segment_count()
		points.append(Vector3(sin(angle), 0.0, cos(angle)) * _extent_at(angle))
	return points


## Une branche pointe vers +Z, les autres se répartissent autour.
func _extent_at(angle: float) -> float:
	if branches == 0:
		return radius
	return radius * (1.0 - branch_depth * (1.0 - cos(branches * angle)) * 0.5)


func _segment_count() -> int:
	return branches * SEGMENTS_PER_BRANCH if branches > 0 else WALL_SEGMENTS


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
	_build_scenery()


func _build_scenery() -> void:
	if _scenery:
		_scenery.free()
		_scenery = null
	if has_scenery:
		_scenery = ArenaScenery.new()
		add_child(_scenery)
		_scenery.build(radius + WALL_THICKNESS, wall_colors)


func _build_walls() -> void:
	var materials: Array[StandardMaterial3D] = []
	for color: Color in wall_colors:
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		materials.append(material)
	var count: int = _segment_count()
	for i: int in count:
		var start: Vector3 = _wall_corner(i - 0.5, count)
		var end: Vector3 = _wall_corner(i + 0.5, count)
		var along: Vector3 = (end - start).normalized()
		var outward: Vector3 = Vector3.UP.cross(along) * -1.0
		# Un peu long, pour que les panneaux se recouvrent aux angles.
		var length: float = start.distance_to(end) + 2.0 * WALL_THICKNESS * tan(PI / count)
		var size: Vector3 = Vector3(length, wall_height, WALL_THICKNESS)
		var place: Transform3D = Transform3D(
				Basis(along, Vector3.UP, outward),
				(start + end) * 0.5 + outward * WALL_THICKNESS * 0.5
				+ Vector3.UP * wall_height * 0.5)
		if not materials.is_empty():
			var box: BoxMesh = BoxMesh.new()
			box.size = size
			box.material = materials[i % materials.size()]
			_add_part(_walls, box, place)
		_add_shape(_walls, size, place)


## Coin de l'enceinte. Repoussé pour que le milieu des panneaux touche le contour.
func _wall_corner(index: float, count: int) -> Vector3:
	var angle: float = TAU * index / count
	return Vector3(sin(angle), 0.0, cos(angle)) * _extent_at(angle) / cos(PI / count)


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


func _set_branches(value: int) -> void:
	branches = value
	_queue_rebuild()


func _set_branch_depth(value: float) -> void:
	branch_depth = value
	_queue_rebuild()


func _set_wall_height(value: float) -> void:
	wall_height = value
	_queue_rebuild()


func _set_has_scenery(value: bool) -> void:
	has_scenery = value
	_queue_rebuild()
