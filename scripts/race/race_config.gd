class_name RaceConfig
extends Resource
## Réglages d'une course.

enum Mode { CLASSIC, DEATHRUCTION, ELIMINATION, ARENA, PREY, WAVES, DEMOLITION }

@export var mode: Mode = Mode.CLASSIC
@export var track_scene: PackedScene
## Arène des modes sans circuit. Vide = celle de la scène.
@export var arena_scene: PackedScene
@export_range(1, 50) var lap_count: int = 3

## Multiplie les dégâts subis par toutes les voitures. 0 = aucun dégât.
## Le mode Deathruction impose sa propre valeur.
@export_range(0.0, 3.0, 0.1) var damage_intensity: float = 1.0

## Multiplie l'usure des pneus. 0 = pneus inusables. Sans effet en arène.
@export_range(0.0, 5.0, 0.1) var tire_wear: float = 1.0

## Moment de la journée. Vide = celui de la scène.
@export var sky: SkyPreset

@export_group("Pilotes")
@export var player_name: String = "Vous"
@export var player_color: Color = Color(0.8, 0.1, 0.1)
## Voiture du joueur. Vide = celle de la scène.
@export var player_car: CarSpecs
## Décoration choisie à l'atelier, qui remplace `player_color`.
var player_livery: CarLivery
## Place du joueur sur la grille, 0 = pole position.
@export_range(0, 19) var player_grid_slot: int = 2
## Niveau choisi dans le menu. Sert à ranger les records en arène.
@export var difficulty: int = 1
## Une voiture IA par profil.
@export var opponents: Array[AIProfile] = []


func create_mode() -> RaceMode:
	match mode:
		Mode.DEATHRUCTION:
			return DeathructionMode.new()
		Mode.ELIMINATION:
			return EliminationMode.new()
	return RaceMode.new()


func create_arena_rules() -> ArenaRules:
	match mode:
		Mode.PREY:
			return PreyRules.new()
		Mode.WAVES:
			return WaveRules.new()
		Mode.DEMOLITION:
			return DemolitionRules.new()
	return HuntRules.new()


func livery_of_player() -> CarLivery:
	if player_livery:
		return player_livery
	var livery: CarLivery = CarLivery.new()
	livery.color = player_color
	return livery


func car_count() -> int:
	return opponents.size() + 1
