class_name ResultsScreen
extends CanvasLayer
## Écran de fin : un titre et un tableau de quatre colonnes.

signal restart_requested
signal replay_requested
signal menu_requested
signal quit_requested

const HIGHLIGHT: Color = Color(1.0, 0.8, 0.25)
const HEADER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.65)
const COLUMN_WIDTHS: Array[float] = [36.0, 150.0, 130.0, 130.0]

var _rows: Array[Array] = []

@onready var _title: Label = %Title
@onready var _record_label: Label = %RecordLabel
@onready var _table: GridContainer = %Table
@onready var _restart_button: Button = %RestartButton
@onready var _replay_button: Button = %ReplayButton


func _ready() -> void:
	hide()
	_restart_button.pressed.connect(restart_requested.emit)
	_replay_button.pressed.connect(replay_requested.emit)
	(%MenuButton as Button).pressed.connect(menu_requested.emit)
	(%QuitButton as Button).pressed.connect(quit_requested.emit)
	(%QuitButton as Button).visible = QuitDialog.can_quit()


func set_restart_text(text: String) -> void:
	_restart_button.text = text


## `has_replay` : il y a des moments forts à revoir.
func open(has_replay: bool) -> void:
	_replay_button.visible = has_replay
	show()
	_restart_button.grab_focus()


## Résultats d'une course. Peut être rappelé tant que des voitures roulent encore.
func show_results(
		ranked: Array[LapTracker], player: LapTracker, mode: RaceMode
) -> void:
	var place: int = ranked.find(player) + 1
	var headers: PackedStringArray = ["", "Pilote"]
	headers.append_array(mode.result_headers())
	var rows: Array[PackedStringArray] = []
	for tracker: LapTracker in ranked:
		var row: PackedStringArray = [str(rows.size() + 1), tracker.car.driver_name]
		row.append_array(mode.result_values(tracker))
		rows.append(row)
	show_table(mode.result_title(place), headers, rows, place - 1)


## Remplit le tableau. `highlighted` : ligne mise en valeur, -1 pour aucune.
func show_table(
		title: String, headers: PackedStringArray, rows: Array[PackedStringArray],
		highlighted: int = -1
) -> void:
	_title.text = title
	_fill_row(0, headers, HEADER_COLOR)
	for i: int in rows.size():
		_fill_row(i + 1, rows[i], HIGHLIGHT if i == highlighted else Color.WHITE)


## Ligne ajoutée sous le titre : un record battu, par exemple.
func show_note(text: String) -> void:
	_record_label.text = text
	_record_label.show()


## Ajoute une ligne sous celles qui y sont déjà.
func add_note(text: String) -> void:
	if text:
		show_note("%s\n%s" % [_record_label.text, text] if _record_label.visible else text)


func _fill_row(index: int, texts: PackedStringArray, color: Color) -> void:
	while _rows.size() <= index:
		_add_row()
	for column: int in COLUMN_WIDTHS.size():
		var label: Label = _rows[index][column]
		label.text = texts[column]
		label.modulate = color


func _add_row() -> void:
	var row: Array[Label] = []
	for column: int in COLUMN_WIDTHS.size():
		var label: Label = Label.new()
		label.custom_minimum_size.x = COLUMN_WIDTHS[column]
		if column >= 2:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_table.add_child(label)
		row.append(label)
	_rows.append(row)
