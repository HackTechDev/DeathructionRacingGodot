class_name RaceMode
extends RefCounted
## Règles d'une course : classement, fin de course et textes affichés.
## Cette classe de base est la course classique ; les autres modes en héritent.

## Message court pour le joueur.
@warning_ignore("unused_signal")
signal announced(text: String)
## La voiture ne court plus.
@warning_ignore("unused_signal")
signal eliminated(tracker: LapTracker)
@warning_ignore("unused_signal")
signal respawn_needed(tracker: LapTracker)

var _trackers: Array[LapTracker] = []
var _player: LapTracker


## Appelé une fois les voitures en place. `trackers` est partagé avec la course.
func setup(trackers: Array[LapTracker], player: LapTracker) -> void:
	_trackers = trackers
	_player = player


## Appelé à chaque tick, après le départ.
func update(_delta: float) -> void:
	pass


## Nombre de tours imposé par les règles, à partir du nombre choisi.
func lap_count(chosen: int, _car_count: int) -> int:
	return chosen


## Vrai si les IA cherchent le contact.
func is_aggressive() -> bool:
	return false


## Vrai si les IA ont intérêt à s'arrêter aux stands.
func has_pit_stops() -> bool:
	return true


## Vrai si des commissaires surveillent la course.
func has_marshal() -> bool:
	return true


func ranked() -> Array[LapTracker]:
	return Standings.ranked(_trackers)


## Vrai si le joueur risque de perdre sa place dans la course.
func is_player_threatened() -> bool:
	return false


## Texte à droite du nom dans le classement en direct.
func live_text(tracker: LapTracker, leader: LapTracker) -> String:
	return "" if tracker == leader else "+%.1f" % Standings.gap_seconds(tracker, leader)


func result_title(place: int) -> String:
	return "Victoire !" if place == 1 else "Arrivée : %de" % place


## Titres des deux dernières colonnes des résultats.
func result_headers() -> PackedStringArray:
	return ["Temps total", "Meilleur tour"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	var total: String = TimeFormat.lap(tracker.total_time) if tracker.is_finished else "en course"
	if tracker.penalty > 0.0:
		total = "(+%d s) %s" % [roundi(tracker.penalty), total]
	return [
		total,
		TimeFormat.lap(tracker.best_lap),
	]
