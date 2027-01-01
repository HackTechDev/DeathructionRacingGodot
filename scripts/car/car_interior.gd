class_name CarInterior
extends RefCounted
## Habille l'habitacle de chaque modèle d'après la place de ses pièces : aérations, écran,
## console, garnitures et ciel de toit. Vu par les vitres et depuis le siège du pilote.
##
## Une seule pièce par matière : le nombre d'objets à dessiner ne change presque pas.

const SOFT: Material = preload("res://resources/materials/interior.tres")
const DARK: Material = preload("res://resources/materials/dark.tres")
const METAL: Material = preload("res://resources/materials/rim.tres")
const CLOTH: Material = preload("res://resources/materials/upholstery.tres")
const SCREEN: Material = preload("res://resources/materials/screen.tres")
const ICON: Material = preload("res://resources/materials/amber.tres")
const MIRROR: Material = preload("res://resources/materials/glass.tres")

const PILLARS: PackedStringArray = [
	"PillarALeft", "PillarARight", "PillarBLeft", "PillarBRight", "PillarCLeft", "PillarCRight",
	"PillarDLeft", "PillarDRight",
]
## Épaisseur des garnitures, vers l'intérieur (m).
const LINING: float = 0.012
## Du moyeu du volant aux compteurs, puis au plancher, au moins (m).
const WHEEL_GAP: float = 0.1
const WHEEL_LIFT: float = 0.03

var _body: CarBody
var _mergers: Dictionary[Material, MeshMerger] = {}


## À appeler avant que les dégâts ne relèvent les pièces de la carrosserie.
static func dress(body: CarBody) -> void:
	if has_dash(body):
		CarInterior.new()._furnish(body)
	_line_pillars(body)
	_line_roof(body)


## Faux pour un engin sans planche de bord, comme le buggy.
static func has_dash(body: CarBody) -> bool:
	return (body.get_node(^"Interior") as Node3D).visible \
			and (body.get_node(^"Interior/Dash") as Node3D).visible


func _furnish(body: CarBody) -> void:
	_body = body
	_add_dash()
	_add_dials()
	_add_screen()
	_add_console()
	_add_sills()
	_add_mirror()
	_raise_wheel()
	var interior: Node3D = body.get_node(^"Interior")
	for material: Material in _mergers:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.name = "Lining%d" % interior.get_child_count()
		var mesh: ArrayMesh = _mergers[material].build()
		# Dans le maillage : une pièce sans matière prendrait la peinture de la voiture.
		mesh.surface_set_material(0, material)
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		interior.add_child(part)


func _add_dash() -> void:
	var dash: MeshInstance3D = _piece("Dash")
	var box: TaperedBoxMesh = dash.mesh
	var width: float = box.top_size.x
	# Le bas de la planche avance vers le pilote, le haut recule.
	var low: float = -box.bottom_size.y * 0.5
	var high: float = box.top_offset.y - box.top_size.y * 0.5
	var lean: float = atan2(high - low, box.height)
	var face: Transform3D = dash.transform * Transform3D(Basis(Vector3.RIGHT, lean),
			Vector3(0.0, 0.0, (low + high) * 0.5))
	_box(METAL, Vector3(width * 0.97, 0.007, 0.01), face * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.022, 0.0)))
	_box(CLOTH, Vector3(width * 0.97, 0.034, 0.008), face * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.044, 0.0)))
	for place: float in [-0.42, 0.42] as Array[float]:
		_add_vent(face * Transform3D(Basis.IDENTITY, Vector3(width * place, 0.018, 0.0)))
	# Boîte à gants, devant le passager.
	var glovebox: Transform3D = face * Transform3D(Basis.IDENTITY, Vector3(-signf(_body.cockpit_eye.x) * width * 0.25, -0.043, -0.006))
	_box(SOFT, Vector3(width * 0.24, 0.03, 0.008), glovebox)
	_box(METAL, Vector3(0.05, 0.007, 0.012), glovebox * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.006, -0.003)))
	# Couture du dessus, et buse de dégivrage au pied du pare-brise.
	var top: Vector3 = dash.position + Vector3(0.0, box.height * 0.5, box.top_offset.y)
	_box(CLOTH, Vector3(width * 0.94, 0.004, 0.005), _at(top - Vector3(0.0, 0.0, box.top_size.y * 0.3)))
	_box(DARK, Vector3(width * 0.8, 0.005, 0.03), _at(top + Vector3(0.0, 0.0, box.top_size.y * 0.3)))


func _add_vent(place: Transform3D) -> void:
	_box(DARK, Vector3(0.12, 0.05, 0.014), place)
	for i: int in 4:
		_box(METAL, Vector3(0.108, 0.004, 0.014),
				place * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, -0.017 + i * 0.0115, -0.006)))


## Plaque des compteurs. Leurs cadrans, que seul le pilote voit, sont dans Cockpit.
func _add_dials() -> void:
	var dials: MeshInstance3D = _piece("Dials")
	if not dials.visible:
		return
	dials.material_override = DARK
	_box(DARK, Vector3(0.24, 0.105, 0.01), dials.transform)


## Écran central, à la place de la plaque orange, entre deux aérations.
func _add_screen() -> void:
	var screen: MeshInstance3D = _piece("Screen")
	if not screen.visible:
		return
	var size: Vector3 = screen.mesh.get_aabb().size
	var place: Transform3D = screen.transform
	screen.material_override = SCREEN
	_box(DARK, size + Vector3(0.018, 0.018, -0.002), place)
	var out: float = -size.z * 0.5 - 0.001
	for i: int in 3:
		_box(ICON if i == 0 else METAL, Vector3(size.x * 0.2, size.y * 0.09, 0.002),
				place * _at(Vector3(size.x * (0.3 - i * 0.3), -size.y * 0.33, out)))
	_box(METAL, Vector3(size.x * 0.8, size.y * 0.04, 0.002), place * _at(Vector3(0.0, size.y * 0.3, out)))
	# Trois boutons rotatifs dessous.
	for i: int in 3:
		_rod(METAL, 0.013, 0.02, place * Transform3D(Basis(Vector3.RIGHT, PI * 0.5),
				Vector3(size.x * (0.3 - i * 0.3), -size.y * 0.5 - 0.03, -0.012)))


func _add_console() -> void:
	var console: MeshInstance3D = _piece("Console")
	var lever: MeshInstance3D = _piece("Lever")
	if console.visible:
		var size: Vector3 = console.mesh.get_aabb().size
		var top: Vector3 = console.position + Vector3.UP * size.y * 0.5
		for side: float in [-1.0, 1.0] as Array[float]:
			_box(METAL, Vector3(0.006, 0.006, size.z * 0.96), _at(top + Vector3(side * (size.x * 0.5 - 0.006), 0.0, 0.0)))
		# Accoudoir, et frein à main du côté du pilote.
		_box(CLOTH, Vector3(size.x * 0.9, 0.035, size.z * 0.34), _at(top + Vector3(0.0, 0.016, -size.z * 0.32)))
		var brake: Transform3D = Transform3D(Basis(Vector3.RIGHT, 1.25),
				top + Vector3(signf(_body.cockpit_eye.x) * size.x * 0.28, 0.035, size.z * 0.02))
		_rod(DARK, 0.013, 0.15, brake)
		_rod(METAL, 0.008, 0.02, brake * _at(Vector3.UP * 0.08))
	if lever.visible:
		var height: float = lever.mesh.get_aabb().size.y
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.024
		ball.height = 0.05
		ball.radial_segments = 10
		ball.rings = 5
		_merger(DARK).add(ball, lever.transform * _at(Vector3.UP * height * 0.5))
		var boot: CylinderMesh = CylinderMesh.new()
		boot.bottom_radius = 0.045
		boot.top_radius = 0.014
		boot.height = height * 0.5
		boot.radial_segments = 8
		boot.rings = 0
		_merger(CLOTH).add(boot, lever.transform * _at(Vector3.DOWN * height * 0.25))


## Haut des portières : accoudoir et tirette.
func _add_sills() -> void:
	var deck: MeshInstance3D = _piece("Deck")
	if not deck.visible:
		return
	var size: Vector3 = deck.mesh.get_aabb().size
	for side: float in [-1.0, 1.0] as Array[float]:
		var sill: Vector3 = deck.position + Vector3(side * (size.x * 0.5 - 0.005), 0.035, 0.0)
		_box(SOFT, Vector3(0.05, 0.05, size.z * 0.9), _at(sill))
		_box(CLOTH, Vector3(0.008, 0.026, size.z * 0.86), _at(sill - Vector3(side * 0.027, 0.0, 0.0)))
		_box(METAL, Vector3(0.012, 0.012, 0.1), _at(sill + Vector3(-side * 0.032, 0.008, size.z * 0.22)))


func _add_mirror() -> void:
	var mirror: MeshInstance3D = _piece("Mirror")
	if not mirror.visible:
		return
	var size: Vector3 = mirror.mesh.get_aabb().size
	_box(MIRROR, Vector3(size.x * 0.92, size.y * 0.78, 0.004), mirror.transform * _at(Vector3(0.0, 0.0, -size.z * 0.5 - 0.001)))
	_rod(DARK, 0.007, 0.07, mirror.transform * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, size.y * 0.5 + 0.025, 0.02)))


## Le volant dépasse du plancher et de la planche de bord.
func _raise_wheel() -> void:
	var wheel: Node3D = _body.get_node(^"Interior/Wheel")
	var deck: MeshInstance3D = _piece("Deck")
	wheel.position.z = minf(wheel.position.z, _piece("Dials").position.z - WHEEL_GAP)
	if deck.visible:
		wheel.position.y = maxf(wheel.position.y, deck.position.y + deck.mesh.get_aabb().end.y + WHEEL_LIFT)


## Les montants sont peints de tous côtés : on double leur face intérieure.
static func _line_pillars(body: CarBody) -> void:
	for pillar_name: String in PILLARS:
		var pillar: MeshInstance3D = body.get_node_or_null("Cabin/" + pillar_name)
		if not pillar or not pillar.visible or not pillar.mesh is PrimitiveMesh:
			continue
		var inward: Vector3 = Vector3(-signf(pillar.position.x), 0.0, 0.0)
		if pillar_name.begins_with("PillarA"):
			inward.z = -1.0
		elif not pillar_name.begins_with("PillarB"):
			inward.z = 1.0
		var lining: MeshInstance3D = MeshInstance3D.new()
		lining.name = "Lining"
		lining.mesh = pillar.mesh.duplicate()
		(lining.mesh as PrimitiveMesh).material = SOFT
		lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lining.position = pillar.basis.inverse() * inward * LINING
		pillar.add_child(lining)


## Le toit est peint dessous : une garniture le cache, avec ses pare-soleil. Enfants du
## toit, ils en prennent le galbe.
static func _line_roof(body: CarBody) -> void:
	var roof: MeshInstance3D = body.get_node(^"Paint/Roof")
	if not has_dash(body) or not roof.visible or not roof.mesh is TaperedBoxMesh:
		return
	var box: TaperedBoxMesh = roof.mesh
	var size: Vector2 = box.bottom_size - Vector2(0.05, 0.05)
	var under: float = -box.height * 0.5
	_hang(roof, "Lining", Vector3(size.x, 0.006, size.y), Vector3(0.0, under - 0.004, 0.0), CLOTH)
	for side: float in [-1.0, 1.0] as Array[float]:
		_hang(roof, "VisorLeft" if side > 0.0 else "VisorRight", Vector3(size.x * 0.32, 0.01, 0.08),
				Vector3(side * size.x * 0.27, under - 0.011, size.y * 0.5 - 0.06), SOFT)


static func _hang(roof: MeshInstance3D, name: String, size: Vector3, place: Vector3, material: Material) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = name
	part.mesh = mesh
	part.position = place
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roof.add_child(part)


func _piece(name: String) -> MeshInstance3D:
	return _body.get_node("Interior/" + name)


func _merger(material: Material) -> MeshMerger:
	if not _mergers.has(material):
		_mergers[material] = MeshMerger.new()
	return _mergers[material]


func _box(material: Material, size: Vector3, place: Transform3D) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	_merger(material).add(box, place)


func _rod(material: Material, radius: float, height: float, place: Transform3D) -> void:
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = height
	rod.radial_segments = 10
	rod.rings = 0
	_merger(material).add(rod, place)


func _at(place: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, place)
