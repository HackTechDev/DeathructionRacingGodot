extends "res://tests/test_case.gd"
## Pneus, pluie et ciels intermédiaires.


func test_compound_tables() -> void:
	for table: Array in [PitOrder.GRIPS, PitOrder.WEARS, PitOrder.WET_LOSSES] as Array[Array]:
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
		if compound != PitOrder.Compound.DIRT:
			check(not PitOrder.is_wrong_for(compound as PitOrder.Compound, middle), "gomme %d" % compound)


func test_rain_tires_win_only_in_the_wet() -> void:
	var before: float = CarWheel.wetness
	var rain: float = PitOrder.GRIPS[PitOrder.Compound.RAIN]
	CarWheel.wetness = 0.0
	check(rain * CarWheel.weather_grip(PitOrder.Compound.RAIN) < CarWheel.weather_grip(), "meilleurs sur le sec")
	CarWheel.wetness = 1.0
	check(rain * CarWheel.weather_grip(PitOrder.Compound.RAIN)
			> PitOrder.GRIPS[PitOrder.Compound.SOFT] * CarWheel.weather_grip(), "moins bons sous la pluie")
	CarWheel.wetness = before


## Les pneus terre gagnent sur un sol meuble, par tous les temps, et perdent sur le bitume.
func test_dirt_tires_need_loose_ground() -> void:
	var before: float = CarWheel.wetness
	var dirt: PitOrder.Compound = PitOrder.Compound.DIRT
	for wetness: float in [0.0, 1.0] as Array[float]:
		CarWheel.wetness = wetness
		for is_loose: bool in [false, true]:
			var best: PitOrder.Compound = PitOrder.best_for(5, wetness, is_loose)
			equal(best == dirt, is_loose, "pneus conseillés")
			check(not PitOrder.is_wrong_for(best, wetness, is_loose), "pneus conseillés refusés")
			for other: int in PitOrder.Compound.values():
				var kind: PitOrder.Compound = other as PitOrder.Compound
				if kind != best and kind != PitOrder.Compound.SOFT:
					check(PitOrder.grip_of(best, is_loose) * CarWheel.weather_grip(best)
							>= PitOrder.grip_of(kind, is_loose) * CarWheel.weather_grip(kind),
							"%s mieux que %s" % [PitOrder.NAMES[kind], PitOrder.NAMES[best]])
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


## Le soleil descend sans à-coup jusque dans la mer, et la lune ne le remplace qu'éteint.
func test_dusk_is_smooth() -> void:
	for evening: String in ["soir", "neon"]:
		_check_evening(evening)


func _check_evening(evening: String) -> void:
	var skies: Array[SkyPreset] = Dusk.skies(evening)
	var before: SkyPreset = Dusk.sky_at(skies, 0.0)
	check(not before.is_night and before.sun_elevation > 10.0, "la balade ne commence pas de jour")
	for i: int in range(1, 201):
		var sky: SkyPreset = Dusk.sky_at(skies, i / 200.0)
		check(absf(sky.sun_energy - before.sun_energy) < 0.06, "lumière brusque à %d" % i)
		check(absf(sky.stars - before.stars) < 0.05, "étoiles brusques à %d" % i)
		check(sky.sky_horizon_color.r - before.sky_horizon_color.r < 0.05, "ciel brusque à %d" % i)
		if absf(sky.sun_azimuth - before.sun_azimuth) > 1.0:
			check(before.sun_energy < 0.06, "le soleil saute à %d" % i)
		before = sky
	check(before.is_night and before.stars == 1.0, "pas de nuit étoilée")
