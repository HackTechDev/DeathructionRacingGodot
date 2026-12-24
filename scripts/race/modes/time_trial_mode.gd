class_name TimeTrialMode
extends RaceMode
## Contre-la-montre : seul en piste, contre les temps des médailles et leurs fantômes.

var medals: MedalTimes


func has_pit_stops() -> bool:
	return false


func has_marshal() -> bool:
	return false


func live_text(_tracker: LapTracker, _leader: LapTracker) -> String:
	return ""


func result_title(_place: int) -> String:
	var medal: int = medals.medal_for(_player.best_lap)
	return "Contre-la-montre" if medal < 0 else "Médaille : %s !" % MedalTimes.NAMES[medal]


func result_headers() -> PackedStringArray:
	return ["Meilleur tour", "Médaille"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	var medal: int = medals.medal_for(tracker.best_lap)
	return [TimeFormat.lap(tracker.best_lap),
			MedalTimes.NAMES[medal] if medal >= 0 else "-"]
