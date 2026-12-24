class_name PitOrder
extends RefCounted
## Demande d'un pilote pour son prochain arrêt : pneus, et réparations ou non.

enum Compound { SOFT, MEDIUM, HARD, RAIN }

const NAMES: PackedStringArray = ["Tendres", "Médiums", "Durs", "Pluie"]
## Adhérence et usure de chaque gomme sur sol sec, par rapport aux médiums.
const GRIPS: Array[float] = [1.05, 1.0, 0.96, 0.92]
const WEARS: Array[float] = [1.9, 1.0, 0.55, 2.4]
## Pluie à partir de laquelle les pneus pluie sont les meilleurs, et sous laquelle ils
## ne valent plus rien.
const RAIN_WETNESS: float = 0.55
const DRY_WETNESS: float = 0.2

var compound: Compound = Compound.MEDIUM
var has_repair: bool = true


func next_compound() -> void:
	compound = wrapi(compound + 1, 0, Compound.size()) as Compound


func text() -> String:
	return "%s, %s" % [NAMES[compound], "réparations" if has_repair else "sans réparer"]


## Vrai si cette gomme ne convient pas au temps qu'il fait.
static func is_wrong_for(fitted: Compound, wetness: float) -> bool:
	return wetness < DRY_WETNESS if fitted == Compound.RAIN else wetness > RAIN_WETNESS


## Gomme la mieux adaptée au nombre de tours restants et à la pluie.
static func best_for(laps_left: int, wetness: float = 0.0) -> Compound:
	if wetness > RAIN_WETNESS:
		return Compound.RAIN
	if laps_left <= 3:
		return Compound.SOFT
	return Compound.MEDIUM if laps_left <= 7 else Compound.HARD
