@tool
class_name CityPlan
extends RefCounted
## Plan de la ville : à l'est une île bordée d'une plage, à l'ouest le continent, une baie
## entre les deux. Le nord est vers -Z, et le soleil se couche derrière le centre-ville.

enum District { BEACH, BAY, DOWNTOWN, MARINA }

## Hauteur des trottoirs : la route est toujours au-dessus (m).
const GROUND: float = 2.0
## Île : bornes ouest-est et nord-sud, puis arrondi des coins (m).
const ISLAND_X: Vector2 = Vector2(430.0, 628.0)
const ISLAND_Z: Vector2 = Vector2(-905.0, 835.0)
const ISLAND_CORNER: float = 70.0
const MAINLAND_X: float = -1500.0
const MAINLAND_Z: Vector2 = Vector2(-1300.0, 1250.0)
## Quais du continent : devant les tours, puis à la marina (m).
const QUAYS_X: Vector2 = Vector2(-440.0, -478.0)
const MARINA_START: float = 290.0
## Plage : largeur du sable au milieu, puis pente sous l'eau (m).
const BEACH_WIDTH: float = 78.0
const BEACH_Z: Vector2 = Vector2(-830.0, 760.0)


static func district_at(place: Vector3) -> District:
	if not is_land(place):
		return District.BAY
	if place.x > 0.0:
		return District.BEACH
	return District.MARINA if place.z > MARINA_START else District.DOWNTOWN


static func is_land(place: Vector3) -> bool:
	if place.x > 0.0:
		var middle: Vector2 = Vector2((ISLAND_X.x + ISLAND_X.y) * 0.5, (ISLAND_Z.x + ISLAND_Z.y) * 0.5)
		var half: Vector2 = Vector2(ISLAND_X.y - ISLAND_X.x, ISLAND_Z.y - ISLAND_Z.x) * 0.5 \
				- Vector2.ONE * ISLAND_CORNER
		var beyond: Vector2 = ((Vector2(place.x, place.z) - middle).abs() - half).max(Vector2.ZERO)
		return beyond.length() < ISLAND_CORNER
	return place.x < quay_x(place.z)


## Bord du continent, à cette latitude (m).
static func quay_x(z: float) -> float:
	return lerpf(QUAYS_X.x, QUAYS_X.y, smoothstep(230.0, 360.0, z) * (1.0 - smoothstep(640.0, 730.0, z)))


## Distance entre la promenade et l'eau (m).
static func beach_width(z: float) -> float:
	var ends: float = smoothstep(BEACH_Z.x, BEACH_Z.x + 130.0, z) \
			* (1.0 - smoothstep(BEACH_Z.y - 130.0, BEACH_Z.y, z))
	return (BEACH_WIDTH + 7.0 * sin(z * 0.013) + 4.0 * sin(z * 0.031 + 1.0)) * ends


## Sable à cette distance de la promenade.
static func sand(z: float, distance: float) -> Vector3:
	var part: float = distance / maxf(beach_width(z), 0.5)
	return Vector3(ISLAND_X.y + distance,
			(GROUND - 0.03) * (1.0 - smoothstep(0.35, 1.0, part) * part) - 1.5 * maxf(part - 1.0, 0.0), z)


## Contour de l'île, puis du continent (x, z).
static func island() -> PackedVector2Array:
	var points: PackedVector2Array = []
	var corners: Array[Vector2] = [Vector2(ISLAND_X.y, ISLAND_Z.y), Vector2(ISLAND_X.x, ISLAND_Z.y),
			Vector2(ISLAND_X.x, ISLAND_Z.x), Vector2(ISLAND_X.y, ISLAND_Z.x)]
	for i: int in 4:
		var inward: Vector2 = Vector2(-1.0 if corners[i].x > ISLAND_X.x else 1.0,
				-1.0 if corners[i].y > ISLAND_Z.x else 1.0)
		for step: int in 9:
			points.append(corners[i] + inward * ISLAND_CORNER
					+ Vector2.RIGHT.rotated((i + step / 8.0) * PI * 0.5) * ISLAND_CORNER)
	return points


static func mainland() -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2(MAINLAND_X, MAINLAND_Z.y), Vector2(MAINLAND_X, MAINLAND_Z.x)]
	var z: float = MAINLAND_Z.x
	while z <= MAINLAND_Z.y:
		points.append(Vector2(quay_x(z), z))
		z += 25.0
	return points
