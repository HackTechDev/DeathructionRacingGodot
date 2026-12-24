extends "res://tests/test_case.gd"
## Pneus, pluie et ciels intermédiaires.


func test_compound_tables() -> void:
	for table: Array in [PitOrder.GRIPS, PitOrder.WEARS] as Array[Array]:
		equal(table.size(), PitOrder.Compound.size(), "réglages des gommes")
	equal(PitOrder.NAMES.size(), PitOrder.Compound.size(), "noms des gommes")


func test_best_tire_depends_on_rain() -> void:
	for laps: int in [1, 5, 20] as Array[int]:
		equal(PitOrder.best_for(laps, 1.0), PitOrder.Compound.RAIN, "sous la pluie")
		check(PitOrder.best_for(laps) != PitOrder.Compound.RAIN, "pneus pluie sur le sec")


func test_no_tire_is_changed_in_between() -> void:
	# Entre les deux seuils, chacun garde ses pneus : pas d'allers-retours aux stands.
	var middle: float = (PitOrder.DRY_WETNESS + PitOrder.RAIN_WETNESS) * 0.5
	for compound: int in PitOrder.Compound.values():
		check(not PitOrder.is_wrong_for(compound as PitOrder.Compound, middle), "gomme %d" % compound)


func test_rain_tires_win_only_in_the_wet() -> void:
	var before: float = CarWheel.wetness
	var rain: float = PitOrder.GRIPS[PitOrder.Compound.RAIN]
	CarWheel.wetness = 0.0
	check(rain * CarWheel.weather_grip(true) < CarWheel.weather_grip(), "meilleurs sur le sec")
	CarWheel.wetness = 1.0
	check(rain * CarWheel.weather_grip(true)
			> PitOrder.GRIPS[PitOrder.Compound.SOFT] * CarWheel.weather_grip(), "moins bons sous la pluie")
	CarWheel.wetness = before


func test_forecast() -> void:
	for i: int in 50:
		var sky: SkyPreset = SkyPreset.new()
		var rain: Rain = Rain.new([] as Array[Transform3D])
		var daylight: Daylight = Daylight.new()
		var forecast: Forecast = Forecast.new(daylight, sky, rain, 180.0)
		equal(forecast.wetness_at(0.0), 0.0, "départ")
		equal(forecast.wetness_at(forecast.rain_start + Forecast.FRONT_DURATION), 1.0, "averse")
		equal(forecast.wetness_at(forecast.rain_end + Forecast.FRONT_DURATION), 0.0, "éclaircie")
		check(forecast.rain_start < 180.0, "averse après l'arrivée")
		forecast.free()
		# Hors de la scène, les gouttes ne sont pas encore ses enfants.
		rain._drops.free()
		daylight.free()
		rain.free()


func test_mixed_sky() -> void:
	var dry: SkyPreset = SkyPreset.new()
	var wet: SkyPreset = SkyPreset.new()
	wet.wetness = 1.0
	equal(dry.mixed(wet, 0.0).wetness, 0.0, "ciel sec")
	equal(dry.mixed(wet, 0.5).wetness, 0.5, "ciel intermédiaire")
	equal(dry.wetness, 0.0, "ciel d'origine modifié")
