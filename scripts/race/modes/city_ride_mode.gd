class_name CityRideMode
extends RideMode
## Balade dans une ville ouverte : ni tour, ni arrivée, ni sens de marche. On y reste tant
## qu'on veut, et la circulation se renouvelle autour du joueur. Les chocs abîment les voitures ;
## une épave est réparée après un moment.

## Une voiture plus loin que cela reparaît ailleurs (m).
const FAR: float = 340.0
## Distances où elle reparaît : hors de vue, ou presque (m).
const ARRIVALS: Vector2 = Vector2(150.0, 290.0)
## Au départ, le joueur voit tout de suite du monde (m).
const FIRST_ARRIVALS: Vector2 = Vector2(50.0, 220.0)
## Bloquée depuis ce temps, une voiture que le joueur ne voit pas de près repart ailleurs (s, m).
## Une file au feu rouge n'est pas un accident.
const STUCK_TIME: float = 26.0
const STUCK_DISTANCE: float = 60.0
const ATTEMPTS: int = 60
## Écart avec les autres voitures à l'arrivée (m).
const CLEARANCE: float = 18.0

## Les chocs comptent comme en course.
const DAMAGE_INTENSITY: float = 1.0
const REPAIR_DELAY: float = 3.0
## Les autres restent plus longtemps en travers de la rue (s).
const WRECK_DELAY: float = 12.0

## Voitures de tous les genres, aux couleurs du front de mer.
const CITY_CARS: Array[CityCars.Kind] = [
	CityCars.Kind.TAXI, CityCars.Kind.CONVERTIBLE, CityCars.Kind.BUS, CityCars.Kind.WAGON, CityCars.Kind.VAN]
const CITY_COLORS: PackedColorArray = [
	Color(1.0, 0.78, 0.1), Color(0.95, 0.55, 0.65), Color(0.93, 0.93, 0.9), Color(0.35, 0.78, 0.8),
	Color(0.3, 0.28, 0.5)]

const POLICE_COLOR: Color = Color(0.08, 0.09, 0.13)

## Chemin parcouru par le joueur (m).
var distance: float = 0.0

var _streets: CityStreets
var _cars: Array[Car] = []
var _storm: CityStorm
var _activities: CityActivities
var _drivers: Dictionary[LapTracker, CityDriver] = {}
## Temps restant avant la réparation de chaque épave (s).
var _repairs: Dictionary[LapTracker, float] = {}


func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	var drivers: Array[AIProfile] = super(profiles)
	for i: int in drivers.size():
		var is_patrol: bool = drivers.size() >= CityActivities.PATROL_FROM and i == drivers.size() - 1 \
				or drivers.size() >= CityActivities.SECOND_PATROL_FROM and i == drivers.size() - 2
		drivers[i].car = CityCars.specs(CityCars.Kind.POLICE if is_patrol else CITY_CARS[i % CITY_CARS.size()])
		drivers[i].color = POLICE_COLOR if is_patrol else CITY_COLORS[i % CITY_COLORS.size()]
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
	CitySignals.set_clock(0.0)
	_cars.clear()
	for tracker: LapTracker in trackers:
		_cars.append(tracker.car)
	for tracker: LapTracker in trackers:
		tracker.is_free = true
		tracker.lap_count = ENDLESS
		tracker.car.damage.intensity = DAMAGE_INTENSITY
		tracker.car.damage.wrecked.connect(_on_wrecked.bind(tracker))
		tracker.car.set_tire_wear_rate(0.0)
	_move(player, -track.grid_spacing)
	for tracker: LapTracker in trackers:
		if tracker != player:
			_drivers[tracker] = tracker.car.controller as CityDriver
			_drivers[tracker].setup(_streets, _cars)
			_drivers[tracker].span = (track as CityTrack).span
			tracker.car.add_child(CityCostume.new(tracker.car.specs.get_meta(&"city_kind")))
			_bring_near(tracker, FIRST_ARRIVALS)
	_activities = CityActivities.new(_streets, player, _drivers)
	_activities.announced.connect(announced.emit)
	track.add_child(_activities)


func use_hud(hud: Hud) -> void:
	_activities.use_hud(hud, _trackers, _track)


func use_dusk(dusk: Dusk) -> void:
	_storm = CityStorm.new(_track as CityTrack, dusk)
	_storm.announced.connect(announced.emit)
	_track.add_child(_storm)
	if (_track as CityTrack).span:
		(_track as CityTrack).span.announced.connect(announced.emit)
	(_track as CityTrack).get_scenery().breakables.broken.connect(_on_furniture_broken)


func _on_furniture_broken(car: Car) -> void:
	if car == _player.car and not _player.is_finished:
		PlayerStats.add(&"props")
		_activities.police.report("Mobilier détruit")


func update(delta: float) -> void:
	if (_track as CityTrack).span:
		(_track as CityTrack).span.update(delta, _cars, _player.car.global_position)
	_storm.update(delta, _player.car.global_position)
	(_track as CityTrack).get_scenery().breakables.update(delta, _cars, _player.car.global_position)
	distance += _player.car.linear_velocity.length() * delta if not _player.is_finished else 0.0
	CitySignals.advance(delta)
	_activities.update(delta)
	CityPeople.dodge(_player.car.global_position)
	for tracker: LapTracker in _repairs.keys():
		_repairs[tracker] -= delta
		if _repairs[tracker] <= 0.0:
			_repairs.erase(tracker)
			_repair(tracker)
	for tracker: LapTracker in _drivers:
		if _repairs.has(tracker) or _activities.is_busy(tracker):
			continue
		var gap: float = tracker.car.global_position.distance_to(_player.car.global_position)
		var is_stuck: bool = _drivers[tracker].stuck_time > STUCK_TIME and gap > STUCK_DISTANCE
		if gap > FAR or is_stuck:
			_bring_near(tracker, ARRIVALS)


func _on_wrecked(tracker: LapTracker) -> void:
	if _repairs.has(tracker) or _player.is_finished:
		return
	_repairs[tracker] = REPAIR_DELAY if tracker == _player else WRECK_DELAY
	tracker.car.break_down()
	if tracker == _player:
		announced.emit("Voiture détruite !")
		_activities.on_player_wrecked()


## Le joueur repart de la rue la plus proche ; les autres, d'un peu plus loin.
func _repair(tracker: LapTracker) -> void:
	tracker.car.recover()
	if tracker == _player:
		respawn_needed.emit(tracker)
	else:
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
		# C'en est une autre : elle arrive intacte.
		tracker.car.damage.repair()
		tracker.car.wheel_loss.restore()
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
