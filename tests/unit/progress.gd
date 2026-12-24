extends "res://tests/test_case.gd"
## Défi du jour, récompenses et réglages des modes.


func test_dates_cross_months() -> void:
	equal(DailyLog.shifted("2026-03-01", -1), "2026-02-28", "veille du 1er mars")
	equal(DailyLog.shifted("2026-12-31", 1), "2027-01-01", "lendemain du 31 décembre")


func test_streak() -> void:
	for date: String in ["2026-05-01", "2026-05-02", "2026-05-03", "2026-05-05"] as Array[String]:
		DailyLog.record(date, 90.0, 0)
	equal(DailyLog.streak("2026-05-03"), 3, "série courue")
	equal(DailyLog.streak("2026-05-04"), 3, "série encore tenable")
	equal(DailyLog.streak("2026-05-05"), 1, "série après un jour manqué")
	equal(DailyLog.streak("2026-05-10"), 0, "série perdue")
	equal(DailyLog.best_streak(), 3, "record")


func test_best_lap_of_the_day() -> void:
	DailyLog.record("2026-06-01", 80.0, 1)
	DailyLog.record("2026-06-01", 85.0, 0)
	equal(DailyLog.time_of("2026-06-01"), 80.0, "temps gardé")
	equal(DailyLog.medal_of("2026-06-01"), 1, "médaille gardée")
	check(DailyLog.share_text("2026-06-01").contains("01/06"), "date absente du texte")
	DailyLog.record("n'importe quoi", 10.0, 0)
	check(not is_finite(DailyLog.time_of("n'importe quoi")), "date invalide acceptée")


func test_each_achievement_has_its_reward() -> void:
	var seen: Array[String] = []
	for item: Achievement in Achievement.all():
		var names: PackedStringArray = Reward.names_of(item.reward.kind)
		check(item.reward.index > 0 and item.reward.index < names.size(), item.title)
		var text: String = "%d/%d" % [item.reward.kind, item.reward.index]
		check(not seen.has(text), "récompense en double : " + item.reward.text())
		seen.append(text)


func test_reward_unlocks() -> void:
	var item: Achievement = Achievement.all()[0]
	check(not Reward.available(item.reward.kind).has(item.reward.index), "déjà disponible")
	PlayerStats.raise(item.stat, item.goal)
	check(Reward.available(item.reward.kind).has(item.reward.index), "toujours réservée")


func test_former_liveries_stay_free() -> void:
	for i: int in 5:
		check(Reward.available(Reward.Kind.STRIPE).has(i), "bande %d réservée" % i)
	for i: int in 10:
		check(Reward.available(Reward.Kind.TINT).has(i), "teinte %d réservée" % i)


func test_livery_tables() -> void:
	equal(CarLivery.STRIPE_NAMES.size(), CarLivery.Stripe.size(), "bandes")
	equal(CarLivery.TINT_NAMES.size(), CarLivery.TINTS.size(), "teintes")
	equal(CarLivery.FINISH_NAMES.size(), CarLivery.Finish.size(), "finitions")
	equal(CarLivery.FINISHES.size(), CarLivery.Finish.size(), "réglages des finitions")


func test_modes_are_described() -> void:
	var menu: GDScript = load("res://ui/main_menu.gd")
	var constants: Dictionary = menu.get_script_constant_map()
	equal((constants["MODE_NAMES"] as PackedStringArray).size(), RaceConfig.Mode.size(), "noms")
	equal((constants["MODE_TEXTS"] as PackedStringArray).size(), RaceConfig.Mode.size(), "textes")


func test_every_mode_has_rules() -> void:
	for mode: int in RaceConfig.Mode.values():
		var config: RaceConfig = RaceConfig.new()
		config.mode = mode as RaceConfig.Mode
		check((config.create_arena_rules() if config.is_arena() else config.create_mode()) != null,
				"mode %d sans règles" % mode)
	check(not RaceConfig.is_arena_mode(RaceConfig.Mode.PURSUIT), "Poursuite en arène")
	check(not RaceConfig.is_arena_mode(RaceConfig.Mode.CONVOY), "Convoi en arène")
