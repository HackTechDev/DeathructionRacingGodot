class_name ArenaRules
extends RefCounted
## Règles d'une partie en arène : pilotes adverses, dégâts, fin de partie et textes.

## Message court pour le joueur.
@warning_ignore("unused_signal")
## Figure réussie par le joueur ; son plus beau moment date de `age` (s).
signal stunt_landed(title: String, points: int, age: float)
signal announced(text: String)
## La partie est terminée. `counts` : le score peut devenir un record.
@warning_ignore("unused_signal")
signal finished(title: String, counts: bool)
## Un adversaire de plus doit entrer en jeu, s'il en reste.
@warning_ignore("unused_signal")
signal opponent_needed
@warning_ignore("unused_signal")
signal respawn_needed(car: Car)
## Le joueur est retourné et ne peut plus repartir.
@warning_ignore("unused_signal")
signal player_stuck

## Après un contact, les chocs suivants restent dus à ce contact pendant ce temps (s).
const BLAME_DURATION: float = 1.0

## Temps de jeu (s).
var elapsed: float = 0.0

var _player: Car
var _opponents: Array[Car] = []
var _hits: Dictionary[Car, int] = {}
var _wreck_count: int = 0

var _blame_timers: Dictionary[Car, float] = {}


## `opponents` est partagé avec la partie.
func setup(player: Car, opponents: Array[Car]) -> void:
	_player = player
	_opponents = opponents
	player.damage.wrecked.connect(_on_player_wrecked)
	for car: Car in opponents:
		watch(car)


## Suit un adversaire, présent au départ ou arrivé en cours de partie.
func watch(car: Car) -> void:
	_hits[car] = 0
	_blame_timers[car] = 0.0
	car.damage.damaged.connect(_on_opponent_damaged.bind(car))
	car.damage.wrecked.connect(_on_opponent_wrecked.bind(car))
	car.shoved.connect(_on_opponent_shoved.bind(car))


## Appelé avant les voitures : leurs dégâts du tick utilisent la bonne intensité.
func update(delta: float) -> void:
	elapsed += delta
	for car: Car in _opponents:
		_blame_timers[car] -= delta
		if _player in car.get_colliding_bodies():
			_blame_timers[car] = BLAME_DURATION
	_set_intensities()


## Une voiture en a écrasé une autre contre un mur. Renvoie les points gagnés.
func reward_slam(_attacker: Car, _victim: Car) -> int:
	return 0


## Nom court du mode, pour ranger les records.
func id() -> String:
	return ""


## Appelé avant l'arrivée des voitures : les règles peuvent y ajouter des objets.
func prepare(_arena: Arena) -> void:
	pass


## Adversaires de la partie, dans l'ordre d'entrée.
func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	return profiles


## Décoration de l'adversaire n° `index`.
func livery_for(profile: AIProfile, _index: int) -> CarLivery:
	return profile.livery()


## Donne ses consignes à un pilote qui vient d'entrer.
func brief(_pilot: ArenaPilot, _car: Car) -> void:
	pass


func create_pilot() -> ArenaPilot:
	return null


## Nombre d'adversaires au départ, parmi ceux disponibles.
func starting_opponents(available: int) -> int:
	return available


## Temps affiché : écoulé, ou restant dans une partie limitée.
func clock() -> float:
	return elapsed


func start_text() -> String:
	return "Partez !"


## Consigne affichée en permanence, vide pour aucune.
func hint() -> String:
	return ""


func wrecks_title() -> String:
	return "Épaves"


func wrecks_text() -> String:
	return str(_wreck_count)


## Vrai si la partie finie est gagnée. Les modes de survie n'ont pas de vainqueur.
func is_victory() -> bool:
	return false


## Résultat du joueur, comparé au record.
func score() -> float:
	return elapsed


func score_name() -> String:
	return "Temps"


func format_score(value: float) -> String:
	return TimeFormat.lap(value)


## `record` est infini s'il n'y en a pas encore.
func is_better(value: float, record: float) -> bool:
	return value < record


## Objet à montrer sur la carte, ou null.
func ball() -> Node3D:
	return null


## Buts marqués par le joueur.
func player_goals() -> int:
	return 0


## Toutes les voitures, de la première à la dernière. Demandé aux modes du championnat.
func ranked_cars() -> Array[Car]:
	return []


func result_headers() -> PackedStringArray:
	return ["", "Voiture", "", ""]


func result_rows() -> Array[PackedStringArray]:
	return []


## Vrai si cette voiture et le joueur viennent de se toucher.
func _has_touched(car: Car) -> bool:
	return _blame_timers[car] > 0.0


func _set_intensities() -> void:
	pass


func _on_opponent_damaged(_amount: float, _direction: Vector3, car: Car) -> void:
	if _has_touched(car) and not car.is_held:
		_hits[car] += 1


## Les dégâts d'une onde de choc ou d'une mine sont dus à son auteur.
func _on_opponent_shoved(attacker: Car, car: Car) -> void:
	if attacker == _player:
		_blame_timers[car] = BLAME_DURATION


func _on_opponent_wrecked(_car: Car) -> void:
	pass


func _on_player_wrecked() -> void:
	pass
