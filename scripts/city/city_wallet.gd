class_name CityWallet
extends RefCounted
## Argent gagné en ville, gardé d'une balade à l'autre avec les statistiques.

const STAT: StringName = &"city_cash"


static func cash() -> int:
	return roundi(PlayerStats.value(STAT))


static func earn(amount: int) -> void:
	PlayerStats.add(STAT, amount)
	PlayerStats.save()


## Prend ce qui reste, au plus `amount`. Renvoie la somme prise.
static func charge(amount: int) -> int:
	var taken: int = mini(amount, cash())
	PlayerStats.add(STAT, -taken)
	PlayerStats.save()
	return taken
