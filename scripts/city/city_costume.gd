class_name CityCostume
extends MeshInstance3D
## Carrosserie des années 80 posée sur une voiture qui roule, à la place de la sienne. Elle se
## cabosse au point d'impact. Enfant de la voiture.

const DENT_REACH: float = 1.25
const MAX_DENT: float = 0.32

var _kind: CityCars.Kind
var _intact: Array = []
var _points: PackedVector3Array = []
var _is_dirty: bool = false

@onready var _car: Car = get_parent()


func _init(kind: CityCars.Kind = CityCars.Kind.SEDAN) -> void:
	_kind = kind


func _ready() -> void:
	_car.batch.hide()
	position = Vector3(0.0, -_car.specs.center_of_mass_height,
			_car.specs.wheelbase * (0.5 - _car.specs.front_weight_ratio))
	_intact = CityCars.driven(_kind).surface_get_arrays(0)
	material_override = CityBuildings.material()
	_reset()
	_car.damage.battered.connect(_dent)
	_car.damage.repaired.connect(_reset)
	_car.broke_down.connect(_rebuild)


func _process(_delta: float) -> void:
	if _is_dirty:
		_rebuild()


func _reset() -> void:
	_points = (_intact[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	_is_dirty = true


## Enfonce la tôle autour du point touché.
func _dent(strain: float, direction: Vector3) -> void:
	var size: Vector3 = CityCars.SIZES[_kind]
	var hit: Vector3 = Vector3(direction.x * size.x * 0.5, size.y * 0.45, direction.z * size.z * 0.5)
	if _car.contact_point != Vector3.ZERO:
		var contact: Vector3 = _car.contact_point - position
		hit = Vector3(contact.x, clampf(contact.y, 0.3, size.y), contact.z)
	var depth: float = clampf(strain * 1.6, 0.03, MAX_DENT)
	for i: int in _points.size():
		var share: float = 1.0 - _points[i].distance_to(hit) / DENT_REACH
		if share > 0.0:
			# Chaque point s'enfonce un peu différemment : la tôle se plisse.
			var crease: float = 0.65 + 0.35 * sin(_points[i].y * 21.0 + _points[i].x * 17.0 + _points[i].z * 13.0)
			_points[i] -= direction * depth * share * crease
	_is_dirty = true


func _rebuild() -> void:
	_is_dirty = false
	var arrays: Array = _intact.duplicate()
	var colors: PackedColorArray = []
	colors.resize(_points.size())
	colors.fill(_car.paint_color)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_COLOR] = colors
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = made
