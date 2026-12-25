class_name FreeSpot
extends RefCounted
## Cherche où redresser une voiture : sur place si rien ne la gêne, sinon au plus près.
## Redressée sous un looping ou dans un tremplin, elle y resterait coincée.

const WORLD_LAYER: int = 1
## Hauteur libre exigée au-dessus du sol : assez pour ressortir en roulant (m).
const CLEARANCE: Vector2 = Vector2(0.3, 3.0)
const SIZE: Vector2 = Vector2(2.4, 5.4)
## Distances essayées autour de la voiture, dans autant de directions (m).
const DISTANCES: Array[float] = [4.0, 7.0, 10.0, 14.0]
const DIRECTIONS: int = 12


## `place` : au sol, tourné comme la voiture. `is_allowed` refuse un endroit hors de l'arène
## ou déjà pris. Renvoie `fallback` si tout est encombré.
static func near(
		space: PhysicsDirectSpaceState3D, place: Transform3D, is_allowed: Callable,
		fallback: Transform3D
) -> Transform3D:
	if _is_clear(space, place):
		return place
	for distance: float in DISTANCES:
		for i: int in DIRECTIONS:
			var spot: Transform3D = place
			spot.origin += place.basis.z.rotated(Vector3.UP, TAU * i / DIRECTIONS) * distance
			if is_allowed.call(spot.origin) and _is_clear(space, spot):
				return spot
	return fallback


static func _is_clear(space: PhysicsDirectSpaceState3D, place: Transform3D) -> bool:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(SIZE.x, CLEARANCE.y - CLEARANCE.x, SIZE.y)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = place.translated(Vector3.UP * (CLEARANCE.x + CLEARANCE.y) * 0.5)
	query.collision_mask = WORLD_LAYER
	return space.intersect_shape(query, 1).is_empty()
