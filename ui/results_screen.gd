class_name ResultsScreen
extends CanvasLayer
## Écran de fin : classement, temps total et meilleur tour de chaque pilote.

signal restart_requested
signal menu_requested
signal quit_requested

const HIGHLIGHT: Color = Color(1.0, 0.8, 0.25)
const COLUMN_WIDTHS: Array[float] = [36.0, 150.0, 130.0, 130.0]

var _rows: Array[Array] = []

@onready var _title: Label = %Title
@onready var _record_label: Label = %RecordLabel
@onready var _table: GridContainer = %Table
@onready var _restart_button: Button = %RestartButton


func _ready() -> void:
	hide()
	_restart_button.pressed.connect(restart_requested.emit)
	(%MenuButton as Button).pressed.connect(menu_requested.emit)
	(%QuitButton as Button).pressed.connect(quit_requested.emit)
	_add_row(["", "Pilote", "", ""], Color(1.0, 1.0, 1.0, 0.65))


func open() -> void:
	show()
	_restart_button.grab_focus()


## Peut être rappelé tant que des voitures roulent encore.
func show_results(
		ranked: Array[LapTracker], player: LapTracker, mode: RaceMode
) -> void:
	var place: int = ranked.find(player) + 1
	_title.text = mode.result_title(place)
	_fill_last_columns(_rows[0], mode.result_headers())
	while _rows.size() < ranked.size() + 1:
		_add_row(["", "", "", ""], Color.WHITE)
	for i: int in ranked.size():
		var tracker: LapTracker = ranked[i]
		var row: Array = _rows[i + 1]
		(row[0] as Label).text = str(i + 1)
		(row[1] as Label).text = tracker.car.driver_name
		_fill_last_columns(row, mode.result_values(tracker))
		for label: Label in row:
			label.modulate = HIGHLIGHT if tracker == player else Color.WHITE


## Rappelle le dernier record battu pendant la course.
func show_new_record(lap_time: float) -> void:
	_record_label.text = "Nouveau record du tour : %s" % TimeFormat.lap(lap_time)
	_record_label.show()


func _fill_last_columns(row: Array, texts: PackedStringArray) -> void:
	(row[2] as Label).text = texts[0]
	(row[3] as Label).text = texts[1]


func _add_row(texts: Array[String], color: Color) -> void:
	var row: Array[Label] = []
	for column: int in texts.size():
		var label: Label = Label.new()
		label.text = texts[column]
		label.modulate = color
		label.custom_minimum_size.x = COLUMN_WIDTHS[column]
		if column >= 2:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_table.add_child(label)
		row.append(label)
	_rows.append(row)
