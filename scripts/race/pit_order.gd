class_name PitOrder
extends RefCounted
## Demande d'un pilote pour son prochain arrêt : pneus, et réparations ou non.

enum Compound { SOFT, MEDIUM, HARD }

const NAMES: PackedStringArray = ["Tendres", "Médiums", "Durs"]
## Adhérence et usure de chaque gomme, par rapport aux médiums.
const GRIPS: Array[float] = [1.05, 1.0, 0.96]
const WEARS: Array[float] = [1.9, 1.0, 0.55]

var compound: Compound = Compound.MEDIUM
var has_repair: bool = true


func next_compound() -> void:
	compound = wrapi(compound + 1, 0, Compound.size()) as Compound


func text() -> String:
	return "%s, %s" % [NAMES[compound], "réparations" if has_repair else "sans réparer"]


## Gomme la mieux adaptée au nombre de tours restants.
static func best_for(laps_left: int) -> Compound:
	if laps_left <= 3:
		return Compound.SOFT
	return Compound.MEDIUM if laps_left <= 7 else Compound.HARD
