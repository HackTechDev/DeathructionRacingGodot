class_name AmbushMode
extends ConvoyMode
## Convoi blindé : détruire un Colosse escorté avant son arrivée. Le contraire du convoi,
## dont ce mode reprend le fourgon, les épaves et les retours en piste.

const TRUCK: String = "res://resources/cars/colosse.tres"
const TRUCK_NAME: String = "Le blindé"
const TRUCK_COLOR: Color = Color(0.36, 0.4, 0.3)
## Ses trois tonnes bougent à peine sous les coups : il faut compter même les plus faibles.
const TRUCK_FRAGILITY: float = 0.05
const TRUCK_TOLERANCE: float = 0.4
## Dégâts du camion quand le joueur vient de le toucher, et tout seul.
const HIT_INTENSITY: float = 2.8
const CRASH_INTENSITY: float = 0.05
const BLAME_DURATION: float = 1.0
## L'escorte, sinon, resterait au loin quand elle passe devant le joueur.
const GUARD_WAITING_PACE: float = 0.6

var _since_hit: float = INF


func _van_driver() -> AIProfile:
	var driver: AIProfile = super()
	driver.display_name = TRUCK_NAME
	driver.color = TRUCK_COLOR
	var specs: CarSpecs = (load(TRUCK) as CarSpecs).duplicate()
	specs.fragility = TRUCK_FRAGILITY
	specs.impact_tolerance = TRUCK_TOLERANCE
	driver.car = specs
	return driver


## Le joueur part derrière l'escorte.
func player_slot(wanted: int) -> int:
	return maxi(wanted, 2)


func _give_orders() -> void:
	_van.car.shot.connect(_on_van_attacked.unbind(1))
	_van.car.shoved.connect(_on_van_attacked)
	var convoy: Array[Car] = [_van.car]
	for guard: LapTracker in _raiders:
		convoy.append(guard.car)
	for guard: LapTracker in _raiders:
		guard.car.gadget.allies.append_array(convoy)
		(guard.car.controller as AIController).hunt(_player, GUARD_WAITING_PACE)
	_van.car.gadget.allies.append_array(convoy)


## Appelé avant les voitures : le choc du tick compte avec la bonne intensité.
func update(delta: float) -> void:
	super(delta)
	_since_hit += delta
	if _player.car in _van.car.get_colliding_bodies():
		_since_hit = 0.0
	_van.car.damage.intensity = \
			HIT_INTENSITY if _since_hit < BLAME_DURATION else CRASH_INTENSITY


func start_text() -> String:
	return "Arrêtez le blindé !"


func is_victory() -> bool:
	return _is_over and not _van.is_finished


func ranked() -> Array[LapTracker]:
	var convoy: Array[LapTracker] = [_van]
	convoy.append_array(_raiders)
	var alone: Array[LapTracker] = [_player]
	return convoy + alone if _van.is_finished else alone + convoy


func is_player_threatened() -> bool:
	return _van.current_lap == _van.lap_count


func result_title(_place: int) -> String:
	return "Le blindé est passé !" if _van.is_finished else "Blindé détruit !"


func result_values(tracker: LapTracker) -> PackedStringArray:
	var role: String = "escorte"
	if tracker == _player:
		role = "chasseur"
	elif tracker == _van:
		role = "blindé"
	return [role, "%d %%" % ceili(tracker.car.damage.health() * 100.0)]


func _warning() -> String:
	return "Le blindé va céder !"


func _on_van_attacked(attacker: Car) -> void:
	if attacker == _player.car:
		_since_hit = 0.0
