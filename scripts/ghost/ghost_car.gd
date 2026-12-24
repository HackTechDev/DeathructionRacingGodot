class_name GhostCar
extends Node3D
## Copie translucide d'une voiture, sans physique ni collision.

const COLOR: Color = Color(0.45, 0.8, 1.0)
const OPACITY: float = 0.35
## Le fantôme s'efface quand il se superpose au joueur (m).
const FADE_START: float = 7.0
const FADE_END: float = 2.5

var color: Color = COLOR
var _material: StandardMaterial3D = StandardMaterial3D.new()


## Reprend l'aspect de la voiture, qui doit être intacte.
func copy_car(car: Car) -> void:
	_material.albedo_color = Color(color, OPACITY)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	car.batch.flush()
	var to_car: Transform3D = car.global_transform.affine_inverse()
	for node: Node in car.find_children("*", "MeshInstance3D", true, false):
		var source: MeshInstance3D = node
		if not source.is_visible_in_tree() or not source.mesh:
			continue
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = source.mesh
		part.material_override = _material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.transform = to_car * source.global_transform
		add_child(part)


func fade_near(player_position: Vector3) -> void:
	var distance: float = global_position.distance_to(player_position)
	_material.albedo_color.a = OPACITY * smoothstep(FADE_END, FADE_START, distance)
