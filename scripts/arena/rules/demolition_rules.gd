class_name DemolitionRules
extends ArenaRules
## Chacun pour soi : la dernière voiture en état de rouler gagne.

## Dégâts d'une voiture qui vient d'en toucher une autre, et quand elle se cogne seule.
const HIT_INTENSITY: float = 0.9
const CRASH_INTENSITY: float = 0.35
## La tôle fatigue : les dégâts augmentent d'autant en ce temps (s), pour que la partie se conclue.
const FATIGUE_TIME: float = 60.0
## Une épave est due au dernier à l'avoir touchée pendant ce temps (s).
const CREDIT_DURATION: float = 5.0
const POINTS_PER_WRECK: int = 2
const POINTS_PER_PLACE: int = 1
const POINTS_PER_SLAM: int = 1

var _cars: Array[Car] = []
## Dernier à avoir touché chaque voiture, et temps écoulé depuis.
var _attackers: Dictionary[Car, Car] = {}
var _since_hit: Dictionary[Car, float] = {}
var _wrecks: Dictionary[Car, int] = {}
var _slams: Dictionary[Car, int] = {}
## Dans l'ordre de destruction, avec le moment.
var _losers: Array[Car] = []
var _loss_times: Dictionary[Car, float] = {}


func setup(player: Car, opponents: Array[Car]) -> void:
	_register(player)
	super(player, opponents)


func watch(car: Car) -> void:
	super(car)
	_register(car)


func update(delta: float) -> void:
	for car: Car in _cars:
		_since_hit[car] += delta
		for body: Node3D in car.get_colliding_bodies():
			var other: Car = body as Car
			if other and not other.is_held:
				_attackers[car] = other
				_since_hit[car] = 0.0
	super(delta)


func id() -> String:
	return "demolition"


func reward_slam(attacker: Car, victim: Car) -> int:
	if attacker in _losers or victim in _losers:
		return 0
	_slams[attacker] += 1
	return POINTS_PER_SLAM


func create_pilot() -> ArenaPilot:
	return BrawlerController.new()


func is_victory() -> bool:
	return _player not in _losers


func start_text() -> String:
	return "Chacun pour soi !"


func wrecks_title() -> String:
	return "En piste"


func wrecks_text() -> String:
	return "%d/%d" % [_cars.size() - _losers.size(), _cars.size()]


## Points des épaves causées, des voitures devancées et des écrasements contre un mur.
func score() -> float:
	return _wrecks[_player] * POINTS_PER_WRECK + _outlasted(_player) * POINTS_PER_PLACE \
			+ _slams[_player] * POINTS_PER_SLAM


func score_name() -> String:
	return "Score"


func format_score(value: float) -> String:
	return "%d pts" % roundi(value) if is_finite(value) else "-"


func is_better(value: float, record: float) -> bool:
	return value > 0.0 and (value > record or not is_finite(record))


func result_headers() -> PackedStringArray:
	return ["", "Pilote", "Épaves", "Murs", "Détruit à"]


## Du vainqueur au premier détruit ; les survivants sont départagés par leur solidité.
func ranked_cars() -> Array[Car]:
	var ranked: Array[Car] = _cars.filter(func(car: Car) -> bool: return car not in _losers)
	ranked.sort_custom(func(a: Car, b: Car) -> bool:
		return a.damage.health() > b.damage.health())
	for i: int in range(_losers.size() - 1, -1, -1):
		ranked.append(_losers[i])
	return ranked


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in ranked_cars():
		var state: String = TimeFormat.lap(_loss_times[car]) if car in _losers else "en piste"
		rows.append(PackedStringArray(
				[str(rows.size() + 1), car.driver_name, str(_wrecks[car]), str(_slams[car]), state]))
	return rows


func _register(car: Car) -> void:
	_cars.append(car)
	_wrecks[car] = 0
	_slams[car] = 0
	_since_hit[car] = INF
	car.shot.connect(_on_shot.bind(car))
	car.shoved.connect(func(attacker: Car) -> void: _on_shot(attacker, 0.0, car))


func _on_shot(attacker: Car, _amount: float, victim: Car) -> void:
	_attackers[victim] = attacker
	_since_hit[victim] = 0.0


func _outlasted(car: Car) -> int:
	return _losers.find(car) if car in _losers else _losers.size()


func _set_intensities() -> void:
	var fatigue: float = 1.0 + elapsed / FATIGUE_TIME
	for car: Car in _cars:
		car.damage.intensity = fatigue \
				* (HIT_INTENSITY if _since_hit[car] < BLAME_DURATION else CRASH_INTENSITY)


func _on_opponent_wrecked(car: Car) -> void:
	_eliminate(car)


func _on_player_wrecked() -> void:
	_eliminate(_player)


func _eliminate(car: Car) -> void:
	if car in _losers:
		return
	_losers.append(car)
	_loss_times[car] = elapsed
	car.break_down()
	var attacker: Car = _attackers.get(car)
	if attacker and _since_hit[car] < CREDIT_DURATION:
		_wrecks[attacker] += 1
	var left: int = _cars.size() - _losers.size()
	if car == _player:
		finished.emit("Détruit : %de" % (left + 1), true)
	elif left == 1 and _player not in _losers:
		finished.emit("Dernier debout !", true)
	elif attacker == _player and _since_hit[car] < CREDIT_DURATION:
		announced.emit("Vous avez détruit %s !" % car.driver_name)
	else:
		announced.emit("%s détruit, encore %d" % [car.driver_name, left])
