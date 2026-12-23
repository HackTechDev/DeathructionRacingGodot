class_name Commentator
extends Node
## Speaker du circuit : commente en une phrase ce qui vient de se passer.

signal said(text: String)

## Silence entre deux phrases ; une nouvelle importante attend moins (s).
const PAUSE: float = 6.0
const URGENT_PAUSE: float = 2.0
## Tableaux ordinaires : Godot 4.7 plante sur un PackedStringArray dans une constante typée.
const LINES: Dictionary[StringName, Array] = {
	&"start": [
		"C'est parti ! Que le meilleur gagne… ou le plus solide.",
		"Les moteurs hurlent, les carrossiers se frottent les mains !",
		"Et ils s'élancent ! Attachez vos ceintures.",
	],
	&"impact": [
		"Ouh ! {car} a dû le sentir passer.",
		"Quel choc pour {car} ! L'assurance va adorer.",
		"{car} vient de perdre un peu de peinture.",
		"Ça, c'est de la tôle froissée signée {car} !",
	],
	&"wreck": [
		"{car}, c'est terminé ! Il en reste de quoi faire un grille-pain.",
		"Une épave de plus : {car} ne roulera plus aujourd'hui.",
		"Et boum ! Adieu {car}.",
	],
	&"fire": [
		"{car} est en feu, et pas au sens figuré !",
		"Des flammes chez {car} ! Quelqu'un a des merguez ?",
	],
	&"wheel": [
		"{car} vient de semer une roue !",
		"Trois roues, ça suffit bien pour {car}.",
	],
	&"leader": [
		"{car} prend la tête !",
		"Changement de leader : voici {car} !",
		"{car} passe devant, le public est debout !",
	],
	&"finish": [
		"{car} coupe la ligne ! Quelle course !",
		"Drapeau à damier pour {car} !",
	],
}
## Sujets qui coupent court au silence.
const URGENT: Array[StringName] = [&"start", &"wreck", &"finish"]

var _silence: float = INF
var _last_lines: Dictionary[StringName, int] = {}


func _process(delta: float) -> void:
	_silence += delta


func comment(topic: StringName, car_name: String = "") -> void:
	if _silence < (URGENT_PAUSE if topic in URGENT else PAUSE):
		return
	_silence = 0.0
	var lines: Array = LINES[topic]
	# Jamais deux fois de suite la même phrase sur un sujet.
	var index: int = randi() % lines.size()
	if index == _last_lines.get(topic, -1):
		index = (index + 1) % lines.size()
	_last_lines[topic] = index
	said.emit((lines[index] as String).format({"car": car_name}))
