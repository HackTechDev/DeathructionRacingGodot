class_name WheelArt
extends RefCounted
## Construit pneus sculptés et jantes. Chaque maillage est partagé par toutes les voitures.
## L'axe de la roue est Y, comme pour un CylinderMesh.

const SEGMENTS: int = 24
## À partir de ce rayon, un pneu porte des crampons (m).
const OFF_ROAD_RADIUS: float = 0.4
## Creux de la sculpture : pneu de route, puis à crampons (m).
const TREAD_DEPTHS: Vector2 = Vector2(0.01, 0.028)
## Rayons entre lesquels courent les branches (m).
const HUB_RADIUS: float = 0.045
const SPOKE_END: float = 0.215
## Disque de frein, visible entre les branches (m).
const BRAKE_RADII: Vector2 = Vector2(0.118, 0.145)

static var _tires: Dictionary[float, ArrayMesh] = {}
static var _rims: Dictionary[CarSpecs.RimStyle, ArrayMesh] = {}


## `width` : largeur du maillage, que la roue étire ensuite à celle du modèle.
static func tire(radius: float, width: float, material: Material) -> ArrayMesh:
	if not _tires.has(radius):
		_tires[radius] = _build_tire(radius, width)
		_tires[radius].surface_set_material(0, material)
	return _tires[radius]


## Jante d'un dessin donné. `bare` : cylindre nu de la scène, qui donne rayon, largeur et matériau.
static func rim(style: CarSpecs.RimStyle, bare: CylinderMesh) -> ArrayMesh:
	if not _rims.has(style):
		_rims[style] = _build_rim(style, bare)
		_rims[style].surface_set_material(0, bare.material)
	return _rims[style]


static func _build_rim(style: CarSpecs.RimStyle, bare: CylinderMesh) -> ArrayMesh:
	var merger: MeshMerger = MeshMerger.new()
	merger.add(bare, Transform3D.IDENTITY)
	var radius: float = bare.top_radius
	var half: float = bare.height * 0.5
	_add_ring(merger, Vector2(radius - 0.022, radius + 0.008), half + 0.009)
	var has_brake: bool = true
	var nuts: int = 5
	var nut_circle: float = 0.03
	var hub: float = HUB_RADIUS
	match style:
		CarSpecs.RimStyle.STAR:
			_add_spokes(merger, 6, Vector2(0.05, 0.05), half + 0.006)
			nuts = 6
		CarSpecs.RimStyle.STEEL:
			_add_disc(merger, 0.15, half + 0.004, 20)
			_add_spokes(merger, 8, Vector2(0.075, 0.06), half + 0.003)
			hub = 0.07
			nuts = 0
			has_brake = false
		CarSpecs.RimStyle.MULTI:
			_add_spokes(merger, 14, Vector2(0.014, 0.014), half + 0.007)
			has_brake = false
		CarSpecs.RimStyle.FIVE:
			_add_spokes(merger, 5, Vector2(0.05, 0.095), half + 0.007)
			hub = 0.055
		CarSpecs.RimStyle.TWIN:
			for side: float in [-0.13, 0.13] as Array[float]:
				_add_spokes(merger, 5, Vector2(0.02, 0.016), half + 0.007, side)
		CarSpecs.RimStyle.BEADLOCK:
			_add_spokes(merger, 8, Vector2(0.045, 0.03), half + 0.004)
			_add_ring(merger, Vector2(0.2, radius + 0.004), half + 0.016)
			_add_nuts(merger, 16, 0.219, half + 0.024)
		CarSpecs.RimStyle.TRUCK:
			_add_disc(merger, 0.14, half + 0.004, 20)
			_add_spokes(merger, 10, Vector2(0.05, 0.045), half + 0.002)
			_add_disc(merger, 0.05, half + 0.045, 12)
			hub = 0.075
			nuts = 10
			nut_circle = 0.108
			has_brake = false
		CarSpecs.RimStyle.TURBINE:
			_add_spokes(merger, 18, Vector2(0.012, 0.022), half + 0.006, 0.35)
			has_brake = false
			hub = 0.06
	if has_brake:
		_add_ring(merger, BRAKE_RADII, half + 0.003)
	_add_disc(merger, hub, half + 0.014, 14)
	_add_nuts(merger, nuts, nut_circle, half + 0.022)
	return merger.build()


## Branches, de largeur `widths.x` au moyeu et `widths.y` au bord. `lean` les incline.
static func _add_spokes(
		merger: MeshMerger, count: int, widths: Vector2, half: float, lean: float = 0.0
) -> void:
	var spoke: TaperedBoxMesh = TaperedBoxMesh.new()
	spoke.height = SPOKE_END - HUB_RADIUS * 0.6
	spoke.bottom_size = Vector2(half * 2.0, widths.x)
	spoke.top_size = Vector2(half * 2.0, widths.y)
	for i: int in count:
		var angle: float = TAU * i / count
		var foot: Vector3 = _out(angle + lean) * HUB_RADIUS * 0.6
		var out: Vector3 = (_out(angle) * SPOKE_END - foot).normalized()
		merger.add(spoke, Transform3D(Basis(Vector3.UP, out, Vector3.UP.cross(out)),
				foot + out * spoke.height * 0.5))


static func _add_disc(merger: MeshMerger, radius: float, half: float, sides: int) -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = half * 2.0
	disc.radial_segments = sides
	disc.rings = 0
	merger.add(disc, Transform3D.IDENTITY)


static func _add_nuts(merger: MeshMerger, count: int, circle: float, half: float) -> void:
	var nut: CylinderMesh = CylinderMesh.new()
	nut.top_radius = 0.009
	nut.bottom_radius = 0.009
	nut.height = half * 2.0
	nut.radial_segments = 6
	nut.rings = 0
	for i: int in count:
		merger.add(nut, Transform3D(Basis.IDENTITY, _out(TAU * (i + 0.5) / count) * circle))


## Anneau en relief sur les deux faces. `radii` : rayons intérieur et extérieur.
static func _add_ring(merger: MeshMerger, radii: Vector2, half: float) -> void:
	merger.add(_lathe([
		Vector2(radii.x, half - 0.02), Vector2(radii.x, half), Vector2(radii.y, half),
		Vector2(radii.y, half - 0.02),
	]), Transform3D.IDENTITY)
	merger.add(_lathe([
		Vector2(radii.y, -half + 0.02), Vector2(radii.y, -half), Vector2(radii.x, -half),
		Vector2(radii.x, -half + 0.02),
	]), Transform3D.IDENTITY)


static func _out(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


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
			var out: Vector3 = _out(angle)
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
				var out: Vector3 = _out(angle)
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
