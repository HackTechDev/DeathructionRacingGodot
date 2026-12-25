class_name RaceConfig
extends Resource
## Réglages d'une course.

enum Mode { CLASSIC, DEATHRUCTION, ELIMINATION, ARENA, PREY, WAVES, DEMOLITION, STUNTS, TAG, TEAMS, CONTRACT, BOSS, BALL, TIME_TRIAL, SCHOOL, PURSUIT, CONVOY, SPECIAL, HILL, AMBUSH, CLIMB, RIDE }

## Combats où un joueur en Tumbler en trouve une en face.
const RIVAL_TUMBLER_MODES: Array[Mode] = [
	Mode.DEATHRUCTION, Mode.PREY, Mode.WAVES, Mode.DEMOLITION, Mode.TEAMS,
]
## Modes sur circuit, ajoutés après les premiers modes d'arène.
const LATE_TRACK_MODES: Array[Mode] = [Mode.TIME_TRIAL, Mode.PURSUIT, Mode.CONVOY, Mode.SPECIAL,
	Mode.AMBUSH, Mode.CLIMB, Mode.RIDE]
## Rythme d'une course, pour en estimer la durée (m/s).
const USUAL_SPEED: float = 32.0

@export var mode: Mode = Mode.CLASSIC
@export var track_scene: PackedScene
## Circuit tiré au hasard d'après ce numéro, à la place de `track_scene`. 0 = non.
@export_range(0, 999999) var track_number: int = 0
## Circuit dessiné par le joueur, à la place de `track_scene`.
var circuit: CircuitDesign
## Écran affiché en quittant la course. Vide = le menu.
var return_scene: String = ""
## Arène des modes sans circuit. Vide = celle de la scène.
@export var arena_scene: PackedScene
## Arène dessinée par le joueur, à la place de `arena_scene`.
var arena_design: ArenaDesign
@export_range(1, 50) var lap_count: int = 3

## Multiplie les dégâts subis par toutes les voitures. 0 = aucun dégât.
## Le mode Deathruction impose sa propre valeur.
@export_range(0.0, 3.0, 0.1) var damage_intensity: float = 1.0

## Bonus à ramasser, en arène.
@export var has_pickups: bool = false

## Multiplie l'usure des pneus. 0 = pneus inusables. Sans effet en arène.
@export_range(0.0, 5.0, 0.1) var tire_wear: float = 1.0

## Moment de la journée. Vide = celui de la scène.
@export var sky: SkyPreset

## La pluie arrive en cours de partie, sur un ciel sec.
@export var has_changing_weather: bool = false

## Les débris restent en piste, et les gros chocs y laissent de l'huile.
@export var has_lasting_debris: bool = false

## Date du défi du jour, vide pour une autre course.
var daily_date: String = ""
## Annoncé au départ : défi, manche de championnat… Vide = rien.
var title: String = ""
## Manche du championnat : l'état de la voiture et le résultat comptent.
var is_career: bool = false
## Pilotes du championnat qui visent le joueur, ou l'épargnent. Vide = personne.
var nemesis: String = ""
var ally: String = ""
## Rallye dont cette course est une spéciale, sinon vide.
var rally: RallyEvent
## Solidité de la voiture du joueur au départ.
var player_health: float = 1.0

@export_group("Pilotes")
@export var player_name: String = "Vous"
@export var player_color: Color = Color(0.8, 0.1, 0.1)
## Voiture du joueur. Vide = celle de la scène.
@export var player_car: CarSpecs
## Décoration choisie à l'atelier, qui remplace `player_color`.
var player_livery: CarLivery
## Arme choisie à l'atelier. Les adversaires sont armés si le joueur l'est.
var player_gadget: CarGadget.Kind = CarGadget.Kind.NONE
## Place du joueur sur la grille, 0 = pole position.
@export_range(0, 19) var player_grid_slot: int = 2
## Niveau choisi dans le menu. Sert à ranger les records en arène.
@export var difficulty: int = 1
## Une voiture IA par profil.
@export var opponents: Array[AIProfile] = []


## Voiture d'un adversaire. Face à un joueur en Tumbler, le dernier en prend une aussi,
## si le mode est un combat.
func opponent_car(profile: AIProfile) -> CarSpecs:
	if mode in RIVAL_TUMBLER_MODES and profile == opponents.back() \
			and player_car and player_car.ram_impulse > 0.0:
		return player_car.model if player_car.model else player_car
	return profile.car


## Vrai pour les modes sans circuit.
func is_arena() -> bool:
	return is_arena_mode(mode)


static func is_arena_mode(value: int) -> bool:
	return value >= Mode.ARENA and value not in LATE_TRACK_MODES


func create_mode() -> RaceMode:
	match mode:
		Mode.DEATHRUCTION:
			return DeathructionMode.new()
		Mode.ELIMINATION:
			return EliminationMode.new()
		Mode.TIME_TRIAL:
			return TimeTrialMode.new()
		Mode.PURSUIT:
			return PursuitMode.new()
		Mode.CONVOY:
			return ConvoyMode.new()
		Mode.AMBUSH:
			return AmbushMode.new()
		Mode.CLIMB:
			return ClimbMode.new()
		Mode.RIDE:
			return RideMode.new()
		Mode.SPECIAL:
			if not rally:
				rally = RallyEvent.new(lap_count)
			return SpecialMode.new(rally)
	return RaceMode.new()


func create_track() -> Track:
	if circuit:
		return circuit.build()
	if track_number > 0:
		return TrackGenerator.generate(track_number)
	return track_scene.instantiate()


## Nom sous lequel les records du circuit sont rangés.
func track_id() -> String:
	if circuit:
		return circuit.id()
	var id: String = random_track_id(track_number) if track_number > 0 \
			else RecordBook.id_of(track_scene)
	# Une voiture améliorée ne bat pas les records ordinaires.
	return id + "_championnat" if is_career else id


static func random_track_id(number: int) -> String:
	return "aleatoire-%d" % number


## Numéro du circuit aléatoire qui porte ce nom, ou 0.
static func number_of(id: String) -> int:
	var number: int = id.trim_prefix("aleatoire-").to_int() if id.begins_with("aleatoire-") else 0
	return number if number > 0 and number <= TrackGenerator.MAX_NUMBER else 0


func create_arena_rules() -> ArenaRules:
	match mode:
		Mode.PREY:
			return PreyRules.new()
		Mode.WAVES:
			return WaveRules.new()
		Mode.DEMOLITION:
			return DemolitionRules.new()
		Mode.STUNTS:
			return StuntRules.new()
		Mode.TAG:
			return TagRules.new()
		Mode.TEAMS:
			return TeamRules.new()
		Mode.CONTRACT:
			return ContractRules.new()
		Mode.BOSS:
			return BossRules.new()
		Mode.BALL:
			return BallRules.new()
		Mode.SCHOOL:
			return SchoolRules.new()
		Mode.HILL:
			return HillRules.new()
	return HuntRules.new()


func livery_of_player() -> CarLivery:
	if player_livery:
		return player_livery
	var livery: CarLivery = CarLivery.new()
	livery.color = player_color
	return livery


## Arme de l'adversaire n° `index` : chacun la sienne, à tour de rôle.
func opponent_gadget(index: int) -> CarGadget.Kind:
	if player_gadget == CarGadget.Kind.NONE:
		return CarGadget.Kind.NONE
	return (1 + index % (CarGadget.Kind.size() - 1)) as CarGadget.Kind


func car_count() -> int:
	return opponents.size() + 1
