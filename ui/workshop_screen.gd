class_name WorkshopScreen
extends CanvasLayer
## Atelier : décoration et arme de la voiture choisie, visible aussitôt et conservée par modèle.

signal closed
signal livery_changed(livery: CarLivery)

var _specs: CarSpecs
var _car_id: String
var _livery: CarLivery
## Rang dans CarLivery de chaque choix proposé : les récompenses à gagner n'y sont pas.
var _stripes: PackedInt32Array = []
var _tints: PackedInt32Array = []
var _finishes: PackedInt32Array = []

@onready var _title: Label = %Title
@onready var _sliders: Array[HSlider] = [%HueSlider, %SaturationSlider, %ValueSlider]
@onready var _swatch: ColorRect = %Swatch
@onready var _finish_row: OptionRow = %FinishRow
@onready var _stripe_row: OptionRow = %StripeRow
@onready var _stripe_tint_row: OptionRow = %StripeTintRow
@onready var _rim_row: OptionRow = %RimRow
@onready var _window_row: OptionRow = %WindowRow
@onready var _gadget_row: OptionRow = %GadgetRow
@onready var _number_box: SpinBox = %NumberBox
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	_number_box.max_value = CarLivery.MAX_NUMBER
	_window_row.options = CarLivery.WINDOW_NAMES
	# Le moteur de rendu du web n'affiche pas les décalcomanies.
	var has_decals: bool = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	_stripe_row.visible = has_decals
	_stripe_tint_row.visible = has_decals
	(%NumberBox.get_parent() as Control).visible = has_decals
	for slider: HSlider in _sliders:
		slider.value_changed.connect(_on_changed.unbind(1))
	for row: OptionRow in [
			_finish_row, _stripe_row, _stripe_tint_row, _rim_row,
			_window_row] as Array[OptionRow]:
		row.option_changed.connect(_on_changed.unbind(1))
	_number_box.value_changed.connect(_on_changed.unbind(1))
	_close_button.pressed.connect(close)
	(%ResetButton as Button).pressed.connect(func() -> void: _show(_specs.factory_livery()))


func open(specs: CarSpecs) -> void:
	_specs = specs
	_car_id = RecordBook.id_of(specs)
	_title.text = "Atelier : %s" % specs.display_name
	_gadget_row.options = _gadget_names()
	_gadget_row.selected = Settings.load_gadget(_car_id)
	_list_rewards()
	_show(Settings.load_livery(specs))
	show()
	_sliders[0].grab_focus()


func _list_rewards() -> void:
	_stripes = Reward.available(Reward.Kind.STRIPE)
	_tints = Reward.available(Reward.Kind.TINT)
	_finishes = Reward.available(Reward.Kind.FINISH)
	_stripe_row.options = _names(CarLivery.STRIPE_NAMES, _stripes)
	_stripe_tint_row.options = _names(CarLivery.TINT_NAMES, _tints)
	_rim_row.options = _stripe_tint_row.options
	_finish_row.options = _names(CarLivery.FINISH_NAMES, _finishes)
	var left: int = 0
	for item: Achievement in Achievement.all():
		left += int(not item.is_done())
	(%RewardText as Label).text = "Encore %d décorations à gagner avec les succès." % left \
			if left > 0 else "Toutes les décorations sont débloquées."


## L'arme de la maison porte le nom de celle du modèle.
func _gadget_names() -> PackedStringArray:
	var result: PackedStringArray = CarGadget.NAMES.duplicate()
	result[CarGadget.Kind.HOUSE] = "Maison : %s" % HouseWeapon.NAMES[_specs.house_weapon]
	return result


func _names(all: PackedStringArray, kept: PackedInt32Array) -> PackedStringArray:
	var result: PackedStringArray = []
	for index: int in kept:
		result.append(all[index])
	return result


func close() -> void:
	Settings.store_livery(_car_id, _livery)
	Settings.store_gadget(_car_id, _gadget_row.selected as CarGadget.Kind)
	Settings.save()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _show(livery: CarLivery) -> void:
	_livery = livery
	var parts: Array[float] = [livery.color.h, livery.color.s, livery.color.v]
	for i: int in _sliders.size():
		_sliders[i].set_value_no_signal(parts[i])
	_finish_row.selected = maxi(_finishes.find(livery.finish), 0)
	_stripe_row.selected = maxi(_stripes.find(livery.stripe), 0)
	_stripe_tint_row.selected = maxi(_tints.find(livery.stripe_tint), 0)
	_rim_row.selected = maxi(_tints.find(livery.rim_tint), 0)
	_window_row.selected = livery.window
	_number_box.set_value_no_signal(livery.number)
	_refresh()


func _on_changed() -> void:
	_livery.color = Color.from_hsv(_sliders[0].value, _sliders[1].value, _sliders[2].value)
	_livery.finish = _finishes[_finish_row.selected] as CarLivery.Finish
	_livery.stripe = _stripes[_stripe_row.selected] as CarLivery.Stripe
	_livery.stripe_tint = _tints[_stripe_tint_row.selected]
	_livery.rim_tint = _tints[_rim_row.selected]
	_livery.window = _window_row.selected
	_livery.number = roundi(_number_box.value)
	_refresh()


func _refresh() -> void:
	_swatch.color = _livery.color
	_stripe_tint_row.locked_text = "" if _livery.stripe != CarLivery.Stripe.NONE else "Aucune"
	livery_changed.emit(_livery)
