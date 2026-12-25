class_name ArchPanel
extends RefCounted
## Flanc d'aile galbé, percé d'un passage de roue rond. Construit pour le côté gauche (+X),
## autour du centre de la roue ; le droit est son reflet.

const STEPS: int = 24
## Bourrelet autour de la roue : part de la distance au bord du panneau, puis relief (m).
const PROFILE: PackedVector2Array = [
	Vector2(0.0, 0.03), Vector2(0.06, 0.045), Vector2(0.16, 0.043), Vector2(0.3, 0.018),
	Vector2(0.45, 0.004), Vector2(1.0, 0.0),
]
## Retour de tôle vers l'intérieur de la roue (m).
const RETURN_DEPTH: float = 0.1


## `opening` : demi-axes du passage de roue, en longueur puis en hauteur.
## `back`, `front`, `bottom`, `top` : bords du panneau. Renvoie sommets et normales.
static func build(
		opening: Vector2, back: float, front: float, bottom: float, top: float, is_left: bool
) -> Array:
	var angles: PackedFloat32Array = _angles(opening, back, front, bottom, top)
	var rows: Array[PackedVector3Array] = []
	var lip: PackedVector3Array = []
	for step: int in angles.size():
		var direction: Vector2 = Vector2(cos(angles[step]), sin(angles[step]))
		var inner: Vector2 = direction * opening
		var outer: Vector2 = _edge(direction, back, front, bottom, top)
		lip.append(Vector3(PROFILE[0].y - RETURN_DEPTH, inner.y, inner.x))
		for i: int in PROFILE.size():
			if step == 0:
				rows.append(PackedVector3Array())
			var place: Vector2 = inner.lerp(outer, PROFILE[i].x)
			rows[i].append(Vector3(PROFILE[i].y, place.y, place.x))
	var result: Array = [PackedVector3Array(), PackedVector3Array()]
	# Le retour a sa propre arête, vive : il disparaît dans l'ombre.
	_add_sheet([lip, rows[0]], result, is_left)
	_add_sheet(rows, result, is_left)
	return result


## Doublure du passage de roue, vue depuis la roue. `depth` : largeur vers l'intérieur (m).
static func build_liner(opening: Vector2, depth: float, is_left: bool) -> Array:
	var near: PackedVector3Array = []
	var far: PackedVector3Array = []
	for step: int in STEPS + 1:
		var angle: float = PI * step / STEPS
		var place: Vector2 = Vector2(cos(angle), sin(angle)) * opening
		near.append(Vector3(0.0, place.y, place.x))
		far.append(Vector3(-depth, place.y, place.x))
	var result: Array = [PackedVector3Array(), PackedVector3Array()]
	_add_sheet([far, near], result, is_left)
	# Vue aussi par-dessus, entre le capot et l'aile.
	_add_sheet([near, far], result, is_left)
	return result


## Angles du tour de roue, avec ceux des coins du panneau pour qu'ils restent nets.
static func _angles(
		opening: Vector2, back: float, front: float, bottom: float, top: float
) -> PackedFloat32Array:
	var low: float = asin(clampf(bottom / opening.y, -0.9, 0.9))
	var angles: PackedFloat32Array = [
		Vector2(front, top).angle(), Vector2(back, top).angle()]
	for step: int in STEPS + 1:
		angles.append(lerpf(low, PI - low, float(step) / STEPS))
	angles.sort()
	return angles


## Point du bord du panneau dans cette direction.
static func _edge(
		direction: Vector2, back: float, front: float, bottom: float, top: float
) -> Vector2:
	var along: float = front if direction.x > 0.0 else back
	var reach: float = along / direction.x if absf(direction.x) > 0.001 else INF
	if direction.y > 0.001:
		reach = minf(reach, top / direction.y)
	var place: Vector2 = direction * reach
	return Vector2(place.x, maxf(place.y, bottom))


## Tôle lisse entre plusieurs lignes de points.
static func _add_sheet(
		rows: Array[PackedVector3Array], result: Array, is_left: bool
) -> void:
	var normals: Array[PackedVector3Array] = []
	for row: int in rows.size():
		var line: PackedVector3Array = []
		for column: int in rows[row].size():
			var last: int = rows[row].size() - 1
			var along: Vector3 = rows[row][mini(column + 1, last)] - rows[row][maxi(column - 1, 0)]
			var across: Vector3 = rows[mini(row + 1, rows.size() - 1)][column] \
					- rows[maxi(row - 1, 0)][column]
			line.append(along.cross(across).normalized())
		normals.append(line)
	var vertices_out: PackedVector3Array = result[0]
	var normals_out: PackedVector3Array = result[1]
	var mirror: Vector3 = Vector3.ONE if is_left else Vector3(-1.0, 1.0, 1.0)
	# Un reflet retourne les faces.
	var order: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0),
			Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	if is_left:
		order.reverse()
	for row: int in rows.size() - 1:
		for column: int in rows[row].size() - 1:
			for index: Vector2i in order:
				vertices_out.append(rows[row + index.x][column + index.y] * mirror)
				normals_out.append(normals[row + index.x][column + index.y] * mirror)
	result[0] = vertices_out
	result[1] = normals_out
