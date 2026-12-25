class_name PitCrew
extends RefCounted
## Service aux stands : une voiture arrêtée repart avec des pneus neufs, réparée si
## son pilote le demande.

signal service_started(tracker: LapTracker, duration: float)
signal service_finished(tracker: LapTracker)

## Vitesse sous laquelle les mécaniciens interviennent (m/s).
const STOP_SPEED: float = 2.5
const TIRES_TIME: float = 2.5
## Temps ajouté pour une voiture entièrement détruite, et par roue perdue (s).
const REPAIR_TIME: float = 4.0
const WHEEL_TIME: float = 1.0
## Usure et dégâts sous lesquels un arrêt ne sert à rien.
const USEFUL_WEAR: float = 0.05
const USEFUL_DAMAGE: float = 0.03

## Demande de chaque pilote. Les réparations sont refusées si elles sont décochées.
var orders: Dictionary[LapTracker, PitOrder] = {}

var _pit: PitLane
## Temps restant pour chaque voiture en cours de service.
var _services: Dictionary[LapTracker, float] = {}


func _init(pit: PitLane) -> void:
	_pit = pit


func order_of(tracker: LapTracker) -> PitOrder:
	if not orders.has(tracker):
		orders[tracker] = PitOrder.new()
	return orders[tracker]


func update(trackers: Array[LapTracker], delta: float) -> void:
	for tracker: LapTracker in _services.keys():
		_services[tracker] -= delta
		if _services[tracker] <= 0.0:
			_finish(tracker)
	for tracker: LapTracker in trackers:
		if _can_serve(tracker):
			_start(tracker)


## Temps restant, 0 si la voiture n'est pas en service.
func time_left(tracker: LapTracker) -> float:
	return _services.get(tracker, 0.0)


func _can_serve(tracker: LapTracker) -> bool:
	var car: Car = tracker.car
	if car.is_held or car.is_retired or tracker.is_finished or tracker.is_out \
			or car.linear_velocity.length() > STOP_SPEED \
			or not _pit.contains(tracker.offset, tracker.lateral):
		return false
	var order: PitOrder = order_of(tracker)
	return car.tire_wear() > USEFUL_WEAR or car.compound != order.compound \
			or (order.has_repair and car.damage.health() < 1.0 - USEFUL_DAMAGE) \
			or car.wheel_loss.lost_count() > 0


func _start(tracker: LapTracker) -> void:
	var car: Car = tracker.car
	var duration: float = TIRES_TIME + WHEEL_TIME * car.wheel_loss.lost_count()
	if order_of(tracker).has_repair:
		duration += REPAIR_TIME * (1.0 - car.damage.health())
	_services[tracker] = duration
	car.is_held = true
	service_started.emit(tracker, duration)


func _finish(tracker: LapTracker) -> void:
	_services.erase(tracker)
	if order_of(tracker).has_repair:
		tracker.car.damage.repair()
	tracker.car.renew_tires(order_of(tracker).compound)
	tracker.car.mud.wash()
	tracker.car.is_held = false
	service_finished.emit(tracker)
