class_name DailyScreen
extends CanvasLayer
## Défi du jour : ce qu'il propose, la série en cours et les derniers jours.

signal closed
signal race_requested(config: RaceConfig)

const HISTORY_DAYS: int = 7

var _date: String

@onready var _text: Label = %DailyText
@onready var _streak: Label = %StreakText
@onready var _history: GridContainer = %History
@onready var _play_button: Button = %PlayButton
@onready var _copy_button: Button = %CopyButton


func _ready() -> void:
	hide()
	_play_button.pressed.connect(func() -> void:
		race_requested.emit(DailyChallenge.config_for(_date)))
	_copy_button.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(DailyLog.share_text(_date))
		_copy_button.text = "Copié")
	(%CloseButton as Button).pressed.connect(close)


func open() -> void:
	_date = DailyChallenge.today()
	var config: RaceConfig = DailyChallenge.config_for(_date)
	_text.text = "Circuit n° %d, %s, %s" % [config.track_number,
			config.player_car.display_name, config.sky.display_name.to_lower()]
	_streak.text = "Série : %d   Record : %d" % [DailyLog.streak(_date), DailyLog.best_streak()]
	_copy_button.text = "Copier le résultat"
	_copy_button.disabled = not is_finite(DailyLog.time_of(_date))
	_fill_history()
	show()
	_play_button.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _fill_history() -> void:
	for child: Node in _history.get_children():
		_history.remove_child(child)
		child.queue_free()
	for i: int in HISTORY_DAYS:
		var date: String = DailyLog.shifted(_date, -i)
		_add_label("Aujourd'hui" if i == 0 else DailyLog.short_date(date), date)
		_add_label(DailyLog.result_text(date), date)


func _add_label(text: String, date: String) -> void:
	var label: Label = Label.new()
	label.text = text
	var medal: int = DailyLog.medal_of(date)
	label.modulate = MedalTimes.COLORS[medal] if medal >= 0 else Color(1.0, 1.0, 1.0, 0.7)
	_history.add_child(label)
