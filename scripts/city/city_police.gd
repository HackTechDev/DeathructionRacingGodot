class_name CityPolice
extends RefCounted
## Police de la ville : une patrouille roule comme tout le monde. Une infraction sous ses yeux
## lance la poursuite ; on lui échappe avec de la distance, ou en changeant de couleur.

signal announced(text: String)
signal started
signal arrested

## Portée du regard d'une patrouille (m).
const SIGHT: float = 75.0
const SPEED_LIMIT: float = 33.0
const BUMP: float = 3.0
const FINES: Dictionary[String, int] = {
	"Excès de vitesse": 60, "Feu rouge grillé": 40, "Accrochage": 80, "Mobilier détruit": 30}
## Semée à cette distance pendant ce temps (m et s).
const LOST_DISTANCE: float = 150.0
const LOST_TIME: float = 11.0
const ARREST_SPEED: float = 3.0
const ARREST_RANGE: float = 11.0
const ARREST_TIME: float = 3.0
const CHASE_SPEED: float = 34.0
## Entre deux calculs de l'itinéraire (s), et distance où elle fonce droit sur le fuyard (m).
const ROUTE_INTERVAL: float = 1.2
const CONTACT: float = 32.0
const CHECK_INTERVAL: float = 0.2
## Pas de nouvelle infraction juste après une amende (s).
const GRACE: float = 8.0

var is_hunting: bool = false
## Amende encourue ($).
var fine: int = 0

var _player: Car
var _streets: CityStreets
var _navigator: CityNavigator
var _patrols: Dictionary[Car, CityDriver] = {}
var _lights: Dictionary[Car, PoliceLights] = {}
var _lost: float = 0.0
var _cornered: float = 0.0
var _route_timer: float = 0.0
var _check_timer: float = 0.0
var _grace: float = GRACE
var _charges: Dictionary[String, bool] = {}
## Carrefour dont le joueur approche, et sa distance (m).
var _gate: int = -1
var _gate_link: CityStreets.Link


func _init(player: Car, streets: CityStreets, navigator: CityNavigator) -> void:
	_player = player
	_streets = streets
	_navigator = navigator
	player.impacted.connect(func(change: Vector3) -> void:
		if change.length() > BUMP:
			report("Accrochage"))


func add_patrol(car: Car, driver: CityDriver) -> void:
	_patrols[car] = driver
	_lights[car] = PoliceLights.new()
	_lights[car].is_active = false
	car.add_child(_lights[car])


func has_patrol(car: Car) -> bool:
	return _patrols.has(car)


func update(delta: float) -> void:
	if _patrols.is_empty():
		return
	_grace -= delta
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_INTERVAL
		if _nearest() < SIGHT:
			if _player.linear_velocity.length() > SPEED_LIMIT:
				report("Excès de vitesse")
			_watch_signals()
	if is_hunting:
		_hunt(delta)


## Une infraction ne compte que si une patrouille la voit.
func report(offence: String) -> void:
	if _grace > 0.0 or _charges.has(offence) or _nearest() > SIGHT:
		return
	_charges[offence] = true
	fine += FINES[offence]
	announced.emit("Police ! %s" % offence)
	if is_hunting:
		return
	is_hunting = true
	_lost = 0.0
	_cornered = 0.0
	_route_timer = 0.0
	for car: Car in _patrols:
		_lights[car].is_active = true
	started.emit()


func status() -> String:
	if not is_hunting:
		return ""
	return "RECHERCHÉ   %d $\n%s" % [fine, "Semés dans %d s" % ceili(LOST_TIME - _lost) if _lost > 0.0
			else "Patrouille : %d m" % roundi(_nearest())]


## Change de couleur : possible seulement hors de la vue des patrouilles.
func can_hide() -> bool:
	return _nearest() > SIGHT * 0.6


func calm_down() -> void:
	is_hunting = false
	fine = 0
	_charges.clear()
	_grace = GRACE
	for car: Car in _patrols:
		_lights[car].is_active = false
		_patrols[car].release(car)


func _hunt(delta: float) -> void:
	_route_timer -= delta
	if _route_timer <= 0.0:
		_route_timer = ROUTE_INTERVAL
		for car: Car in _patrols:
			if car.damage.health() > 0.0:
				_patrols[car].guide(_navigator.route(car.global_position, _player.global_position), CHASE_SPEED)
				_patrols[car].prey = _player if car.global_position.distance_to(_player.global_position) < CONTACT else null
	_lost = _lost + delta if _nearest() > LOST_DISTANCE else 0.0
	if _lost > LOST_TIME:
		calm_down()
		announced.emit("Vous les avez semés !")
		return
	var is_cornered: bool = _player.linear_velocity.length() < ARREST_SPEED and _nearest() < ARREST_RANGE
	if is_cornered and _cornered == 0.0:
		announced.emit("Repartez, ou vous êtes arrêté !")
	# Une bousculade ne fait pas tout recommencer.
	_cornered = maxf(_cornered + (delta if is_cornered else -delta), 0.0)
	if _cornered > ARREST_TIME:
		arrest()


func arrest() -> void:
	var taken: int = CityWallet.charge(fine)
	calm_down()
	announced.emit("Arrêté !\nAmende : %d $" % taken)
	arrested.emit()


## Distance de la patrouille en état la plus proche (m).
func _nearest() -> float:
	var best: float = INF
	for car: Car in _patrols:
		if car.damage.health() > 0.0:
			best = minf(best, car.global_position.distance_to(_player.global_position))
	return best


## Le joueur vient-il de passer un carrefour au rouge ?
func _watch_signals() -> void:
	var place: Vector3 = _player.global_position
	if _gate >= 0:
		var distance: float = _streets.nodes[_gate].distance_to(place)
		if distance < CityDriver.CORNER * 0.6:
			if CitySignals.state_of(_gate_link.phase_at(_gate)) == CitySignals.State.RED \
					and _player.linear_velocity.length() > 4.0:
				report("Feu rouge grillé")
			_gate = -1
			return
		if distance > 45.0 or not _is_ahead(_streets.nodes[_gate]):
			_gate = -1
		return
	var spot: CityNavigator.Spot = _navigator.spot_near(place)
	var link: CityStreets.Link = _streets.links[spot.link]
	for node: int in [link.from, link.to] as Array[int]:
		var distance: float = _streets.nodes[node].distance_to(place)
		if link.phase_at(node) >= 0 and distance < 40.0 and distance > CityDriver.CORNER and _is_ahead(_streets.nodes[node]):
			_gate = node
			_gate_link = link


func _is_ahead(place: Vector3) -> bool:
	return (place - _player.global_position).normalized().dot(_player.linear_velocity.normalized()) > 0.7
