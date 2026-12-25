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
## Les règles terminent la course, sans que le joueur ait passé la ligne.
@warning_ignore("unused_signal")
signal ended

## Nombre de tours d'une voiture qui ne court pas pour l'arrivée.
const ENDLESS: int = 9999

var _trackers: Array[LapTracker] = []
var _player: LapTracker


## Appelé une fois les voitures en place. `trackers` est partagé avec la course.
func setup(trackers: Array[LapTracker], player: LapTracker, _course: Track) -> void:
	_trackers = trackers
	_player = player


## Balade : reçoit la soirée, pour les modes qui en jouent.
func use_dusk(_dusk: Dusk) -> void:
	pass


## Pour les modes qui ont leur propre affichage.
func use_hud(_hud: Hud) -> void:
	pass


## Pilotes adverses, dans l'ordre de la grille.
func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	return profiles


## Conducteur propre au mode, ou null pour le pilote de course habituel.
func create_driver(_profile: AIProfile) -> CarController:
	return null


## Place du joueur sur la grille, à partir de celle qui était prévue.
func player_slot(wanted: int) -> int:
	return wanted


func livery_for(profile: AIProfile) -> CarLivery:
	return profile.livery()


## Appelé au départ, une fois les voitures libérées.
func start() -> void:
	pass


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


## Vrai si chacun part avec les pneus qui conviennent à la route et au temps.
func has_fitted_tires() -> bool:
	return has_pit_stops()


## Vrai pour rouler sans course : ni chrono, ni commentaires, et la nuit tombe en route.
func is_leisurely() -> bool:
	return false


## Conduite de la voiture du joueur, une fois l'arrivée passée.
func autopilot() -> AIProfile:
	return AIProfile.new()


## Une voiture en a écrasé une autre contre un mur. Renvoie les points gagnés.
func reward_slam(_attacker: Car, _victim: Car) -> int:
	return 0


## Vrai si une voiture arrêtée aux stands y est servie.
func has_open_pits() -> bool:
	return true


## Vrai si des commissaires surveillent la course.
func has_marshal() -> bool:
	return true


## Vrai si les pilotes malmenés aux courses précédentes peuvent se venger.
func has_grudges() -> bool:
	return not is_aggressive()


## Voiture dont le tour est affiché.
func paced_tracker() -> LapTracker:
	return _player


## Seul en piste, finir premier n'est pas une victoire.
func is_victory() -> bool:
	return _trackers.size() > 1 and ranked()[0] == _player


func ranked() -> Array[LapTracker]:
	return Standings.ranked(_trackers)


func start_text() -> String:
	return "Partez !"


## Bouton des résultats qui relance une partie. Vide = le texte ordinaire.
func restart_text() -> String:
	return ""


## Une partie finie va être relancée : les règles peuvent préparer la suivante.
func advance(_config: RaceConfig) -> void:
	pass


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
