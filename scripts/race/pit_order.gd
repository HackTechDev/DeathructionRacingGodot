class_name PitOrder
extends RefCounted
## Demande d'un pilote pour son prochain arrêt : pneus, et réparations ou non.

enum Compound { SOFT, MEDIUM, HARD, RAIN, DIRT }

const NAMES: PackedStringArray = ["Tendres", "Médiums", "Durs", "Pluie", "Terre"]
## Adhérence et usure de chaque gomme sur sol sec, par rapport aux médiums.
const GRIPS: Array[float] = [1.05, 1.0, 0.96, 0.92, 0.88]
const WEARS: Array[float] = [1.9, 1.0, 0.55, 2.4, 2.0]
## Adhérence perdue sous la pluie battante.
const WET_LOSSES: Array[float] = [0.27, 0.27, 0.27, 0.05, 0.14]
## Les crampons des pneus terre mordent dans un sol meuble.
const LOOSE_GRIP: float = 1.16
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


## Adhérence d'une gomme sur sol sec, bitume ou sol meuble.
static func grip_of(fitted: Compound, is_loose: bool) -> float:
	return LOOSE_GRIP if is_loose and fitted == Compound.DIRT else GRIPS[fitted]


## Vrai si cette gomme ne convient pas au temps qu'il fait, ou à la route.
static func is_wrong_for(fitted: Compound, wetness: float, is_loose: bool = false) -> bool:
	if is_loose or fitted == Compound.DIRT:
		return is_loose != (fitted == Compound.DIRT)
	return wetness < DRY_WETNESS if fitted == Compound.RAIN else wetness > RAIN_WETNESS


## Gomme la mieux adaptée au nombre de tours restants, à la pluie et à la route.
static func best_for(laps_left: int, wetness: float = 0.0, is_loose: bool = false) -> Compound:
	if is_loose:
		return Compound.DIRT
	if wetness > RAIN_WETNESS:
		return Compound.RAIN
	if laps_left <= 3:
		return Compound.SOFT
	return Compound.MEDIUM if laps_left <= 7 else Compound.HARD
