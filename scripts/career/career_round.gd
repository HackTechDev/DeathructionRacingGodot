class_name CareerRound
extends RefCounted
## Manche du championnat : circuit, règles, tours et météo.

var track: String
var mode: RaceConfig.Mode
var laps: int
var sky: String


func _init(track_name: String, race_mode: RaceConfig.Mode, lap_count: int, sky_name: String) -> void:
	track = track_name
	mode = race_mode
	laps = lap_count
	sky = sky_name


static func calendar() -> Array[CareerRound]:
	return [
		CareerRound.new("anneau", RaceConfig.Mode.CLASSIC, 5, "midi"),
		CareerRound.new("canyon", RaceConfig.Mode.CLASSIC, 3, "couchant"),
		CareerRound.new("classique", RaceConfig.Mode.DEATHRUCTION, 3, "midi"),
		CareerRound.new("montagne", RaceConfig.Mode.CLASSIC, 3, "pluie"),
		CareerRound.new("anneau", RaceConfig.Mode.ELIMINATION, 5, "nuit"),
		CareerRound.new("classique", RaceConfig.Mode.CLASSIC, 5, "midi"),
	]


func track_scene() -> PackedScene:
	return load("res://scenes/tracks/%s.tscn" % track)


func sky_preset() -> SkyPreset:
	return load("res://resources/skies/%s.tres" % sky)
