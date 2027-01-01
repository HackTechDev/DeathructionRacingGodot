class_name GraphicsDebug
extends CanvasLayer
## Images par seconde et état de chaque effet graphique, affichés ou masqués avec F4.
## Les touches 1 à 9 puis 0, pavé numérique compris, activent ou coupent les effets,
## ou font défiler leurs réglages.

## Un effet par touche, dans l'ordre du clavier.
const KEYS: Array[Key] = [
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0,
]
## Les mêmes chiffres, sur le pavé numérique.
const PAD_KEYS: Array[Key] = [
	KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9, KEY_KP_0,
]
const FORWARD_PLUS: String = "forward_plus"

## Nom des effets déclarés, selon leur rang dans `KEYS`.
static var _titles: Dictionary[int, String] = {}
## Méthodes `func(is_on: bool)` qui activent ou coupent chaque effet.
static var _switches: Dictionary[int, Callable] = {}
## Réglages que la touche fait défiler, pour les effets qui en ont plusieurs.
static var _choices: Dictionary[int, PackedStringArray] = {}
## 0 = coupé, 1 = actif ou premier réglage, et ainsi de suite. Gardé d'une partie à l'autre,
## pour comparer la même scène relancée.
static var _states: Dictionary[int, int] = {}
## Qualité dont les états viennent, -1 au lancement.
static var _quality: int = -1

## Temps entre deux mises à jour du texte (s) : plus vite, il serait illisible.
@export_range(0.05, 2.0, 0.05) var refresh_delay: float = 0.25

var _wait: float = 0.0

@onready var _label: Label = $Panel/Margin/Label


## À appeler par un effet quand il entre en scène : il reçoit aussitôt son état.
## `key` : touche de l'effet, parmi `KEYS`.
static func declare(key: Key, title: String, switch: Callable) -> void:
	var slot: int = KEYS.find(key)
	if slot < 0:
		push_error("Touche d'effet inconnue : %s" % OS.get_keycode_string(key))
		return
	_choices.erase(slot)
	_register(slot, title, switch)


## Même chose pour un effet à plusieurs réglages, coupé après le dernier.
## `choose` : Callable(rank: int), avec le rang dans `names` ou -1 si l'effet est coupé.
static func declare_choices(key: Key, title: String, names: PackedStringArray, choose: Callable) -> void:
	var slot: int = KEYS.find(key)
	_choices[slot] = names
	_register(slot, title, choose)


static func _register(slot: int, title: String, switch: Callable) -> void:
	_titles[slot] = title
	_switches[slot] = switch
	_states[slot] = _states.get(slot, QualityLevels.state_of(slot))
	_apply(slot)


## Donne à chaque effet l'état prévu par la qualité choisie. Sans effet si elle n'a pas
## changé : les touches gardent alors leurs réglages d'une partie à l'autre.
static func follow_quality() -> void:
	if _quality == Settings.quality:
		return
	_quality = Settings.quality
	_states.clear()
	for slot: int in _switches:
		_states[slot] = QualityLevels.state_of(slot)
		if _is_present(slot):
			_apply(slot)


static func _apply(slot: int) -> void:
	if _choices.has(slot):
		_switches[slot].call(_states[slot] - 1)
	else:
		_switches[slot].call(_states[slot] > 0)


## Sans effet si la touche n'a pas d'effet dans cette scène.
static func toggle(key: Key) -> void:
	var slot: int = KEYS.find(key)
	if not _is_present(slot):
		return
	var count: int = _choices[slot].size() + 1 if _choices.has(slot) else 2
	_states[slot] = (_states[slot] + 1) % count
	_apply(slot)


## Faux aussi pour un effet dont le nœud a disparu avec sa scène.
static func _is_present(slot: int) -> bool:
	return _switches.has(slot) and _switches[slot].is_valid()


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _exit_tree() -> void:
	_measure(false)
	# Gardées jusqu'à la fermeture du jeu, elles survivraient à leurs scripts et le feraient planter.
	_switches.clear()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_graphics_debug"):
		visible = not visible
		return
	var key: InputEventKey = event as InputEventKey
	var slot: int = maxi(KEYS.find(key.physical_keycode), PAD_KEYS.find(key.physical_keycode))
	if slot < 0 or not key.pressed or key.echo or not (visible or _opens_with(key)):
		return
	# Le panneau s'ouvre au besoin : sans lui, rien ne dirait ce que la touche a changé.
	show()
	toggle(KEYS[slot])
	_refresh()
	get_viewport().set_input_as_handled()


## Panneau fermé, un chiffre ne l'ouvre que pendant le développement, et si le joueur ne
## l'a pas choisi pour une commande dans les options.
func _opens_with(key: InputEventKey) -> bool:
	return OS.is_debug_build() and not InputMap.get_actions().any(
			func(action: StringName) -> bool: return InputMap.event_is_action(key, action))


func _process(delta: float) -> void:
	# Le ralenti du jeu ne doit pas ralentir l'affichage.
	_wait -= delta / maxf(Engine.time_scale, 0.01)
	if _wait <= 0.0:
		_refresh()


func _on_visibility_changed() -> void:
	set_process(visible)
	_measure(visible)
	if visible:
		_refresh()


## La mesure a un petit coût : elle ne tourne que panneau ouvert.
func _measure(is_on: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), is_on)


func _refresh() -> void:
	_wait = refresh_delay
	_label.text = _build_text()


func _build_text() -> String:
	var screen: RID = get_viewport().get_viewport_rid()
	var method: String = RenderingServer.get_current_rendering_method()
	var lines: PackedStringArray = [
		"%d FPS%s" % [Engine.get_frames_per_second(), _sync_text()],
		"Carte graphique  %5.1f ms" % RenderingServer.viewport_get_measured_render_time_gpu(screen),
		"Processeur       %5.1f ms" % RenderingServer.viewport_get_measured_render_time_cpu(screen),
		"Rendu  %s" % ("Forward+" if method == FORWARD_PLUS
				else "%s : effets limités" % method),
		"",
	]
	for slot: int in KEYS.size():
		lines.append("%s  %s" % [OS.get_keycode_string(KEYS[slot]), _slot_text(slot)])
	return "\n".join(lines)


func _slot_text(slot: int) -> String:
	if not _titles.has(slot):
		return "—"
	if not _is_present(slot):
		return "%s  absent ici" % _titles[slot]
	var state: int = _states[slot]
	if state > 0 and _choices.has(slot):
		return "%s  %s" % [_titles[slot], _choices[slot][state - 1]]
	return "%s  %s" % [_titles[slot], "oui" if state > 0 else "non"]


## La synchronisation verticale plafonne les images : mieux vaut alors lire les durées.
func _sync_text() -> String:
	return "" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED \
			else "  (synchro verticale)"
