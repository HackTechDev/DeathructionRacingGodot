extends Node3D
## Terrain d'essai plat : slalom, murs et repères de distance.

const CONE_COUNT: int = 10
const CONE_SPACING: float = 18.0
const MARKER_SPACING: float = 50.0
const MARKER_COUNT: int = 9

@onready var _car: Car = $Car
@onready var _player: PlayerController = $PlayerController
@onready var _skid_marks: SkidMarks = $SkidMarks
@onready var _spawn: Marker3D = $Spawn


func _ready() -> void:
	Settings.prepare(get_tree())
	_car.controller = _player
	_player.respawn_requested.connect(_respawn_car)
	_car.place_at(_spawn.global_transform)
	for i: int in CONE_COUNT:
		_add_post(Vector3(25.0, 0.0, 30.0 + i * CONE_SPACING), Color(1.0, 0.45, 0.05), 0.9)
	for i: int in MARKER_COUNT:
		_add_post(Vector3(-8.0, 0.0, i * MARKER_SPACING), Color(0.95, 0.95, 0.95), 1.6)


func _physics_process(_delta: float) -> void:
	_skid_marks.track(_car)


## Redresse la voiture sur place, en gardant son cap.
func _respawn_car() -> void:
	var forward: Vector3 = _car.global_basis.z
	var heading: float = atan2(forward.x, forward.z)
	var ground: Vector3 = Vector3(_car.global_position.x, 0.0, _car.global_position.z)
	_car.place_at(Transform3D(Basis(Vector3.UP, heading), ground))


## Repère visuel sans collision.
func _add_post(at: Vector3, color: Color, post_height: float) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.08
	mesh.bottom_radius = 0.25
	mesh.height = post_height
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var post: MeshInstance3D = MeshInstance3D.new()
	post.mesh = mesh
	post.position = at + Vector3.UP * post_height * 0.5
	add_child(post)
