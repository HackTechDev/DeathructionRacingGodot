class_name Forecast
extends Node
## Météo changeante : la pluie arrive en cours de partie, et repart parfois avant la fin.

signal announced(text: String)

## Temps mis par la pluie pour s'installer ou cesser (s).
const FRONT_DURATION: float = 24.0
## L'averse est annoncée tant de temps avant (s).
const NOTICE: float = 15.0
## Début de l'averse et durée, en part de la partie.
const STARTS: Vector2 = Vector2(0.2, 0.45)
const SPANS: Vector2 = Vector2(0.3, 0.7)
## Jamais dès le départ (s).
const MIN_START: float = 18.0
## Le ciel n'est pas recalculé à chaque image : c'est coûteux (s).
const REFRESH_INTERVAL: float = 0.5
## Durée supposée d'une partie en arène (s).
const ARENA_DURATION: float = 120.0

## Moments où l'averse commence et où elle cesse (s).
var rain_start: float = 0.0
var rain_end: float = 0.0
## De 0 (sec) à 1 (averse).
var wetness: float = 0.0

var _daylight: Daylight
var _dry_sky: SkyPreset
var _wet_sky: SkyPreset
var _rain: Rain
var _elapsed: float = 0.0
var _refresh_timer: float = 0.0
var _news: Array[Dictionary] = []


## `duration` : durée probable de la partie (s).
func _init(daylight: Daylight, dry_sky: SkyPreset, rain: Rain, duration: float) -> void:
	_daylight = daylight
	_dry_sky = dry_sky
	_wet_sky = load("res://resources/skies/pluie.tres")
	_rain = rain
	rain_start = maxf(duration * randf_range(STARTS.x, STARTS.y), MIN_START)
	rain_end = rain_start + maxf(duration * randf_range(SPANS.x, SPANS.y), FRONT_DURATION * 2.0)
	_news = [
		{"time": rain_start - NOTICE, "text": "Des nuages noirs approchent"},
		{"time": rain_start, "text": "La pluie arrive !"},
		{"time": rain_end, "text": "La pluie cesse"},
	]


func _ready() -> void:
	set_physics_process(false)
	_rain.set_intensity(0.0)


func start() -> void:
	set_physics_process(true)


## Pluie à un moment de la partie, de 0 à 1.
func wetness_at(time: float) -> float:
	return smoothstep(rain_start, rain_start + FRONT_DURATION, time) \
			* (1.0 - smoothstep(rain_end, rain_end + FRONT_DURATION, time))


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _news.is_empty() and _elapsed >= _news[0]["time"]:
		announced.emit(_news.pop_front()["text"])
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = REFRESH_INTERVAL
	var wanted: float = wetness_at(_elapsed)
	if is_equal_approx(wanted, wetness):
		return
	wetness = wanted
	_daylight.apply(_dry_sky.mixed(_wet_sky, wetness))
	_rain.set_intensity(wetness)
