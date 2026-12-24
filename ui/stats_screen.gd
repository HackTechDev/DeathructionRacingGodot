class_name StatsScreen
extends CanvasLayer
## Statistiques cumulées et succès du joueur.

signal closed

const DONE_COLOR: Color = Color(1.0, 0.8, 0.25)
const TODO_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)

@onready var _stats: GridContainer = %Stats
@onready var _achievements: GridContainer = %Achievements
@onready var _title: Label = %AchievementsTitle
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	_close_button.pressed.connect(close)


func open() -> void:
	_fill_stats()
	_fill_achievements()
	show()
	_close_button.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _fill_stats() -> void:
	_clear(_stats)
	for stat: StringName in PlayerStats.NAMES:
		_add_label(_stats, PlayerStats.NAMES[stat], TODO_COLOR)
		var value: Label = _add_label(_stats, PlayerStats.text(stat), Color.WHITE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _fill_achievements() -> void:
	_clear(_achievements)
	var items: Array[Achievement] = Achievement.all()
	var done: int = 0
	for item: Achievement in items:
		var color: Color = DONE_COLOR if item.is_done() else TODO_COLOR
		done += int(item.is_done())
		var name_label: Label = _add_label(_achievements, "%s → %s\n%s" % [
				item.title, item.reward.text(), item.description], color)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var state: String = "Réussi" if item.is_done() else "%d %%" % floori(item.progress() * 100.0)
		_add_label(_achievements, state, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title.text = "Succès : %d / %d" % [done, items.size()]


func _clear(list: Container) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()


func _add_label(list: Container, text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.modulate = color
	label.add_theme_font_size_override(&"font_size", 15)
	list.add_child(label)
	return label
