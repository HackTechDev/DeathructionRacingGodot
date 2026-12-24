class_name ArenaHud
extends GameHud
## Affichage d'une partie en arène.

@onready var _dashboard: Dashboard = %Dashboard
@onready var _map: ArenaMap = %ArenaMap
@onready var _wrecks_title: Label = %WrecksTitle
@onready var _wrecks_label: Label = %WrecksLabel
@onready var _time_label: Label = %TimeLabel
@onready var _record_label: Label = %RecordLabel
@onready var _hint: Label = %Hint


func setup(arena: Arena, player: Car, targets: Array[Car]) -> void:
	_dashboard.follow(player)
	_map.setup(arena, player, targets)


func show_hint(text: String) -> void:
	(_hint.get_parent() as Control).visible = not text.is_empty()
	_hint.text = text


func show_ball(ball: Node3D) -> void:
	_map.ball = ball


func show_pickups(pickups: Array[Pickup]) -> void:
	_map.pickups = pickups


func show_record(text: String) -> void:
	_record_label.text = text


func show_progress(elapsed: float, title: String, wrecks: String) -> void:
	_wrecks_title.text = title
	_wrecks_label.text = wrecks
	_time_label.text = TimeFormat.lap(elapsed)


func _process(delta: float) -> void:
	_update_timers(delta)
