class_name Settings
extends RefCounted
## Préférences du joueur, conservées entre les parties : son, image, touches et réglages
## de chaque voiture.

enum Quality { LOW, MEDIUM, HIGH }
## Courses où le copilote annonce les virages.
enum CopilotUse { NEVER, RALLY, ALWAYS }

## Sensibilité de la direction : la plus faible, la plus forte et le pas (%).
const STEERING_RANGE: Vector2i = Vector2i(20, 150)
const STEERING_STEP: int = 10
const PATH: String = "user://settings.cfg"
const MAX_VOLUME: int = 10
const BUSES: Dictionary[String, StringName] = {
	"master": &"Master", "engines": &"Moteurs", "effects": &"Effets",
	"music": &"Musique",
}
## Actions dont la touche peut changer, avec leur nom affiché.
const ACTIONS: Dictionary[StringName, String] = {
	&"throttle": "Accélérer", &"brake": "Freiner", &"steer_left": "Gauche",
	&"steer_right": "Droite", &"handbrake": "Frein à main", &"respawn": "Replacer",
	&"change_view": "Changer de vue", &"look_back": "Regarder derrière",
	&"boost": "Turbo", &"jump": "Sauter", &"fire": "Tirer",
	&"ram_left": "Bélier à gauche", &"ram_right": "Bélier à droite",
	&"next_tires": "Pneus du prochain arrêt", &"toggle_repair": "Réparer à l'arrêt",
	&"shift_up": "Rapport supérieur", &"shift_down": "Rapport inférieur",
	&"gadget": "Utiliser l'arme",
	&"map": "Carte de la ville", &"next_station": "Changer de station", &"flash_lights": "Appel de phares",
	&"photo": "Mode photo", &"record_clip": "Filmer la partie", &"toggle_ghost": "Fantôme", &"toggle_sound": "Couper le son",
	&"toggle_abs": "ABS", &"toggle_traction_control": "Antipatinage",
}
## Nom français des touches que Godot nomme en anglais.
const KEY_NAMES: Dictionary[String, String] = {
	"Up": "Haut", "Down": "Bas", "Left": "Gauche", "Right": "Droite", "Space": "Espace",
	"Shift": "Maj", "Enter": "Entrée", "Escape": "Échap", "Backspace": "Retour",
	"Delete": "Suppr", "CapsLock": "Verr. maj",
}
## Nœuds à prévenir quand la qualité change, par leur méthode `apply_quality`.
const QUALITY_GROUP: StringName = &"graphics_quality"

static var volumes: Dictionary[String, int] = {
	"master": 10, "engines": 10, "effects": 10, "music": 6,
}
## Un navigateur dessine bien plus lentement : il part de la qualité basse.
static var quality: Quality = Quality.LOW if OS.has_feature("web") else Quality.MEDIUM
## Vivacité du volant (%), 100 = celle de la voiture.
static var steering_percent: int = 100
static var has_manual_gearbox: bool = false
static var copilot: CopilotUse = CopilotUse.RALLY
static var is_fullscreen: bool = false
static var has_vsync: bool = true

static var _file: ConfigFile = ConfigFile.new()
static var _is_loaded: bool = false


## À appeler au lancement de chaque scène de jeu : seul le premier appel lit le fichier.
static func prepare(tree: SceneTree) -> void:
	if not _is_loaded:
		_is_loaded = true
		_read()
		apply_volumes()
		_apply_keys()
	apply_video(tree)


static func apply_volumes() -> void:
	for key: String in volumes:
		var level: float = float(volumes[key]) / MAX_VOLUME
		# Au carré : l'oreille perçoit le volume de façon non linéaire.
		AudioServer.set_bus_volume_db(
				AudioServer.get_bus_index(BUSES[key]), linear_to_db(maxf(level * level, 0.0001)))


static func apply_video(tree: SceneTree) -> void:
	var viewport: Viewport = tree.root
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	viewport.scaling_3d_scale = (0.7 if quality == Quality.LOW else 1.0) \
			* GameResolution.render_scale(DisplayServer.screen_get_size(), is_fullscreen)
	RenderingServer.directional_shadow_atlas_set_size(
			4096 if quality == Quality.HIGH else 2048, true)
	GraphicsDebug.follow_quality()
	tree.call_group(QUALITY_GROUP, &"apply_quality")
	if DisplayServer.get_name() == "headless":
		return
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var was_fullscreen: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN
	if is_fullscreen != was_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if is_fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)
	if not is_fullscreen:
		GameResolution.apply_to_window(was_fullscreen)
	DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if has_vsync else DisplayServer.VSYNC_DISABLED)


## Réglages enregistrés d'une voiture, ceux d'origine s'il n'y en a pas.
static func load_setup(car_id: String) -> CarSetup:
	var setup: CarSetup = CarSetup.new()
	var saved: Variant = _file.get_value("setups", car_id, [])
	if saved is Array and (saved as Array).size() == setup.levels.size():
		for knob: int in setup.levels.size():
			if saved[knob] is int:
				setup.levels[knob] = clampi(saved[knob], -CarSetup.LIMIT, CarSetup.LIMIT)
	return setup


static func store_setup(car_id: String, setup: CarSetup) -> void:
	if not setup.is_default():
		_file.set_value("setups", car_id, setup.levels)
	elif _file.has_section_key("setups", car_id):
		_file.erase_section_key("setups", car_id)


static func load_livery(specs: CarSpecs) -> CarLivery:
	var saved: Variant = _file.get_value("liveries", RecordBook.id_of(specs), {})
	if saved is Dictionary and not (saved as Dictionary).is_empty():
		return CarLivery.from_dictionary(saved)
	return specs.factory_livery()


static func store_livery(car_id: String, livery: CarLivery) -> void:
	_file.set_value("liveries", car_id, livery.to_dictionary())


static func load_gadget(car_id: String) -> CarGadget.Kind:
	return clampi(_int("gadgets", car_id, 0), 0, CarGadget.Kind.size() - 1) as CarGadget.Kind


static func store_gadget(car_id: String, gadget: CarGadget.Kind) -> void:
	_file.set_value("gadgets", car_id, int(gadget))


static func save() -> void:
	for key: String in volumes:
		_file.set_value("audio", key, volumes[key])
	_file.set_value("driving", "style", DrivingStyle.choice)
	_file.set_value("driving", "manual_gearbox", has_manual_gearbox)
	_file.set_value("driving", "copilot", copilot)
	_file.set_value("driving", "steering", steering_percent)
	_file.set_value("video", "quality", quality)
	_file.set_value("video", "fullscreen", is_fullscreen)
	_file.set_value("video", "height", GameResolution.height)
	_file.set_value("video", "vsync", has_vsync)
	_file.set_value("city", "posters", PosterLibrary.choice)
	_file.set_value("video", "wreck_camera", WreckCamera.is_wanted)
	_file.set_value("video", "camera_motion", CameraMotion.level)
	_file.set_value("audio", "speaker", Ambience.has_speaker)
	var error: Error = _file.save(PATH)
	if error != OK:
		push_warning("Options non enregistrées : %s" % error_string(error))


## Remplace les touches d'une action. La manette n'est pas touchée.
static func bind_key(action: StringName, physical_key: Key) -> void:
	_replace_key(action, physical_key)
	_file.set_value("keys", action, physical_key)


static func reset_keys() -> void:
	InputMap.load_from_project_settings()
	if _file.has_section("keys"):
		_file.erase_section("keys")


## Touches d'une action, telles qu'elles sont gravées sur le clavier du joueur.
static func key_names(action: StringName) -> PackedStringArray:
	var names: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			names.append(key_name(event as InputEventKey))
	return names


static func key_name(event: InputEventKey) -> String:
	var key: Key = event.keycode if event.keycode != KEY_NONE else event.key_label
	if event.physical_keycode != KEY_NONE:
		key = event.physical_keycode
		# Un navigateur ne dit pas ce qui est gravé sur les touches.
		if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
			key = DisplayServer.keyboard_get_label_from_physical(event.physical_keycode)
	var text: String = OS.get_keycode_string(key)
	return KEY_NAMES.get(text, text)


static func _read() -> void:
	# Fichier absent ou illisible : on garde les valeurs d'origine.
	if _file.load(PATH) != OK:
		_file.clear()
		return
	for key: String in volumes:
		volumes[key] = clampi(_int("audio", key, volumes[key]), 0, MAX_VOLUME)
	quality = clampi(_int("video", "quality", quality), 0, Quality.size() - 1) as Quality
	DrivingStyle.restore(_int("driving", "style", DrivingStyle.choice))
	has_manual_gearbox = _bool("driving", "manual_gearbox", has_manual_gearbox)
	copilot = clampi(_int("driving", "copilot", copilot), 0, CopilotUse.size() - 1) as CopilotUse
	steering_percent = clampi(snappedi(_int("driving", "steering", steering_percent),
			STEERING_STEP), STEERING_RANGE.x, STEERING_RANGE.y)
	is_fullscreen = _bool("video", "fullscreen", is_fullscreen)
	GameResolution.restore(_int("video", "height", GameResolution.AUTOMATIC))
	has_vsync = _bool("video", "vsync", has_vsync)
	PosterLibrary.restore(_int("city", "posters", PosterLibrary.choice))
	CameraMotion.restore(_int("video", "camera_motion", CameraMotion.level))
	WreckCamera.is_wanted = _bool("video", "wreck_camera", WreckCamera.is_wanted)
	Ambience.has_speaker = _bool("audio", "speaker", Ambience.has_speaker)


static func _apply_keys() -> void:
	for action: StringName in ACTIONS:
		var key: int = _int("keys", action, KEY_NONE)
		if key != KEY_NONE:
			_replace_key(action, key as Key)


static func _replace_key(action: StringName, physical_key: Key) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	var key_event: InputEventKey = InputEventKey.new()
	key_event.physical_keycode = physical_key
	InputMap.action_add_event(action, key_event)


## Le fichier peut avoir été modifié à la main : seul le bon type est accepté.
static func _int(section: String, key: String, fallback: int) -> int:
	var value: Variant = _file.get_value(section, key, fallback)
	return value if value is int else fallback


static func _bool(section: String, key: String, fallback: bool) -> bool:
	var value: Variant = _file.get_value(section, key, fallback)
	return value if value is bool else fallback
