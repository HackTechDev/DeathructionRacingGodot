extends "res://tests/test_case.gd"
## Championnat : calendrier, manches et bilan.


func test_calendars() -> void:
	var seen: Dictionary[String, bool] = {}
	for season: int in range(1, 9):
		var rounds: Array[CareerRound] = CareerRound.calendar(season)
		equal(rounds.size(), 8, "manches de la saison %d" % season)
		var was_arena: bool = false
		var arenas: int = 0
		var text: String = ""
		for stage: CareerRound in rounds:
			check(ResourceLoader.exists(stage.scene().resource_path), stage.place)
			check(stage.sky_preset() != null, stage.sky)
			check(not (was_arena and stage.is_arena()), "deux arènes de suite, saison %d" % season)
			check(stage.is_arena() or stage.laps > 0, "manche sans tours")
			was_arena = stage.is_arena()
			arenas += int(was_arena)
			text += "%s %d %s, " % [stage.place, stage.mode, stage.sky]
		equal(arenas, 2, "arènes de la saison %d" % season)
		equal(rounds[-1].mode, RaceConfig.Mode.CLASSIC, "finale")
		check(not rounds[0].is_arena(), "la saison s'ouvre en arène")
		check(not seen.has(text), "saison %d déjà vue" % season)
		seen[text] = true
		equal(CareerRound.calendar(season)[2].place, rounds[2].place, "calendrier instable")


func test_every_round_can_start() -> void:
	Career.reset()
	for index: int in Career.calendar().size():
		Career.round_index = index
		var config: RaceConfig = Career.race_config()
		check((config.arena_scene if config.is_arena() else config.track_scene) != null,
				"manche %d sans terrain" % index)
	Career.reset()


func test_a_season_goes_by() -> void:
	Career.reset()
	var names: PackedStringArray = [Career.PLAYER]
	for driver: AIProfile in Catalog.drivers():
		names.append(driver.display_name)
	for index: int in CareerRound.calendar(1).size():
		equal(Career.round_index, index, "manche")
		Career.finish_round(names, 0.8)
	equal(Career.season, 2, "saison suivante")
	equal(Career.round_index, 0, "première manche")
	check(Career.points.is_empty(), "points gardés")
	Career.reset()
