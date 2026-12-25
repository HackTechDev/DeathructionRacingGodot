@tool
class_name TrackLine
extends RefCounted
## Ligne centrale du circuit, échantillonnée à pas régulier.
## L'offset est la distance parcourue depuis la ligne de départ (premier point de la courbe).

## Demi-longueur sur laquelle la courbure est moyennée (m).
const CURVATURE_WINDOW: float = 4.0
## Demi-longueur sur laquelle la bosse est mesurée, et sur laquelle le dévers s'installe (m).
const CREST_WINDOW: float = 7.0
const BANK_WINDOW: float = 16.0
## Dévers par unité de courbure, et dévers maximal (radians).
const BANK_GAIN: float = 6.0
const MAX_BANK: float = 0.14
## Déplacement maximal suivi par la recherche locale (m).
const MAX_LOCAL_SEARCH: float = 4.0

## Côte à sens unique : route gardée avant le départ et après l'arrivée, pour freiner (m).
const START_ROOM: float = 40.0
const END_ROOM: float = 110.0

var length: float = 0.0
## Distance de l'arrivée d'une course de côte (m). Le reste de la boucle n'est qu'un retour
## fictif, sans route. 0 = circuit ordinaire.
var course: float = 0.0
## Nombre d'échantillons, toujours pair pour alterner les couleurs sur toute la boucle.
var count: int = 0
var spacing: float = 0.0
var positions: PackedVector3Array = []
var tangents: PackedVector3Array = []
## Courbure signée (1/m) : positive quand la piste tourne à gauche.
var curvatures: PackedFloat32Array = []

## Courbure verticale (1/m) : positive au sommet d'une bosse, nulle à plat.
var crests: PackedFloat32Array = []
## Dévers (radians) : relève l'extérieur des virages. Positif quand la gauche est plus basse.
var banks: PackedFloat32Array = []

var _curve: Curve3D


func _init(curve: Curve3D, target_spacing: float, has_relief: bool = false,
		course_length: float = 0.0) -> void:
	_curve = curve
	course = course_length
	length = curve.get_baked_length()
	count = maxi(roundi(length / target_spacing / 2.0) * 2, 4)
	spacing = length / count
	for i: int in count:
		positions.append(position_at(i * spacing))
		tangents.append(direction_at(i * spacing))
	for i: int in count:
		curvatures.append(_measure_curvature(i * spacing))
	crests.resize(count)
	banks.resize(count)
	if has_relief:
		for i: int in count:
			crests[i] = _measure_crest(i * spacing)
			banks[i] = _measure_bank(i)


## Vrai là où il y a une route.
func has_road(offset: float) -> bool:
	return course <= 0.0 or fposmod(offset, length) < course + END_ROOM \
			or fposmod(offset, length) > length - START_ROOM


## Distance de l'arrivée, ou longueur d'un tour.
func finish() -> float:
	return course if course > 0.0 else length


func position_at(offset: float) -> Vector3:
	return _curve.sample_baked(fposmod(offset, length))


func direction_at(offset: float) -> Vector3:
	return (position_at(offset + 0.5) - position_at(offset - 0.5)).normalized()


## Vecteur vers la gauche de la piste, incliné par le dévers.
func side_at(offset: float) -> Vector3:
	var index: float = fposmod(offset, length) / spacing
	var first: int = int(index) % count
	var bank: float = lerpf(banks[first], banks[(first + 1) % count], index - floorf(index))
	return left_at(offset) * cos(bank) + Vector3.DOWN * sin(bank)


## Point de la chaussée ou de ses abords, à cet écart du milieu.
func point_beside(offset: float, side: float) -> Vector3:
	return position_at(offset) + side_at(offset) * side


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
	# Vue de dessus : une bosse n'est pas un virage.
	before.y = 0.0
	after.y = 0.0
	return before.signed_angle_to(after, Vector3.UP) / (2.0 * CURVATURE_WINDOW)


func _measure_crest(offset: float) -> float:
	var before: Vector3 = direction_at(offset - CREST_WINDOW)
	var after: Vector3 = direction_at(offset + CREST_WINDOW)
	return (asin(before.y) - asin(after.y)) / (2.0 * CREST_WINDOW)


func _measure_bank(index: int) -> float:
	var reach: int = ceili(BANK_WINDOW / spacing)
	var total: float = 0.0
	for i: int in range(index - reach, index + reach + 1):
		total += curvatures[posmod(i, count)]
	return clampf(total / (reach * 2 + 1) * BANK_GAIN, -MAX_BANK, MAX_BANK)
