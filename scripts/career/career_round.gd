class_name CareerRound
extends RefCounted
## Manche du championnat : circuit ou arène, règles, tours et météo.

const TRACKS_FOLDER: String = "res://scenes/tracks/"
const ARENAS_FOLDER: String = "res://scenes/arenas/"
## Tours de chaque circuit : une manche dure à peu près autant partout.
const TRACK_LAPS: Dictionary[String, int] = {
	"anneau": 5, "canyon": 3, "classique": 4, "hiver": 2, "huit": 4, "montagne": 3, "rallye": 2,
}
const DEMOLITION_ARENAS: PackedStringArray = ["cage", "classique", "etoile", "patinoire", "usine"]
const BALL_ARENA: String = "terrain"
const SKIES: PackedStringArray = ["midi", "couchant", "matin", "nuit", "pluie", "brume"]

## Nom de fichier du circuit ou de l'arène.
var place: String
var mode: RaceConfig.Mode
## Sans objet en arène.
var laps: int
var sky: String


func _init(place_name: String, race_mode: RaceConfig.Mode, lap_count: int, sky_name: String) -> void:
	place = place_name
	mode = race_mode
	laps = lap_count
	sky = sky_name


## Manches d'une saison. La première sert de découverte ; les suivantes sont tirées de leur
## numéro, donc toujours les mêmes si l'on reprend la partie.
static func calendar(season: int) -> Array[CareerRound]:
	if season <= 1:
		return [
			CareerRound.new("anneau", RaceConfig.Mode.CLASSIC, 5, "midi"),
			CareerRound.new("canyon", RaceConfig.Mode.CLASSIC, 3, "couchant"),
			CareerRound.new("classique", RaceConfig.Mode.DEATHRUCTION, 3, "midi"),
			CareerRound.new("classique", RaceConfig.Mode.DEMOLITION, 0, "matin"),
			CareerRound.new("montagne", RaceConfig.Mode.CLASSIC, 3, "pluie"),
			CareerRound.new("anneau", RaceConfig.Mode.ELIMINATION, 5, "nuit"),
			CareerRound.new(BALL_ARENA, RaceConfig.Mode.BALL, 0, "midi"),
			CareerRound.new("classique", RaceConfig.Mode.CLASSIC, 5, "midi"),
		]
	return _drawn(season)


## Mêmes sortes de manches, sur d'autres terrains et dans un autre ordre. Deux manches en
## arène ne se suivent jamais, et la finale est une course classique.
static func _drawn(season: int) -> Array[CareerRound]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash("saison %d" % season)
	var tracks: Array[String] = TRACK_LAPS.keys()
	_shuffle(tracks, random)
	var modes: Array[RaceConfig.Mode] = [
		RaceConfig.Mode.CLASSIC, RaceConfig.Mode.CLASSIC, RaceConfig.Mode.CLASSIC,
		RaceConfig.Mode.DEATHRUCTION, RaceConfig.Mode.ELIMINATION,
	]
	_shuffle(modes, random)
	var result: Array[CareerRound] = []
	for race_mode: RaceConfig.Mode in modes:
		result.append(_on_track(tracks.pop_back(), race_mode, random))
	result.append(_on_track(tracks.pop_back(), RaceConfig.Mode.CLASSIC, random))
	# Une saison sur deux finit ses arènes par le ballon.
	var arenas: Array[CareerRound] = [
		CareerRound.new(DEMOLITION_ARENAS[random.randi() % DEMOLITION_ARENAS.size()],
				RaceConfig.Mode.DEMOLITION, 0, _any_sky(random)),
		CareerRound.new(BALL_ARENA, RaceConfig.Mode.BALL, 0, _any_sky(random)),
	]
	if season % 2 == 0:
		arenas.reverse()
	result.insert(random.randi_range(4, 5), arenas[1])
	result.insert(random.randi_range(1, 3), arenas[0])
	return result


static func _on_track(
		track: String, race_mode: RaceConfig.Mode, random: RandomNumberGenerator
) -> CareerRound:
	# L'élimination compte ses tours elle-même : un par adversaire.
	return CareerRound.new(track, race_mode, TRACK_LAPS[track], _any_sky(random))


static func _any_sky(random: RandomNumberGenerator) -> String:
	return SKIES[random.randi() % SKIES.size()]


## Array.shuffle() n'accepte pas de générateur, donc pas de tirage répétable.
static func _shuffle(items: Array, random: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var other: int = random.randi_range(0, i)
		var kept: Variant = items[i]
		items[i] = items[other]
		items[other] = kept


func is_arena() -> bool:
	return RaceConfig.is_arena_mode(mode)


func scene() -> PackedScene:
	return load("%s%s.tscn" % [ARENAS_FOLDER if is_arena() else TRACKS_FOLDER, place])


## Nom du terrain à afficher.
func place_name() -> String:
	var node: Node = scene().instantiate()
	var title: String = (node as Arena).display_name if is_arena() else (node as Track).display_name
	node.free()
	return title


func sky_preset() -> SkyPreset:
	return load("res://resources/skies/%s.tres" % sky)
