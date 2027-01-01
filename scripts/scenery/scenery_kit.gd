@tool
class_name SceneryKit
extends RefCounted
## Modèles simples du décor, pour le loin et la qualité basse, assemblés à partir de formes simples. L'origine est au sol.

const STAND_WIDTH: float = 12.0
const STAND_DEPTH: float = 6.4
const STAND_ROWS: int = 5
const STAND_HEIGHT: float = 6.6
const ROW_DEPTH: float = 1.2
const ROW_RISE: float = 0.55
const FIRST_ROW_HEIGHT: float = 1.0
const SEAT_SPACING: float = 0.75
const SEAT_USE: float = 0.7
## Écart entre le toit et le haut des murs d'un immeuble, en part de sa hauteur.
const ROOF_LIFT: float = 0.001
const CROWD_COLORS: PackedColorArray = [
	Color(0.8, 0.2, 0.18), Color(0.2, 0.35, 0.75), Color(0.9, 0.9, 0.88),
	Color(0.95, 0.75, 0.2), Color(0.2, 0.55, 0.3), Color(0.15, 0.15, 0.18),
]


static func conifer() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_cone(0.2, 0.16, 1.6, 5)], [Vector3(0.0, 0.8, 0.0)], _paint(Color(0.32, 0.22, 0.14)))
	_add(mesh, [_cone(1.7, 0.5, 2.0, 7), _cone(1.35, 0.3, 1.9, 7), _cone(0.95, 0.0, 2.0, 7)],
			[Vector3(0.0, 2.2, 0.0), Vector3(0.0, 3.7, 0.0), Vector3(0.0, 5.2, 0.0)], _tinted())
	return mesh


static func leafy_tree() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_cone(0.25, 0.16, 2.4, 5)], [Vector3(0.0, 1.2, 0.0)], _paint(Color(0.36, 0.26, 0.17)))
	_add(mesh, [_ball(1.8, 2.8), _ball(1.2, 1.9)],
			[Vector3(0.0, 3.5, 0.0), Vector3(0.9, 4.4, 0.4)], _tinted())
	return mesh


static func cactus() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_cone(0.32, 0.28, 3.6, 7), _box(1.1, 0.3, 0.3), _cone(0.2, 0.18, 1.3, 6),
			_box(0.9, 0.3, 0.3), _cone(0.2, 0.18, 1.0, 6)],
			[Vector3(0.0, 1.8, 0.0), Vector3(0.65, 1.6, 0.0), Vector3(1.1, 2.1, 0.0),
			Vector3(-0.55, 2.1, 0.0), Vector3(-0.9, 2.5, 0.0)], _tinted())
	return mesh


static func rock() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_ball(1.2, 1.5), _ball(0.7, 1.0)],
			[Vector3(0.0, 0.3, 0.0), Vector3(1.1, 0.15, 0.4)], _tinted())
	return mesh


## Immeuble, dans une boîte unité posée au sol.
static func building() -> ArrayMesh:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/scenery/building.gdshader")
	var mesh: ArrayMesh = ArrayMesh.new()
	# Les murs, puis le toit : les fenêtres de la façade réaliste ne le couvrent pas.
	var walls: BoxMesh = _box(1.0, 1.0, 1.0)
	var roof: QuadMesh = QuadMesh.new()
	roof.orientation = PlaneMesh.FACE_Y
	_add(mesh, [walls], [Vector3(0.0, 0.5, 0.0)], material)
	_add(mesh, [roof], [Vector3(0.0, 1.0 + ROOF_LIFT, 0.0)], material)
	var edges: ArrayMesh = SceneryWorks.rooftop()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, edges.surface_get_arrays(0))
	mesh.surface_set_material(2, edges.surface_get_material(0))
	SurfaceLook.dress_mesh(mesh, [[material, FacadeMaterial.shared()], [material, _tinted()]])
	return mesh


## Module de tribune, tourné vers +Z. Les gradins montent vers -Z depuis l'origine.
static func grandstand() -> ArrayMesh:
	var rows: Array[Mesh] = []
	var row_places: Array[Vector3] = []
	for row: int in STAND_ROWS:
		var height: float = FIRST_ROW_HEIGHT + ROW_RISE * row
		rows.append(_box(STAND_WIDTH, height, ROW_DEPTH))
		row_places.append(Vector3(0.0, height * 0.5, -ROW_DEPTH * (row + 0.5)))
	rows.append(_box(STAND_WIDTH, STAND_HEIGHT, 0.2))
	row_places.append(Vector3(0.0, STAND_HEIGHT * 0.5, -STAND_DEPTH + 0.1))
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, rows, row_places, _paint(Color(0.55, 0.56, 0.6)))
	_add(mesh, [_box(STAND_WIDTH, 0.18, 5.4)], [Vector3(0.0, STAND_HEIGHT, -STAND_DEPTH + 2.6)],
			_tinted())
	return mesh


static func spectator() -> ArrayMesh:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/scenery/crowd.gdshader")
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_box(0.42, 0.75, 0.3)], [Vector3(0.0, 0.37, 0.0)], material)
	return mesh


## Places occupées d'un module de tribune, dans le repère du module.
static func seats(random: RandomNumberGenerator) -> PackedVector3Array:
	var places: PackedVector3Array = []
	for row: int in STAND_ROWS:
		for seat: int in int(STAND_WIDTH / SEAT_SPACING):
			if random.randf() < SEAT_USE:
				places.append(Vector3(
						(seat + 0.5) * SEAT_SPACING - STAND_WIDTH * 0.5,
						FIRST_ROW_HEIGHT + ROW_RISE * row,
						-ROW_DEPTH * (row + 0.5) + random.randf_range(-0.2, 0.2)))
	return places


## Garage des stands, tourné vers +Z, large de `width` mètres.
static func garage(width: float) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_box(width, 4.6, 7.0)], [Vector3(0.0, 2.3, -3.5)], _paint(Color(0.8, 0.81, 0.84)))
	_add(mesh, [_box(width * 0.62, 3.2, 0.1)], [Vector3(0.0, 1.6, 0.02)],
			_paint(Color(0.12, 0.13, 0.16)))
	_add(mesh, [_box(width, 0.5, 8.0)], [Vector3(0.0, 4.8, -3.0)], _tinted())
	return mesh


## Panneau publicitaire, tourné vers +Z.
static func billboard() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_box(0.25, 3.0, 0.25), _box(0.25, 3.0, 0.25)],
			[Vector3(-2.6, 1.5, -0.2), Vector3(2.6, 1.5, -0.2)], _paint(Color(0.2, 0.2, 0.22)))
	_add(mesh, [_box(8.0, 2.4, 0.2)], [Vector3(0.0, 3.0, 0.0)], _tinted())
	return mesh


## Mât d'éclairage, projecteurs vers +Z.
static func floodlight() -> ArrayMesh:
	var lamp: StandardMaterial3D = _paint(Color(1.0, 0.97, 0.88))
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.95, 0.8)
	var mesh: ArrayMesh = ArrayMesh.new()
	_add(mesh, [_cone(0.35, 0.22, 16.0, 8), _box(4.4, 2.4, 0.3)],
			[Vector3(0.0, 8.0, 0.0), Vector3(0.0, 16.6, 0.0)], _paint(Color(0.3, 0.31, 0.34)))
	var lamps: Array[Mesh] = []
	var places: Array[Vector3] = []
	for i: int in 6:
		lamps.append(_box(1.0, 0.8, 0.1))
		places.append(Vector3((i % 3 - 1) * 1.35, 16.1 if i < 3 else 17.1, 0.2))
	_add(mesh, lamps, places, lamp)
	return mesh


## Ajoute une surface regroupant plusieurs formes du même matériau.
static func _add(
		mesh: ArrayMesh, shapes: Array[Mesh], places: Array[Vector3], material: Material
) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	for i: int in shapes.size():
		tool.append_from(shapes[i], 0, Transform3D(Basis.IDENTITY, places[i]))
	tool.set_material(material)
	tool.commit(mesh)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(x, y, z)
	return box


static func _cone(bottom: float, top: float, height: float, sides: int) -> CylinderMesh:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.bottom_radius = bottom
	cone.top_radius = top
	cone.height = height
	cone.radial_segments = sides
	cone.rings = 0
	return cone


static func _ball(radius: float, height: float) -> SphereMesh:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = radius
	ball.height = height
	ball.radial_segments = 8
	ball.rings = 4
	return ball


static func _paint(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


## Matériau qui prend la teinte de chaque exemplaire.
static func _tinted() -> StandardMaterial3D:
	var material: StandardMaterial3D = _paint(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	return material
