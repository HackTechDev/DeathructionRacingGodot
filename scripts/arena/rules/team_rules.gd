class_name TeamRules
extends DemolitionRules
## Démolition par équipes : les bleus, avec le joueur, contre les rouges.

const FRIENDLY_INTENSITY: float = 0.1
const BLUE: Color = Color(0.15, 0.4, 0.95)
const RED: Color = Color(0.9, 0.15, 0.1)

var _blues: Array[Car] = []
var _reds: Array[Car] = []
var _blue_count: int = 0


## Les bleus entrent les premiers. Le joueur compte pour un.
func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	_blue_count = floori((profiles.size() - 1) / 2.0)
	return profiles


func livery_for(profile: AIProfile, index: int) -> CarLivery:
	var livery: CarLivery = profile.livery()
	livery.color = BLUE if index < _blue_count else RED
	return livery


func setup(player: Car, opponents: Array[Car]) -> void:
	_blues.append(player)
	player.gadget.allies = _blues
	super(player, opponents)
	var livery: CarLivery = CarLivery.from_dictionary(player.livery.to_dictionary())
	livery.color = BLUE
	player.repaint(livery)
	for car: Car in _cars:
		CarMarker.mark(car, BLUE if car in _blues else RED, 0.7)


func create_pilot() -> ArenaPilot:
	return TeamController.new()


func brief(pilot: ArenaPilot, car: Car) -> void:
	# Le joueur, lui, rejoint les bleus une fois tout le monde en place.
	var team: Array[Car] = _blues if _blues.size() < _blue_count else _reds
	team.append(car)
	car.gadget.allies = team
	(pilot as TeamController).join(team)


func id() -> String:
	return "equipes"


func is_victory() -> bool:
	return _left(_reds) == 0


func start_text() -> String:
	return "Bleus contre rouges !"


func wrecks_title() -> String:
	return "Bleus / Rouges"


func wrecks_text() -> String:
	return "%d / %d" % [_left(_blues), _left(_reds)]


func _left(team: Array[Car]) -> int:
	return team.filter(func(car: Car) -> bool: return car not in _losers).size()


func _team_of(car: Car) -> Array[Car]:
	return _blues if car in _blues else _reds


## Un choc entre partenaires n'abîme presque pas.
func _set_intensities() -> void:
	super()
	for car: Car in _cars:
		var attacker: Car = _attackers.get(car)
		if attacker and _since_hit[car] < BLAME_DURATION and attacker in _team_of(car):
			car.damage.intensity = FRIENDLY_INTENSITY


func _eliminate(car: Car) -> void:
	if car in _losers:
		return
	_losers.append(car)
	_loss_times[car] = elapsed
	car.break_down()
	CarMarker.clear(car)
	var attacker: Car = _attackers.get(car)
	if attacker and _since_hit[car] < CREDIT_DURATION and attacker not in _team_of(car):
		_wrecks[attacker] += 1
	if _left(_reds) == 0:
		finished.emit("Les bleus gagnent !", true)
	elif car == _player:
		finished.emit("Vous êtes détruit !", true)
	else:
		announced.emit("%s détruit" % car.driver_name)
