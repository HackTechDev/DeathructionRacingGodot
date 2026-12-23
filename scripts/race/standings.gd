class_name Standings
extends RefCounted
## Classement : arrivées par temps total, puis voitures en course par distance parcourue.


static func ranked(trackers: Array[LapTracker]) -> Array[LapTracker]:
	var result: Array[LapTracker] = trackers.duplicate()
	result.sort_custom(_is_ahead)
	return result


## Retard estimé sur une voiture mieux classée (s).
static func gap_seconds(behind: LapTracker, ahead: LapTracker) -> float:
	if behind.is_finished and ahead.is_finished:
		return behind.total_time - ahead.total_time
	var distance: float = maxf(ahead.progress() - behind.progress(), 0.0)
	return distance / maxf(behind.car.forward_speed, 15.0)


static func _is_ahead(a: LapTracker, b: LapTracker) -> bool:
	if a.is_finished and b.is_finished:
		return a.total_time < b.total_time
	if a.is_finished != b.is_finished:
		return a.is_finished
	return a.progress() > b.progress()
