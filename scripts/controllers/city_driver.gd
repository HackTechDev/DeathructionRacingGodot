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
## Feux : distance où on les regarde, arrêt avant la ligne, freinage appuyé (m, m et m/s²).
const SIGNAL_SIGHT: float = 60.0
const STOP_MARGIN: float = 1.0
const HARD_BRAKING: float = 6.0
## Conduite sportive : accélération en virage et freinage (m/s²), et écart pour doubler (m).
const SPORT_GRIP: float = 6.0
const SPORT_BRAKING: float = 6.5
const SPORT_POINTS: int = 26
const PASS_GAP: float = 2.8
const PASS_LIMIT: float = 3.6
## Allure gardée en plus de celle du fuyard, pour le toucher (m/s).
const RAM_SPEED: float = 5.0
## Au-dessous de cette allure, elle l'escorte sans le toucher (m/s).
const RAM_FROM: float = 10.0
## Un fuyard presque immobile n'est plus poussé : on s'arrête à côté (m/s et m).
const CAUGHT_SPEED: float = 3.0
const CAUGHT_GAP: float = 9.0
## Distance où la poursuite quitte le trajet pour viser le fuyard (m), si le trajet n'est pas
## bien plus long que la ligne droite.
const CONTACT: float = 32.0
const DETOUR: float = 1.3
const APPROACH_BRAKING: float = 4.5
const BACKING_SPEED: float = 6.0

var cruise_speed: float = 14.0
## Vrai pour qui ne s'arrête pas aux feux.
var ignores_signals: bool = false
## Pont basculant de la ville, ou null.
var span: DrawSpan
## Temps passé à l'arrêt (s).
var stuck_time: float = 0.0
## Vrai si un feu, le pont ou la file la retient.
var is_held: bool = false
## Vrai quand elle suit un trajet imposé : poursuite ou duel.
var is_guided: bool = false
## Voiture poursuivie, ou null.
var prey: Car

var _streets: CityStreets
var _cars: Array[Car] = []
var _path: PackedVector3Array = []
## Lignes d'arrêt à venir : place, puis rang du feu dans `_gate_phases`.
var _gates: PackedVector3Array = []
var _gate_phases: PackedInt32Array = []
var _speeds: PackedFloat32Array = []
## Dernier tronçon prévu, et le carrefour où il mène.
var _link: int = 0
var _node: int = 0
var _guided_speed: float = 0.0
## Écart pris pour doubler, positif vers la gauche (m).
var _aside: float = 0.0


func setup(streets: CityStreets, cars: Array[Car]) -> void:
	_streets = streets
	_cars = cars


## Pose la voiture au milieu d'un tronçon. `part` : de 0 à 1 le long de celui-ci.
func start(car: Car, link: int, is_reversed: bool, part: float) -> void:
	_path.clear()
	_speeds.clear()
	_gates.clear()
	_gate_phases.clear()
	stuck_time = 0.0
	is_guided = false
	prey = null
	_add_link(link, _streets.links[link].to if is_reversed else _streets.links[link].from)
	var first: int = clampi(int(part * _path.size()), 0, _path.size() - 2)
	_path = _path.slice(first)
	_speeds = _speeds.slice(first)
	var forward: Vector3 = (_path[1] - _path[0]).normalized()
	var left: Vector3 = Vector3.UP.cross(forward).normalized()
	car.place_at(Transform3D(Basis(left, forward.cross(left), forward), _path[0]))
	car.thrust(forward * _speeds[0] * 0.8)


func update(car: Car, delta: float) -> void:
	if is_guided:
		_drive_hard(car, delta)
		return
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
	var signal_speed: float = _signal_speed(car, speed)
	var free_speed: float = _free_speed(car, speed)
	is_held = not is_inf(minf(signal_speed, free_speed))
	var target: float = minf(minf(_planned_speed(car), free_speed), signal_speed)
	throttle = clampf((target - speed) * 0.4, 0.0, 0.75)
	brake = clampf((speed - target) * 0.35 - 0.1, 0.0, 1.0) if speed > 1.5 else 0.0
	handbrake = 1.0 if target < 0.5 and speed <= 1.5 else 0.0
	stuck_time = stuck_time + delta if speed < STUCK_SPEED and is_inf(signal_speed) else 0.0


## Suit ce trajet à vive allure, sans s'arrêter aux feux. `route` : milieu de la chaussée.
func guide(route: PackedVector3Array, speed: float) -> void:
	is_guided = true
	_guided_speed = speed
	_gates.clear()
	_gate_phases.clear()
	_path = route.duplicate()
	# Les angles des carrefours deviennent des courbes.
	for pass_index: int in 3:
		var before: PackedVector3Array = _path.duplicate()
		for i: int in range(1, _path.size() - 1):
			_path[i] = (before[i - 1] + before[i] * 2.0 + before[i + 1]) * 0.25
	_speeds.clear()
	for i: int in _path.size():
		var speed_here: float = speed
		if i > 0 and i < _path.size() - 1:
			var step: Vector3 = _path[i + 1] - _path[i]
			var turn: float = (_path[i] - _path[i - 1]).angle_to(step)
			if turn > 0.01 and step.length() > 0.5:
				speed_here = clampf(sqrt(SPORT_GRIP * step.length() / turn), CORNER_SPEED, speed)
		_speeds.append(speed_here)


## Redevient une voiture comme les autres.
func release(car: Car) -> void:
	if not is_guided:
		return
	is_guided = false
	prey = null
	stuck_time = 0.0
	_aside = 0.0
	_rejoin(car)


func _drive_hard(car: Car, delta: float) -> void:
	var speed: float = maxf(car.forward_speed, 0.0)
	stuck_time = stuck_time + delta if speed < STUCK_SPEED else 0.0
	handbrake = 0.0
	var left: float = INF
	if prey:
		left = prey.global_position.distance_to(car.global_position)
		# Un immeuble peut séparer deux rues voisines : le trajet, lui, le contourne.
		if left < CONTACT and _path_left(car) < left * DETOUR + CAUGHT_GAP:
			_press(car, speed, left)
			return
	while _path.size() > 2 and (car.global_position - _path[1]).dot(_path[1] - _path[0]) > 0.0:
		_path.remove_at(0)
		_speeds.remove_at(0)
	if _path.size() < 2:
		_pedal(car, speed, 0.0)
		return
	_aside = move_toward(_aside, _passing_side(car, speed), delta * 4.0)
	var aim: Vector3 = _point_ahead(car, LOOK_AHEAD.x + speed * LOOK_AHEAD.y)
	var way: Vector3 = (_path[1] - _path[0]).normalized()
	_steer_toward(car, aim + Vector3.UP.cross(way).normalized() * _aside)
	var target: float = _guided_speed
	var distance: float = 0.0
	for i: int in range(1, mini(_path.size(), SPORT_POINTS)):
		distance += _path[i - 1].distance_to(_path[i])
		target = minf(target, sqrt(_speeds[i] * _speeds[i] + 2.0 * SPORT_BRAKING * distance))
	if prey:
		target = minf(target, _approach_speed(maxf(_path_left(car), left)))
	var to_bridge: float = span.distance_to_gate(car) if span else INF
	if to_bridge < INF:
		target = minf(target, sqrt(2.0 * SPORT_BRAKING * maxf(to_bridge, 0.0)))
	_pedal(car, speed, target)


## Serre le fuyard de près ; arrêté, il n'est plus poussé.
func _press(car: Car, speed: float, distance: float) -> void:
	var place: Vector3 = car.to_local(prey.global_position)
	var is_slow: bool = prey.linear_velocity.length() < CAUGHT_SPEED
	if is_slow and distance < CAUGHT_GAP:
		stuck_time = 0.0
		throttle = 0.0
		brake = 1.0 if absf(car.forward_speed) > 1.5 else 0.0
		handbrake = 1.0
		return
	# Dépassé : une marche arrière vaut mieux qu'un demi-tour.
	if is_slow and place.z < 0.0:
		stuck_time = 0.0
		throttle = 0.0
		brake = 1.0 if car.forward_speed > -BACKING_SPEED else 0.0
		steering = clampf(atan2(place.x, -place.z) * 2.0, -1.0, 1.0)
		return
	_steer_toward(car, prey.global_position + prey.linear_velocity * 0.25)
	_pedal(car, speed, _approach_speed(distance))


## Allure qui permet de s'arrêter près du fuyard, ou de rester à sa hauteur s'il roule (m/s).
func _approach_speed(distance: float) -> float:
	var pace: float = prey.linear_velocity.length()
	var room: float = maxf(distance - CAUGHT_GAP + 2.0, 0.0)
	# Le pousser quand il va lentement l'emporterait de plus en plus vite.
	pace = pace + RAM_SPEED if pace > RAM_FROM else pace * 0.8
	return pace + sqrt(2.0 * APPROACH_BRAKING * room)


## Longueur du trajet qui reste (m).
func _path_left(car: Car) -> float:
	if _path.size() < 2:
		return 0.0
	return car.global_position.distance_to(_path[1]) + CityNavigator.length_of(_path.slice(1))


func _pedal(car: Car, speed: float, target: float) -> void:
	# Coincée contre un obstacle : un peu de marche arrière.
	if stuck_time > 1.5 and fmod(stuck_time, 3.5) > 1.5 and target > 2.0:
		throttle = 0.0
		brake = 1.0
		steering = -steering
		return
	throttle = clampf((target - speed) * 0.5, 0.0, 1.0)
	brake = clampf((speed - target) * 0.4 - 0.1, 0.0, 1.0) if car.forward_speed > 1.5 else 0.0


## Écart qui évite les voitures devant, sans sortir de la chaussée (m).
func _passing_side(car: Car, speed: float) -> float:
	for other: Car in _cars:
		var gap: Vector3 = car.to_local(other.global_position)
		if other == car or gap.z < 1.0 or gap.z > 9.0 + speed * 1.3 or absf(gap.x) > PASS_GAP:
			continue
		var side: float = -1.0 if gap.x > 0.0 else 1.0
		return clampf(_aside + side * (PASS_GAP - absf(gap.x)), -PASS_LIMIT, PASS_LIMIT)
	return 0.0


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
	_gates.clear()
	_gate_phases.clear()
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
	if link.phase_at(_node) >= 0:
		_gates.append(points[-1])
		_gate_phases.append(link.phase_at(_node))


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


## Vitesse qui permet de s'arrêter au prochain feu, s'il n'est pas vert.
func _signal_speed(car: Car, speed: float) -> float:
	while not _gates.is_empty() and car.to_local(_gates[0]).z < 0.0:
		_gates.remove_at(0)
		_gate_phases.remove_at(0)
	var to_bridge: float = span.distance_to_gate(car) if span else INF
	if to_bridge < INF:
		return sqrt(2.0 * BRAKING * maxf(to_bridge, 0.0)) if to_bridge > 0.4 else 0.0
	if _gates.is_empty() or ignores_signals:
		return INF
	var distance: float = car.global_position.distance_to(_gates[0]) - STOP_MARGIN
	var state: CitySignals.State = CitySignals.state_of(_gate_phases[0])
	# Trop tard pour s'arrêter : on passe à l'orange.
	var needed: float = speed * speed / (2.0 * HARD_BRAKING)
	if state == CitySignals.State.GREEN or (state == CitySignals.State.AMBER and distance < needed):
		return INF
	if distance > SIGNAL_SIGHT:
		return INF
	return sqrt(2.0 * BRAKING * maxf(distance, 0.0)) if distance > 0.4 else 0.0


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
