class_name DriverStory
extends RefCounted
## Histoire des pilotes du championnat : leur relation avec le joueur, et leur voiture, qui
## change entre les saisons.

## Relation à partir de laquelle un pilote peut devenir un allié, ou un ennemi juré.
const ALLY: float = 0.5
const NEMESIS: float = -0.5
## Effet d'une manche : dégâts causés par le joueur, épave, ou conduite irréprochable.
const HURT_COST: float = 0.5
const WRECK_COST: float = 0.3
const CLEAN_GAIN: float = 0.12
## Dégâts en dessous desquels un pilote ne reproche rien.
const CLEAN_HURT: float = 0.05
## Part de la relation gardée d'une saison à l'autre.
const MEMORY: float = 0.7
## Un ennemi juré se surpasse.
const NEMESIS_OFFSET: float = 0.03
## Prix de la plus chère voiture accessible à un pilote, selon la saison (€).
const FIRST_BUDGET: int = 5000
const SEASON_BUDGET: int = 1500

## Relation de chaque pilote avec le joueur, de -1 à 1.
var bonds: Dictionary[String, float] = {}
## Voiture de chaque pilote, par nom de fichier. Absent = celle de ses débuts.
var cars: Dictionary[String, String] = {}


func clear() -> void:
	bonds.clear()
	cars.clear()


func bond_of(name: String) -> float:
	return bonds.get(name, 0.0)


## Le pilote le plus hostile, s'il l'est assez, sinon vide. Il n'y en a qu'un.
func nemesis() -> String:
	return _extreme(-1.0, -NEMESIS)


## Le pilote le plus amical, s'il l'est assez, sinon vide.
func ally() -> String:
	return _extreme(1.0, ALLY)


func car_of(driver: AIProfile) -> CarSpecs:
	if not cars.has(driver.display_name):
		return driver.car
	return load("res://resources/cars/%s.tres" % cars[driver.display_name])


## Ce que chacun retient d'une manche.
func remember(report: RoundReport) -> void:
	for name: String in report.names:
		if name == Career.PLAYER:
			continue
		var hurt: float = report.hurt.get(name, 0.0)
		var wrecks: int = report.wrecked.count(name)
		var change: float = -hurt * HURT_COST - wrecks * WRECK_COST
		if hurt < CLEAN_HURT and wrecks == 0:
			change = CLEAN_GAIN
		bonds[name] = clampf(bond_of(name) + change, -1.0, 1.0)


## Entre deux saisons : le premier des pilotes garde sa voiture, les autres en changent.
## L'ennemi juré se sert avant eux, et prend la plus chère.
func change_cars(ranking: PackedStringArray, next_season: int) -> void:
	var drivers: Dictionary[String, AIProfile] = {}
	for driver: AIProfile in Catalog.drivers():
		drivers[driver.display_name] = driver
	var order: Array[String] = []
	for name: String in ranking:
		if drivers.has(name):
			order.append(name)
	var winner: String = order.pop_front()
	var garage: Array[CarSpecs] = _affordable(next_season)
	garage.erase(car_of(drivers[winner]))
	var enemy: String = nemesis()
	if enemy in order:
		order.erase(enemy)
		order.push_front(enemy)
	for name: String in order:
		var current: CarSpecs = car_of(drivers[name])
		var choices: Array[CarSpecs] = garage.filter(
				func(specs: CarSpecs) -> bool: return specs != current)
		var chosen: CarSpecs = choices[0] if name == enemy else choices.pick_random()
		garage.erase(chosen)
		cars[name] = RecordBook.id_of(chosen)
	for name: String in bonds:
		bonds[name] *= MEMORY


## Relations et voitures lues dans un fichier : ce qui n'a pas de sens est ignoré.
func restore(saved_bonds: Dictionary, saved_cars: Dictionary) -> void:
	clear()
	var known: Array[String] = []
	for specs: CarSpecs in Catalog.cars():
		known.append(RecordBook.id_of(specs))
	for driver: AIProfile in Catalog.drivers():
		var name: String = driver.display_name
		var bond: Variant = saved_bonds.get(name)
		if bond is float and is_finite(bond as float):
			bonds[name] = clampf(bond, -1.0, 1.0)
		var car: Variant = saved_cars.get(name)
		if car is String and known.has(car):
			cars[name] = car


func _extreme(direction: float, threshold: float) -> String:
	var result: String = ""
	var best: float = threshold
	for name: String in bonds:
		if bonds[name] * direction >= best:
			best = bonds[name] * direction
			result = name
	return result


## Voitures à la portée des pilotes, de la plus chère à la moins chère. La Tumbler reste à
## part : son bélier déséquilibrerait une course.
func _affordable(season: int) -> Array[CarSpecs]:
	var budget: int = FIRST_BUDGET + SEASON_BUDGET * season
	var result: Array[CarSpecs] = Catalog.cars().filter(func(specs: CarSpecs) -> bool:
		return specs.price <= budget and specs.ram_impulse <= 0.0)
	result.sort_custom(func(a: CarSpecs, b: CarSpecs) -> bool: return a.price > b.price)
	return result
