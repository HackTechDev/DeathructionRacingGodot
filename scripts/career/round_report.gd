class_name RoundReport
extends RefCounted
## Ce que le joueur a fait pendant une manche du championnat.

## Une épave lui est due s'il a touché la voiture depuis moins longtemps (s).
const BLAME_DURATION: float = 4.0
## De même pour de simples dégâts (s).
const HURT_DURATION: float = 1.0

## Pilotes du premier au dernier.
var names: PackedStringArray = []
## Solidité de sa voiture à la fin.
var health: float = 1.0
## Pénalités reçues (s).
var penalty: float = 0.0
## Faux s'il a été éliminé ou détruit avant la fin.
var is_arrived: bool = true
## Pilotes qu'il a détruits, un par épave.
var wrecked: PackedStringArray = []
## Dégâts qu'il a causés à chaque pilote.
var hurt: Dictionary[String, float] = {}
var slams: int = 0
var goals: int = 0

var _player: Car
var _since_touch: Dictionary[Car, float] = {}


func follow(player: Car) -> void:
	_player = player


## Suit un adversaire.
func watch(car: Car) -> void:
	_since_touch[car] = INF
	car.shoved.connect(_on_touched.bind(car))
	car.shot.connect(func(attacker: Car, _amount: float) -> void: _on_touched(attacker, car))
	car.damage.damaged.connect(func(amount: float, _direction: Vector3) -> void:
		if _since_touch[car] < HURT_DURATION or _player in car.get_colliding_bodies():
			hurt[car.driver_name] = hurt.get(car.driver_name, 0.0) + amount)
	car.damage.wrecked.connect(_on_wrecked.bind(car))


func update(delta: float) -> void:
	for car: Car in _since_touch:
		_since_touch[car] += delta
		if _player in car.get_colliding_bodies():
			_since_touch[car] = 0.0


func _on_touched(attacker: Car, car: Car) -> void:
	if attacker == _player:
		_since_touch[car] = 0.0


func _on_wrecked(car: Car) -> void:
	# Le choc fatal lui-même peut être le premier contact.
	if _since_touch[car] < BLAME_DURATION or _player in car.get_colliding_bodies():
		wrecked.append(car.driver_name)
