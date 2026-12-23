class_name StandingsPanel
extends GridContainer
## Classement en direct : place, pilote, écart avec le premier.

const HIGHLIGHT: Color = Color(1.0, 0.8, 0.25)

var _rows: Array[Array] = []


func show_standings(
		ranked: Array[LapTracker], followed: LapTracker, mode: RaceMode
) -> void:
	while _rows.size() < ranked.size():
		_add_row()
	for i: int in ranked.size():
		var tracker: LapTracker = ranked[i]
		var row: Array = _rows[i]
		(row[1] as Label).text = tracker.car.driver_name
		(row[2] as Label).text = mode.live_text(tracker, ranked[0])
		for label: Label in row:
			label.modulate = HIGHLIGHT if tracker == followed else Color.WHITE
			label.modulate.a = 0.45 if tracker.is_out else 1.0


func _add_row() -> void:
	var row: Array[Label] = []
	for column: int in 3:
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 17)
		add_child(label)
		row.append(label)
	_rows.append(row)
	row[0].text = str(_rows.size())
	row[1].custom_minimum_size.x = 80.0
	row[2].custom_minimum_size.x = 62.0
	row[2].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
