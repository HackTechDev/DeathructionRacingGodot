class_name CarSetup
extends RefCounted
## Réglages du joueur sur une voiture : chaque curseur va de -2 à +2, 0 = d'origine.

enum Knob { DOWNFORCE, BRAKES, GEARING, DIFFERENTIAL, SUSPENSION }

const LIMIT: int = 2
const NAMES: PackedStringArray = [
	"Appui", "Freinage", "Rapports", "Motricité", "Suspension",
]
## Effet d'un curseur, du plus bas au plus haut.
const LEVELS: Array[PackedStringArray] = [
	["Minimal", "Faible", "Normal", "Fort", "Maximal"],
	["Très arrière", "Arrière", "Normal", "Avant", "Très avant"],
	["Très courts", "Courts", "Normaux", "Longs", "Très longs"],
	["Très libre", "Libre", "Normale", "Bloquée", "Très bloquée"],
	["Très souple", "Souple", "Normale", "Ferme", "Très ferme"],
]
const HINTS: PackedStringArray = [
	"Plus d'appui : plus vite en virage, moins vite en ligne droite.",
	"Vers l'arrière : la voiture pivote au freinage, mais peut partir en tête-à-queue.",
	"Courts : meilleures reprises. Longs : meilleure vitesse de pointe.",
	"Bloquée : meilleure sortie de virage, mais la voiture tourne moins volontiers.",
	"Ferme : plus vive et sans roulis. Souple : plus docile sur les bosses.",
]

## Un cran d'appui, et la traînée qui va avec.
const DOWNFORCE_STEP: float = 0.35
const DRAG_STEP: float = 0.05
const BRAKE_STEP: float = 0.04
const GEARING_STEP: float = 0.07
const DIFFERENTIAL_STEP: float = 0.4
const SUSPENSION_STEP: float = 0.15

var levels: Array[int] = [0, 0, 0, 0, 0]


func is_default() -> bool:
	return levels.all(func(level: int) -> bool: return level == 0)


## Copie réglée d'une voiture. L'originale n'est jamais modifiée.
func applied_to(model: CarSpecs) -> CarSpecs:
	if is_default():
		return model
	var specs: CarSpecs = model.duplicate()
	specs.model = model
	specs.downforce_coefficient = maxf(
			model.downforce_coefficient + DOWNFORCE_STEP * levels[Knob.DOWNFORCE], 0.0)
	specs.drag_coefficient = maxf(
			model.drag_coefficient + DRAG_STEP * levels[Knob.DOWNFORCE], 0.1)
	specs.front_brake_ratio = clampf(
			model.front_brake_ratio + BRAKE_STEP * levels[Knob.BRAKES], 0.3, 0.9)
	specs.final_drive = model.final_drive * (1.0 - GEARING_STEP * levels[Knob.GEARING])
	specs.differential_lock = model.differential_lock \
			* (1.0 + DIFFERENTIAL_STEP * levels[Knob.DIFFERENTIAL])
	var firmness: float = 1.0 + SUSPENSION_STEP * levels[Knob.SUSPENSION]
	specs.front_stiffness = model.front_stiffness * firmness
	specs.rear_stiffness = model.rear_stiffness * firmness
	return specs
