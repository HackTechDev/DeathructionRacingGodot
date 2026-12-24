class_name EliminationMode
extends RaceMode
## À chaque tour, la dernière voiture à passer la ligne est éliminée.

## Tours bouclés par toutes les voitures encore en course.
var _completed_laps: int = 0
## Dans l'ordre d'élimination.
var _losers: Array[LapTracker] = []


func update(_delta: float) -> void:
	var active: Array[LapTracker] = _active()
	if active.size() < 2:
		return
	var late: Array[LapTracker] = []
	for tracker: LapTracker in active:
		if tracker.lap_times.size() <= _completed_laps:
			late.append(tracker)
	if late.size() > 1:
		return
	# Deux passages dans le même tick : le moins avancé est éliminé.
	var loser: LapTracker = late[0] if late.size() == 1 else Standings.ranked(active)[-1]
	_completed_laps += 1
	_losers.append(loser)
	loser.is_out = true
	announced.emit("Éliminé !" if loser == _player else "%s éliminé" % loser.car.driver_name)
	eliminated.emit(loser)


## Une élimination par tour, jusqu'au dernier duel.
func lap_count(_chosen: int, car_count: int) -> int:
	return maxi(car_count - 1, 1)


## Un arrêt aux stands coûterait la place, donc la course.
func has_pit_stops() -> bool:
	return false


func has_marshal() -> bool:
	return false


func ranked() -> Array[LapTracker]:
	var result: Array[LapTracker] = Standings.ranked(_active())
	for i: int in range(_losers.size() - 1, -1, -1):
		result.append(_losers[i])
	return result


func is_player_threatened() -> bool:
	var active: Array[LapTracker] = _active()
	return active.size() > 1 and not _player.is_out and Standings.ranked(active)[-1] == _player


func live_text(tracker: LapTracker, leader: LapTracker) -> String:
	return "éliminé" if tracker.is_out else super(tracker, leader)


func result_title(place: int) -> String:
	return super(place) if place == 1 else "Éliminé : %de" % place


func result_headers() -> PackedStringArray:
	return ["Tours bouclés", "Meilleur tour"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	return [str(tracker.lap_times.size()), TimeFormat.lap(tracker.best_lap)]


func _active() -> Array[LapTracker]:
	return _trackers.filter(func(tracker: LapTracker) -> bool: return not tracker.is_out)
