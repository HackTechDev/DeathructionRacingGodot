class_name CareerScreen
extends CanvasLayer
## Championnat : classement, prochaine manche et garage.

signal closed
signal race_requested(config: RaceConfig)
## La voiture montrée derrière l'écran change.
signal car_changed(specs: CarSpecs)

const HIGHLIGHT: Color = Color(1.0, 0.8, 0.25)
const NEMESIS_COLOR: Color = Color(1.0, 0.45, 0.4)
const ALLY_COLOR: Color = Color(0.5, 0.9, 0.55)

var _cars: Array[CarSpecs] = Catalog.cars()
var _upgrade_buttons: Array[Button] = []

@onready var _round_text: Label = %RoundText
@onready var _standings: GridContainer = %CareerStandings
@onready var _money: Label = %MoneyText
@onready var _car_row: OptionRow = %GarageRow
@onready var _car_text: Label = %GarageText
@onready var _buy_button: Button = %BuyButton
@onready var _repair_button: Button = %RepairButton
@onready var _upgrades: Container = %Upgrades
@onready var _race_button: Button = %RaceButton
@onready var _new_button: Button = %NewCareerButton
@onready var _confirm: ConfirmationDialog = %ConfirmNew


func _ready() -> void:
	hide()
	Career.prepare()
	var names: PackedStringArray = []
	for specs: CarSpecs in _cars:
		names.append(specs.display_name)
	_car_row.options = names
	for upgrade: int in Career.Upgrade.size():
		var button: Button = Button.new()
		button.pressed.connect(func() -> void:
			Career.improve(upgrade as Career.Upgrade)
			_refresh())
		_upgrades.add_child(button)
		_upgrade_buttons.append(button)
	_car_row.option_changed.connect(_on_car_changed)
	_buy_button.pressed.connect(func() -> void:
		Career.buy(_shown_car())
		_refresh())
	_repair_button.pressed.connect(func() -> void:
		Career.repair()
		_refresh())
	_race_button.pressed.connect(func() -> void:
		race_requested.emit(Career.race_config()))
	_new_button.pressed.connect(_confirm.popup_centered)
	_confirm.confirmed.connect(_restart_career)
	(%CareerCloseButton as Button).pressed.connect(close)


func open() -> void:
	_select_current_car()
	_refresh()
	show()
	_race_button.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _shown_car() -> CarSpecs:
	return _cars[_car_row.selected]


func _select_current_car() -> void:
	_car_row.selected = _cars.find_custom(func(specs: CarSpecs) -> bool:
		return RecordBook.id_of(specs) == Career.car_id)


func _restart_career() -> void:
	Career.reset()
	Career.save()
	_select_current_car()
	_refresh()


func _on_car_changed(_index: int) -> void:
	var id: String = RecordBook.id_of(_shown_car())
	if Career.owns(id):
		Career.car_id = id
		Career.save()
	_refresh()


func _refresh() -> void:
	var specs: CarSpecs = _shown_car()
	var is_owned: bool = Career.owns(RecordBook.id_of(specs))
	car_changed.emit(specs)
	_show_round()
	_show_standings()
	_money.text = "Garage : %d €" % Career.money
	_car_text.text = "%s\n%s" % [specs.description,
			"État : %d %%" % roundi(Career.garage[Career.car_id] * 100.0) if is_owned
			else "À vendre : %d €" % specs.price]
	_buy_button.visible = not is_owned
	_buy_button.disabled = Career.money < specs.price
	_buy_button.text = "Acheter"
	var cost: int = Career.repair_cost()
	_repair_button.visible = is_owned
	_repair_button.disabled = cost == 0 or Career.money == 0
	_repair_button.text = "Réparer : %d €" % cost if cost > 0 else "Rien à réparer"
	_race_button.disabled = not is_owned
	for upgrade: int in _upgrade_buttons.size():
		_show_upgrade(upgrade as Career.Upgrade, is_owned)


func _show_upgrade(upgrade: Career.Upgrade, is_owned: bool) -> void:
	var button: Button = _upgrade_buttons[upgrade]
	button.visible = is_owned
	var price: int = Career.upgrade_cost(upgrade)
	button.disabled = price == 0 or Career.money < price
	button.text = "%s %d/%d : %s" % [Career.UPGRADE_NAMES[upgrade], Career.level_of(upgrade),
			Career.MAX_LEVEL, "%d €" % price if price > 0 else "au maximum"]


func _show_round() -> void:
	var stage: CareerRound = Career.current_round()
	var rounds: Array[CareerRound] = Career.calendar()
	_round_text.text = "Saison %d, manche %d/%d\n%s, %s, %s" % [
		Career.season, Career.round_index + 1, rounds.size(),
		stage.place_name(), MainMenu.MODE_NAMES[stage.mode].to_lower(),
		stage.sky_preset().display_name.to_lower()]
	_round_text.text += "\n%s" % Career.current_contract().offer_text()
	if Career.round_index + 1 < rounds.size():
		var next: CareerRound = rounds[Career.round_index + 1]
		_round_text.text += "\nEnsuite : %s, %s" % [
			next.place_name(), MainMenu.MODE_NAMES[next.mode].to_lower()]


func _show_standings() -> void:
	for child: Node in _standings.get_children():
		_standings.remove_child(child)
		child.queue_free()
	var names: PackedStringArray = Career.ranking()
	var cars: Dictionary[String, String] = {}
	for driver: AIProfile in Catalog.drivers():
		cars[driver.display_name] = Career.story.car_of(driver).display_name
	for i: int in names.size():
		var color: Color = HIGHLIGHT if names[i] == Career.PLAYER else Color.WHITE
		_add_label(str(i + 1), color)
		var text: String = names[i]
		if cars.has(names[i]):
			text += " (%s)" % cars[names[i]]
		if names[i] == Career.story.nemesis():
			color = NEMESIS_COLOR
			text += ", ennemi juré"
		elif names[i] == Career.story.ally():
			color = ALLY_COLOR
			text += ", allié"
		_add_label(text, color).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add_label("%d pts" % Career.points.get(names[i], 0), color)


func _add_label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.modulate = color
	_standings.add_child(label)
	return label
