class_name QualityLevels
extends RefCounted
## Effets graphiques de chaque niveau de qualité. Les touches du panneau F4 peuvent ensuite
## les changer un à un, jusqu'au prochain changement de niveau.

## État de chaque effet, dans l'ordre des touches 1 à 9 puis 0, en qualité basse, moyenne
## puis haute : 0 = coupé, sinon le rang de son réglage. Coûts : `tools/effects_cost.sh`.
## Pas de PackedInt32Array ici : Godot 4.7 en lit mal les valeurs dans une constante.
const STATES: Array[Array] = [
	# Ce qui ne coûte presque rien reste actif.
	[1, 1, 0, 1, 1, 1, 0, 2, 0, 0],
	[1, 1, 1, 1, 1, 1, 1, 1, 2, 0],
	[1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
]
## Ce que chaque niveau apporte, montré dans les options.
const TEXTS: PackedStringArray = [
	"Basse : image réduite, sans ombres, ni halo, ni reflets",
	"Moyenne : ombres, reliefs, halo des lampes et flaques",
	"Haute : reflets à l'écran et rayons de lumière en plus. Pour une vraie carte graphique",
]


static func state_of(slot: int) -> int:
	return STATES[Settings.quality][slot]
