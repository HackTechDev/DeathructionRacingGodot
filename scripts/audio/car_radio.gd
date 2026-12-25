class_name CarRadio
extends Node
## Autoradio des balades : une touche passe d'une station à la suivante, puis au silence.

signal tuned(text: String)

const STATIONS: Dictionary[MusicBank.Tune, String] = {
	MusicBank.Tune.NEON: "Néon FM  88.4",
	MusicBank.Tune.RIDE: "Radio Lagune  92.1",
	MusicBank.Tune.TROPIC: "Tropique  98.7",
	MusicBank.Tune.CHROME: "Chrome 104  104.0",
	MusicBank.Tune.MENU: "Nuit blanche  107.3",
}

## Rang de la station ; après la dernière, la radio est éteinte.
var station: int = 0

var _music: MusicPlayer


func _init(music: MusicPlayer = null) -> void:
	_music = music
	if music:
		station = maxi(STATIONS.keys().find(music.tune), 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("next_station"):
		next()


func next() -> void:
	station = (station + 1) % (STATIONS.size() + 1)
	if station == STATIONS.size():
		_music.turn_off()
		tuned.emit("Radio éteinte")
		return
	var tune: MusicBank.Tune = STATIONS.keys()[station]
	_music.switch_to(tune)
	tuned.emit("♪  %s" % STATIONS[tune])
