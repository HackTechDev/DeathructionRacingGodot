class_name PickupField
extends Node3D
## Répartit les bonus dans une arène, à l'écart des obstacles.

signal taken(car: Car, text: String)

const COUNT: int = 6
## Place des bonus, en part de la distance entre le centre et l'enceinte.
const RINGS: Vector2 = Vector2(0.38, 0.72)
const CLEARANCE: float = 3.0
const ATTEMPTS: int = 12

var pickups: Array[Pickup] = []


func fill(arena: Arena) -> void:
	for i: int in COUNT:
		var pickup: Pickup = Pickup.new()
		pickup.position = _find_place(arena, i)
		pickup.taken.connect(taken.emit)
		add_child(pickup)
		pickups.append(pickup)


## Tourne autour du centre jusqu'à trouver une place libre.
func _find_place(arena: Arena, index: int) -> Vector3:
	var place: Vector3 = Vector3.ZERO
	for attempt: int in ATTEMPTS:
		var angle: float = TAU * (index + attempt / float(ATTEMPTS)) / COUNT + 0.3
		var toward: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		place = toward * arena.extent_towards(toward) * (RINGS.x if index % 2 == 0 else RINGS.y)
		if _is_free(arena, place):
			break
	return place


func _is_free(arena: Arena, place: Vector3) -> bool:
	for obstacle: ArenaObstacle in arena.obstacles():
		if obstacle.position.distance_to(place) < obstacle.avoid_radius + CLEARANCE:
			return false
	return true
