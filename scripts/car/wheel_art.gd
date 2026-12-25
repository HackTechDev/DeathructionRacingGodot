class_name WheelArt
extends RefCounted
## Construit pneus sculptés et jantes. Chaque maillage est partagé par toutes les voitures.
## L'axe de la roue est Y, comme pour un CylinderMesh.

const SEGMENTS: int = 24
## À partir de ce rayon, un pneu porte des crampons (m).
const OFF_ROAD_RADIUS: float = 0.4
## Creux de la sculpture : pneu de route, puis à crampons (m).
const TREAD_DEPTHS: Vector2 = Vector2(0.01, 0.028)
const NUT_COUNT: int = 5
const NUT_CIRCLE: float = 0.088

static var _tires: Dictionary[float, ArrayMesh] = {}
static var _rim: ArrayMesh


## `width` : largeur du maillage, que la roue étire ensuite à celle du modèle.
static func tire(radius: float, width: float, material: Material) -> ArrayMesh:
	if not _tires.has(radius):
		_tires[radius] = _build_tire(radius, width)
		_tires[radius].surface_set_material(0, material)
	return _tires[radius]


## Jante complète : `parts` donne la place de chaque pièce d'origine, à laquelle s'ajoutent
## un rebord et les écrous.
static func rim(parts: Dictionary[Mesh, Array], radius: float, width: float,
		material: Material) -> ArrayMesh:
	if _rim:
		return _rim
	var merger: MeshMerger = MeshMerger.new()
	for mesh: Mesh in parts:
		for pose: Transform3D in parts[mesh]:
			merger.add(mesh, pose)
	var nut: CylinderMesh = CylinderMesh.new()
	nut.top_radius = 0.013
	nut.bottom_radius = 0.013
	nut.height = width + 0.03
	nut.radial_segments = 6
	nut.rings = 1
	for i: int in NUT_COUNT:
		var angle: float = TAU * (i + 0.5) / NUT_COUNT
		merger.add(nut, Transform3D(Basis.IDENTITY,
				Vector3(cos(angle), 0.0, sin(angle)) * NUT_CIRCLE))
	var half: float = width * 0.5
	merger.add(_lathe([
		Vector2(radius - 0.024, half - 0.004), Vector2(radius - 0.018, half + 0.009),
		Vector2(radius + 0.004, half + 0.009), Vector2(radius + 0.01, half - 0.004),
	]), Transform3D.IDENTITY)
	merger.add(_lathe([
		Vector2(radius + 0.01, -half + 0.004), Vector2(radius + 0.004, -half - 0.009),
		Vector2(radius - 0.018, -half - 0.009), Vector2(radius - 0.024, -half + 0.004),
	]), Transform3D.IDENTITY)
	_rim = merger.build()
	_rim.surface_set_material(0, material)
	return _rim


static func _build_tire(radius: float, width: float) -> ArrayMesh:
	var is_off_road: bool = radius >= OFF_ROAD_RADIUS
	var depth: float = TREAD_DEPTHS.y if is_off_road else TREAD_DEPTHS.x
	var base: float = radius - depth
	var half: float = width * 0.5
	var merger: MeshMerger = MeshMerger.new()
	# Flancs bombés, épaules arrondies, puis bande de roulement.
	merger.add(_lathe([
		Vector2(0.0, half - 0.012), Vector2(radius * 0.6, half - 0.012),
		Vector2(radius * 0.76, half), Vector2(radius * 0.9, half - 0.004),
		Vector2(base, half - 0.022), Vector2(base, -half + 0.022),
		Vector2(radius * 0.9, -half + 0.004), Vector2(radius * 0.76, -half),
		Vector2(radius * 0.6, -half + 0.012), Vector2(0.0, -half + 0.012),
	]), Transform3D.IDENTITY)
	var count: int = 18 if is_off_road else 30
	var row_width: float = (width - 0.03) / 3.0
	var block: TaperedBoxMesh = TaperedBoxMesh.new()
	var length: float = TAU * radius / count * (0.62 if is_off_road else 0.8)
	# Un pavé, dressé vers l'extérieur : largeur en X, longueur en Z.
	block.bottom_size = Vector2(row_width * 0.86, length)
	block.top_size = Vector2(row_width * 0.78, length * 0.88)
	block.height = depth + 0.006
	for row: int in 3:
		for i: int in count:
			# Les rangées sont décalées d'un demi-pavé.
			var angle: float = TAU * (i + (row % 2) * 0.5) / count
			var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var pose: Basis = Basis(Vector3.UP, out, Vector3.UP.cross(out))
			merger.add(block, Transform3D(pose,
					out * (radius - block.height * 0.5) + Vector3.UP * (row - 1) * row_width))
	return merger.build()


## Surface de révolution autour de Y. `profile` : rayon et hauteur, du haut vers le bas.
static func _lathe(profile: PackedVector2Array) -> ArrayMesh:
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	for i: int in profile.size() - 1:
		var from: Vector2 = profile[i]
		var to: Vector2 = profile[i + 1]
		var slope: Vector2 = Vector2(from.y - to.y, to.x - from.x).normalized()
		for step: int in SEGMENTS:
			var corners: PackedVector3Array = []
			var sides: PackedVector3Array = []
			for angle: float in [
					TAU * step / SEGMENTS, TAU * (step + 1) / SEGMENTS] as Array[float]:
				var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
				corners.append(out * from.x + Vector3.UP * from.y)
				corners.append(out * to.x + Vector3.UP * to.y)
				sides.append(out * slope.x + Vector3.UP * slope.y)
			for index: int in [0, 1, 2, 2, 1, 3] as Array[int]:
				vertices.append(corners[index])
				normals.append(sides[index >> 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
