extends SceneTree
## Ouvre les écrans hors course, et s'en sert comme un joueur.

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_circuit_editor()
	await _test_arena_editor()
	await _test_menu()
	await _test_menu_memory()
	await _test_loading()
	await _test_options()
	await _test_quit()
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT écrans, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _open(path: String) -> void:
	change_scene_to_file(path)
	await create_timer(0.6).timeout


func _test_circuit_editor() -> void:
	await _open(TrackEditor.SCENE)
	var editor: TrackEditor = current_scene as TrackEditor
	_choose(editor._surface, CircuitDesign.Surface.SNOW)
	_check(editor._current.surface == CircuitDesign.Surface.SNOW, "revêtement non changé")
	editor._undo_last()
	_check(editor._surface.selected == CircuitDesign.Surface.ASPHALT, "revêtement non annulé")
	editor._save()
	var received: CircuitDesign = CircuitDesign.new()
	received.road_width = 15.0
	editor._import(received.to_bytes())
	_check(CircuitLibrary.all().size() == 2, "circuit reçu non rangé")
	editor._import("rien".to_utf8_buffer())
	_check(editor._status.text.begins_with("Ce fichier"), "mauvais fichier non signalé")


func _test_arena_editor() -> void:
	await _open(ArenaEditor.SCENE)
	var editor: ArenaEditor = current_scene as ArenaEditor
	var canvas: ArenaCanvas = editor._canvas
	_click(canvas, Vector3(25.0, 0.0, 10.0), MOUSE_BUTTON_LEFT)
	_check(editor._current.pieces.size() == 1, "pièce non posée")
	_check(editor._current.pieces[0].place.distance_to(Vector3(25.0, 0.0, 10.0)) < 1.0,
			"pièce mal placée")
	_check(not editor._test_button.disabled, "arène refusée : %s" % editor._status.text)
	editor._angle.value = 45.0
	_check(editor._current.pieces[0].angle == 45.0, "pièce non tournée")
	_click(canvas, Vector3(25.0, 0.0, 10.0), MOUSE_BUTTON_RIGHT)
	_check(editor._current.pieces.is_empty(), "pièce non supprimée")
	editor._show(editor._undo.pop_back())
	_check(editor._current.pieces.size() == 1, "suppression non annulée")
	editor._save()
	editor._import(ArenaDesign.new().to_bytes())
	_check(ArenaLibrary.all().size() == 2, "arène reçue non rangée")


## La croix et Échap demandent confirmation ; Échap ou Annuler ramènent au jeu.
func _test_quit() -> void:
	await _open("res://scenes/main_menu.tscn")
	var dialog: QuitDialog = QuitDialog._current
	_check(not auto_accept_quit and dialog.is_inside_tree(), "la croix ferme le jeu sans demander")
	var start: Control = root.gui_get_focus_owner()
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await process_frame
	_check(dialog.visible and paused, "la croix ne demande rien")
	_check(root.gui_get_focus_owner() == dialog._stay_button, "Annuler n'est pas choisi d'office")
	for key: Key in [KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_UP] as Array[Key]:
		await _tap(key)
		_check(root.gui_get_focus_owner() in [dialog._stay_button, dialog._quit_button], "le choix sort de la fenêtre")
	await _tap(KEY_ESCAPE)
	_check(not dialog.visible and not paused, "Échap ne referme pas la confirmation")
	_check(root.gui_get_focus_owner() == start, "le bouton du menu a perdu la main")
	await _tap(KEY_ESCAPE)
	_check(dialog.visible, "Échap ne demande rien dans le menu")
	dialog._stay_button.pressed.emit()
	_check(not dialog.visible, "Annuler ne referme pas la confirmation")
	# Un écran ouvert se referme d'abord.
	var options: OptionsScreen = current_scene.get_node(^"OptionsScreen") as OptionsScreen
	options.open()
	await _tap(KEY_ESCAPE)
	_check(not options.visible and not dialog.visible, "Échap dans les options demande à quitter")


func _tap(key: Key) -> void:
	for is_pressed: bool in [true, false] as Array[bool]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await create_timer(0.05).timeout


## Les options tiennent dans la fenêtre : la liste défile, le titre et les boutons restent là.
func _test_options() -> void:
	await _open("res://scenes/main_menu.tscn")
	var options: OptionsScreen = current_scene.get_node(^"OptionsScreen") as OptionsScreen
	options.open()
	await create_timer(0.3).timeout
	var screen: Rect2 = options.get_viewport().get_visible_rect()
	for part: Control in [options._panel, options._close_button, options.get_node(^"%ResetButton")] as Array[Control]:
		_check(screen.encloses(part.get_global_rect()), "%s hors de l'écran : %s" % [part.name, part.get_global_rect()])
	var last: Control = options._keys.get_child(-1) as Control
	last.grab_focus()
	await create_timer(0.3).timeout
	_check(options._scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "dernière touche inaccessible")
	options.close()


func _click(canvas: ArenaCanvas, place: Vector3, button: MouseButton) -> void:
	for is_pressed: bool in [true, false] as Array[bool]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = is_pressed
		event.position = canvas._to_screen(place)
		canvas._gui_input(event)


func _test_menu() -> void:
	await _open("res://scenes/main_menu.tscn")
	var menu: Node = current_scene
	for mode: int in RaceConfig.Mode.size():
		_choose(menu._mode_row, mode)
		for index: int in (menu._track_row as OptionRow).options.size():
			_choose(menu._track_row, index)
		_choose(menu._sky_row, (menu._sky_row as OptionRow).options.size() - 1)
		var config: RaceConfig = menu._build_config()
		_check(config.mode == mode and config.sky != null, "mode %d mal lu" % mode)
		if mode == RaceConfig.Mode.CLIMB:
			_check(config.track_scene == Catalog.climbs()[-1], "côte non reprise")
			continue
		_check(config.arena_design != null if config.is_arena() else config.circuit != null,
				"mode %d : dernier terrain dessiné non repris" % mode)
	await _test_showcase(menu._showcase as CarShowcase)
	_test_received_ghost(menu)
	(menu._daily_screen as DailyScreen).open()
	await create_timer(0.2).timeout
	_check((menu._daily_screen as DailyScreen).visible, "écran du défi fermé")
	(menu._daily_screen as DailyScreen).close()
	for name: String in ["WorkshopButton", "StatsButton"]:
		var button: Button = menu.get_node_or_null("%" + name)
		_check(button != null, "bouton absent : " + name)
		if button:
			button.pressed.emit()
			await create_timer(0.2).timeout


## Mode, circuit et voiture reviennent au lancement suivant.
func _test_menu_memory() -> void:
	await _open("res://scenes/main_menu.tscn")
	var menu: MainMenu = current_scene as MainMenu
	var defaults: Dictionary[StringName, int] = MainMenu._remembered.duplicate()
	_choose(menu._mode_row, RaceConfig.Mode.CLASSIC)
	_choose(menu._track_row, menu._tracks.size() + 1)
	_choose(menu._car_row, 3)
	menu = await _relaunch(defaults)
	_check(menu._mode_row.selected == RaceConfig.Mode.CLASSIC, "mode oublié")
	_check(menu._chosen_design() == menu._designs[0], "circuit dessiné oublié")
	_check(menu._car_row.selected == 3, "voiture oubliée")
	_choose(menu._track_row, menu._tracks.size())
	menu._draw_random_track(1234)
	menu = await _relaunch(defaults)
	_check(menu._is_random_track() and MainMenu._track_number == 1234, "numéro oublié")
	# Un fichier abîmé, ou un contenu disparu, ne gêne pas le menu.
	var file: ConfigFile = ConfigFile.new()
	file.set_value("choices", "ModeRow", 9999)
	file.set_value("choices", "CarRow", "voiture-disparue")
	file.set_value("choices", "TrackRow", [1, 2])
	file.set_value("choices", "track_number", "x")
	file.save(MenuMemory.PATH)
	menu = await _relaunch(defaults)
	_check(menu._car_row.selected == defaults[&"CarRow"], "voiture disparue mal remplacée")
	_check(menu._build_config() != null, "menu inutilisable")


## Le message couvre tout le chargement, puis s'efface, au départ comme en recommençant.
func _test_loading() -> void:
	await _open("res://scenes/main_menu.tscn")
	(current_scene as MainMenu)._start()
	(current_scene as MainMenu)._start()
	await _check_loading("départ")
	_check(current_scene is GameSession, "partie non lancée")
	if current_scene is GameSession:
		var session: GameSession = current_scene
		paused = true
		session._restart()
		await _check_loading("nouvelle partie")
		_check(current_scene is GameSession and not paused, "partie non recommencée")
	await _open("res://scenes/main_menu.tscn")


func _check_loading(moment: String) -> void:
	var is_loading: Callable = func(node: Node) -> bool:
		return node is LoadingScreen and not node.is_queued_for_deletion()
	_check(root.get_children().filter(is_loading).size() == 1, moment + " : pas de message")
	await scene_changed
	_check(root.get_children().any(is_loading), moment + " : message retiré trop tôt")
	await create_timer(0.5).timeout
	_check(not root.get_children().any(is_loading), moment + " : message resté")


## Rouvre le menu comme au lancement du jeu.
func _relaunch(defaults: Dictionary[StringName, int]) -> MainMenu:
	MainMenu._remembered = defaults.duplicate()
	MainMenu._track_number = 0
	MenuMemory._is_loaded = false
	await _open("res://scenes/main_menu.tscn")
	return current_scene as MainMenu


## La souris commande la caméra autour de la voiture.
func _test_showcase(showcase: CarShowcase) -> void:
	var free_place: Vector2 = Vector2(700.0, 330.0)
	_press(MOUSE_BUTTON_LEFT, true, free_place)
	_press(MOUSE_BUTTON_LEFT, false, free_place)
	var angle: float = showcase._pivot.rotation.y
	await create_timer(0.3).timeout
	_check(is_equal_approx(showcase._pivot.rotation.y, angle), "rotation non arrêtée")
	for i: int in 30:
		_press(MOUSE_BUTTON_WHEEL_UP, true, free_place)
	await create_timer(1.0).timeout
	_check(absf(showcase._distance - CarShowcase.DISTANCES.x) < 0.05,
			"zoom à %.1f m" % showcase._distance)
	_press(MOUSE_BUTTON_RIGHT, true, free_place)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = free_place
	motion.relative = Vector2(80.0, 40.0)
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(motion, true)
	_press(MOUSE_BUTTON_RIGHT, false, free_place)
	var turned: float = showcase._pivot.rotation.y
	_check(not is_equal_approx(turned, angle), "caméra non tournée")
	_check(showcase._pitch > CarShowcase.START_PITCH, "caméra non levée")
	motion.button_mask = 0
	root.push_input(motion, true)
	_check(is_equal_approx(showcase._pivot.rotation.y, turned), "caméra tournée sans le bouton")
	_press(MOUSE_BUTTON_LEFT, true, free_place)
	await create_timer(0.3).timeout
	_check(not is_equal_approx(showcase._pivot.rotation.y, turned), "rotation non relancée")


func _press(button: MouseButton, is_pressed: bool, place: Vector2) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = is_pressed
	event.position = place
	root.push_input(event, true)


## Un fantôme retrouve son circuit même si celui-ci porte ici un autre nom.
func _test_received_ghost(menu: Node) -> void:
	var recording: LapRecording = LapRecording.new()
	recording.lap_time = 60.0
	for i: int in 4:
		# Temps, distance, position, puis rotation.
		recording.samples.append_array([i, i * 10.0, 0.0, 0.0, i * 10.0, 0.0, 0.0, 0.0, 1.0])
	if not recording.is_valid():
		_failures.append("fantôme d'essai incorrect")
		return
	var design: CircuitDesign = (menu._designs as Array[CircuitDesign])[0]
	var track: Track = design.build()
	var signature: int = track.signature()
	track.free()
	var car: String = RecordBook.id_of((menu._cars as Array[CarSpecs])[0])
	_choose(menu._mode_row, RaceConfig.Mode.TIME_TRIAL)
	menu._import_ghost(GhostFile.encode(recording, "circuit-chez-un-ami", signature, car))
	_check(menu._chosen_design() == design, "circuit du fantôme non retrouvé")
	_check(GhostFile.load_rival(design.id(), signature, car) != null, "fantôme non rangé")


func _choose(row: OptionRow, index: int) -> void:
	row.selected = index
	row.option_changed.emit(index)


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures.append(text)
