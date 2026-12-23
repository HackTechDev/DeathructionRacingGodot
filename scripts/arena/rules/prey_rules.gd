class_name PreyRules
extends ArenaRules
## Toutes les voitures chassent le joueur, qui doit survivre le plus longtemps possible.
## Un chasseur détruit revient réparé, et tous accélèrent avec le temps.

## Dégâts du joueur percuté par un chasseur, et quand il se cogne tout seul.
const HIT_INTENSITY: float = 1.3
const PLAYER_INTENSITY: float = 0.5
## Dégâts d'un chasseur : faibles quand il frappe, forts quand il rate son coup.
const RAMMING_INTENSITY: float = 0.3
const CRASH_INTENSITY: float = 1.6
const REPAIR_DELAY: float = 8.0
## Allure des chasseurs au départ, puis une fois lancés.
const START_PACE: float = 0.8
const FULL_PACE: float = 1.2
const FULL_PACE_TIME: float = 120.0

var _pilots: Array[ChaserController] = []
var _repair_timers: Dictionary[Car, float] = {}


func update(delta: float) -> void:
	super(delta)
	var pace: float = lerpf(
			START_PACE, FULL_PACE, clampf(elapsed / FULL_PACE_TIME, 0.0, 1.0))
	for pilot: ChaserController in _pilots:
		pilot.pace = pace
	for car: Car in _repair_timers.keys():
		_repair_timers[car] -= delta
		if _repair_timers[car] <= 0.0:
			_repair_timers.erase(car)
			car.recover()
			respawn_needed.emit(car)


func id() -> String:
	return "proie"


func create_pilot() -> ArenaPilot:
	var pilot: ChaserController = ChaserController.new()
	_pilots.append(pilot)
	return pilot


func start_text() -> String:
	return "Survivez !"


func is_better(value: float, record: float) -> bool:
	return value > record or not is_finite(record)


func result_headers() -> PackedStringArray:
	return ["", "Chasseur", "Chocs", "État"]


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in _opponents:
		rows.append(PackedStringArray(["", car.driver_name, str(_hits[car]),
				"%d %%" % roundi(car.damage.health() * 100.0)]))
	return rows


func _set_intensities() -> void:
	var is_player_hit: bool = false
	for car: Car in _opponents:
		var has_touched: bool = _has_touched(car)
		is_player_hit = is_player_hit or has_touched
		car.damage.intensity = RAMMING_INTENSITY if has_touched else CRASH_INTENSITY
	_player.damage.intensity = HIT_INTENSITY if is_player_hit else PLAYER_INTENSITY


func _on_opponent_wrecked(car: Car) -> void:
	if _repair_timers.has(car):
		return
	car.break_down()
	_repair_timers[car] = REPAIR_DELAY
	_wreck_count += 1
	announced.emit("%s hors d'état !" % car.driver_name)


func _on_player_wrecked() -> void:
	_player.break_down()
	finished.emit("Rattrapé !", true)
