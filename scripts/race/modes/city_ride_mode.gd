class_name CityRideMode
extends RideMode
## Balade dans une ville ouverte : ni tour, ni arrivée, ni sens de marche. On y reste tant
## qu'on veut, et la circulation se renouvelle autour du joueur.

## Une voiture plus loin que cela reparaît ailleurs (m).
const FAR: float = 340.0
## Distances où elle reparaît : hors de vue, ou presque (m).
const ARRIVALS: Vector2 = Vector2(150.0, 290.0)
## Au départ, le joueur voit tout de suite du monde (m).
const FIRST_ARRIVALS: Vector2 = Vector2(50.0, 220.0)
## Bloquée depuis ce temps, une voiture que le joueur ne voit pas de près repart ailleurs (s, m).
const STUCK_TIME: float = 6.0
const STUCK_DISTANCE: float = 60.0
const ATTEMPTS: int = 60
## Écart avec les autres voitures à l'arrivée (m).
const CLEARANCE: float = 18.0

## Voitures de tous les genres, aux couleurs du front de mer.
const CITY_CARS: PackedStringArray = ["titan", "puce", "mistral", "cargo", "sprint"]
const CITY_COLORS: PackedColorArray = [
	Color(0.95, 0.55, 0.65), Color(1.0, 0.78, 0.1), Color(0.93, 0.93, 0.9), Color(0.35, 0.78, 0.8),
	Color(0.3, 0.28, 0.5)]

## Chemin parcouru par le joueur (m).
var distance: float = 0.0

var _streets: CityStreets
var _drivers: Dictionary[LapTracker, CityDriver] = {}


func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	var drivers: Array[AIProfile] = super(profiles)
	for i: int in drivers.size():
		drivers[i].car = load("res://resources/cars/%s.tres" % CITY_CARS[i % CITY_CARS.size()])
		drivers[i].color = CITY_COLORS[i % CITY_COLORS.size()]
	return drivers


func create_driver(profile: AIProfile) -> CarController:
	var driver: CityDriver = CityDriver.new()
	driver.cruise_speed = profile.cruise_speed
	return driver


func setup(trackers: Array[LapTracker], player: LapTracker, track: Track) -> void:
	_trackers = trackers
	_player = player
	_track = track
	_streets = (track as CityTrack).streets()
	var cars: Array[Car] = []
	for tracker: LapTracker in trackers:
		cars.append(tracker.car)
	for tracker: LapTracker in trackers:
		tracker.is_free = true
		tracker.lap_count = ENDLESS
		tracker.car.damage.intensity = 0.0
		tracker.car.set_tire_wear_rate(0.0)
	_move(player, -track.grid_spacing)
	for tracker: LapTracker in trackers:
		if tracker != player:
			_drivers[tracker] = tracker.car.controller as CityDriver
			_drivers[tracker].setup(_streets, cars)
			_bring_near(tracker, FIRST_ARRIVALS)


func update(delta: float) -> void:
	distance += _player.car.linear_velocity.length() * delta if not _player.is_finished else 0.0
	CityPeople.dodge(_player.car.global_position)
	for tracker: LapTracker in _drivers:
		var gap: float = tracker.car.global_position.distance_to(_player.car.global_position)
		var is_stuck: bool = _drivers[tracker].stuck_time > STUCK_TIME and gap > STUCK_DISTANCE
		if gap > FAR or is_stuck:
			_bring_near(tracker, ARRIVALS)


## Fait reparaître une voiture dans une rue proche, devant le joueur si possible.
func _bring_near(tracker: LapTracker, distances: Vector2) -> void:
	var here: Vector3 = _player.car.global_position
	for attempt: int in ATTEMPTS:
		var index: int = randi() % _streets.links.size()
		var link: CityStreets.Link = _streets.links[index]
		var part: float = randf_range(0.2, 0.6)
		var place: Vector3 = link.points[int(part * link.points.size())]
		var gap: float = place.distance_to(here)
		var is_ahead: bool = (place - here).dot(_player.car.global_basis.z) > 0.0
		if gap < distances.x or gap > distances.y or (not is_ahead and attempt < ATTEMPTS * 0.5) \
				or _is_crowded(place, tracker):
			continue
		_drivers[tracker].start(tracker.car, index, randf() < 0.5, part)
		return


func _is_crowded(place: Vector3, except: LapTracker) -> bool:
	return _trackers.any(func(other: LapTracker) -> bool:
		return other != except and other.car.global_position.distance_to(place) < CLEARANCE)


func start_text() -> String:
	return "La ville est à vous !"


func result_headers() -> PackedStringArray:
	return ["Durée", "Distance"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	return [TimeFormat.lap(tracker.total_time), "%.1f km" % (distance / 1000.0)]
