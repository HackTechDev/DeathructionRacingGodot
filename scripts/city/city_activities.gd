class_name CityActivities
extends Node3D
## Tout ce qu'on peut faire en ville : missions, police, flamants, garage et itinéraire. Fait le
## lien avec l'écran et la carte.

signal announced(text: String)

## Le trajet est recalculé quand le joueur s'en écarte (s et m).
const ROUTE_INTERVAL: float = 0.4
const STRAY: float = 28.0
const ARRIVAL: float = 14.0
const GARAGES: int = 2
const GARAGE_COLOR: Color = Color(0.75, 0.5, 1.0)
const WAYPOINT_COLOR: Color = Color(0.4, 1.0, 0.5)
const REPAIR_PRICE: int = 25
const GARAGE_HINT: String = "Atelier de peinture\nArrêtez-vous pour réparer et repeindre : %d $" % REPAIR_PRICE
## Un lieu est présenté à cette distance (m), ou plus tôt si l'on roule vite (s) ; de nouveau
## après s'en être éloigné (m).
const HINT_DISTANCE: float = 30.0
const HINT_TIME: float = 2.5
const HINT_LIMIT: float = 75.0
const HINT_RESET: float = 100.0
const PATROL_FROM: int = 2
const SECOND_PATROL_FROM: int = 5

var navigator: CityNavigator
var jobs: CityJobs
var police: CityPolice
var flamingos: CityFlamingos
## Trajet restant, vide sans destination.
var route: PackedVector3Array = []
## Point choisi sur la carte, ou INF.
var waypoint: Vector3 = Vector3.INF

var _streets: CityStreets
var _player: LapTracker
var _drivers: Dictionary[LapTracker, CityDriver] = {}
var _garages: Array[CityMarker] = []
var _garage_wait: float = 0.0
var _target: Vector3 = Vector3.INF
var _route_timer: float = 0.0
var _map: CityMap
## Dernier lieu présenté au joueur, ou null.
var _hinted: CityMarker


func _init(streets: CityStreets, player: LapTracker, drivers: Dictionary[LapTracker, CityDriver]) -> void:
	_streets = streets
	_player = player
	_drivers = drivers
	navigator = CityNavigator.new(streets)
	jobs = CityJobs.new(streets, navigator, player.car)
	police = CityPolice.new(player.car, streets, navigator)
	flamingos = CityFlamingos.new(streets)
	for source: Object in [jobs, police, flamingos] as Array[Object]:
		source.connect(&"announced", announced.emit)
	police.arrested.connect(_on_arrested)
	for tracker: LapTracker in drivers:
		if tracker.car.specs.get_meta(&"city_kind") == CityCars.Kind.POLICE:
			police.add_patrol(tracker.car, drivers[tracker])


func _ready() -> void:
	_place_garages()
	for garage: CityMarker in _garages:
		jobs.reserved.append(garage.position)
	add_child(jobs)
	add_child(flamingos)


func use_hud(hud: Hud, trackers: Array[LapTracker], track: Track) -> void:
	hud.show_activities(self)
	_map = CityMap.new(self, track, trackers, _player)
	add_child(_map)


func update(delta: float) -> void:
	if _player.is_finished or _player.is_out:
		return
	jobs.update(delta)
	police.update(delta)
	flamingos.update(delta, _player.car.global_position)
	_visit_garages(delta)
	_route_timer -= delta
	if _route_timer <= 0.0:
		_route_timer = ROUTE_INTERVAL
		_update_route()
		_introduce_places()


func _unhandled_input(event: InputEvent) -> void:
	if _player.is_finished:
		return
	if event.is_action_pressed("map") and _map:
		_map.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("flash_lights"):
		flash()


## Appel de phares, qui lance un duel si quelqu'un est tout près.
func flash() -> void:
	(_player.car.get_node(^"CarLights") as CarLights).flash()
	if police.is_hunting:
		announced.emit("Pas de duel avec la police aux trousses")
		return
	var racers: Dictionary[Car, CityDriver] = {}
	for tracker: LapTracker in _drivers:
		var kind: int = tracker.car.specs.get_meta(&"city_kind")
		if kind not in [CityCars.Kind.POLICE, CityCars.Kind.BUS] and tracker.car.damage.health() > 0.0:
			racers[tracker.car] = _drivers[tracker]
	jobs.challenge(racers)


## Vrai si cette voiture est occupée : elle ne doit pas reparaître ailleurs.
func is_busy(tracker: LapTracker) -> bool:
	return _drivers[tracker].is_guided


## La voiture du joueur est une épave.
func on_player_wrecked() -> void:
	jobs.abandon("Mission ratée")
	if police.is_hunting:
		police.arrest()


func set_waypoint(place: Vector3) -> void:
	waypoint = _streets.lane_near(Transform3D(Basis.IDENTITY, place)).origin if place.is_finite() else place
	_route_timer = 0.0


## La carte est ouverte et le jeu arrêté : le trajet doit pourtant suivre.
func refresh_route() -> void:
	_update_route()


func pins() -> Array[CityPin]:
	var result: Array[CityPin] = jobs.pins()
	for garage: CityMarker in _garages:
		result.append(garage.pin)
	if waypoint.is_finite():
		result.append(CityPin.new(waypoint, WAYPOINT_COLOR, "Votre repère"))
	return result


## Texte du coin de l'écran.
func status() -> String:
	var lines: PackedStringArray = ["%d $" % CityWallet.cash()]
	for text: String in [police.status(), jobs.status(CityNavigator.length_of(route))] as Array[String]:
		if text:
			lines.append(text)
	return "\n".join(lines)


func _update_route() -> void:
	var here: Vector3 = _player.car.global_position
	if waypoint.is_finite() and waypoint.distance_to(here) < ARRIVAL:
		waypoint = Vector3.INF
		announced.emit("Vous êtes arrivé")
	var target: Vector3 = jobs.goal.global_position if jobs.goal else waypoint
	if not target.is_finite():
		route.clear()
		_target = target
		return
	var nearest: int = -1
	var gap: float = STRAY
	for i: int in route.size():
		if route[i].distance_to(here) < gap:
			gap = route[i].distance_to(here)
			nearest = i
	if target != _target or nearest < 0:
		route = navigator.route(here, target)
		_target = target
	else:
		route = route.slice(nearest)


## Dit ce qu'est le cercle dont le joueur approche, une fois par passage.
func _introduce_places() -> void:
	var car: Car = _player.car
	if is_instance_valid(_hinted) and not _hinted.is_queued_for_deletion() \
			and _hinted.global_position.distance_to(car.global_position) < HINT_RESET:
		return
	_hinted = null
	var reach: float = clampf(car.linear_velocity.length() * HINT_TIME, HINT_DISTANCE, HINT_LIMIT)
	for marker: CityMarker in jobs.markers() + _garages:
		var gap: Vector3 = marker.global_position - car.global_position
		if gap.length() > reach or gap.dot(car.global_basis.z) < 0.0:
			continue
		_hinted = marker
		announced.emit(marker.hint)
		return


## Deux ateliers de peinture, toujours aux mêmes coins de rue, loin l'un de l'autre.
func _place_garages() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 77
	for attempt: int in 500:
		if _garages.size() == GARAGES:
			return
		var link: CityStreets.Link = _streets.links[random.randi() % _streets.links.size()]
		var middle: int = floori(link.points.size() * 0.5)
		if link.points.size() < 5 or link.points[middle].y > CityStreets.LEVEL + 0.5:
			continue
		var place: Transform3D = CityStreets.lane(link.points[middle],
				(link.points[middle + 1] - link.points[middle]).normalized())
		if _garages.any(func(other: CityMarker) -> bool: return other.position.distance_to(place.origin) < 900.0):
			continue
		var garage: CityMarker = CityMarker.new(place, GARAGE_COLOR, "Peinture")
		garage.hint = GARAGE_HINT
		add_child(garage)
		_garages.append(garage)


## Peinture neuve et tôle redressée ; de quoi se faire oublier.
func _visit_garages(delta: float) -> void:
	_garage_wait -= delta
	if _garage_wait > 0.0:
		return
	for garage: CityMarker in _garages:
		if not garage.is_served(_player.car):
			continue
		_garage_wait = 12.0
		if police.is_hunting and not police.can_hide():
			_garage_wait = 2.0
			announced.emit("La police vous voit !")
			return
		var price: int = CityWallet.charge(REPAIR_PRICE)
		var livery: CarLivery = CarLivery.from_dictionary(_player.car.livery.to_dictionary())
		livery.color = Color.from_hsv(randf(), randf_range(0.45, 0.85), randf_range(0.65, 1.0))
		_player.car.damage.repair()
		_player.car.wheel_loss.restore()
		_player.car.repaint(livery)
		if police.is_hunting:
			police.calm_down()
			announced.emit("Méconnaissable !\nLa police abandonne")
		else:
			announced.emit("Peinture neuve\n−%d $" % price)


func _on_arrested() -> void:
	if jobs.kind == CityJobs.Kind.DELIVERY:
		jobs.abandon("Colis saisi par la police")
