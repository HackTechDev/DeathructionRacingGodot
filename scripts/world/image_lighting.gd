class_name ImageLighting
extends Node
## Éclairage par image : une image HDR du ciel donne la lumière ambiante et les reflets.
## Coupé, il rend le ciel et les réglages d'origine.

const TITLE: String = "Éclairage HDRI"

@export_group("Image du ciel")
## Hauteur de l'image peinte (px) ; sa largeur est le double.
@export_range(64, 512, 64, "suffix:px") var image_height: int = 256
## Part de la lumière du ciel dans les ombres.
@export_range(0.0, 4.0, 0.05) var ambient_energy: float = 1.25

@export_group("Tonemapping")
@export var tonemapper: Environment.ToneMapper = Environment.TONE_MAPPER_ACES
@export_range(0.1, 4.0, 0.05) var exposure: float = 1.35
## Exposition à la nuit noire : ce tonemapping assombrit les ombres.
@export_range(0.1, 4.0, 0.05) var night_exposure: float = 1.9
## Luminosité rendue en blanc pur : plus haute, elle garde du détail près du soleil.
@export_range(1.0, 16.0, 0.1) var white: float = 6.0

var _environment: Environment
## Même ciel sans cet effet : ses réglages, puis son matériau.
var _plain: Environment
var _plain_material: Material
var _panorama: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
var _preset: SkyPreset
var _is_on: bool = false
## Faux si le ciel a son propre matériau, trop changeant pour être peint.
var _has_image: bool = true
var _task: int = -1
var _painted: Image
## Vrai si le ciel a changé depuis la dernière image.
var _is_stale: bool = false


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## `environment` n'appartient qu'à cette partie : il sera modifié.
func setup(environment: Environment) -> void:
	_environment = environment
	_plain = environment.duplicate() as Environment
	_plain_material = environment.sky.sky_material
	# Un navigateur n'a pas de second fil pour peindre ; sans écran, personne ne regarde.
	_has_image = not OS.has_feature("web") and DisplayServer.get_name() != "headless"
	GraphicsDebug.declare(KEY_1, TITLE, switch)


## Ce ciel se dessine seul : seuls le tonemapping et l'exposition le concernent.
func keep_sky(material: Material) -> void:
	_plain_material = material
	_has_image = false
	_refresh_sky()


## À appeler quand le ciel change.
func show_sky(preset: SkyPreset) -> void:
	_preset = preset
	_is_stale = true
	_expose()
	# Regroupe les changements d'une même image : la scène s'ouvre sur un ciel provisoire.
	_refresh_sky.call_deferred()


func switch(is_on: bool) -> void:
	_is_on = is_on
	_environment.tonemap_mode = tonemapper if is_on else _plain.tonemap_mode
	_expose()
	_environment.tonemap_white = white if is_on else _plain.tonemap_white
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if is_on \
			else _plain.ambient_light_source
	_environment.ambient_light_energy = ambient_energy if is_on else _plain.ambient_light_energy
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if is_on \
			else _plain.reflected_light_source
	_refresh_sky()


func _expose() -> void:
	var darkness: float = _preset.darkness() if _preset else 0.0
	_environment.tonemap_exposure = lerpf(exposure, night_exposure, darkness) if _is_on \
			else _plain.tonemap_exposure


func _refresh_sky() -> void:
	if not _is_on or not _has_image or not _preset:
		_environment.sky.sky_material = _plain_material
		return
	if _is_stale and _task < 0:
		_is_stale = false
		if _preset.panorama:
			_panorama.panorama = _preset.panorama
		elif not _panorama.panorama:
			_panorama.panorama = ImageTexture.create_from_image(HdrPanorama.paint(_preset, image_height))
		else:
			# En pleine partie, peindre ici figerait le jeu.
			_task = WorkerThreadPool.add_task(_paint.bind(_preset), false, "Ciel HDR")
			set_process(true)
	_environment.sky.sky_material = _panorama


func _paint(preset: SkyPreset) -> void:
	_painted = HdrPanorama.paint(preset, image_height)


func _process(_delta: float) -> void:
	if not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	set_process(false)
	_panorama.panorama = ImageTexture.create_from_image(_painted)
	_painted = null
	_refresh_sky()
