class_name CameraSpot
extends RefCounted
## Cherche où poser une caméra autour d'un sujet, sans mur entre les deux.

const WORLD_LAYER: int = 1
const WALL_MARGIN: float = 0.6
const DIRECTIONS: int = 8
## Le sujet est visé à 1 m au-dessus de la voiture ; le rayon bas part de son châssis.
const LOW_RAY_DROP: float = 0.9


## Essaie `preferred` (horizontal) puis les autres directions. `distance` et `height` : place
## idéale par rapport au sujet, rapprochée s'il n'y a pas la place.
static func find(
		space: PhysicsDirectSpaceState3D, subject: Vector3, preferred: Vector3,
		distance: float, height: float
) -> Vector3:
	var best: Vector3 = subject + Vector3.UP * height
	var best_gap: float = -1.0
	for i: int in DIRECTIONS:
		var side: Vector3 = preferred.rotated(Vector3.UP, TAU * i / DIRECTIONS)
		side.y = 0.0
		var place: Vector3 = pull_back(
				space, subject, subject + side.normalized() * distance + Vector3.UP * height)
		var gap: float = subject.distance_to(place)
		if gap > best_gap + 0.5:
			best = place
			best_gap = gap
	return best


## `wanted`, ou une place plus proche du sujet s'il y a un obstacle. Un second rayon, au ras
## du sol, évite de passer derrière un muret.
static func pull_back(
		space: PhysicsDirectSpaceState3D, subject: Vector3, wanted: Vector3
) -> Vector3:
	var low_subject: Vector3 = subject + Vector3.DOWN * LOW_RAY_DROP
	var low_wanted: Vector3 = Vector3(wanted.x, low_subject.y, wanted.z)
	var share: float = minf(
			_free_share(space, subject, wanted), _free_share(space, low_subject, low_wanted))
	var place: Vector3 = subject.lerp(wanted, share)
	# Rapprochée, la caméra garde sa hauteur tant que rien ne la gêne.
	var raised: Vector3 = Vector3(place.x, wanted.y, place.z)
	return raised if _free_share(space, subject, raised) >= 1.0 else place


## Part libre du trajet, marge comprise.
static func _free_share(
		space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3
) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, to, WORLD_LAYER)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return 1.0
	var gap: float = from.distance_to(hit["position"]) - WALL_MARGIN
	return clampf(gap / from.distance_to(to), 0.0, 1.0)
