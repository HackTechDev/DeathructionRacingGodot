class_name PropLook
extends RefCounted
## Habille les morceaux d'un objet destructible : planches, sculptures de pneu, bandes
## réfléchissantes. Chaque morceau garde sa place, sa taille et sa couleur.

enum Kind { PLAIN, CRATE, TIRES, CONE, BOARDS }

const STEEL: Color = Color(0.68, 0.7, 0.73)
const RUBBER: Color = Color(0.1, 0.1, 0.11)
const AMBER: Color = Color(1.0, 0.55, 0.1)
const PLANKS: int = 5
const TREAD_BLOCKS: int = 18

static var _known: Dictionary[Mesh, ArrayMesh] = {}


static func dress(pieces: Array[MeshInstance3D], kind: Kind) -> void:
	if kind == Kind.PLAIN:
		return
	for piece: MeshInstance3D in pieces:
		if not _known.has(piece.mesh):
			_known[piece.mesh] = _detail(piece.mesh, kind)
		piece.mesh = _known[piece.mesh]


static func _detail(mesh: Mesh, kind: Kind) -> ArrayMesh:
	var model: SceneryModel = SceneryModel.new()
	var color: Color = (mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
	var size: Vector3 = mesh.get_aabb().size
	match kind:
		Kind.CRATE:
			_add_planks(model, size, color)
		Kind.TIRES:
			_add_tire(model, size, color)
		Kind.CONE:
			_add_cone(model, mesh, size, color)
		Kind.BOARDS:
			_add_board(model, size, color)
	return model.build()


## Panneau de planches à joints creux, cloué sur deux tasseaux.
static func _add_planks(model: SceneryModel, size: Vector3, color: Color) -> void:
	var thin: int = size.min_axis_index()
	var along: int = size.max_axis_index()
	var across: int = 3 - thin - along
	# Une traverse est une seule planche.
	var count: int = PLANKS if size[across] > 0.5 else 1
	var width: float = size[across] / count
	for i: int in count:
		var plank: Vector3 = size
		plank[across] = width - (0.018 if count > 1 else 0.0)
		plank[thin] = size[thin] * (0.8 if i % 2 == 0 else 1.0)
		var place: Vector3 = Vector3.ZERO
		place[across] = (i - (count - 1) * 0.5) * width
		model.box(plank, place, color * (0.86 + 0.09 * ((i * 3) % 4)))
		for end: float in [1.0, -1.0] as Array[float]:
			for face: float in [1.0, -1.0] as Array[float]:
				var nail: Vector3 = place
				nail[along] = end * (size[along] * 0.5 - 0.07)
				nail[thin] = face * size[thin] * 0.5
				model.box(Vector3.ONE * 0.022, nail, STEEL)
	if count == 1:
		return
	var core: Vector3 = size * 0.98
	core[thin] = size[thin] * 0.4
	model.box(core, Vector3.ZERO, color * 0.45)


## Pneu couché : flancs bombés, jante vide, et pavés de gomme tout autour.
static func _add_tire(model: SceneryModel, size: Vector3, color: Color) -> void:
	var outer: float = size.x * 0.5
	var half: float = size.y * 0.5
	var inner: float = outer * 0.5
	var profile: PackedVector2Array = [
		Vector2(inner, half * 0.45), Vector2(inner * 1.08, half * 0.8),
		Vector2(outer * 0.78, half), Vector2(outer * 0.93, half * 0.8),
		Vector2(outer * 0.95, 0.0), Vector2(outer * 0.93, -half * 0.8),
		Vector2(outer * 0.78, -half), Vector2(inner * 1.08, -half * 0.8),
		Vector2(inner, -half * 0.45), Vector2(inner * 1.1, 0.0), Vector2(inner, half * 0.45)]
	var slopes: PackedVector2Array = []
	for point: Vector2 in profile:
		slopes.append(Vector2(point.x - outer * 0.74, point.y * 1.6).normalized())
	var turned: Array = Lathe.turn(profile, slopes, 20)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = turned[0]
	arrays[Mesh.ARRAY_NORMAL] = turned[1]
	model.add(arrays, Transform3D.IDENTITY, color, SceneryModel.Finish.PAINT)
	for i: int in TREAD_BLOCKS:
		var angle: float = TAU * i / TREAD_BLOCKS
		var way: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var side: float = 1.0 if i % 2 == 0 else -1.0
		model.box(Vector3(outer * 0.24, half * 0.75, 0.035),
				way * (outer - 0.022) + Vector3.UP * side * half * 0.38,
				color * 0.8, SceneryModel.Finish.PAINT, Vector3(0.0, angle, 0.0))


## Socle caoutchouté, ou tronçon de cône cerclé d'une bande claire.
static func _add_cone(model: SceneryModel, mesh: Mesh, size: Vector3, color: Color) -> void:
	var cone: CylinderMesh = mesh as CylinderMesh
	if not cone:
		model.box(size, Vector3.ZERO, color)
		model.box(Vector3(size.x * 0.84, size.y, size.z * 0.84), Vector3.UP * 0.014, color * 0.9)
		for x: float in [1.0, -1.0] as Array[float]:
			for z: float in [1.0, -1.0] as Array[float]:
				model.box(Vector3(0.1, 0.04, 0.1),
						Vector3(x * (size.x * 0.5 - 0.04), -0.004, z * (size.z * 0.5 - 0.04)), RUBBER)
		return
	var bottom: float = cone.bottom_radius
	var top: float = cone.top_radius
	model.tube(bottom, top, cone.height, 18, Vector3.ZERO, color)
	var is_upper: bool = top < 0.05
	var band: Color = Color(0.95, 0.4, 0.05) if is_upper else Color(0.92, 0.92, 0.92)
	for share: float in ([0.72] if is_upper else [0.3, 0.62]) as Array[float]:
		var radius: float = lerpf(bottom, top, share) + 0.005
		model.tube(radius + 0.008, radius - 0.008, cone.height * 0.14, 18,
				Vector3.UP * cone.height * (share - 0.5), band)
	if is_upper:
		model.tube(top, top * 0.7, 0.025, 12, Vector3.UP * (cone.height * 0.5 + 0.01), RUBBER)


## Lisse ou panneau encadré et boulonné, avec un catadioptre ; ou pied métallique.
static func _add_board(model: SceneryModel, size: Vector3, color: Color) -> void:
	if size.y > size.x * 3.0:
		model.box(size, Vector3.ZERO, color)
		model.box(Vector3(size.x * 2.6, 0.035, maxf(size.z, 0.34)),
				Vector3.DOWN * (size.y * 0.5 - 0.0175), RUBBER)
		model.box(Vector3(size.x * 1.3, 0.04, size.z * 1.1), Vector3.UP * size.y * 0.5, STEEL)
		return
	model.box(size, Vector3.ZERO, color)
	for side: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(size.x, 0.022, size.z * 1.5),
				Vector3.UP * side * (size.y * 0.5 - 0.011), color * 0.7)
		for face: float in [1.0, -1.0] as Array[float]:
			var bolt: Vector3 = Vector3(side * (size.x * 0.5 - 0.07), 0.0, face * size.z * 0.5)
			model.box(Vector3(0.035, 0.035, 0.02), bolt + Vector3.UP * size.y * 0.28, STEEL)
			model.box(Vector3(0.035, 0.035, 0.02), bolt + Vector3.DOWN * size.y * 0.28, STEEL)
			if size.x > 1.0:
				model.box(Vector3(0.09, 0.07, 0.02),
						Vector3(side * size.x * 0.3, 0.0, face * size.z * 0.5), AMBER)
