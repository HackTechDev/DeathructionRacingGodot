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
		var report: RoundReport = RoundReport.new()
		report.names = names
		report.health = 0.8
		Career.finish_round(report)
	equal(Career.season, 2, "saison suivante")
	equal(Career.round_index, 0, "première manche")
	check(Career.points.is_empty(), "points gardés")
	Career.reset()


func test_contracts() -> void:
	for season: int in range(1, 12):
		var rounds: Array[CareerRound] = CareerRound.calendar(season)
		for index: int in rounds.size():
			var contract: SponsorContract = SponsorContract.offer(season, index, rounds[index].mode)
			check(contract.reward() > 0 and not contract.text().is_empty(), "contrat vide")
			equal(contract.offer_text(), SponsorContract.offer(
					season, index, rounds[index].mode).offer_text(), "contrat instable")
	var report: RoundReport = RoundReport.new()
	report.names = ["Vega", Career.PLAYER, "Orion"]
	report.wrecked = ["Orion"]
	report.health = 0.6
	report.penalty = 5.0
	var expected: Dictionary[SponsorContract.Goal, bool] = {
		SponsorContract.Goal.WRECK_DRIVER: true, SponsorContract.Goal.BEAT_DRIVER: true,
		SponsorContract.Goal.NO_PENALTY: false, SponsorContract.Goal.KEEP_HEALTH: false,
		SponsorContract.Goal.WRECKS: false, SponsorContract.Goal.SLAMS: false,
		SponsorContract.Goal.GOALS: false,
	}
	for goal: SponsorContract.Goal in expected:
		var contract: SponsorContract = SponsorContract.new()
		contract.goal = goal
		contract.target = "Orion"
		equal(contract.is_met(report), expected[goal], contract.text())
	report.names = ["Orion", Career.PLAYER]
	report.wrecked = ["Vega", "Vega"]
	report.health = 0.9
	report.penalty = 0.0
	report.slams = 2
	report.goals = 2
	for goal: SponsorContract.Goal in expected:
		var contract: SponsorContract = SponsorContract.new()
		contract.goal = goal
		contract.target = "Orion"
		equal(contract.is_met(report), not expected[goal], contract.text())


func test_contract_pays() -> void:
	Career.reset()
	Career.round_index = 2
	var contract: SponsorContract = Career.current_contract()
	for is_met: bool in [true, false]:
		Career.reset()
		Career.round_index = 2
		var report: RoundReport = RoundReport.new()
		report.names = [Career.PLAYER]
		if is_met:
			report.wrecked = [contract.target, "Vega", "Vega"]
			report.slams = 2
		Career.finish_round(report)
		equal(Career.money, Career.START_MONEY + Career.PRIZES[0]
				+ (contract.reward() if is_met else 0), "prime")
	Career.reset()
