class_name SkidMarks
extends MultiMeshInstance3D
## Traces de pneus au sol. Réserve fixe de segments : les plus anciens sont réutilisés.

const MAX_SEGMENTS: int = 3000
const MIN_LENGTH: float = 0.35
## Au-delà, la voiture a été déplacée : on ne relie pas les deux points.
const MAX_LENGTH: float = 3.0
const WIDTH: float = 0.22
## Hauteur au-dessus du sol, contre le scintillement.
const LIFT: float = 0.015
## Vitesses de glisse où la trace apparaît, puis devient pleinement visible (m/s).
const FAINT_SLIDE: float = 1.0
const FULL_SLIDE: float = 6.0
const MAX_OPACITY: float = 0.75
const DEFAULT_COLOR: Color = Color(0.02, 0.02, 0.02)

var _next: int = 0
## Dernier point de trace de chaque roue. Absent si la roue ne glisse pas.
var _last_points: Dictionary[CarWheel, Vector3] = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX_SEGMENTS
	multimesh.visible_instance_count = 0


## À appeler à chaque tick physique, pour chaque voiture.
func track(car: Car) -> void:
	for wheel: CarWheel in car.wheels:
		var strength: float = smoothstep(FAINT_SLIDE, FULL_SLIDE, wheel.slide_speed)
		if strength < 0.05 or not wheel.is_in_contact():
			_last_points.erase(wheel)
			continue
		var point: Vector3 = wheel.get_contact_point() + wheel.get_contact_normal() * LIFT
		if not _last_points.has(wheel):
			_last_points[wheel] = point
			continue
		var length: float = _last_points[wheel].distance_to(point)
		if length < MIN_LENGTH:
			continue
		if length < MAX_LENGTH:
			_add_segment(_last_points[wheel], point, wheel, strength)
		_last_points[wheel] = point


func _add_segment(from: Vector3, to: Vector3, wheel: CarWheel, strength: float) -> void:
	var along: Vector3 = to - from
	var up: Vector3 = wheel.get_contact_normal()
	var across: Vector3 = up.cross(along).normalized() * WIDTH
	# Léger recouvrement, pour ne pas laisser de jour entre deux segments.
	multimesh.set_instance_transform(
			_next, Transform3D(Basis(across, up, along * 1.08), (from + to) * 0.5))
	var color: Color = wheel.surface.mark_color if wheel.surface else DEFAULT_COLOR
	multimesh.set_instance_color(_next, Color(color, strength * MAX_OPACITY))
	_next = (_next + 1) % MAX_SEGMENTS
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _next)
