class_name DailyChallenge
extends RefCounted
## Défi du jour : circuit, voiture et ciel tirés de la date, les mêmes pour tout le monde.

const LAPS: int = 3


static func today() -> String:
	return Time.get_date_string_from_system(true)


static func config_for(date: String) -> RaceConfig:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = date.hash()
	var config: RaceConfig = RaceConfig.new()
	config.mode = RaceConfig.Mode.TIME_TRIAL
	config.track_number = random.randi_range(1, TrackGenerator.MAX_NUMBER)
	var cars: Array[CarSpecs] = Catalog.cars()
	config.player_car = cars[random.randi_range(0, cars.size() - 1)]
	config.player_livery = Settings.load_livery(RecordBook.id_of(config.player_car))
	var skies: Array[SkyPreset] = Catalog.skies()
	config.sky = skies[random.randi_range(0, skies.size() - 1)]
	config.lap_count = LAPS
	config.tire_wear = 0.0
	config.daily_date = date
	config.title = "Défi du %s" % DailyLog.short_date(date)
	return config
