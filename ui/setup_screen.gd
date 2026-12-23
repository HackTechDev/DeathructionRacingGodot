class_name SetupScreen
extends CanvasLayer
## Réglages de la voiture choisie, conservés pour chaque modèle.

signal closed

var _setup: CarSetup
var _car_id: String
var _rows: Array[OptionRow] = []

@onready var _title: Label = %Title
@onready var _list: VBoxContainer = %Rows
@onready var _hint: Label = %Hint
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	for knob: int in CarSetup.NAMES.size():
		var row: OptionRow = OptionRow.new()
		row.title = CarSetup.NAMES[knob]
		row.options = PackedStringArray(CarSetup.LEVELS[knob])
		row.option_changed.connect(_on_level_changed.bind(knob))
		row.focus_entered.connect(_show_hint.bind(knob))
		row.mouse_entered.connect(_show_hint.bind(knob))
		_list.add_child(row)
		_rows.append(row)
	_close_button.pressed.connect(close)
	(%ResetButton as Button).pressed.connect(_reset)


func open(specs: CarSpecs) -> void:
	_car_id = RecordBook.id_of(specs)
	_setup = Settings.load_setup(_car_id)
	_title.text = "Réglages : %s" % specs.display_name
	_show_levels()
	_show_hint(0)
	show()
	_rows[0].grab_focus()


func close() -> void:
	Settings.store_setup(_car_id, _setup)
	Settings.save()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _show_levels() -> void:
	for knob: int in _rows.size():
		_rows[knob].selected = _setup.levels[knob] + CarSetup.LIMIT


func _on_level_changed(index: int, knob: int) -> void:
	_setup.levels[knob] = index - CarSetup.LIMIT
	_show_hint(knob)


func _show_hint(knob: int) -> void:
	_hint.text = CarSetup.HINTS[knob]


func _reset() -> void:
	_setup = CarSetup.new()
	_show_levels()
