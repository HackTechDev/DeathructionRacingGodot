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
## Soirées suivies d'une aube, puis d'un jour, et qui recommencent.
const ENDLESS_EVENINGS: PackedStringArray = ["neon"]
## Ciels du retour du jour, à la suite des autres.
const DAWN_SKIES: PackedStringArray = ["7_fin_de_nuit", "8_aube", "9_levant", "10_jour"]
## Durée de la nuit noire, de l'aube et du jour (s), et heure où chacun finit (min).
const NIGHT_TIME: float = 300.0
const DAWN_TIME: float = 120.0
const DAY_TIME: float = 240.0
const NIGHT_END: float = 29.5 * 60.0
const DAWN_END: float = 32.0 * 60.0
const DAY_END: float = 43.0 * 60.0 + 40.0
## Moment de chaque ciel de l'aube, en part de sa durée. La lune cède la place au soleil
## quand aucun des deux n'éclaire.
const DAWN_TIMES: PackedFloat32Array = [0.0, 0.3, 0.3, 0.6, 1.0]
## Les lampes s'éteignent alors.
const NIGHT_STOP: float = 0.5
## Nuit d'une ville où l'heure ne revient jamais en arrière : une minute en autant de secondes.
const NIGHT_MINUTE: float = 6.0

## Durée de cette soirée (s).
var duration: float = DURATION

## Orage : de 0 (ciel de la soirée) à 1.
var storm: float = 0.0

var _daylight: Daylight
var _dawn: Array[SkyPreset] = []
var _storm_sky: SkyPreset
var _skies: Array[SkyPreset]
var _elapsed: float = 0.0
var _refresh_timer: float = 0.0


func _init(daylight: Daylight = null, evening: String = DEFAULT_EVENING) -> void:
	_daylight = daylight
	_skies = skies(evening)
	duration = DURATIONS.get(evening, DURATION)
	if evening not in ENDLESS_EVENINGS:
		return
	_dawn.append(_skies[-1])
	for file: String in DAWN_SKIES:
		_dawn.append(load(FOLDER.path_join(evening).path_join(file + ".tres")))
	_storm_sky = load(FOLDER.path_join("pluie.tres"))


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
	var minutes: float = lerpf(CLOCK.x, CLOCK.y, minf(_elapsed / duration, 1.0))
	var after: float = _elapsed - duration
	if after > 0.0 and _dawn.is_empty():
		minutes += after / NIGHT_MINUTE
	elif after > NIGHT_TIME + DAWN_TIME:
		minutes = lerpf(DAWN_END, DAY_END, (after - NIGHT_TIME - DAWN_TIME) / DAY_TIME)
	elif after > NIGHT_TIME:
		minutes = lerpf(NIGHT_END, DAWN_END, (after - NIGHT_TIME) / DAWN_TIME)
	elif after > 0.0:
		minutes = lerpf(CLOCK.y, NIGHT_END, after / NIGHT_TIME)
	var whole: int = int(minutes)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole / 60 % 24, whole % 60]


## Montre tout de suite le ciel du moment, orage compris.
func refresh() -> void:
	var sky: SkyPreset = _sky_now()
	if storm > 0.0:
		var is_night: bool = sky.is_night
		var heavy: SkyPreset = _storm_sky.duplicate()
		# Un nuage assombrit, sans changer la course du soleil ni l'éclairage des rues.
		for property: StringName in [&"sun_elevation", &"sun_azimuth", &"stars"] as Array[StringName]:
			heavy.set(property, sky.get(property))
		for property: StringName in [&"sky_top_color", &"sky_horizon_color", &"ground_horizon_color",
				&"ground_bottom_color", &"fog_color"] as Array[StringName]:
			heavy.set(property, (heavy.get(property) as Color) * lerpf(0.75, 0.16, sky.stars))
		heavy.sun_energy = minf(heavy.sun_energy, sky.sun_energy) * 0.5
		sky = sky.mixed(heavy, storm)
		sky.is_night = is_night
	_daylight.apply(sky)


func _sky_now() -> SkyPreset:
	var after: float = _elapsed - duration
	if after <= 0.0 or _dawn.is_empty():
		return sky_at(_skies, minf(_elapsed / duration, 1.0))
	if after <= NIGHT_TIME:
		return sky_at(_skies, 1.0)
	after -= NIGHT_TIME
	if after < DAWN_TIME:
		return _dawn_at(after / DAWN_TIME)
	var sky: SkyPreset = _dawn[-1].mixed(_skies[0], (after - DAWN_TIME) / DAY_TIME)
	# Le soleil passe haut, au lieu d'aller droit d'un horizon à l'autre.
	sky.sun_elevation += sin((after - DAWN_TIME) / DAY_TIME * PI) * 38.0
	sky.is_night = false
	return sky


func _dawn_at(moment: float) -> SkyPreset:
	var last: int = 0
	while last < DAWN_TIMES.size() - 2 and moment >= DAWN_TIMES[last + 1]:
		last += 1
	var sky: SkyPreset = _dawn[last].mixed(_dawn[last + 1],
			clampf(inverse_lerp(DAWN_TIMES[last], DAWN_TIMES[last + 1], moment), 0.0, 1.0))
	sky.is_night = moment < NIGHT_STOP
	return sky


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _dawn.is_empty() and _elapsed > duration + NIGHT_TIME + DAWN_TIME + DAY_TIME:
		_elapsed = 0.0
	elif _dawn.is_empty() and _elapsed - delta >= duration:
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0 and (_elapsed < duration or not _dawn.is_empty()):
		return
	_refresh_timer = REFRESH_INTERVAL
	refresh()
