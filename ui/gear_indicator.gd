class_name GearIndicator
extends PanelContainer
## Jauges de l'équipement d'une voiture : turbo, saut, mitrailleuse, bélier et arme. Caché sans équipement.

const READY_COLOR: Color = Color(0.45, 0.85, 1.0)
const WAITING_COLOR: Color = Color(1.0, 1.0, 1.0, 0.45)
const HEAT_COLOR: Color = Color(1.0, 0.6, 0.15)
const OVERHEAT_COLOR: Color = Color(0.95, 0.15, 0.1)

var _car: Car

@onready var _boost_bar: ProgressBar = %BoostBar
@onready var _jump_bar: ProgressBar = %JumpBar
@onready var _gadget_bar: ProgressBar = %GadgetBar
@onready var _gun_bar: ProgressBar = %GunBar
@onready var _ram_bar: ProgressBar = %RamBar


## Rappel des touches de l'équipement, vide si la voiture n'en a pas.
static func help_text(car: Car) -> String:
	var specs: CarSpecs = car.specs
	var lines: PackedStringArray = []
	if specs.bullet_damage > 0.0:
		lines.append(_help_line(&"fire", "tirer"))
	if car.ram.has_ram():
		lines.append("%s / %s : bélier" % [
				" ou ".join(Settings.key_names(&"ram_left")),
				" ou ".join(Settings.key_names(&"ram_right"))])
	if specs.boost_force > 0.0:
		lines.append(_help_line(&"boost", "turbo"))
	if specs.jump_speed > 0.0:
		lines.append(_help_line(&"jump", "sauter"))
	if _shows_gadget(car):
		lines.append(_help_line(&"gadget", car.gadget.title()))
	return "     ".join(lines)


static func _help_line(action: StringName, effect: String) -> String:
	return "%s : %s" % [" ou ".join(Settings.key_names(action)), effect]


## Le bélier de l'atelier a déjà sa jauge et ses touches.
static func _shows_gadget(car: Car) -> bool:
	return car.gadget.has_weapon() and car.gadget.kind != CarGadget.Kind.RAM


func follow(car: Car) -> void:
	_car = car
	(%BoostRow as Control).visible = car.boost.has_boost()
	(%JumpRow as Control).visible = car.boost.has_jump()
	(%GunRow as Control).visible = car.specs.bullet_damage > 0.0
	(%RamRow as Control).visible = car.ram.has_ram()
	(%GadgetRow as Control).visible = _shows_gadget(car)
	visible = car.boost.has_boost() or car.boost.has_jump() \
			or car.specs.bullet_damage > 0.0 or car.ram.has_ram() \
			or car.gadget.has_weapon()


func _process(_delta: float) -> void:
	if not _car or not visible:
		return
	_boost_bar.value = _car.boost.charge
	_boost_bar.modulate = READY_COLOR
	_jump_bar.value = _car.boost.jump_charge
	_jump_bar.modulate = READY_COLOR if _car.boost.jump_charge >= 1.0 else WAITING_COLOR
	_gadget_bar.value = _car.gadget.charge
	_gadget_bar.modulate = READY_COLOR if _car.gadget.charge >= 1.0 else WAITING_COLOR
	_gun_bar.value = _car.gun.heat
	_gun_bar.modulate = OVERHEAT_COLOR if _car.gun.is_overheated else HEAT_COLOR
	_ram_bar.value = _car.ram.charge
	_ram_bar.modulate = READY_COLOR if _car.ram.charge >= 1.0 else WAITING_COLOR
	(%GunRow as Control).modulate.a = 1.0 if _car.gun.is_working() else 0.25
