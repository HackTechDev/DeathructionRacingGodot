class_name TagController
extends ArenaPilot
## Joue au chat : fuit celui qui l'est, ou poursuit le plus proche s'il l'est lui-même.
## Confie la conduite à l'un ou l'autre de deux pilotes.

## Temps entre deux choix de proie (s), et allure du chat : il doit pouvoir rattraper.
const CHOICE_INTERVAL: float = 2.5
const CAT_PACE: float = 1.3

var _choice_timer: float = 0.0
var _chaser: ChaserController = ChaserController.new()
var _evader: EvaderController = EvaderController.new()
var _cat: Car


func setup(rival: Car, others: Array[Car], arena: Arena, profile: AIProfile) -> void:
	super(rival, others, arena, profile)
	# Le chat n'évite personne : toute voiture touchée lui convient.
	var nobody: Array[Car] = []
	for pilot: ArenaPilot in [_chaser, _evader] as Array[ArenaPilot]:
		add_child(pilot)
		pilot.setup(rival, others if pilot == _evader else nobody, arena, profile)
		pilot.respawn_requested.connect(respawn_requested.emit)


func follow_cat(cat: Car) -> void:
	_cat = cat
	_choice_timer = 0.0
	_chaser.pace = CAT_PACE


func update(car: Car, delta: float) -> void:
	var pilot: ArenaPilot = _evader
	if _cat == car:
		pilot = _chaser
		_choice_timer -= delta
		if _choice_timer <= 0.0:
			_choice_timer = CHOICE_INTERVAL
			pilot.set_rival(_nearest(car))
	elif _cat:
		pilot.set_rival(_cat)
	pilot.lures = lures
	pilot.update(car, delta)
	throttle = pilot.throttle
	brake = pilot.brake
	steering = pilot.steering


func _nearest(car: Car) -> Car:
	var best: Car = null
	for other: Car in _others:
		if other != car and (not best or car.global_position.distance_squared_to(
				other.global_position) < car.global_position.distance_squared_to(
				best.global_position)):
			best = other
	return best
