class_name Career
extends RefCounted
## Championnat du joueur, conservé entre les parties : manches, points, argent et garage.

enum Upgrade { ENGINE, TIRES, ARMOR }

const PATH: String = "user://career.cfg"
const PLAYER: String = "Vous"
## Barème et primes, dans l'ordre d'arrivée.
const POINTS: Array[int] = [10, 8, 6, 4, 3, 2]
const PRIZES: Array[int] = [1500, 1100, 800, 600, 450, 350]
const TITLE_PRIZE: int = 3000
const START_MONEY: int = 800
## Réparation complète : part du prix de la voiture, avec un minimum.
const REPAIR_SHARE: float = 0.12
const MIN_REPAIR_COST: int = 300
## Même une épave est remise en état de prendre le départ.
const MIN_HEALTH: float = 0.45
const MAX_LEVEL: int = 3
const UPGRADE_NAMES: PackedStringArray = ["Moteur", "Pneus", "Blindage"]
const UPGRADE_COSTS: Array[int] = [700, 1400, 2600]
## Effet d'un cran d'amélioration.
const ENGINE_STEP: float = 0.05
const GRIP_STEP: float = 0.015
const ARMOR_STEP: float = 0.15
## Niveau des adversaires, plus élevé à chaque saison.
const FIRST_OFFSET: float = -0.05
const SEASON_OFFSET: float = 0.03
const MAX_OFFSET: float = 0.08

static var season: int = 1
static var round_index: int = 0
static var money: int = START_MONEY
static var car_id: String = ""
## Points de chaque pilote, par nom.
static var points: Dictionary[String, int] = {}
## Solidité de chaque voiture possédée, par nom de fichier.
static var garage: Dictionary[String, float] = {}
## Niveaux d'amélioration de chaque voiture possédée.
static var upgrades: Dictionary[String, Array] = {}
static var story: DriverStory = DriverStory.new()

static var _is_loaded: bool = false


static func prepare() -> void:
	if not _is_loaded:
		_is_loaded = true
		_read()


static func reset() -> void:
	season = 1
	round_index = 0
	money = START_MONEY
	points.clear()
	garage.clear()
	upgrades.clear()
	story.clear()
	for specs: CarSpecs in Catalog.cars():
		if specs.price == 0:
			_receive(RecordBook.id_of(specs))
	car_id = garage.keys()[0]


static func calendar() -> Array[CareerRound]:
	return CareerRound.calendar(season)


static func current_round() -> CareerRound:
	return calendar()[round_index]


static func current_contract() -> SponsorContract:
	return SponsorContract.offer(season, round_index, current_round().mode)


static func current_car() -> CarSpecs:
	return load("res://resources/cars/%s.tres" % car_id)


static func owns(id: String) -> bool:
	return garage.has(id)


static func buy(specs: CarSpecs) -> bool:
	if owns(RecordBook.id_of(specs)) or money < specs.price:
		return false
	money -= specs.price
	_receive(RecordBook.id_of(specs))
	car_id = RecordBook.id_of(specs)
	save()
	return true


static func repair_cost() -> int:
	var full: float = maxf(current_car().price * REPAIR_SHARE, MIN_REPAIR_COST)
	return ceili(full * (1.0 - garage[car_id]) / 10.0) * 10


## Répare tout, ou ce que l'argent permet.
static func repair() -> void:
	var cost: int = repair_cost()
	if cost == 0:
		return
	var paid: int = mini(cost, money)
	garage[car_id] = lerpf(garage[car_id], 1.0, float(paid) / cost)
	money -= paid
	save()


static func level_of(upgrade: Upgrade) -> int:
	return upgrades[car_id][upgrade]


## Prix du cran suivant, 0 au maximum.
static func upgrade_cost(upgrade: Upgrade) -> int:
	var level: int = level_of(upgrade)
	return UPGRADE_COSTS[level] if level < MAX_LEVEL else 0


static func improve(upgrade: Upgrade) -> void:
	var cost: int = upgrade_cost(upgrade)
	if cost == 0 or money < cost:
		return
	money -= cost
	upgrades[car_id][upgrade] += 1
	save()


static func race_config() -> RaceConfig:
	var stage: CareerRound = current_round()
	var config: RaceConfig = RaceConfig.new()
	config.is_career = true
	config.title = "Saison %d, manche %d/%d\n%s" % [
		season, round_index + 1, calendar().size(), current_contract().offer_text()]
	config.mode = stage.mode
	if stage.is_arena():
		config.arena_scene = stage.scene()
		config.has_pickups = true
	else:
		config.track_scene = stage.scene()
		config.lap_count = stage.laps
	config.sky = stage.sky_preset()
	config.player_car = _improved(Settings.load_setup(car_id).applied_to(current_car()))
	config.player_livery = Settings.load_livery(current_car())
	config.player_health = maxf(garage[car_id], MIN_HEALTH)
	var offset: float = minf(FIRST_OFFSET + SEASON_OFFSET * (season - 1), MAX_OFFSET)
	for driver: AIProfile in Catalog.drivers():
		var is_nemesis: bool = driver.display_name == story.nemesis()
		var opponent: AIProfile = driver.adjusted(
				offset + (DriverStory.NEMESIS_OFFSET if is_nemesis else 0.0))
		opponent.car = story.car_of(driver)
		config.opponents.append(opponent)
	config.nemesis = story.nemesis()
	config.ally = story.ally()
	config.player_grid_slot = config.opponents.size()
	return config


## Enregistre une manche terminée. Renvoie le bilan à afficher.
static func finish_round(report: RoundReport) -> String:
	var names: PackedStringArray = report.names
	var contract: SponsorContract = current_contract()
	for i: int in names.size():
		points[names[i]] = points.get(names[i], 0) + (POINTS[i] if i < POINTS.size() else 0)
	var place: int = names.find(PLAYER)
	var prize: int = PRIZES[mini(place, PRIZES.size() - 1)]
	money += prize
	garage[car_id] = clampf(report.health, 0.0, 1.0)
	var bonds_note: String = _update_bonds(report)
	round_index += 1
	var text: String = "Championnat : +%d points, +%d €" % [
		POINTS[mini(place, POINTS.size() - 1)], prize]
	if contract.is_met(report):
		money += contract.reward()
		text += "\nContrat rempli : +%d €" % contract.reward()
	else:
		text += "\nContrat manqué : %s" % contract.text()
	text += bonds_note
	if round_index >= calendar().size():
		text += "\n" + _finish_season()
	save()
	return text


## Pilotes par points décroissants.
static func ranking() -> PackedStringArray:
	var names: Array[String] = [PLAYER]
	for driver: AIProfile in Catalog.drivers():
		names.append(driver.display_name)
	names.sort_custom(func(a: String, b: String) -> bool:
		return points.get(a, 0) > points.get(b, 0))
	return PackedStringArray(names)


static func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("season", "number", season)
	file.set_value("season", "round", round_index)
	file.set_value("season", "points", points)
	file.set_value("drivers", "bonds", story.bonds)
	file.set_value("drivers", "cars", story.cars)
	file.set_value("garage", "money", money)
	file.set_value("garage", "car", car_id)
	file.set_value("garage", "cars", garage)
	file.set_value("garage", "upgrades", upgrades)
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Championnat non enregistré : %s" % error_string(error))


## Renvoie la nouvelle à annoncer, si un pilote devient un ennemi juré ou un allié.
static func _update_bonds(report: RoundReport) -> String:
	var old_nemesis: String = story.nemesis()
	var old_ally: String = story.ally()
	story.remember(report)
	var note: String = ""
	if story.nemesis() and story.nemesis() != old_nemesis:
		note += "\n%s devient votre ennemi juré" % story.nemesis()
	if story.ally() and story.ally() != old_ally:
		note += "\n%s devient votre allié" % story.ally()
	return note


static func _finish_season() -> String:
	var final: PackedStringArray = ranking()
	var place: int = final.find(PLAYER) + 1
	var text: String = "Saison %d : %de, titre pour %s" % [season, place, final[0]]
	if place == 1:
		money += TITLE_PRIZE
		text = "Champion de la saison %d !   +%d €" % [season, TITLE_PRIZE]
		PlayerStats.add(&"titles")
	season += 1
	story.change_cars(final, season)
	round_index = 0
	points.clear()
	return text


static func _receive(id: String) -> void:
	garage[id] = 1.0
	upgrades[id] = [0, 0, 0]


static func _improved(specs: CarSpecs) -> CarSpecs:
	var levels: Array = upgrades[car_id]
	var result: CarSpecs = specs.duplicate()
	result.model = specs.model if specs.model else specs
	result.max_torque *= 1.0 + ENGINE_STEP * levels[Upgrade.ENGINE]
	result.front_grip *= 1.0 + GRIP_STEP * levels[Upgrade.TIRES]
	result.rear_grip *= 1.0 + GRIP_STEP * levels[Upgrade.TIRES]
	result.fragility *= 1.0 - ARMOR_STEP * levels[Upgrade.ARMOR]
	return result


## Le fichier peut avoir été modifié à la main : ce qui n'a pas de sens est ignoré.
static func _read() -> void:
	reset()
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK:
		return
	season = maxi(_int(file, "season", "number", 1), 1)
	round_index = clampi(_int(file, "season", "round", 0), 0, calendar().size() - 1)
	money = maxi(_int(file, "garage", "money", START_MONEY), 0)
	var saved: Dictionary = _dictionary(file, "season", "points")
	for name: Variant in saved:
		if name is String and saved[name] is int:
			points[name as String] = saved[name]
	story.restore(_dictionary(file, "drivers", "bonds"), _dictionary(file, "drivers", "cars"))
	var cars: Dictionary = _dictionary(file, "garage", "cars")
	var levels: Dictionary = _dictionary(file, "garage", "upgrades")
	for specs: CarSpecs in Catalog.cars():
		var id: String = RecordBook.id_of(specs)
		if cars.get(id) is not float:
			continue
		_receive(id)
		garage[id] = clampf(cars[id], 0.0, 1.0)
		var row: Variant = levels.get(id)
		if row is Array and (row as Array).size() == Upgrade.size():
			for i: int in Upgrade.size():
				if row[i] is int:
					upgrades[id][i] = clampi(row[i], 0, MAX_LEVEL)
	var chosen: Variant = file.get_value("garage", "car", "")
	if chosen is String and garage.has(chosen):
		car_id = chosen


static func _int(file: ConfigFile, section: String, key: String, fallback: int) -> int:
	var value: Variant = file.get_value(section, key, fallback)
	return value if value is int else fallback


static func _dictionary(file: ConfigFile, section: String, key: String) -> Dictionary:
	var value: Variant = file.get_value(section, key, {})
	return value if value is Dictionary else {}
