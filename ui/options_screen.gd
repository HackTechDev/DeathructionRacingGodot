class_name OptionsScreen
extends CanvasLayer
## Options du jeu, ouvertes depuis le menu principal ou la pause. Appliquées aussitôt.

signal closed

const QUALITY_NAMES: PackedStringArray = ["Basse", "Moyenne", "Haute"]
const SWITCH_NAMES: PackedStringArray = ["Non", "Oui"]
const GEARBOX_NAMES: PackedStringArray = ["Automatique", "Manuelle"]
const COPILOT_NAMES: PackedStringArray = ["Jamais", "En rallye", "Toujours"]
## Place laissée à la barre de défilement, et au bord de l'écran (pixels).
const BAR_WIDTH: float = 14.0
const SCREEN_MARGIN: float = 12.0
const HELP_TEXT: String = "Cliquez sur une action, puis appuyez sur sa nouvelle touche."

var _key_rows: Array[KeyRow] = []

@onready var _panel: PanelContainer = $Center/Panel
@onready var _scroll: ScrollContainer = %Scroll
@onready var _sides: HBoxContainer = %Sides
@onready var _rows: VBoxContainer = %Rows
@onready var _keys: GridContainer = %Keys
@onready var _message: Label = %Message
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	_fill_rows()
	for action: StringName in Settings.ACTIONS:
		var row: KeyRow = KeyRow.new(action)
		row.custom_minimum_size.x = 330.0
		row.key_chosen.connect(_on_key_chosen.bind(row))
		_keys.add_child(row)
		_key_rows.append(row)
	_close_button.pressed.connect(close)
	(%ResetButton as Button).pressed.connect(_reset_keys)
	get_viewport().size_changed.connect(_fit)
	_sides.minimum_size_changed.connect(_fit)


func open() -> void:
	_message.text = HELP_TEXT
	show()
	_fit()
	_scroll.scroll_vertical = 0
	_close_button.grab_focus()


## La liste défile si elle dépasse : le titre et les boutons restent à l'écran.
func _fit() -> void:
	var content: Vector2 = _sides.get_combined_minimum_size()
	var around: float = _panel.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var room: float = get_viewport().get_visible_rect().size.y - around - SCREEN_MARGIN * 2.0
	_scroll.custom_minimum_size = Vector2(content.x + BAR_WIDTH, clampf(content.y, 0.0, maxf(room, 100.0)))


func close() -> void:
	Settings.save()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _fill_rows() -> void:
	var levels: PackedStringArray = []
	for level: int in Settings.MAX_VOLUME + 1:
		levels.append("%d %%" % (level * 10))
	_add_volume("Volume général", "master", levels)
	_add_volume("Moteurs", "engines", levels)
	_add_volume("Effets", "effects", levels)
	_add_volume("Musique", "music", levels)
	_add_row("Speaker", SWITCH_NAMES, int(Ambience.has_speaker), func(index: int) -> void:
		Ambience.has_speaker = index == 1)
	_add_row("Conduite", DrivingStyle.NAMES, DrivingStyle.choice, func(index: int) -> void:
		DrivingStyle.choice = index as DrivingStyle.Kind)
	_add_row("Boîte de vitesses", GEARBOX_NAMES, int(Settings.has_manual_gearbox),
			func(index: int) -> void: Settings.has_manual_gearbox = index == 1)
	_add_steering()
	_add_row("Copilote", COPILOT_NAMES, Settings.copilot, func(index: int) -> void:
		Settings.copilot = index as Settings.CopilotUse)
	_add_row("Qualité graphique", QUALITY_NAMES, Settings.quality, func(index: int) -> void:
		Settings.quality = index as Settings.Quality
		_message.text = QualityLevels.TEXTS[index])
	_add_resolution()
	_add_row("Plein écran", SWITCH_NAMES, int(Settings.is_fullscreen), func(index: int) -> void:
		Settings.is_fullscreen = index == 1)
	_add_row("Synchro verticale", SWITCH_NAMES, int(Settings.has_vsync), func(index: int) -> void:
		Settings.has_vsync = index == 1)
	_add_row("Caméra dynamique", CameraMotion.NAMES, CameraMotion.level, func(index: int) -> void:
		CameraMotion.level = index as CameraMotion.Level)
	_add_row("Caméra d'épave", SWITCH_NAMES, int(WreckCamera.is_wanted), func(index: int) -> void:
		WreckCamera.is_wanted = index == 1)
	_add_row("Affiches d'Ocean Drive", PosterLibrary.choice_names(), PosterLibrary.choice, func(index: int) -> void:
		PosterLibrary.choice = index as PosterLibrary.Choice)
	_add_folder_button("Mes affiches", "Vos images", PosterLibrary.folder, PosterLibrary.FILE, PosterLibrary.TEMPLATE)
	_add_folder_button("Mes radios", "Vos MP3 ou MP4", RadioLibrary.folder, RadioLibrary.FILE, RadioLibrary.TEMPLATE)


func _add_folder_button(title: String, contents: String, folder: Callable, file: String, template: String) -> void:
	if not PlayerFolder.is_available():
		return
	var button: Button = Button.new()
	button.text = "%s : ouvrir le dossier" % title
	button.pressed.connect(func() -> void:
		var place: String = folder.call()
		if PlayerFolder.prepare(place, file, template) != OK:
			_message.text = "Impossible de créer le dossier %s" % place
			return
		_message.text = "%s et %s vont dans %s" % [contents, file, place]
		OS.shell_open(place))
	_rows.add_child(button)


## Dans un navigateur, c'est la page qui décide.
func _add_resolution() -> void:
	if OS.has_feature("web"):
		return
	var heights: PackedInt32Array = GameResolution.heights(
			DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()))
	# Un choix fait sur un plus grand écran reste affiché.
	if not GameResolution.height in heights:
		heights.append(GameResolution.height)
	var names: PackedStringArray = []
	for choice: int in heights:
		names.append(GameResolution.name_of(choice))
	_add_row("Résolution", names, heights.find(GameResolution.height), func(index: int) -> void:
		GameResolution.height = heights[index])


func _add_steering() -> void:
	var first: int = Settings.STEERING_RANGE.x
	var levels: PackedStringArray = []
	for percent: int in range(first, Settings.STEERING_RANGE.y + 1, Settings.STEERING_STEP):
		levels.append("%d %%" % percent)
	@warning_ignore("integer_division")
	var index: int = (Settings.steering_percent - first) / Settings.STEERING_STEP
	_add_row("Sensibilité de la direction", levels, index, func(value: int) -> void:
		Settings.steering_percent = first + value * Settings.STEERING_STEP)


func _add_volume(title: String, key: String, levels: PackedStringArray) -> void:
	_add_row(title, levels, Settings.volumes[key], func(index: int) -> void:
		Settings.volumes[key] = index)


func _add_row(title: String, options: PackedStringArray, index: int, change: Callable) -> void:
	var row: OptionRow = OptionRow.new()
	row.title = title
	row.options = options
	row.selected = index
	row.option_changed.connect(func(value: int) -> void:
		change.call(value)
		Settings.apply_volumes()
		Settings.apply_video(get_tree()))
	_rows.add_child(row)


func _on_key_chosen(event: InputEventKey, row: KeyRow) -> void:
	var key_name: String = Settings.key_name(event)
	for other: KeyRow in _key_rows:
		if other != row and key_name in Settings.key_names(other.action):
			_message.text = "« %s » sert déjà à : %s." % [key_name, Settings.ACTIONS[other.action]]
			return
	Settings.bind_key(row.action, event.physical_keycode)
	_message.text = HELP_TEXT
	row.refresh()


func _reset_keys() -> void:
	Settings.reset_keys()
	_message.text = "Touches d'origine rétablies."
	for row: KeyRow in _key_rows:
		row.refresh()
