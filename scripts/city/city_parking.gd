@tool
class_name CityParking
extends RefCounted
## Places de stationnement de la ville : aucune voiture ne se gare sur un poteau, un tronc, du
## mobilier ou une autre voiture.

## Décalages essayés le long du trottoir, du plus discret au plus grand (m).
const SHIFTS: PackedFloat32Array = [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0, 4.0, -4.0]
## Vide laissé autour d'une voiture (m).
const MARGIN: float = 0.3

## Ce qui occupe déjà le trottoir : x, z et rayon (m).
var obstacles: PackedVector3Array = []


func block(place: Vector3, radius: float) -> void:
	obstacles.append(Vector3(place.x, place.z, radius))


## Vrai si rien n'occupe ce rectangle. `size` : largeur et longueur d'une voiture tournée vers
## +Z (m).
func is_free(place: Transform3D, size: Vector3, margin: float = MARGIN) -> bool:
	var ahead: Vector2 = Vector2(place.basis.z.x, place.basis.z.z).normalized()
	for obstacle: Vector3 in obstacles:
		var gap: Vector2 = Vector2(obstacle.x - place.origin.x, obstacle.y - place.origin.z)
		var outside: Vector2 = Vector2(absf(gap.cross(ahead)) - size.x * 0.5, absf(gap.dot(ahead)) - size.z * 0.5)
		if outside.max(Vector2.ZERO).length() < obstacle.z + margin:
			return false
	return true


## Occupe la place libre la plus proche, que `is_allowed` doit accepter. Renvoie le décalage (m),
## ou NAN s'il n'y a pas de place.
func take(place: Transform3D, size: Vector3, is_allowed: Callable) -> float:
	for shift: float in SHIFTS:
		var spot: Transform3D = place.translated_local(Vector3(0.0, 0.0, shift))
		if (shift != 0.0 and not is_allowed.call(spot.origin)) or not is_free(spot, size):
			continue
		# La carrosserie, en disques de sa largeur.
		var reach: float = (size.z - size.x) * 0.5
		var steps: int = ceili(size.z / size.x)
		for i: int in steps + 1:
			block(spot * Vector3(0.0, 0.0, lerpf(-reach, reach, float(i) / steps)), size.x * 0.5)
		return shift
	return NAN
