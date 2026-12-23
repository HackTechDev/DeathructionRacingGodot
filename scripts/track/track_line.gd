@tool
class_name TrackLine
extends RefCounted
## Ligne centrale du circuit, échantillonnée à pas régulier.
## L'offset est la distance parcourue depuis la ligne de départ (premier point de la courbe).

## Demi-longueur sur laquelle la courbure est moyennée (m).
const CURVATURE_WINDOW: float = 4.0
## Déplacement maximal suivi par la recherche locale (m).
const MAX_LOCAL_SEARCH: float = 4.0

var length: float = 0.0
## Nombre d'échantillons, toujours pair pour alterner les couleurs sur toute la boucle.
var count: int = 0
var spacing: float = 0.0
var positions: PackedVector3Array = []
var tangents: PackedVector3Array = []
## Courbure signée (1/m) : positive quand la piste tourne à gauche.
var curvatures: PackedFloat32Array = []

var _curve: Curve3D


func _init(curve: Curve3D, target_spacing: float) -> void:
	_curve = curve
	length = curve.get_baked_length()
	count = maxi(roundi(length / target_spacing / 2.0) * 2, 4)
	spacing = length / count
	for i: int in count:
		positions.append(position_at(i * spacing))
		tangents.append(direction_at(i * spacing))
	for i: int in count:
		curvatures.append(_measure_curvature(i * spacing))


func position_at(offset: float) -> Vector3:
	return _curve.sample_baked(fposmod(offset, length))


func direction_at(offset: float) -> Vector3:
	return (position_at(offset + 0.5) - position_at(offset - 0.5)).normalized()


func curvature_at(offset: float) -> float:
	var index: float = fposmod(offset, length) / spacing
	var first: int = int(index) % count
	return lerpf(curvatures[first], curvatures[(first + 1) % count], index - floorf(index))


func closest_offset(local_position: Vector3) -> float:
	return fposmod(_curve.get_closest_offset(local_position), length)


## Comme closest_offset, mais en partant d'un offset voisin : bien plus rapide.
## Repasse par la recherche complète si la voiture a trop bougé.
func closest_offset_near(local_position: Vector3, hint: float) -> float:
	var offset: float = hint
	for iteration: int in 3:
		var gap: Vector3 = local_position - position_at(offset)
		var direction: Vector3 = direction_at(offset)
		var lateral: float = gap.dot(Vector3.UP.cross(direction))
		# Un pas le long de la piste couvre moins de terrain à l'intérieur d'un virage.
		var scale: float = maxf(1.0 - curvature_at(offset) * lateral, 0.3)
		offset += gap.dot(direction) / scale
	if absf(offset - hint) > MAX_LOCAL_SEARCH:
		return closest_offset(local_position)
	return fposmod(offset, length)


## Vecteur horizontal vers la gauche de la piste.
func left_at(offset: float) -> Vector3:
	return Vector3.UP.cross(direction_at(offset)).normalized()


## Courbure la plus forte, en valeur absolue, à moins de `radius` mètres.
func max_curvature_around(index: int, radius: float) -> float:
	var reach: int = ceili(radius / spacing)
	var strongest: float = 0.0
	for i: int in range(index - reach, index + reach + 1):
		strongest = maxf(strongest, absf(curvatures[posmod(i, count)]))
	return strongest


func _measure_curvature(offset: float) -> float:
	var before: Vector3 = direction_at(offset - CURVATURE_WINDOW)
	var after: Vector3 = direction_at(offset + CURVATURE_WINDOW)
	return before.signed_angle_to(after, Vector3.UP) / (2.0 * CURVATURE_WINDOW)
