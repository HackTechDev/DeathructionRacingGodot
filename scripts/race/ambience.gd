class_name Ambience
extends Node
## Ambiance d'une partie : musique, public et speaker, à l'écoute des voitures.

## Choc minimal qui fait réagir (m/s).
const NOTABLE_IMPACT: float = 5.0
const HUGE_IMPACT: float = 14.0
const TEXT_DURATION: float = 5.0
## Le premier virage brouille l'ordre : on attend avant d'annoncer un leader (s).
const LEADER_DELAY: float = 12.0

static var has_speaker: bool = true

var _leader: Car
var _elapsed: float = 0.0
## Ni public ni speaker.
var _is_calm: bool = false
var _is_started: bool = false
var _text_timer: float = 0.0

@onready var _crowd: Crowd = $Crowd
@onready var _commentator: Commentator = $Commentator
@onready var _screen: CanvasLayer = $Screen
@onready var _text: Label = %SpeakerText


func _ready() -> void:
	_screen.hide()
	_commentator.said.connect(_show_text)


## Une musique douce, et personne pour commenter.
func relax(tune: MusicBank.Tune) -> void:
	_is_calm = true
	($Music as MusicPlayer).tune = tune


## Autoradio branché sur la musique de la balade.
func open_radio() -> CarRadio:
	var library: RadioLibrary = RadioLibrary.read(RadioLibrary.folder()) \
			if PlayerFolder.is_available() else RadioLibrary.new()
	var radio: CarRadio = CarRadio.new($Music as MusicPlayer, library)
	add_child(radio)
	return radio


## À appeler quand le décor est en place.
func start() -> void:
	if _is_calm:
		return
	_is_started = true
	var stands: PackedVector3Array = []
	for node: Node in get_tree().get_nodes_in_group(Scenery.GROUP):
		stands.append_array((node as Scenery).stand_places)
	_crowd.fill(stands)
	_crowd.react(0.6)
	_commentator.comment(&"start")


func stop() -> void:
	_is_started = false
	_screen.hide()


func watch(car: Car) -> void:
	car.impacted.connect(_on_impacted.bind(car))
	car.damage.wrecked.connect(_react.bind(&"wreck", 1.0, car))
	car.damage.caught_fire.connect(_react.bind(&"fire", 0.7, car))
	car.wheel_loss.wheel_lost.connect(_react.bind(&"wheel", 0.7, car))


## Voiture en tête d'une course, à chaque tick.
func follow_leader(car: Car) -> void:
	if car == _leader:
		return
	if _leader and _elapsed > LEADER_DELAY:
		_react(&"leader", 0.5, car)
	_leader = car


## Message d'un pilote, à la place du speaker.
func relay(text: String) -> void:
	if _is_started:
		_show_text(text)


func celebrate(car: Car) -> void:
	_react(&"finish", 1.0, car)


func _process(delta: float) -> void:
	if _is_started:
		_elapsed += delta
	_text_timer -= delta
	if _text_timer <= 0.0:
		_screen.hide()


func _on_impacted(velocity_change: Vector3, car: Car) -> void:
	var strength: float = velocity_change.length()
	if strength > NOTABLE_IMPACT:
		_react(&"impact", clampf(strength / HUGE_IMPACT, 0.3, 1.0), car)


func _react(topic: StringName, strength: float, car: Car) -> void:
	if not _is_started:
		return
	_crowd.react(strength)
	_commentator.comment(topic, car.driver_name)


func _show_text(text: String) -> void:
	if has_speaker:
		_text.text = text
		_text_timer = TEXT_DURATION
		_screen.show()
