class_name DailyLog
extends RefCounted
## Défis du jour courus : meilleur temps de chaque jour, série de jours et texte à partager.

const PATH: String = "user://daily.cfg"
const SECTION: String = "days"
const DAY: int = 86400
## Jours conservés.
const MAX_DAYS: int = 400

## Meilleur tour de chaque jour (s), et sa médaille (-1 = aucune).
static var _times: Dictionary[String, float] = {}
static var _medals: Dictionary[String, int] = {}
static var _is_loaded: bool = false


## Retient un tour bouclé. Seul le meilleur du jour est gardé.
static func record(date: String, time: float, medal: int) -> void:
	_load()
	if not _is_date(date) or time >= time_of(date):
		return
	_times[date] = time
	_medals[date] = medal
	_save()


## Meilleur temps de ce jour, infini s'il n'a pas été couru.
static func time_of(date: String) -> float:
	_load()
	return _times.get(date, INF)


static func medal_of(date: String) -> int:
	_load()
	return _medals.get(date, -1)


## Jours consécutifs jusqu'à `date`. La série tient encore si `date` reste à courir.
static func streak(date: String) -> int:
	_load()
	var day: String = date if _times.has(date) else shifted(date, -1)
	var count: int = 0
	while _times.has(day):
		count += 1
		day = shifted(day, -1)
	return count


## Plus longue série jamais tenue.
static func best_streak() -> int:
	_load()
	var best: int = 0
	for date: String in _times:
		# Seul le dernier jour d'une série la mesure.
		if not _times.has(shifted(date, 1)):
			best = maxi(best, streak(date))
	return best


## Date décalée d'un nombre de jours, au format AAAA-MM-JJ.
static func shifted(date: String, days: int) -> String:
	return Time.get_date_string_from_unix_time(
			Time.get_unix_time_from_datetime_string(date) + days * DAY)


static func short_date(date: String) -> String:
	return "%s/%s" % [date.substr(8, 2), date.substr(5, 2)]


static func result_text(date: String) -> String:
	if not is_finite(time_of(date)):
		return "pas couru"
	var medal: int = medal_of(date)
	return TimeFormat.lap(time_of(date)) \
			+ (", médaille %s" % MedalTimes.NAMES[medal] if medal >= 0 else "")


## Résultat à coller dans un message.
static func share_text(date: String) -> String:
	var config: RaceConfig = DailyChallenge.config_for(date)
	var count: int = streak(date)
	return "Deathruction Racing, défi du %s : %s.\nCircuit n° %d, %s, %s. Série : %d jour%s." % [
		short_date(date), result_text(date), config.track_number,
		config.player_car.display_name, config.sky.display_name.to_lower(),
		count, "s" if count > 1 else ""]


static func _is_date(text: String) -> bool:
	return text.length() == 10 and shifted(text, 0) == text


static func _load() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	var file: ConfigFile = ConfigFile.new()
	# Fichier absent ou illisible : l'historique repart de zéro.
	if file.load(PATH) != OK or not file.has_section(SECTION):
		return
	for date: String in file.get_section_keys(SECTION):
		var saved: Variant = file.get_value(SECTION, date)
		if saved is not Array or (saved as Array).size() != 2 or not _is_date(date) \
				or saved[0] is not float or not is_finite(saved[0] as float) \
				or saved[0] <= 0.0 or saved[1] is not int:
			continue
		_times[date] = saved[0]
		_medals[date] = clampi(saved[1], -1, MedalTimes.Medal.size() - 1)


static func _save() -> void:
	var dates: Array = _times.keys()
	dates.sort()
	var file: ConfigFile = ConfigFile.new()
	for date: String in dates.slice(-MAX_DAYS):
		file.set_value(SECTION, date, [_times[date], _medals[date]])
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Défi non enregistré : %s" % error_string(error))
