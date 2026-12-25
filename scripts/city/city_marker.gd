class_name CityMarker
extends Node3D
## Lieu où s'arrêter : un anneau au sol et une colonne de lumière. Un client peut y attendre.

const RADIUS: float = 4.2
const HEIGHT: float = 26.0
## Quelqu'un attend sur le trottoir, à cette distance du milieu (m).
const CURB: float = 3.6

static var _ring: TorusMesh
static var _column: CylinderMesh

var pin: CityPin
## Ce qu'on peut y faire, dit au joueur qui approche.
var hint: String = ""

var _glow: StandardMaterial3D = StandardMaterial3D.new()
var _person: MeshInstance3D


func _init(place: Transform3D, color: Color, label: String, person: int = -1) -> void:
	transform = place
	pin = CityPin.new(place.origin, color, label)
	if not _ring:
		_ring = TorusMesh.new()
		_ring.inner_radius = RADIUS - 0.3
		_ring.outer_radius = RADIUS
		_ring.rings = 32
		_ring.ring_segments = 6
		_column = CylinderMesh.new()
		_column.top_radius = 0.35
		_column.bottom_radius = 0.35
		_column.height = HEIGHT
		_column.radial_segments = 10
		_column.cap_top = false
		_column.cap_bottom = false
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(color, 0.55)
	_glow.disable_fog = true
	for mesh: Mesh in [_ring, _column] as Array[Mesh]:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = _glow
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.position.y = 0.08 if mesh == _ring else HEIGHT * 0.5 + 5.0
		add_child(part)
	if person >= 0:
		_person = MeshInstance3D.new()
		_person.mesh = CityPeople.walker(person as CityPeople.Walker, CityPeople.Gait.STILL)
		# Tourné vers la chaussée, qui est à gauche de la voie de droite.
		_person.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-CURB, 0.1, 0.0))
		add_child(_person)


func _process(_delta: float) -> void:
	_glow.albedo_color.a = 0.45 + 0.2 * sin(Time.get_ticks_msec() * 0.004)


## Vrai si la voiture est arrêtée dans l'anneau.
func is_served(car: Car) -> bool:
	return has_inside(car) and car.linear_velocity.length() < 1.5


func has_inside(car: Car) -> bool:
	var gap: Vector3 = car.global_position - global_position
	return absf(gap.y) < 4.0 and Vector2(gap.x, gap.z).length() < RADIUS + 0.8
