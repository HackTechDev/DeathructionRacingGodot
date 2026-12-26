class_name RadioStation
extends RefCounted
## Station de l'autoradio : une musique composée par le jeu, ou des fichiers MP3 et MP4 du joueur.

var title: String
## Fréquence affichée, qui range aussi les stations (MHz).
var frequency: float
## Musique du jeu, si la station n'a pas de fichiers.
var tune: MusicBank.Tune = MusicBank.Tune.NEON
## Chemins complets, joués dans l'ordre puis repris au début.
var files: PackedStringArray = []

## Morceau en cours et moment où il a été quitté (s) : la station reprend là.
var track: int = 0
var position: float = 0.0


func _init(station_title: String, station_frequency: float) -> void:
	title = station_title
	frequency = station_frequency


func is_personal() -> bool:
	return not files.is_empty()


func label() -> String:
	return "%s  %.1f" % [title, frequency]
