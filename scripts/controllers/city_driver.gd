class_name CityDriver
extends CarController
## Conducteur de la ville : roule à droite, choisit une rue au hasard à chaque carrefour,
## ralentit pour tourner et derrière les autres.

## Distance gardée libre avant et après un carrefour, pour y tourner (m).
const CORNER: float = 11.0
const CORNER_STEPS: int = 6
const CORNER_SPEED: float = 6.5
## Virage à partir duquel la vitesse est la plus basse (rad).
const SHARP_TURN: float = 1.1
const BRAKING: float = 2.6
## Longueur de chemin prévue d'avance (m).
const PLANNED: float = 90.0
const LOOK_AHEAD: Vector2 = Vector2(4.5, 0.42)
## Largeur surveillée devant la voiture, et écart gardé à l'arrêt (m).
const WATCH_WIDTH: float = 2.1
const STOP_GAP: float = 7.0
const FOLLOW_TIME: float = 1.6
## Au-delà, la voiture a été déplacée : elle cherche un autre chemin (m).
const LOST_DISTANCE: float = 14.0
const STUCK_SPEED: float = 1.0

var cruise_speed: float = 14.0
## Temps passé à l'arrêt (s).
var stuck_time: float = 0.0

var _streets: CityStreets
var _cars: Array[Car] = []
var _path: PackedVector3Array = []
var _speeds: PackedFloat32Array = []
## Dernier tronçon prévu, et le carrefour où il mène.
var _link: int = 0
var _node: int = 0


func setup(streets: CityStreets, cars: Array[Car]) -> void:
	_streets = streets
	_cars = cars


## Pose la voiture au milieu d'un tronçon. `part` : de 0 à 1 le long de celui-ci.
func start(car: Car, link: int, is_reversed: bool, part: float) -> void:
	_path.clear()
	_speeds.clear()
	stuck_time = 0.0
	_add_link(link, _streets.links[link].to if is_reversed else _streets.links[link].from)
	var first: int = clampi(int(part * _path.size()), 0, _path.size() - 2)
	_path = _path.slice(first)
	_speeds = _speeds.slice(first)
	var forward: Vector3 = (_path[1] - _path[0]).normalized()
	var left: Vector3 = Vector3.UP.cross(forward).normalized()
	car.place_at(Transform3D(Basis(left, forward.cross(left), forward), _path[0]))
	car.thrust(forward * _speeds[0] * 0.8)


func update(car: Car, delta: float) -> void:
	if _path.is_empty():
		brake = 1.0
		return
	while _path.size() > 2 and (car.global_position - _path[1]).dot(_path[1] - _path[0]) > 0.0:
		_path.remove_at(0)
		_speeds.remove_at(0)
	if _path[0].distance_to(car.global_position) > LOST_DISTANCE + CityStreets.STEP:
		_rejoin(car)
	while _path[0].distance_to(_path[-1]) < PLANNED and _path.size() < 80:
		_turn_at_random()
	var speed: float = maxf(car.forward_speed, 0.0)
	_steer_toward(car, _point_ahead(car, LOOK_AHEAD.x + speed * LOOK_AHEAD.y))
	var target: float = minf(_planned_speed(car), _free_speed(car, speed))
	throttle = clampf((target - speed) * 0.4, 0.0, 0.75)
	brake = clampf((speed - target) * 0.35 - 0.1, 0.0, 1.0) if speed > 1.5 else 0.0
	handbrake = 1.0 if target < 0.5 and speed <= 1.5 else 0.0
	stuck_time = stuck_time + delta if speed < STUCK_SPEED else 0.0


## Reprend le tronçon le plus proche, après un choc ou un retour sur la route.
func _rejoin(car: Car) -> void:
	var pose: Transform3D = _streets.lane_near(car.global_transform)
	var best: float = INF
	var nearest: int = 0
	for i: int in _streets.links.size():
		for point: Vector3 in _streets.links[i].points:
			if point.distance_squared_to(pose.origin) < best:
				best = point.distance_squared_to(pose.origin)
				nearest = i
	var link: CityStreets.Link = _streets.links[nearest]
	var is_forward: bool = (link.points[-1] - link.points[0]).dot(pose.basis.z) > 0.0
	_path.clear()
	_speeds.clear()
	_add_link(nearest, link.from if is_forward else link.to)
	while _path.size() > 2 and (car.global_position - _path[1]).dot(_path[1] - _path[0]) > 0.0:
		_path.remove_at(0)
		_speeds.remove_at(0)


func _turn_at_random() -> void:
	var choices: PackedInt32Array = []
	var heading: Vector3 = (_path[-1] - _path[-2]).normalized()
	for exit: int in _streets.exits[_node]:
		if exit == _link:
			continue
		choices.append(exit)
		# Tout droit, une fois sur deux environ.
		var next: Vector3 = _streets.nodes[_streets.links[exit].other(_node)] - _streets.nodes[_node]
		if next.normalized().dot(heading) > 0.8:
			choices.append(exit)
	_add_link(choices[randi() % choices.size()] if not choices.is_empty() else _link, _node)


## Ajoute un tronçon au chemin, depuis ce carrefour, avec le virage qui y mène.
func _add_link(index: int, from: int) -> void:
	var link: CityStreets.Link = _streets.links[index]
	var middle: PackedVector3Array = link.points.duplicate()
	if link.from != from:
		middle.reverse()
	var length: float = 0.0
	for i: int in middle.size() - 1:
		length += middle[i].distance_to(middle[i + 1])
	var corner: float = minf(CORNER, length * 0.4)
	var points: PackedVector3Array = []
	var along: float = 0.0
	for i: int in middle.size():
		if i > 0:
			along += middle[i - 1].distance_to(middle[i])
		if along >= corner and along <= length - corner:
			var way: Vector3 = (middle[mini(i + 1, middle.size() - 1)] - middle[maxi(i - 1, 0)]).normalized()
			points.append(CityStreets.lane(middle[i], way).origin)
	if points.size() < 2:
		var way: Vector3 = (middle[-1] - middle[0]).normalized()
		points = [CityStreets.lane(middle[0].lerp(middle[-1], 0.4), way).origin,
				CityStreets.lane(middle[0].lerp(middle[-1], 0.6), way).origin]
	if not _path.is_empty():
		_add_corner(points)
	for point: Vector3 in points:
		_path.append(point)
		_speeds.append(cruise_speed)
	_link = index
	_node = link.other(from)


## Courbe douce entre la fin du chemin et le début du tronçon suivant.
func _add_corner(next: PackedVector3Array) -> void:
	var from: Vector3 = _path[-1]
	var heading: Vector3 = (from - _path[-2]).normalized()
	var way: Vector3 = (next[1] - next[0]).normalized()
	var reach: float = from.distance_to(next[0]) * 0.4
	var speed: float = lerpf(cruise_speed, CORNER_SPEED, clampf(heading.angle_to(way) / SHARP_TURN, 0.0, 1.0))
	for i: int in range(1, CORNER_STEPS):
		_path.append(from.bezier_interpolate(from + heading * reach, next[0] - way * reach, next[0],
				float(i) / CORNER_STEPS))
		_speeds.append(speed)


func _point_ahead(car: Car, distance: float) -> Vector3:
	var place: Vector3 = car.global_position
	for i: int in range(1, _path.size()):
		var gap: float = place.distance_to(_path[i])
		if gap >= distance:
			return place.lerp(_path[i], distance / gap)
		distance -= gap
		place = _path[i]
	return place


## Vitesse qui permet de freiner à temps pour le prochain virage.
func _planned_speed(car: Car) -> float:
	var speed: float = cruise_speed
	var distance: float = 0.0
	var place: Vector3 = car.global_position
	for i: int in range(1, mini(_path.size(), 14)):
		distance += place.distance_to(_path[i])
		place = _path[i]
		speed = minf(speed, sqrt(_speeds[i] * _speeds[i] + 2.0 * BRAKING * distance))
	return speed


## Vitesse permise par les voitures qui précèdent.
func _free_speed(car: Car, speed: float) -> float:
	var limit: float = INF
	for other: Car in _cars:
		if other == car:
			continue
		var gap: Vector3 = car.to_local(other.global_position)
		if gap.z < 2.0 or gap.z > STOP_GAP + 4.0 + speed * FOLLOW_TIME or absf(gap.x) > WATCH_WIDTH:
			continue
		var pace: float = maxf(other.linear_velocity.dot(car.global_basis.z), 0.0)
		limit = minf(limit, maxf(pace + (gap.z - STOP_GAP) * 0.6, 0.0))
	return limit
