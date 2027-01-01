extends SceneTree
## Mesure le coût de chaque effet graphique sur cette machine, tous les autres étant actifs.
## Lancé par `tools/effects_cost.sh`.

const ROUNDS: int = 3
## Images ignorées après un changement, puis mesurées.
const SETTLE: int = 12
const FRAMES: int = 20

var _screen: RID


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	Settings.prepare(self)
	Settings.quality = Settings.Quality.HIGH
	Settings.has_vsync = false
	var config: RaceConfig = (load("res://resources/default_race.tres") as RaceConfig).duplicate()
	config.track_scene = load("res://scenes/tracks/%s.tscn" % arguments[0])
	config.sky = load("res://resources/skies/%s.tres" % arguments[1])
	GameSession.next_config = config
	change_scene_to_file("res://scenes/race.tscn")
	# Départ donné : les voitures roulent, et les sondes ont pris leurs photos.
	await create_timer(8.0).timeout
	_screen = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_screen, true)
	paused = true
	var everything: float = await _measure()
	print("\n%s, %s, tous les effets : %.1f ms (%d images/s)" % [
			arguments[0], arguments[1], everything, roundi(1000.0 / everything)])
	for slot: int in GraphicsDebug.KEYS.size():
		if not GraphicsDebug._is_present(slot):
			continue
		var start: int = GraphicsDebug._states[slot]
		if start == 0:
			push_error("Effet coupé au départ : %s" % GraphicsDebug._titles[slot])
			continue
		var with_it: float = 0.0
		var without: float = 0.0
		# En alternance : la machine ralentit en chauffant.
		for turn: int in ROUNDS:
			GraphicsDebug._states[slot] = 0
			GraphicsDebug._apply(slot)
			without += await _measure() / ROUNDS
			GraphicsDebug._states[slot] = start
			GraphicsDebug._apply(slot)
			with_it += await _measure() / ROUNDS
		print("  %s  %-28s %+5.1f ms" % [OS.get_keycode_string(GraphicsDebug.KEYS[slot]),
				GraphicsDebug._titles[slot], with_it - without])
	for quality: int in Settings.Quality.size():
		Settings.quality = quality as Settings.Quality
		Settings.apply_video(self)
		# Le temps que les sondes reprennent leurs photos.
		for i: int in 100:
			await process_frame
		var time: float = await _measure()
		print("  Qualité %-8s %5.1f ms (%d images/s)" % [
				OptionsScreen.QUALITY_NAMES[quality].to_lower(), time, roundi(1000.0 / time)])
	quit()


## Temps de la carte graphique pour une image, valeur médiane (ms).
func _measure() -> float:
	for i: int in SETTLE:
		await process_frame
	var times: PackedFloat32Array = []
	for i: int in FRAMES:
		await process_frame
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(_screen))
	times.sort()
	@warning_ignore("integer_division")
	return times[FRAMES / 2]
