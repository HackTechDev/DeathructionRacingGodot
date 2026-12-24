@tool
class_name TrackCrossing
extends RefCounted
## Croisement à niveau : l'endroit où un circuit plat se recoupe.

## En dessous, les deux branches se confondent trop longtemps (radians).
const MIN_ANGLE: float = PI / 4.0
## Segments groupés pour écarter vite ceux qui sont loin les uns des autres.
const CHUNK: int = 8
## Marge sur la longueur du croisement (m).
const MARGIN: float = 8.0
## Une voiture est replacée au moins à cette distance du centre (m).
const RESPAWN_GAP: float = 16.0

## Distances depuis le départ des deux passages, dans l'ordre (m).
var first: float
var second: float
## Centre du croisement.
var place: Vector3
## Angle entre les deux branches, de 0 à 90° (radians).
var angle: float


## Croisements du tracé vu du dessus.
static func find(line: TrackLine) -> Array[TrackCrossing]:
	var result: Array[TrackCrossing] = []
	var boxes: Array[Rect2] = []
	for start: int in range(0, line.count, CHUNK):
		var box: Rect2 = Rect2(_flat(line, start), Vector2.ZERO)
		for i: int in range(start + 1, mini(start + CHUNK, line.count) + 1):
			box = box.expand(_flat(line, i))
		boxes.append(box.grow(0.01))
	for a: int in boxes.size():
		for b: int in range(a, boxes.size()):
			if boxes[a].intersects(boxes[b]):
				_compare(line, a * CHUNK, b * CHUNK, result)
	return result


## Longueur de piste, de part et d'autre du centre, où deux couloirs de cette largeur
## totale se recouvrent (m).
func reach(width: float) -> float:
	return width / maxf(sin(angle), 0.1) + MARGIN


## Vrai si ces deux distances sont chacune sur une branche, près du centre.
func joins(line: TrackLine, a: float, b: float, near: float) -> bool:
	return (_gap(line, a, first) < near and _gap(line, b, second) < near) \
			or (_gap(line, a, second) < near and _gap(line, b, first) < near)


## Écart le plus court entre une distance et l'un des deux passages (m).
func gap_to(line: TrackLine, offset: float) -> float:
	return minf(_gap(line, offset, first), _gap(line, offset, second))


## Vrai si un point posé au bord de la branche qui passe à `offset` empiète sur l'autre,
## large de `half_width` de chaque côté.
func blocks(line: TrackLine, spot: Vector3, offset: float, half_width: float) -> bool:
	var near: float = reach(half_width * 2.0)
	var other: float = second if _gap(line, offset, first) < _gap(line, offset, second) else first
	if gap_to(line, offset) > near:
		return false
	var step: float = maxf(line.spacing, 1.0)
	for i: int in range(-ceili(near / step), ceili(near / step) + 1):
		var gap: Vector3 = spot - line.position_at(other + i * step)
		# Écart en travers de l'autre branche, là où le point est à sa hauteur.
		var along: Vector3 = line.direction_at(other + i * step)
		if absf(gap.dot(along)) <= step and absf(gap.dot(Vector3.UP.cross(along))) < half_width:
			return true
	return false


static func _compare(line: TrackLine, a: int, b: int, found: Array[TrackCrossing]) -> void:
	for i: int in range(a, mini(a + CHUNK, line.count)):
		for j: int in range(maxi(b, i + 2), mini(b + CHUNK, line.count)):
			# Le dernier segment touche le premier : ce n'est pas un croisement.
			if i == 0 and j == line.count - 1:
				continue
			var from: Vector2 = _flat(line, i)
			var other: Vector2 = _flat(line, j)
			var hit: Variant = Geometry2D.segment_intersects_segment(
					from, _flat(line, i + 1), other, _flat(line, j + 1))
			if hit == null:
				continue
			var spot: Vector2 = hit
			var crossing: TrackCrossing = TrackCrossing.new()
			crossing.first = i * line.spacing + from.distance_to(spot)
			crossing.second = j * line.spacing + other.distance_to(spot)
			crossing.place = line.position_at(crossing.first)
			var turn: float = line.direction_at(crossing.first).angle_to(
					line.direction_at(crossing.second))
			crossing.angle = minf(turn, PI - turn)
			# Un croisement pile sur un point serait compté deux fois.
			if not found.any(func(known: TrackCrossing) -> bool:
					return known.joins(line, crossing.first, crossing.second, 1.0)):
				found.append(crossing)


static func _flat(line: TrackLine, index: int) -> Vector2:
	var point: Vector3 = line.positions[index % line.count]
	return Vector2(point.x, point.z)


static func _gap(line: TrackLine, a: float, b: float) -> float:
	return absf(wrapf(a - b, -line.length * 0.5, line.length * 0.5))
