class_name ClimbMode
extends TimeTrialMode
## Course de côte : seul en piste, du bas au sommet, départ arrêté et un seul passage.


func setup(trackers: Array[LapTracker], player: LapTracker, course: Track) -> void:
	super(trackers, player, course)
	player.finished.connect(_stop.unbind(1))


func lap_count(_chosen: int, _car_count: int) -> int:
	return 1


func has_fitted_tires() -> bool:
	return true


func start_text() -> String:
	return "Jusqu'au sommet !"


func result_title(_place: int) -> String:
	var medal: int = medals.medal_for(_player.best_lap)
	return "Sommet atteint" if medal < 0 else "Médaille : %s !" % MedalTimes.NAMES[medal]


func result_headers() -> PackedStringArray:
	return ["Temps", "Médaille"]


## La route s'arrête un peu après l'arrivée : la voiture freine toute seule.
func _stop() -> void:
	_player.car.is_held = true
