class_name LightHaze
extends Node
## Lumière volumétrique : une brume légère rend visibles les faisceaux des phares, des
## lampadaires et du soleil. Chaque lumière y marque plus ou moins, selon son genre.

enum Kind { SUN, HEADLIGHT, LAMP, FLOODLIGHT, NONE }

const TITLE: String = "Lumière volumétrique"
const FORWARD_PLUS: String = "forward_plus"
## Trace de chaque genre de lumière dans la brume : `light_volumetric_fog_energy`.
const ENERGIES: Dictionary[Kind, float] = {
	Kind.SUN: 3.0,
	# Plus forts, ils gêneraient la vue derrière la voiture.
	Kind.HEADLIGHT: 2.0,
	Kind.LAMP: 4.0,
	Kind.FLOODLIGHT: 1.0,
	# Lueurs d'appoint, sans faisceau.
	Kind.NONE: 0.0,
}
## La lune éclaire partout : sa brume ferait ressortir le décor sur le ciel noir.
const MOON_ENERGY: float = 0.1
## Trace d'un soleil haut, qui sinon blanchirait toute l'image, et hauteurs entre lesquelles
## le soleil cesse d'être rasant (°).
const HIGH_SUN_ENERGY: float = 0.5
const LOW_SUN: Vector2 = Vector2(18.0, 35.0)

@export_group("Brume")
## Densité le jour, puis à la nuit noire. Plus forte, elle voilerait le décor.
@export_range(0.0, 0.1, 0.001) var day_density: float = 0.004
@export_range(0.0, 0.1, 0.001) var night_density: float = 0.012
## Distance couverte (m) : plus loin, les faisceaux sont moins nets.
@export_range(16.0, 256.0, 1.0) var length: float = 80.0
## Vers 1, la lumière se voit surtout face à elle.
@export_range(-0.9, 0.9, 0.05) var anisotropy: float = 0.5

var _environment: Environment
var _sun: Light3D


func setup(environment: Environment, sun: Light3D) -> void:
	_environment = environment
	_sun = sun
	_environment.volumetric_fog_length = length
	_environment.volumetric_fog_anisotropy = anisotropy
	# Seules les lampes et le soleil marquent la brume : les ombres gardent leurs couleurs.
	_environment.volumetric_fog_ambient_inject = 0.0
	# Sans quoi le décor pâlirait devant un ciel resté net.
	_environment.volumetric_fog_sky_affect = 1.0
	GraphicsDebug.declare(KEY_0, TITLE, switch)


## À appeler quand le ciel change.
func show_sky(sky: SkyPreset) -> void:
	var darkness: float = sky.darkness()
	_environment.volumetric_fog_density = lerpf(day_density, night_density, darkness)
	var day_energy: float = lerpf(ENERGIES[Kind.SUN], HIGH_SUN_ENERGY,
			smoothstep(LOW_SUN.x, LOW_SUN.y, sky.sun_elevation))
	_sun.light_volumetric_fog_energy = lerpf(day_energy, MOON_ENERGY, darkness)


func switch(is_wanted: bool) -> void:
	_environment.volumetric_fog_enabled = is_wanted \
			and RenderingServer.get_current_rendering_method() == FORWARD_PLUS


static func tune(light: Light3D, kind: Kind) -> void:
	light.light_volumetric_fog_energy = ENERGIES[kind]
