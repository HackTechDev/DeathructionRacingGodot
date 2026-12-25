class_name GameResolution
extends RefCounted
## Résolution choisie dans les options. En fenêtre, c'est la taille de celle-ci. En plein écran,
## c'est la finesse de l'image 3D : l'écran garde sa définition, et les textes restent nets.

const SIZES: Array[Vector2i] = [
	Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440), Vector2i(3840, 2160)]
## Hauteur enregistrée quand le jeu choisit : 1280 × 720 en fenêtre, celle de l'écran sinon.
const AUTOMATIC: int = 0
const DEFAULT_SIZE: Vector2i = Vector2i(1280, 720)

## Hauteur choisie (pixels), ou AUTOMATIC.
static var height: int = AUTOMATIC
## Dernière hauteur donnée à la fenêtre : elle n'est pas redonnée à chaque écran, pour laisser
## au joueur la taille qu'il lui a donnée à la souris.
static var _applied: int = AUTOMATIC


## Hauteurs proposées sur cet écran, AUTOMATIC en tête.
static func heights(screen: Vector2i) -> PackedInt32Array:
	var result: PackedInt32Array = [AUTOMATIC]
	for size: Vector2i in SIZES:
		if size.x <= screen.x and size.y <= screen.y:
			result.append(size.y)
	return result


static func name_of(choice: int) -> String:
	if choice == AUTOMATIC:
		return "Automatique"
	var size: Vector2i = size_of(choice)
	return "%d × %d" % [size.x, size.y]


static func size_of(choice: int) -> Vector2i:
	for size: Vector2i in SIZES:
		if size.y == choice:
			return size
	return DEFAULT_SIZE


## Le fichier peut avoir été modifié à la main.
static func restore(saved: int) -> void:
	height = saved if SIZES.any(func(size: Vector2i) -> bool: return size.y == saved) else AUTOMATIC


## Part de la définition de l'écran à dessiner en 3D.
static func render_scale(screen: Vector2i, is_fullscreen: bool) -> float:
	if not is_fullscreen or height == AUTOMATIC or screen.y <= 0:
		return 1.0
	return clampf(float(height) / screen.y, 0.25, 1.0)


## Taille de la fenêtre, barre de titre et bords compris dans la place disponible.
static func window_size(usable: Vector2i, borders: Vector2i) -> Vector2i:
	return size_of(height).min(usable - borders).max(Vector2i(320, 180))


## `was_fullscreen` : le jeu vient de quitter le plein écran.
static func apply_to_window(was_fullscreen: bool) -> void:
	if OS.has_feature("web") or (height == _applied and not was_fullscreen):
		return
	_applied = height
	# Une fenêtre agrandie ignorerait sa nouvelle taille.
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var borders: Vector2i = Vector2i.ZERO
	if not was_fullscreen:
		borders = DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var size: Vector2i = window_size(usable.size, borders)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(usable.position + (usable.size - size - borders) / 2
			+ Vector2i(borders.x / 2, borders.y))
