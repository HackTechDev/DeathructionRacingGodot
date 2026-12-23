class_name RaceConfig
extends Resource
## Réglages d'une course.

@export var track_scene: PackedScene
@export_range(1, 50) var lap_count: int = 3

@export_group("Pilotes")
@export var player_name: String = "Vous"
@export var player_color: Color = Color(0.8, 0.1, 0.1)
## Voiture du joueur. Vide = celle de la scène.
@export var player_car: CarSpecs
## Place du joueur sur la grille, 0 = pole position.
@export_range(0, 19) var player_grid_slot: int = 2
## Une voiture IA par profil.
@export var opponents: Array[AIProfile] = []


func car_count() -> int:
	return opponents.size() + 1
