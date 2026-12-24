@tool
class_name TrackTools
extends RefCounted
## Aides à l'édition d'une courbe de circuit et contrôle du tracé.

## Longueur des poignées, en part de la distance au point voisin.
const HANDLE_SHARE: float = 0.36
const CHECK_STEP: int = 4
## Portion libre de virage serré nécessaire avant la ligne, pour la grille (m).
const GRID_LENGTH: float = 50.0
const GRID_MIN_RADIUS: float = 60.0


## Copie de la courbe avec des poignées qui arrondissent chaque point.
static func smoothed(curve: Curve3D) -> Curve3D:
	var result: Curve3D = curve.duplicate()
	var count: int = curve.point_count
	for i: int in count:
		var here: Vector3 = curve.get_point_position(i)
		var before: Vector3 = curve.get_point_position(posmod(i - 1, count))
		var after: Vector3 = curve.get_point_position((i + 1) % count)
		var along: Vector3 = (after - before).normalized()
		result.set_point_in(i, -along * here.distance_to(before) * HANDLE_SHARE)
		result.set_point_out(i, along * here.distance_to(after) * HANDLE_SHARE)
	return result


## Copie de la courbe parcourue dans l'autre sens, avec le même départ.
static func reversed(curve: Curve3D) -> Curve3D:
	var result: Curve3D = curve.duplicate()
	var count: int = curve.point_count
	for i: int in count:
		var source: int = posmod(-i, count)
		result.set_point_position(i, curve.get_point_position(source))
		result.set_point_in(i, curve.get_point_out(source))
		result.set_point_out(i, curve.get_point_in(source))
	return result


## Referme la boucle et ramène points et poignées à y = 0. Sans effet si c'est déjà fait.
static func flatten(curve: Curve3D) -> void:
	if not curve.closed:
		curve.closed = true
	for i: int in curve.point_count:
		var point: Vector3 = curve.get_point_position(i)
		var point_in: Vector3 = curve.get_point_in(i)
		var point_out: Vector3 = curve.get_point_out(i)
		if not is_zero_approx(point.y):
			curve.set_point_position(i, Vector3(point.x, 0.0, point.z))
		if not is_zero_approx(point_in.y):
			curve.set_point_in(i, Vector3(point_in.x, 0.0, point_in.z))
		if not is_zero_approx(point_out.y):
			curve.set_point_out(i, Vector3(point_out.x, 0.0, point_out.z))


## Défauts du tracé, en clair, pour l'icône d'avertissement de l'éditeur.
## `crossings` : croisements acceptés. Sans eux, une piste qui se recoupe est un défaut.
static func find_problems(
		line: TrackLine, half_road: float, wall: float,
		crossings: Array[TrackCrossing] = []
) -> PackedStringArray:
	var problems: PackedStringArray = []
	var tightest: int = 0
	for i: int in line.count:
		if absf(line.curvatures[i]) > absf(line.curvatures[tightest]):
			tightest = i
	var radius: float = 1.0 / maxf(absf(line.curvatures[tightest]), 0.0001)
	if radius < half_road + 2.0:
		problems.append("Virage trop serré (rayon %.0f m) près de %s : gardez au moins %.0f m." % [
			radius, _describe(line.positions[tightest]), half_road + 2.0])
	for crossing: TrackCrossing in crossings:
		if crossing.angle < TrackCrossing.MIN_ANGLE:
			problems.append("Croisement trop oblique près de %s : rapprochez-le de l'angle droit."
					% _describe(crossing.place))
		if crossing.gap_to(line, 0.0) < GRID_LENGTH + crossing.reach(wall):
			problems.append("Croisement trop près du départ : écartez-les.")
	var clash: int = _find_overlap(line, wall * 2.0, crossings)
	if clash >= 0:
		problems.append("Deux portions de piste sont trop proches près de %s : gardez %.0f m d'écart." % [
			_describe(line.positions[clash]), wall * 2.0])
	for step: int in floori(GRID_LENGTH / line.spacing):
		if absf(line.curvatures[posmod(-step, line.count)]) > 1.0 / GRID_MIN_RADIUS:
			problems.append("La grille de départ est dans un virage : prévoyez %.0f m de ligne "
					% GRID_LENGTH + "droite avant le premier point de la courbe.")
			break
	return problems


static func find_pit_problems(line: TrackLine, start: float, length: float) -> PackedStringArray:
	for step: int in ceili(length / line.spacing):
		var index: int = posmod(roundi(start / line.spacing) + step, line.count)
		if absf(line.curvatures[index]) > 1.0 / GRID_MIN_RADIUS:
			return ["Les stands sont dans un virage : changez leur début ou leur longueur."]
	return []


## Premier échantillon trop proche d'une autre portion de piste, ou -1.
static func _find_overlap(
		line: TrackLine, min_gap: float, crossings: Array[TrackCrossing]
) -> int:
	# Deux points voisins sur la piste sont proches, c'est normal : même dans une épingle,
	# il faut un demi-tour pour revenir à cette distance.
	var neighborhood: float = min_gap * PI * 0.5 + 10.0
	for i: int in range(0, line.count, CHECK_STEP):
		for j: int in range(i + CHECK_STEP, line.count, CHECK_STEP):
			var along: float = (j - i) * line.spacing
			if minf(along, line.length - along) > neighborhood \
					and line.positions[i].distance_to(line.positions[j]) < min_gap \
					and not _is_at_crossing(line, i, j, min_gap, crossings):
				return i
	return -1


static func _is_at_crossing(
		line: TrackLine, i: int, j: int, min_gap: float, crossings: Array[TrackCrossing]
) -> bool:
	for crossing: TrackCrossing in crossings:
		if crossing.joins(line, i * line.spacing, j * line.spacing, crossing.reach(min_gap)):
			return true
	return false


static func _describe(point: Vector3) -> String:
	return "(%.0f ; %.0f)" % [point.x, point.z]
