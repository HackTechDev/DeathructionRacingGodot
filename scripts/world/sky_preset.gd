class_name SkyPreset
extends Resource
## Ciel et lumière d'un moment de la journée.

@export var display_name: String = "Midi"
## Place dans le menu, dans l'ordre croissant.
@export var order: int = 0

@export_group("Soleil")
@export_range(2.0, 90.0, 1.0, "suffix:°") var sun_elevation: float = 35.0
@export_range(-180.0, 180.0, 1.0, "suffix:°") var sun_azimuth: float = -37.0
@export var sun_color: Color = Color.WHITE
@export_range(0.0, 4.0, 0.05) var sun_energy: float = 1.0

@export_group("Ciel")
@export var sky_top_color: Color = Color(0.385, 0.454, 0.55)
@export var sky_horizon_color: Color = Color(0.646, 0.656, 0.67)
@export var ground_horizon_color: Color = Color(0.65, 0.68, 0.72)
@export var ground_bottom_color: Color = Color(0.3, 0.32, 0.35)
## Luminosité du ciel, qui éclaire aussi les ombres.
@export_range(0.0, 4.0, 0.05) var sky_energy: float = 1.0
## Nuages de l'image HDR, de 0 (aucun) à 1 (couvert).
@export_range(0.0, 1.0, 0.05) var cloud_cover: float = 0.4
## Photo HDRI à 360° (.hdr ou .exr), à la place de l'image peinte. Facultative.
@export var panorama: Texture2D

@export_group("Intempéries")
## 0 = sol sec, 1 = pluie battante.
@export_range(0.0, 1.0, 0.05) var wetness: float = 0.0
## Phares, lampadaires et projecteurs allumés.
@export var is_night: bool = false
## Ciel d'une fin de journée : les lampes s'allument peu à peu, au rythme des étoiles.
@export var has_dusk: bool = false
## Étoiles visibles, de 0 à 1 : seulement dans le ciel d'une balade.
@export_range(0.0, 1.0, 0.05) var stars: float = 0.0
## Luminosité de la fumée et de la poussière.
@export_range(0.05, 1.0, 0.05) var smoke_light: float = 1.0

@export_group("Brume")
## 0 = air limpide.
@export_range(0.0, 0.05, 0.0005) var fog_density: float = 0.0
@export var fog_color: Color = Color(0.75, 0.78, 0.8)


## Ciel intermédiaire : 0 = celui-ci, 1 = l'autre.
func mixed(other: SkyPreset, ratio: float) -> SkyPreset:
	var result: SkyPreset = duplicate()
	for property: StringName in [
			&"sun_elevation", &"sun_azimuth", &"sun_color", &"sun_energy", &"sky_top_color",
			&"sky_horizon_color", &"ground_horizon_color", &"ground_bottom_color", &"sky_energy",
			&"cloud_cover", &"wetness", &"stars", &"smoke_light", &"fog_density", &"fog_color"] as Array[StringName]:
		result.set(property, lerp(get(property), other.get(property), ratio))
	# Deux photos ne se mélangent pas : entre deux ciels, l'image est peinte.
	if ratio > 0.0:
		result.panorama = null
	return result


## Part des lampes et des fenêtres allumées, de 0 à 1.
func darkness() -> float:
	return stars if has_dusk else float(is_night)
