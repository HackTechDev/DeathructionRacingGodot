class_name Radio
extends RefCounted
## Radio des pilotes : ils râlent contre le joueur, s'en souviennent et se vengent.

signal said(text: String)

## Rancune laissée par un choc, selon les dégâts, et par une destruction.
const HIT_GRUDGE: float = 1.6
const WRECK_GRUDGE: float = 0.4
## Un choc plus léger ne fâche personne.
const MIN_HIT: float = 0.04
const PAUSE: float = 9.0
## Délai avant les menaces du départ (s).
const THREAT_DELAY: float = 6.0
## Un contact reste dû au joueur pendant ce temps (s).
const BLAME_DURATION: float = 1.0
const LINES: Dictionary[StringName, Array] = {
	&"threat": [
		"Je n'ai pas oublié la dernière fois. Surveille tes rétros !",
		"Toi et moi, on a un compte à régler.",
		"Aujourd'hui, c'est toi qui finis dans le mur.",
	],
	&"hit": [
		"Hé ! Tu conduis avec les pieds ?",
		"Encore un coup comme ça et je te retrouve.",
		"Ma peinture était neuve !",
		"C'est noté. Tu me le paieras.",
	],
	&"furious": [
		"Cette fois, c'est la guerre !",
		"Je me moque de la course, je veux ta voiture !",
	],
	&"wrecked": [
		"Tu m'as détruit ! On se reverra à la prochaine course.",
		"Très drôle. Profites-en, ça ne durera pas.",
	],
	&"gloat": [
		"Voilà, on est quittes !",
		"Ça, c'était pour la dernière fois.",
	],
}

var _player: Car
var _drivers: Dictionary[Car, float] = {}
var _silence: float = PAUSE
var _elapsed: float = 0.0
var _has_threatened: bool = false
var _last_line: String = ""


func _init(player: Car) -> void:
	_player = player
	player.damage.damaged.connect(_on_player_damaged)


func watch(car: Car) -> void:
	_drivers[car] = 0.0
	car.damage.damaged.connect(_on_damaged.bind(car))
	car.damage.wrecked.connect(_on_wrecked.bind(car))
	car.shoved.connect(func(attacker: Car) -> void: _blame(attacker, car))
	car.shot.connect(func(attacker: Car, amount: float) -> void:
		_blame(attacker, car)
		_on_damaged(amount, Vector3.ZERO, car))


func update(delta: float) -> void:
	_silence += delta
	_elapsed += delta
	for car: Car in _drivers:
		_drivers[car] = maxf(_drivers[car] - delta, 0.0)
		if _player in car.get_colliding_bodies():
			_drivers[car] = BLAME_DURATION
	if not _has_threatened and _elapsed > THREAT_DELAY:
		_has_threatened = true
		_threaten()


func finish() -> void:
	var names: PackedStringArray = []
	for car: Car in _drivers:
		names.append(car.driver_name)
	Rivalries.settle(names)


func _blame(attacker: Car, car: Car) -> void:
	if attacker == _player:
		_drivers[car] = BLAME_DURATION


## Le plus rancunier prend la parole.
func _threaten() -> void:
	var angriest: Car = null
	for car: Car in _drivers:
		if Rivalries.wants_revenge(car.driver_name) and (not angriest
				or Rivalries.grudge_of(car.driver_name) > Rivalries.grudge_of(angriest.driver_name)):
			angriest = car
	if angriest:
		_say(angriest, &"threat")


func _on_damaged(amount: float, _direction: Vector3, car: Car) -> void:
	if _drivers[car] <= 0.0 or amount < MIN_HIT:
		return
	var was_calm: bool = not Rivalries.wants_revenge(car.driver_name)
	Rivalries.offend(car.driver_name, amount * HIT_GRUDGE)
	var is_new: bool = was_calm and Rivalries.wants_revenge(car.driver_name)
	_say(car, &"furious" if is_new else &"hit")


func _on_wrecked(car: Car) -> void:
	if _drivers[car] <= 0.0:
		return
	Rivalries.offend(car.driver_name, WRECK_GRUDGE)
	_silence = PAUSE
	_say(car, &"wrecked")


## Un pilote vengé se calme.
func _on_player_damaged(amount: float, _direction: Vector3) -> void:
	if amount < MIN_HIT:
		return
	for car: Car in _drivers:
		if _drivers[car] > 0.0 and Rivalries.wants_revenge(car.driver_name) \
				and car.damage.health() > 0.0:
			Rivalries.offend(car.driver_name, -amount)
			_say(car, &"gloat")
			return


func _say(car: Car, topic: StringName) -> void:
	if _silence < PAUSE:
		return
	_silence = 0.0
	var lines: Array = LINES[topic].filter(func(line: String) -> bool: return line != _last_line)
	_last_line = lines.pick_random()
	said.emit("%s, à la radio : « %s »" % [car.driver_name, _last_line])
