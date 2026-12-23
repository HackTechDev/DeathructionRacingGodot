class_name HuntRules
extends ArenaRules
## Le joueur doit détruire toutes les voitures, qui le fuient. Le plus rapide est le mieux.

## Dégâts d'une cible percutée par le joueur, et dans les autres cas.
const HIT_INTENSITY: float = 5.0
const TARGET_INTENSITY: float = 0.4
## Le joueur est renforcé : percuter est son métier.
const PLAYER_INTENSITY: float = 0.15

## Moment de la destruction de chaque cible, dans l'ordre.
var _wreck_times: Dictionary[Car, float] = {}


func id() -> String:
	return "chasse"


func create_pilot() -> ArenaPilot:
	return EvaderController.new()


func is_victory() -> bool:
	return _wreck_count == _opponents.size()


func start_text() -> String:
	return "Cassez tout !"


func wrecks_text() -> String:
	return "%d/%d" % [_wreck_count, _opponents.size()]


func result_headers() -> PackedStringArray:
	return ["", "Cible", "Détruite à", "Chocs"]


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in _wreck_times:
		rows.append(PackedStringArray([str(rows.size() + 1), car.driver_name,
				TimeFormat.lap(_wreck_times[car]), str(_hits[car])]))
	for car: Car in _opponents:
		if not _wreck_times.has(car):
			rows.append(PackedStringArray(["", car.driver_name,
					"intacte" if _hits[car] == 0 else "en fuite", str(_hits[car])]))
	return rows


func _set_intensities() -> void:
	_player.damage.intensity = PLAYER_INTENSITY
	for car: Car in _opponents:
		car.damage.intensity = HIT_INTENSITY if _has_touched(car) else TARGET_INTENSITY


func _on_opponent_wrecked(car: Car) -> void:
	if _wreck_times.has(car):
		return
	car.break_down()
	_wreck_times[car] = elapsed
	_wreck_count += 1
	if _wreck_count == _opponents.size():
		finished.emit("Arène nettoyée !", true)
	else:
		announced.emit("%s détruit !" % car.driver_name)


func _on_player_wrecked() -> void:
	_player.break_down()
	finished.emit("Voiture détruite !", false)
