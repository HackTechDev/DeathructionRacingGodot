class_name ContractRules
extends ArenaRules
## Une cible désignée fuit, les autres voitures la protègent. Il faut la détruire à temps.

const DURATION: float = 120.0
const TARGET_COLOR: Color = Color(1.0, 0.75, 0.1)
## Dégâts de la cible percutée par le joueur, d'un garde percuté, et dans les autres cas.
const TARGET_INTENSITY: float = 5.0
const GUARD_INTENSITY: float = 3.0
const CRASH_INTENSITY: float = 0.3
const PLAYER_INTENSITY: float = 0.3

var _target: Car
var _guards_left: int = 0


func setup(player: Car, opponents: Array[Car]) -> void:
	super(player, opponents)
	_guards_left = opponents.size() - 1
	for car: Car in opponents:
		car.gadget.allies = opponents
	CarMarker.mark(_target, TARGET_COLOR, 1.2)


func update(delta: float) -> void:
	super(delta)
	if elapsed >= DURATION:
		finished.emit("La cible s'est échappée !", false)


func id() -> String:
	return "contrat"


## La cible entre la première.
func create_pilot() -> ArenaPilot:
	return EvaderController.new() if not _target else GuardController.new()


func brief(pilot: ArenaPilot, car: Car) -> void:
	if _target:
		(pilot as GuardController).protect(_target)
	else:
		_target = car


func clock() -> float:
	return maxf(DURATION - elapsed, 0.0)


func is_victory() -> bool:
	return _target.is_held


func start_text() -> String:
	return "Éliminez %s !" % _target.driver_name


func wrecks_title() -> String:
	return "Cible : %s" % _target.driver_name


func wrecks_text() -> String:
	return "%d %%" % ceili(_target.damage.health() * 100.0)


func result_headers() -> PackedStringArray:
	return ["", "Voiture", "Chocs", "État"]


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in _opponents:
		rows.append(PackedStringArray(["", "%s%s" % [car.driver_name,
				" (cible)" if car == _target else ""], str(_hits[car]),
				"détruit" if car.is_held else "%d %%" % ceili(car.damage.health() * 100.0)]))
	return rows


func _set_intensities() -> void:
	_player.damage.intensity = PLAYER_INTENSITY
	for car: Car in _opponents:
		car.damage.intensity = CRASH_INTENSITY
		if _has_touched(car):
			car.damage.intensity = TARGET_INTENSITY if car == _target else GUARD_INTENSITY


func _on_opponent_wrecked(car: Car) -> void:
	if car.is_held:
		return
	car.break_down()
	if car == _target:
		finished.emit("Contrat rempli !", true)
		return
	_guards_left -= 1
	announced.emit("Garde éliminé, encore %d" % _guards_left if _guards_left > 0
			else "Plus aucun garde !")


func _on_player_wrecked() -> void:
	_player.break_down()
	finished.emit("Voiture détruite !", false)
