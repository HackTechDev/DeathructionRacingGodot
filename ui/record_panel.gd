class_name RecordPanel
extends PanelContainer
## Record du circuit avec cette voiture, et écart du joueur au même endroit.

const AHEAD_COLOR: Color = Color(0.4, 0.95, 0.5)
const BEHIND_COLOR: Color = Color(1.0, 0.45, 0.4)

@onready var _time_label: Label = %RecordLabel
@onready var _delta_label: Label = %RecordDelta


## `delta` : retard en secondes, NAN sans record.
func show_record(record: LapRecording, delta: float) -> void:
	visible = record != null
	if not record:
		return
	_time_label.text = "Record  %s" % TimeFormat.lap(record.lap_time)
	_delta_label.text = "%+.2f" % delta
	_delta_label.modulate = AHEAD_COLOR if delta <= 0.0 else BEHIND_COLOR
