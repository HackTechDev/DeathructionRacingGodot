class_name TeamController
extends BrawlerController
## Attaque l'autre équipe, et d'abord ceux qui menacent un partenaire mal en point.

## Attrait d'un adversaire proche d'un partenaire, selon l'état de celui-ci (m).
const PROTECT_BONUS: float = 30.0
const THREAT_DISTANCE: float = 18.0

var _team: Array[Car] = []


## `team` est partagée avec la partie, et contient ce pilote.
func join(team: Array[Car]) -> void:
	_team = team


func _is_target(car: Car, other: Car) -> bool:
	return super(car, other) and other not in _team


func _bonus(car: Car, other: Car) -> float:
	var bonus: float = super(car, other)
	for friend: Car in _team:
		if friend != car and not friend.is_held \
				and friend.global_position.distance_to(other.global_position) < THREAT_DISTANCE:
			bonus += PROTECT_BONUS * (1.0 - friend.damage.health())
	return bonus
