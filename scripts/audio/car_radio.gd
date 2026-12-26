class_name CarRadio
extends Node
## Autoradio des balades : une touche passe d'une station à la suivante, puis au silence.
## Les radios du joueur se mêlent à celles du jeu, par fréquence.

signal tuned(text: String)

const TUNES: Dictionary[MusicBank.Tune, String] = {
	MusicBank.Tune.NEON: "Néon FM",
	MusicBank.Tune.RIDE: "Radio Lagune",
	MusicBank.Tune.TROPIC: "Tropique",
	MusicBank.Tune.CHROME: "Chrome 104",
	MusicBank.Tune.MENU: "Nuit blanche",
}
const FREQUENCIES: Dictionary[MusicBank.Tune, float] = {
	MusicBank.Tune.NEON: 88.4, MusicBank.Tune.RIDE: 92.1, MusicBank.Tune.TROPIC: 98.7,
	MusicBank.Tune.CHROME: 104.0, MusicBank.Tune.MENU: 107.3,
}
## Les messages du départ passent d'abord (s).
const PROBLEM_DELAY: float = 6.0

var stations: Array[RadioStation] = []
## Rang de la station ; après la dernière, la radio est éteinte.
var station: int = 0

var _music: MusicPlayer
var _playlist: RadioPlaylist


func _init(music: MusicPlayer, library: RadioLibrary) -> void:
	_music = music
	_playlist = RadioPlaylist.new(music.level)
	_playlist.failed.connect(func(silent: RadioStation) -> void:
		tuned.emit("%s\nAucun morceau lisible" % silent.label()))
	_playlist.preparing.connect(_announce_wait, CONNECT_DEFERRED)
	add_child(_playlist)
	for tune: MusicBank.Tune in TUNES:
		var own: RadioStation = RadioStation.new(TUNES[tune], FREQUENCIES[tune])
		own.tune = tune
		stations.append(own)
	stations.append_array(library.stations)
	stations.sort_custom(func(a: RadioStation, b: RadioStation) -> bool:
		return a.frequency < b.frequency)
	station = maxi(stations.find_custom(func(other: RadioStation) -> bool:
		return not other.is_personal() and other.tune == music.tune), 0)
	_report.call_deferred(library.problems)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("next_station"):
		next()


func next() -> void:
	station = (station + 1) % (stations.size() + 1)
	_playlist.leave()
	if station == stations.size():
		_music.turn_off()
		tuned.emit("Radio éteinte")
		return
	var chosen: RadioStation = stations[station]
	if chosen.is_personal():
		_music.turn_off()
		_playlist.tune_in(chosen)
	else:
		_music.switch_to(chosen.tune)
	tuned.emit("♪  %s" % chosen.label())


func _announce_wait(waiting: RadioStation) -> void:
	tuned.emit("♪  %s\nPréparation du morceau…" % waiting.label())


## Une faute dans le fichier du joueur doit se voir, sinon sa radio manque sans explication.
func _report(problems: PackedStringArray) -> void:
	if problems.is_empty() or not is_inside_tree():
		return
	var more: String = "\n(et %d autres soucis)" % (problems.size() - 1) if problems.size() > 1 else ""
	var timer: Timer = Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(func() -> void: tuned.emit("Vos radios\n%s%s" % [problems[0], more]))
	timer.start(PROBLEM_DELAY)
