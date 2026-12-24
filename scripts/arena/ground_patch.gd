@tool
class_name GroundPatch
extends SurfaceBody
## Plaque au sol qui change l'adhérence ou pousse les voitures : huile, glace, turbo.
## À poser librement, à y = 0. Sa forme est générée, donc pas enregistrée.

const DEPTH: float = 0.5
## Dépasse à peine du sol, sans marche sensible pour les roues (m).
const LIFT: float = 0.02

## Largeur et longueur. Une plaque ronde n'utilise que la largeur.
@export var size: Vector2 = Vector2(6.0, 6.0): set = _set_size
@export var is_round: bool = true: set = _set_is_round
@export var material: Material: set = _set_material
@export var map_color: Color = Color(0.2, 0.2, 0.2)


func _ready() -> void:
	_rebuild()


## Coins d'une plaque rectangulaire, dans son repère.
func corners() -> PackedVector3Array:
	var half: Vector2 = size * 0.5
	return [Vector3(-half.x, 0.0, -half.y), Vector3(half.x, 0.0, -half.y),
			Vector3(half.x, 0.0, half.y), Vector3(-half.x, 0.0, half.y)]


func _rebuild() -> void:
	for child: Node in get_children():
		child.free()
	var part: MeshInstance3D = MeshInstance3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	if is_round:
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = size.x * 0.5
		disc.bottom_radius = disc.top_radius
		disc.height = LIFT
		disc.radial_segments = 28
		part.mesh = disc
		var cylinder: CylinderShape3D = CylinderShape3D.new()
		cylinder.radius = disc.top_radius
		cylinder.height = DEPTH
		shape.shape = cylinder
	else:
		var slab: BoxMesh = BoxMesh.new()
		slab.size = Vector3(size.x, LIFT, size.y)
		part.mesh = slab
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(size.x, DEPTH, size.y)
		shape.shape = box
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position.y = LIFT * 0.5
	shape.position.y = LIFT - DEPTH * 0.5
	add_child(part)
	add_child(shape)


func _set_size(value: Vector2) -> void:
	size = value
	_refresh()


func _set_is_round(value: bool) -> void:
	is_round = value
	_refresh()


func _set_material(value: Material) -> void:
	material = value
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		_rebuild()
