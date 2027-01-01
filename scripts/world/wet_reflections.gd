class_name WetReflections
extends Node
## Reflets d'une route mouillée : ceux de l'écran (SSR), et pour ce qui en sort, des sondes
## posées le long du circuit. Le bitume et les flaques deviennent plus lisses avec la pluie.
## Rien n'est calculé par temps sec.

const TITLE: String = "Reflets de route mouillée"
const PLAIN_TITLE: String = "Reflets de route mouillée (SSR en qualité haute)"
## Pluie à partir de laquelle la route reflète.
const WET_START: float = 0.1
## Le rendu des navigateurs n'a ni SSR, ni assez de mémoire pour les sondes.
const FORWARD_PLUS: String = "forward_plus"

static var is_on: bool = true
## Bitume à mouiller, et s'il l'est toujours.
static var _roads: Array[Dictionary] = []

@export_group("SSR")
## Pas de recherche d'un reflet : plus il y en a, plus il peut venir de loin.
@export_range(8, 256, 8) var max_steps: int = 64
@export_range(0.05, 4.0, 0.05) var depth_tolerance: float = 0.5
@export_group("Flaques")
## Matériau que partagent toutes les flaques.
@export var puddle: StandardMaterial3D
## Rugosité au creux des flaques : 0 = miroir.
@export_range(0.0, 0.5, 0.01) var puddle_roughness: float = 0.04

var _environment: Environment
var _wetness: float = 0.0
var _probes: RoadProbes


func setup(environment: Environment) -> void:
	_environment = environment
	_probes = RoadProbes.new()
	add_child(_probes)
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()


func apply_quality() -> void:
	GraphicsDebug.declare(KEY_9, TITLE if Settings.quality == Settings.Quality.HIGH else PLAIN_TITLE, switch)


func switch(is_wanted: bool) -> void:
	is_on = is_wanted
	_environment.ssr_depth_tolerance = depth_tolerance
	_environment.ssr_max_steps = max_steps
	# Une matière transparente n'a pas de reflets SSR.
	puddle.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if is_on else BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle.roughness = puddle_roughness if is_on else 0.05
	_refresh()


## À appeler quand le ciel change.
func show_sky(sky: SkyPreset) -> void:
	_wetness = sky.wetness
	_probes.show_sky(sky)
	_refresh()


## Pose les sondes d'un circuit.
func follow_track(track: Track) -> void:
	_probes.lay(track)
	_refresh()


func _refresh() -> void:
	_roads = _roads.filter(func(road: Dictionary) -> bool: return (road.material as WeakRef).get_ref() != null)
	var is_wet: bool = _wetness > WET_START
	for road: Dictionary in _roads:
		is_wet = is_wet or road.is_glossy
		RoadMaterial.soak(road.material.get_ref() as StandardMaterial3D, road.is_glossy, _wetness if is_on else 0.0, is_on)
	var is_able: bool = is_on and is_wet \
			and RenderingServer.get_current_rendering_method() == FORWARD_PLUS
	# Le SSR coûte une douzaine de millisecondes sur une carte intégrée, quel que soit son réglage.
	_environment.ssr_enabled = is_able and Settings.quality == Settings.Quality.HIGH
	_probes.set_active(is_able and Settings.quality != Settings.Quality.LOW)


## Ce bitume suivra la pluie. `is_glossy` : mouillé par tous les temps.
static func follow(material: StandardMaterial3D, is_glossy: bool) -> void:
	_roads.append({"material": weakref(material), "is_glossy": is_glossy})
