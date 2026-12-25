class_name Dusk
extends Node
## Fin de journée d'été : le soleil descend sur la mer, puis la nuit et les étoiles
## s'installent. Ne change que le ciel, à son rythme, que la voiture roule ou s'arrête.

## Durée du coucher de soleil jusqu'à la nuit noire (s).
const DURATION: float = 250.0
## En ville, la nuit tombe plus vite : elle y est plus belle.
const DURATIONS: Dictionary[String, float] = {"neon": 185.0}
## Le ciel n'est pas recalculé à chaque image : c'est coûteux (s).
const REFRESH_INTERVAL: float = 0.75
const FOLDER: String = "res://resources/skies/"
const DEFAULT_EVENING: String = "soir"
## Chargés à la demande : gardés en constante, Godot les laisserait ouverts en quittant.
const SKIES: PackedStringArray = [
	"1_apres_midi", "2_dore", "3_couchant", "4_crepuscule", "5_lune", "6_nuit"]
## Moment de chaque ciel, en part de la durée. Le soleil laisse la place à la lune d'un
## coup, quand aucun des deux n'éclaire.
const TIMES: PackedFloat32Array = [0.0, 0.26, 0.46, 0.64, 0.64, 1.0]
## Les phares s'allument un peu avant la nuit.
const NIGHT_START: float = 0.55

## Heure affichée au départ, puis à la nuit noire (min depuis minuit).
const CLOCK: Vector2 = Vector2(19.0 * 60.0 + 40.0, 21.0 * 60.0 + 30.0)
## Une fois la nuit tombée, une minute passe en autant de secondes.
const NIGHT_MINUTE: float = 6.0
## L'aube ne vient jamais : l'heure s'arrête juste avant (min).
const LAST_MINUTE: float = 29.0 * 60.0 + 59.0

## Durée de cette soirée (s).
var duration: float = DURATION

var _daylight: Daylight
var _skies: Array[SkyPreset]
var _elapsed: float = 0.0
var _refresh_timer: float = 0.0


func _init(daylight: Daylight = null, evening: String = DEFAULT_EVENING) -> void:
	_daylight = daylight
	_skies = skies(evening)
	duration = DURATIONS.get(evening, DURATION)


func _ready() -> void:
	set_physics_process(false)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/skies/dusk.gdshader")
	var clouds: NoiseTexture2D = NoiseTexture2D.new()
	clouds.seamless = true
	clouds.noise = FastNoiseLite.new()
	(clouds.noise as FastNoiseLite).frequency = 0.012
	material.set_shader_parameter("clouds", clouds)
	_daylight.use_sky(material)
	show_at(0.0)


func start() -> void:
	set_physics_process(true)


## Montre le ciel à ce moment, de 0 (fin d'après-midi) à 1 (nuit).
func show_at(moment: float) -> void:
	_daylight.apply(sky_at(_skies, moment))


## Les ciels de la soirée, dans l'ordre.
static func skies(evening: String = DEFAULT_EVENING) -> Array[SkyPreset]:
	var result: Array[SkyPreset] = []
	for file: String in SKIES:
		result.append(load(FOLDER.path_join(evening).path_join(file + ".tres")))
	return result


static func sky_at(keys: Array[SkyPreset], moment: float) -> SkyPreset:
	var last: int = 0
	while last < TIMES.size() - 2 and moment >= TIMES[last + 1]:
		last += 1
	var ratio: float = clampf(inverse_lerp(TIMES[last], TIMES[last + 1], moment), 0.0, 1.0)
	var sky: SkyPreset = keys[last].mixed(keys[last + 1], ratio)
	sky.is_night = moment >= NIGHT_START
	return sky


## Heure de la soirée, comme « 21:07 ».
func clock_text() -> String:
	var minutes: float = lerpf(CLOCK.x, CLOCK.y, minf(_elapsed / duration, 1.0)) \
			+ maxf(_elapsed - duration, 0.0) / NIGHT_MINUTE
	var whole: int = int(minf(minutes, LAST_MINUTE))
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole / 60 % 24, whole % 60]


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed - delta >= duration:
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0 and _elapsed < duration:
		return
	_refresh_timer = REFRESH_INTERVAL
	show_at(minf(_elapsed / duration, 1.0))
