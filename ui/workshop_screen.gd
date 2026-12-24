class_name WorkshopScreen
extends CanvasLayer
## Atelier : décoration et arme de la voiture choisie, visible aussitôt et conservée par modèle.

signal closed
signal livery_changed(livery: CarLivery)

var _car_id: String
var _livery: CarLivery

@onready var _title: Label = %Title
@onready var _sliders: Array[HSlider] = [%HueSlider, %SaturationSlider, %ValueSlider]
@onready var _swatch: ColorRect = %Swatch
@onready var _stripe_row: OptionRow = %StripeRow
@onready var _stripe_tint_row: OptionRow = %StripeTintRow
@onready var _rim_row: OptionRow = %RimRow
@onready var _gadget_row: OptionRow = %GadgetRow
@onready var _number_box: SpinBox = %NumberBox
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	hide()
	_stripe_row.options = CarLivery.STRIPE_NAMES
	_stripe_tint_row.options = CarLivery.TINT_NAMES
	_rim_row.options = CarLivery.TINT_NAMES
	_gadget_row.options = CarGadget.NAMES
	_number_box.max_value = CarLivery.MAX_NUMBER
	# Le moteur de rendu du web n'affiche pas les décalcomanies.
	var has_decals: bool = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	_stripe_row.visible = has_decals
	_stripe_tint_row.visible = has_decals
	(%NumberBox.get_parent() as Control).visible = has_decals
	for slider: HSlider in _sliders:
		slider.value_changed.connect(_on_changed.unbind(1))
	for row: OptionRow in [_stripe_row, _stripe_tint_row, _rim_row] as Array[OptionRow]:
		row.option_changed.connect(_on_changed.unbind(1))
	_number_box.value_changed.connect(_on_changed.unbind(1))
	_close_button.pressed.connect(close)
	(%ResetButton as Button).pressed.connect(func() -> void: _show(CarLivery.new()))


func open(specs: CarSpecs) -> void:
	_car_id = RecordBook.id_of(specs)
	_title.text = "Atelier : %s" % specs.display_name
	_gadget_row.selected = Settings.load_gadget(_car_id)
	_show(Settings.load_livery(_car_id))
	show()
	_sliders[0].grab_focus()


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
	_stripe_row.selected = livery.stripe
	_stripe_tint_row.selected = livery.stripe_tint
	_rim_row.selected = livery.rim_tint
	_number_box.set_value_no_signal(livery.number)
	_refresh()


func _on_changed() -> void:
	_livery.color = Color.from_hsv(_sliders[0].value, _sliders[1].value, _sliders[2].value)
	_livery.stripe = _stripe_row.selected as CarLivery.Stripe
	_livery.stripe_tint = _stripe_tint_row.selected
	_livery.rim_tint = _rim_row.selected
	_livery.number = roundi(_number_box.value)
	_refresh()


func _refresh() -> void:
	_swatch.color = _livery.color
	_stripe_tint_row.locked_text = "" if _livery.stripe != CarLivery.Stripe.NONE else "Aucune"
	livery_changed.emit(_livery)
