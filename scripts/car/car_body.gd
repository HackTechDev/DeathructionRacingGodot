class_name CarBody
extends Node3D
## Carrosserie d'un modèle. Posée au sol et centrée entre les essieux, avant vers +Z.
##
## Pour en créer une : hériter de `berline.tscn`, puis déplacer, masquer ou ajouter des
## pièces. Les pièces d'origine gardent leur nom, dont dépendent les dégâts.

## Hauteur ajoutée sous la carrosserie et ses collisions (m).
@export_range(0.0, 0.5, 0.01, "suffix:m") var lift: float = 0.0

## Moteur : départ de la fumée et du feu.
@export var engine_position: Vector3 = Vector3(0.0, 0.85, 1.5)

@export_group("Numéro")
## Centre et diamètre du numéro peint sur le flanc gauche ; le droit est symétrique.
@export var number_center: Vector3 = Vector3(0.75, 0.6, 0.5)
@export_range(0.2, 1.2, 0.01, "suffix:m") var number_size: float = 0.46

@export_group("Finitions")
## Galbe de toute la carrosserie. Null = tôles droites.
@export var shape: BodyShape
## Ailes galbées autour des roues, à la place des arches anguleuses.
@export var has_round_arches: bool = true
## Tôles rivetées, et rang de la face qui l'est (voir CarTrim).
@export var riveted_parts: Dictionary[String, int] = {}

@export_group("Équipement")
## Sortie des flammes du turbo.
@export var exhaust_position: Vector3 = Vector3(0.0, 0.5, -2.2)
## Canons tournants de la mitrailleuse, et point de départ des balles.
@export var gun_barrels: NodePath
@export var gun_muzzle: Vector3 = Vector3(0.0, 0.7, 2.2)

@export_group("Points de vue")
## Yeux du conducteur, vue du capot, et regard vers l'arrière.
@export var cockpit_eye: Vector3 = Vector3(0.3, 1.06, -0.15)
@export var hood_eye: Vector3 = Vector3(0.0, 1.16, 0.95)
@export var rear_eye: Vector3 = Vector3(0.0, 1.0, -2.25)
## Recul et hauteur de la vue de poursuite, pour voir la route derrière un grand modèle.
@export_range(1.0, 2.0, 0.05) var chase_scale: float = 1.0
## Pièces à effacer depuis l'habitacle, en plus du vitrage.
@export var see_through_parts: PackedStringArray = []

@export_group("Collision")
## Du milieu de la voiture au bout de ses pare-chocs, avant (x) et arrière (y) : ce qui
## dépasse traverse les murs (m).
@export var reach: Vector2 = Vector2(2.25, 2.25)
@export var cabin_size: Vector3 = Vector3(1.3, 0.45, 1.7)
@export var cabin_center: Vector3 = Vector3(0.0, 1.02, -0.25)

@export_group("Pièces ajoutées")
## Chemin de la pièce, et dégâts à l'avant qui l'arrachent. Une pièce d'origine peut y
## figurer aussi, pour changer sa résistance.
@export var front_parts: Dictionary[String, float] = {}
@export var rear_parts: Dictionary[String, float] = {}
## Ces pièces souffrent des chocs de leur côté.
@export var left_parts: Dictionary[String, float] = {}
@export var right_parts: Dictionary[String, float] = {}


## Pièces ajoutées, dans l'ordre de CarDamage.Zone.
func extra_parts() -> Array[Dictionary]:
	return [front_parts, rear_parts, left_parts, right_parts]
