class_name CityJobs
extends Node3D
## Petits métiers de la ville : courses de taxi, livraisons discrètes et duels de rue. Un seul à
## la fois. On s'arrête dans un anneau pour commencer, et dans un autre pour finir.

signal announced(text: String)

enum Kind { NONE, TAXI, DELIVERY, DUEL }

const TAXI_COLOR: Color = Color(1.0, 0.8, 0.15)
const DELIVERY_COLOR: Color = Color(0.3, 0.9, 1.0)
const DUEL_COLOR: Color = Color(1.0, 0.3, 0.6)
const GOAL_HINTS: Dictionary[Kind, String] = {
	Kind.TAXI: "Destination\nArrêtez-vous pour déposer le client",
	Kind.DELIVERY: "Livraison\nArrêtez-vous pour remettre le colis",
	Kind.DUEL: "Arrivée du duel",
}
const OFFER_HINTS: Dictionary[Kind, String] = {
	Kind.TAXI: "Client de taxi\nArrêtez-vous pour le prendre",
	Kind.DELIVERY: "Colis à livrer\nArrêtez-vous pour le charger",
}
const CUSTOMERS: int = 4
const PARCELS: int = 2
## Longueur des trajets, à vol d'oiseau (m).
const TRIP: Vector2 = Vector2(350.0, 1100.0)
const DUEL_TRIP: Vector2 = Vector2(600.0, 1300.0)
## Prix de la course de taxi : prise en charge, puis par mètre.
const FARE: float = 8.0
const FARE_RATE: float = 0.04
## Allure qui suffit pour être à l'heure (m/s), et marge (s).
const TAXI_PACE: float = 13.0
const TAXI_SLACK: float = 15.0
## Pourboire perdu à chaque choc, et choc qui se sent (m/s).
const BUMP_COST: float = 0.3
const BUMP: float = 1.5
## Glisse et vols, pour qui aime les sensations (par seconde).
const THRILL_RATE: float = 0.12
const PARCEL_VALUE: float = 60.0
const PARCEL_RATE: float = 0.05
const PARCEL_DAMAGE: float = 0.04
const DUEL_PRIZE: int = 120
const DUEL_RANGE: float = 28.0
const DUEL_SPEED: float = 27.0
const DUEL_ATTEMPTS: int = 25

var kind: Kind = Kind.NONE
var goal: CityMarker
## Le client préfère les sensations au confort.
var is_thrill_seeker: bool = false
var rival: CityDriver
var time: float = 0.0
## Places prises par les ateliers : s'y arrêter ferait aussi repeindre la voiture.
var reserved: PackedVector3Array = []

var _navigator: CityNavigator
var _streets: CityStreets
var _player: Car
var _offers: Dictionary[CityMarker, Kind] = {}
var _limit: float = 0.0
var _length: float = 0.0
## Confort, sensations ou état du colis, de 0 à 1.
var _quality: float = 1.0
var _rival_car: Car


func _init(streets: CityStreets, navigator: CityNavigator, player: Car) -> void:
	_streets = streets
	_navigator = navigator
	_player = player
	player.impacted.connect(_on_impact)


func _ready() -> void:
	for i: int in CUSTOMERS:
		_offer(Kind.TAXI)
	for i: int in PARCELS:
		_offer(Kind.DELIVERY)


func update(delta: float) -> void:
	if kind == Kind.NONE:
		for marker: CityMarker in _offers:
			if marker.is_served(_player):
				_accept(marker)
				return
		return
	time += delta
	match kind:
		Kind.TAXI:
			_judge_ride(delta)
			if goal.is_served(_player):
				_pay_taxi()
		Kind.DELIVERY:
			if goal.is_served(_player):
				_pay_parcel()
		Kind.DUEL:
			if _rival_car.damage.health() <= 0.0:
				_close("Adversaire hors course\nPas de prime")
				return
			# Le premier dans l'anneau gagne : inutile de s'arrêter.
			if goal.has_inside(_player):
				CityWallet.earn(DUEL_PRIZE)
				_close("Duel gagné !\n+%d $" % DUEL_PRIZE)
			elif goal.has_inside(_rival_car):
				_close("Duel perdu…")


## Texte de l'écran, vide sans mission.
func status(left: float) -> String:
	match kind:
		Kind.TAXI:
			return "TAXI   %d m\nTemps : %s\n%s : %d %%" % [left, _clock(), \
					"Sensations" if is_thrill_seeker else "Confort", roundi(_quality * 100.0)]
		Kind.DELIVERY:
			return "LIVRAISON   %d m\nÉtat du colis : %d %%" % [left, roundi(_quality * 100.0)]
		Kind.DUEL:
			return "DUEL   %d m\nAdversaire : %d m" % [left,
					roundi(_rival_car.global_position.distance_to(goal.global_position))]
	return ""


## Cercles où l'on peut s'arrêter en ce moment.
func markers() -> Array[CityMarker]:
	return [goal] if goal else _offers.keys()


func pins() -> Array[CityPin]:
	var result: Array[CityPin] = []
	if goal:
		return [goal.pin]
	for marker: CityMarker in _offers:
		result.append(marker.pin)
	return result


## Appel de phares : le conducteur le plus proche accepte un duel.
func challenge(drivers: Dictionary[Car, CityDriver]) -> bool:
	if kind != Kind.NONE:
		return false
	var best: Car = null
	for car: Car in drivers:
		var gap: float = car.global_position.distance_to(_player.global_position)
		if gap < DUEL_RANGE and (not best or gap < best.global_position.distance_to(_player.global_position)):
			best = car
	if not best:
		return false
	var finish: Transform3D = _finish_ahead(best)
	_rival_car = best
	rival = drivers[best]
	_begin(Kind.DUEL, finish, DUEL_COLOR, "Arrivée")
	rival.guide(_navigator.route_ahead(best.global_transform, finish.origin), DUEL_SPEED)
	announced.emit("Duel ! Premier à l'arrivée")
	return true


## Arrivée d'un duel, dont le trajet part devant la voiture : personne n'a de demi-tour à faire.
func _finish_ahead(car: Car) -> Transform3D:
	var best: Transform3D = _place_away(car.global_position, DUEL_TRIP)
	var best_share: float = -INF
	for attempt: int in DUEL_ATTEMPTS:
		var finish: Transform3D = _place_away(car.global_position, DUEL_TRIP)
		var path: PackedVector3Array = _navigator.route(car.global_position, finish.origin)
		if path.size() < 5:
			continue
		var share: float = (path[4] - path[0]).normalized().dot(car.global_basis.z)
		if share > best_share:
			best = finish
			best_share = share
		if share > 0.8:
			break
	return best


## Met fin à la mission en cours, sans rien gagner.
func abandon(text: String = "Mission abandonnée") -> void:
	if kind != Kind.NONE:
		_close(text)


func _accept(marker: CityMarker) -> void:
	var chosen: Kind = _offers[marker]
	_offers.erase(marker)
	marker.queue_free()
	if chosen == Kind.TAXI:
		is_thrill_seeker = randf() < 0.4
		_begin(chosen, _place_away(_player.global_position, TRIP), TAXI_COLOR, "Destination")
		_quality = 0.0 if is_thrill_seeker else 1.0
		announced.emit("« Faites-moi rêver ! »\nGlissez et sautez" if is_thrill_seeker
				else "« Tout en douceur, merci »")
	else:
		_begin(chosen, _place_away(_player.global_position, TRIP), DELIVERY_COLOR, "Livraison")
		announced.emit("Colis chargé\nPas de choc, et pas de police")


func _begin(new_kind: Kind, place: Transform3D, color: Color, label: String) -> void:
	kind = new_kind
	time = 0.0
	_quality = 1.0
	_length = CityNavigator.length_of(_navigator.route(_player.global_position, place.origin))
	_limit = _length / TAXI_PACE + TAXI_SLACK
	goal = CityMarker.new(place, color, label)
	goal.hint = GOAL_HINTS[new_kind]
	add_child(goal)
	for marker: CityMarker in _offers:
		marker.hide()


func _close(text: String) -> void:
	if rival:
		rival.release(_rival_car)
	rival = null
	_rival_car = null
	var was: Kind = kind
	kind = Kind.NONE
	goal.queue_free()
	goal = null
	for marker: CityMarker in _offers:
		marker.show()
	if was != Kind.DUEL:
		_offer(was)
	announced.emit(text)


func _judge_ride(delta: float) -> void:
	if not is_thrill_seeker or _player.linear_velocity.length() < 9.0:
		return
	var side: float = absf(_player.linear_velocity.normalized().dot(_player.global_basis.x))
	var is_flying: bool = _player.wheels.all(func(wheel: CarWheel) -> bool: return not wheel.is_in_contact())
	if side > 0.3 or is_flying:
		_quality = minf(_quality + THRILL_RATE * delta * (2.0 if is_flying else 1.0), 1.0)


func _on_impact(change: Vector3) -> void:
	if change.length() < BUMP:
		return
	if kind == Kind.TAXI and not is_thrill_seeker:
		_quality = maxf(_quality - BUMP_COST, 0.0)
	elif kind == Kind.DELIVERY:
		_quality = maxf(_quality - change.length() * PARCEL_DAMAGE, 0.0)
		if _quality == 0.0:
			_close.call_deferred("Colis détruit !")


func _pay_taxi() -> void:
	var is_late: bool = time > _limit
	var fare: int = roundi((FARE + _length * FARE_RATE) * (0.5 if is_late else 1.0))
	var tip: int = 0 if is_late else roundi(fare * _quality)
	CityWallet.earn(fare + tip)
	_close("%s\n+%d $, dont %d $ de pourboire" % ["En retard…" if is_late else "Merci, bonne soirée !", fare + tip, tip])


func _pay_parcel() -> void:
	var price: int = roundi((PARCEL_VALUE + _length * PARCEL_RATE) * _quality)
	CityWallet.earn(price)
	_close("Colis livré\n+%d $" % price)


func _clock() -> String:
	return "en retard" if time > _limit else "%d s" % ceili(_limit - time)


func _offer(what: Kind) -> void:
	var place: Transform3D = _place_away(_player.global_position, Vector2(90.0, 900.0))
	var marker: CityMarker = CityMarker.new(place, TAXI_COLOR if what == Kind.TAXI else DELIVERY_COLOR,
			"Client" if what == Kind.TAXI else "Colis",
			randi() % CityPeople.Walker.OFFICER if what == Kind.TAXI else CityPeople.Walker.PARTNER)
	marker.hint = OFFER_HINTS[what]
	add_child(marker)
	_offers[marker] = what


## Voie de droite d'une rue, à cette distance ; jamais sur une digue ni dans un carrefour.
func _place_away(from: Vector3, distances: Vector2) -> Transform3D:
	var result: Transform3D = _streets.lane_near(Transform3D(Basis.IDENTITY, from))
	for attempt: int in 200:
		var link: CityStreets.Link = _streets.links[randi() % _streets.links.size()]
		var middle: int = floori(link.points.size() * 0.5)
		if link.points.size() < 5:
			continue
		var place: Vector3 = link.points[middle]
		var gap: float = place.distance_to(from)
		if gap < distances.x or gap > distances.y or place.y > CityStreets.LEVEL + 0.5:
			continue
		if Array(reserved).any(func(other: Vector3) -> bool: return other.distance_to(place) < 40.0):
			continue
		if _offers.keys().any(func(other: CityMarker) -> bool: return other.position.distance_to(place) < 60.0):
			continue
		return CityStreets.lane(place, (link.points[middle + 1] - place).normalized() * (1.0 if randf() < 0.5 else -1.0))
	return result
