class_name RallyEvent
extends RefCounted
## Rallye en cours : plusieurs spéciales à la suite, avec les temps et les dégâts de chacun.

## Même une épave prend le départ de la spéciale suivante.
const MIN_HEALTH: float = 0.35

var stage: int = 1
var stage_count: int = 1

## Temps cumulé (s) et solidité de chaque pilote à la fin de la dernière spéciale, par nom.
var _times: Dictionary[String, float] = {}
var _healths: Dictionary[String, float] = {}


func _init(stages: int) -> void:
	stage_count = stages


func time_of(driver: String) -> float:
	return _times.get(driver, 0.0)


func health_of(driver: String) -> float:
	return maxf(_healths.get(driver, 1.0), MIN_HEALTH)


func is_last_stage() -> bool:
	return stage >= stage_count


func record(driver: String, time: float, health: float) -> void:
	_times[driver] = time_of(driver) + time
	_healths[driver] = health


## Prépare la spéciale suivante, sur un autre circuit. Après la dernière, un nouveau rallye
## commence là où celui-ci s'est arrêté.
func advance(config: RaceConfig) -> void:
	if is_last_stage():
		config.rally = RallyEvent.new(stage_count)
	else:
		stage += 1
	if config.circuit:
		return
	if config.track_number > 0:
		config.track_number = config.track_number % TrackGenerator.MAX_NUMBER + 1
		return
	var tracks: Array[PackedScene] = Catalog.tracks()
	config.track_scene = tracks[(tracks.find(config.track_scene) + 1) % tracks.size()]
