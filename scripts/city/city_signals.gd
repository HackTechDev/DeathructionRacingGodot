@tool
class_name CitySignals
extends RefCounted
## Horloge commune des feux de la ville : une rue passe, puis l'autre, puis les piétons
## traversent pendant que tout le monde attend.

enum State { GREEN, AMBER, RED }

const GREEN_TIME: float = 9.0
const AMBER_TIME: float = 3.0
## Temps réservé aux piétons (s).
const WALK_TIME: float = 9.0
const PHASE_TIME: float = GREEN_TIME + AMBER_TIME
const CYCLE: float = PHASE_TIME * 2.0 + WALK_TIME

## Temps écoulé (s). Reste à 0 pendant une course : la ville est fermée.
static var clock: float = 0.0


static func advance(delta: float) -> void:
	set_clock(clock + delta)


static func set_clock(time: float) -> void:
	clock = time
	CityFurniture.bulb_material().set_shader_parameter("clock", clock)
	CityPeople.material(CityPeople.Gait.CROSSING).set_shader_parameter("clock", clock)


## `phase` : 0 pour la première des deux rues d'un croisement, 1 pour l'autre.
static func state_of(phase: int) -> State:
	var time: float = fposmod(clock - phase * PHASE_TIME, CYCLE)
	if time < GREEN_TIME:
		return State.GREEN
	return State.AMBER if time < PHASE_TIME else State.RED
