class_name CarTrim
extends RefCounted
## Finitions ajoutées à toutes les carrosseries : ailes galbées, joints de vitres, cerclages
## des feux, calandre, capteurs et rivets. Calculées d'après les pièces de chaque modèle.
##
## Chaque détail est l'enfant de la pièce qui le porte : il plie et tombe avec elle.

const DARK: Material = preload("res://resources/materials/dark.tres")
const CHROME: Material = preload("res://resources/materials/rim.tres")
const TAIL: Material = preload("res://resources/materials/tail.tres")

## Rangs des faces d'une boîte dans SoftBox.
const TOP: int = 0
const FRONT: int = 2
const BACK: int = 3
const LEFT: int = 4
const RIGHT: int = 5

## Vitres, et face où court leur joint.
const WINDOWS: Dictionary[String, int] = {
	"Windshield": FRONT, "RearWindow": BACK, "WindowFrontLeft": LEFT, "WindowRearLeft": LEFT,
	"WindowFrontRight": RIGHT, "WindowRearRight": RIGHT,
}
const LIGHTS: Dictionary[String, int] = {
	"HeadlightLeft": FRONT, "HeadlightRight": FRONT, "TailLightLeft": BACK, "TailLightRight": BACK,
}
const SEAL_RADIUS: float = 0.011
const BEZEL_RADIUS: float = 0.008
const HEATING_LINES: int = 6
const GRILLE_BARS: int = 17

## Flanc des ailes : position (x) et bas (y), puis jeu autour du pneu (m).
const FENDER_SIDE: float = 0.888
const FENDER_BOTTOM: float = 0.3
const TIRE_GAP: float = 0.055
const LINER_DEPTH: float = 0.32
## Bords d'un flanc d'aile, par rapport à l'essieu : côté portière, puis côté pare-chocs (m).
const FENDER_EDGES: Vector2 = Vector2(0.445, 0.5)

## Tôle qui ferme l'aile côté pare-chocs (m).
const CAP_SIZE: Vector3 = Vector3(0.27, 0.27, 0.06)

const RIVET_RADIUS: float = 0.0115
const RIVET_SPACING: float = 0.13
const RIVET_INSET: float = 0.05

const DRESSED_META: StringName = &"is_dressed"


## À appeler avant que les dégâts ne relèvent les pièces de la carrosserie.
static func dress(body: CarBody, specs: CarSpecs) -> void:
	if body.has_meta(DRESSED_META):
		return
	body.set_meta(DRESSED_META, true)
	for path: String in WINDOWS:
		_frame(body, path, WINDOWS[path], SEAL_RADIUS, DARK)
	for path: String in LIGHTS:
		_frame(body, path, LIGHTS[path], BEZEL_RADIUS, CHROME)
	_add_heating_lines(body)
	_add_grille(body)
	if body.has_round_arches:
		_add_arches(body, specs)
		_add_bumper_details(body)
	for path: String in body.riveted_parts:
		_add_rivets(body, path, body.riveted_parts[path])


## Pièce de la carrosserie, ou null si ce modèle ne la montre pas.
static func _part(body: CarBody, path: String) -> MeshInstance3D:
	var part: MeshInstance3D = body.get_node_or_null(path)
	if not part or not CrumpledMesh.can_crumple(part.mesh):
		return null
	var node: Node3D = part
	while node != body:
		if not node.visible:
			return null
		node = node.get_parent_node_3d()
	return part


## Quatre coins d'une face, dans l'ordre du tour.
static func _face(part: MeshInstance3D, face: int) -> PackedVector3Array:
	var corners: PackedVector3Array = SoftBox.corners_of(part.mesh)
	var result: PackedVector3Array = []
	for i: int in 4:
		result.append(corners[TaperedBoxMesh.FACE_CORNERS[face * 4 + i]])
	return result


static func _frame(
		body: CarBody, path: String, face: int, radius: float, material: Material
) -> void:
	var part: MeshInstance3D = _part(body, path)
	if not part:
		return
	var corners: PackedVector3Array = _face(part, face)
	var merger: MeshMerger = MeshMerger.new()
	for i: int in 4:
		_add_rod(merger, corners[i], corners[(i + 1) % 4], radius)
	_attach(part, "Frame", merger, material)


## Fils chauffants de la lunette.
static func _add_heating_lines(body: CarBody) -> void:
	var part: MeshInstance3D = _part(body, "RearWindow")
	if not part:
		return
	var corners: PackedVector3Array = _face(part, BACK)
	var merger: MeshMerger = MeshMerger.new()
	for i: int in HEATING_LINES:
		var height: float = lerpf(0.2, 0.85, float(i) / (HEATING_LINES - 1))
		var from: Vector3 = corners[0].lerp(corners[3], height)
		var to: Vector3 = corners[1].lerp(corners[2], height)
		_add_rod(merger, from.lerp(to, 0.08), from.lerp(to, 0.92), 0.0022)
	_attach(part, "Heating", merger, DARK)


## Barreaux verticaux devant l'entrée d'air.
static func _add_grille(body: CarBody) -> void:
	var part: MeshInstance3D = _part(body, "Paint/Nose/Grille")
	if not part:
		return
	var corners: PackedVector3Array = _face(part, FRONT)
	var merger: MeshMerger = MeshMerger.new()
	for i: int in GRILLE_BARS:
		var share: float = (i + 0.5) / GRILLE_BARS
		_add_rod(merger, corners[0].lerp(corners[1], share), corners[3].lerp(corners[2], share),
				0.0045)
	_attach(part, "Bars", merger, CHROME)


static func _add_arches(body: CarBody, specs: CarSpecs) -> void:
	var gap: float = specs.wheel_radius + TIRE_GAP
	var opening: Vector2 = Vector2(gap / specs.body_scale.z, gap / specs.body_scale.y)
	var axle: float = (specs.wheel_radius - body.lift) / specs.body_scale.y
	for end: String in ["Front", "Rear"]:
		for side: String in ["Left", "Right"]:
			var fender: MeshInstance3D = _part(body, "Paint/Fender%s%s" % [end, side])
			if not fender:
				continue
			for old: String in ["ArchFront", "ArchRear", "Lip"]:
				(fender.get_node(old) as Node3D).hide()
			var is_left: bool = side == "Left"
			var is_front: bool = end == "Front"
			var hub: Vector3 = Vector3(
					FENDER_SIDE if is_left else -FENDER_SIDE, axle, fender.position.z)
			var back: float = FENDER_EDGES.x if is_front else FENDER_EDGES.y
			var front: float = FENDER_EDGES.y if is_front else FENDER_EDGES.x
			# Une grande roue repousse les bords, sans quoi le panneau se retournerait.
			var panel: Array = ArchPanel.build(opening,
					-maxf(back, opening.x + 0.02), maxf(front, opening.x + 0.02),
					FENDER_BOTTOM - axle, fender.position.y + 0.02 - axle, is_left)
			_attach_arrays(fender, "Arch", panel, null, hub - fender.position)
			var cap: BoxMesh = BoxMesh.new()
			cap.size = CAP_SIZE
			var toward: float = 1.0 if is_front else -1.0
			_attach_arrays(fender, "Cap", _flat_box(cap), null, Vector3(
					hub.x - signf(hub.x) * CAP_SIZE.x * 0.5 - fender.position.x,
					0.03 - CAP_SIZE.y * 0.5, toward * (FENDER_EDGES.y - CAP_SIZE.z * 0.5)))
			_attach_arrays(fender, "Liner", ArchPanel.build_liner(opening, LINER_DEPTH, is_left),
					DARK, hub - fender.position)


## Capteurs, catadioptres, crochet et éclairage de plaque.
static func _add_bumper_details(body: CarBody) -> void:
	for path: String in ["Paint/Nose", "Paint/Tail"]:
		var part: MeshInstance3D = _part(body, path)
		if not part:
			continue
		var is_front: bool = path == "Paint/Nose"
		var corners: PackedVector3Array = _face(part, FRONT if is_front else BACK)
		var out: Vector3 = Vector3.BACK if is_front else Vector3.FORWARD
		var sensors: MeshMerger = MeshMerger.new()
		for share: float in [0.1, 0.34, 0.66, 0.9] as Array[float]:
			var place: Vector3 = _on_face(corners, share, 0.68 if is_front else 0.35)
			_add_rod(sensors, place - out * 0.01, place + out * 0.004, 0.0115, true)
		_attach(part, "Sensors", sensors, DARK)
		if is_front:
			continue
		var reflectors: MeshMerger = MeshMerger.new()
		for share: float in [0.07, 0.93] as Array[float]:
			var place: Vector3 = _on_face(corners, share, 0.2)
			var plate: BoxMesh = BoxMesh.new()
			plate.size = Vector3(0.09, 0.028, 0.016)
			reflectors.add(SoftShape.of(plate), Transform3D(Basis.IDENTITY, place))
		_attach(part, "Reflectors", reflectors, TAIL)


## Rangée de rivets autour d'une face.
static func _add_rivets(body: CarBody, path: String, face: int) -> void:
	var part: MeshInstance3D = _part(body, path)
	if not part:
		return
	var corners: PackedVector3Array = _face(part, face)
	var out: Vector3 = (corners[3] - corners[1]).cross(corners[2] - corners[0]).normalized()
	var center: Vector3 = (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
	var merger: MeshMerger = MeshMerger.new()
	for i: int in 4:
		var from: Vector3 = corners[i].move_toward(center, RIVET_INSET * sqrt(2.0))
		var to: Vector3 = corners[(i + 1) % 4].move_toward(center, RIVET_INSET * sqrt(2.0))
		var count: int = maxi(roundi(from.distance_to(to) / RIVET_SPACING), 1)
		for step: int in count:
			var place: Vector3 = from.lerp(to, float(step) / count)
			_add_rod(merger, place - out * 0.004, place + out * 0.007, RIVET_RADIUS, true)
	_attach(part, "Rivets%d" % face, merger, CHROME)


## Point d'une face : `across` d'un bord à l'autre, `up` du bas vers le haut.
static func _on_face(corners: PackedVector3Array, across: float, up: float) -> Vector3:
	return corners[3].lerp(corners[2], across).lerp(corners[0].lerp(corners[1], across), up)


static func _add_rod(
		merger: MeshMerger, from: Vector3, to: Vector3, radius: float, has_caps: bool = false
) -> void:
	var length: float = from.distance_to(to)
	if length < 0.001:
		return
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = length + radius
	rod.radial_segments = 6
	rod.rings = 0
	rod.cap_top = has_caps
	rod.cap_bottom = false
	var up: Vector3 = (to - from) / length
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	merger.add(rod, Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5))


static func _flat_box(box: BoxMesh) -> Array:
	return SoftShape.of(box).get_meta(MeshMerger.ARRAYS_META)


static func _attach(
		part: MeshInstance3D, name: String, merger: MeshMerger, material: Material
) -> void:
	_attach_arrays(part, name, merger.flat(), material, Vector3.ZERO)


static func _attach_arrays(
		part: MeshInstance3D, name: String, arrays: Array, material: Material, place: Vector3
) -> void:
	var detail: MeshInstance3D = MeshInstance3D.new()
	detail.name = "Trim" + name
	detail.mesh = SoftShape.mesh_of(arrays[0], arrays[1], material)
	detail.layers = part.layers
	detail.position = place
	# Trop fins pour une ombre visible : autant de triangles gagnés.
	if material:
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_child(detail)
