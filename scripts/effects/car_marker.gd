class_name CarMarker
extends MeshInstance3D
## Flèche flottante au-dessus d'une voiture : chat, cible, boss ou équipe.

const HEIGHT: float = 2.7

var _material: StandardMaterial3D = StandardMaterial3D.new()


## Marque une voiture, ou change la couleur de sa flèche.
static func mark(car: Car, color: Color, size: float = 1.0) -> void:
	var marker: CarMarker = _of(car)
	if not marker:
		marker = CarMarker.new()
		marker.name = "CarMarker"
		car.add_child(marker)
	marker._material.albedo_color = color
	marker.scale = Vector3.ONE * size
	marker.show()


static func clear(car: Car) -> void:
	if _of(car):
		_of(car).hide()


## Couleur de la flèche, transparente s'il n'y en a pas.
static func color_of(car: Car) -> Color:
	var marker: CarMarker = _of(car)
	return marker._material.albedo_color if marker and marker.visible else Color.TRANSPARENT


static func _of(car: Car) -> CarMarker:
	return car.get_node_or_null(^"CarMarker") as CarMarker


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.42
	cone.bottom_radius = 0.0
	cone.height = 0.8
	cone.radial_segments = 4
	mesh = cone
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = _material


func _physics_process(_delta: float) -> void:
	var car: Car = get_parent()
	global_position = car.global_position + Vector3.UP * HEIGHT
	rotate_y(0.03)
