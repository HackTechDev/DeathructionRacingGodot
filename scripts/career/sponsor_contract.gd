class_name SponsorContract
extends RefCounted
## Contrat d'une manche du championnat : un objectif facultatif contre une prime. Le manquer
## ne coûte rien.

enum Goal { WRECK_DRIVER, BEAT_DRIVER, NO_PENALTY, KEEP_HEALTH, WRECKS, SLAMS, GOALS }

const SPONSORS: PackedStringArray = [
	"Tôle & Fils", "Pneus Turbo", "Casse Auto", "Boulon 24h", "Garage du Choc", "Épaves Express",
]
## Objectifs qui ont un sens dans chaque mode du championnat.
const MODE_GOALS: Dictionary[RaceConfig.Mode, Array] = {
	RaceConfig.Mode.CLASSIC: [Goal.BEAT_DRIVER, Goal.NO_PENALTY, Goal.KEEP_HEALTH],
	RaceConfig.Mode.ELIMINATION: [Goal.BEAT_DRIVER, Goal.NO_PENALTY, Goal.KEEP_HEALTH],
	RaceConfig.Mode.DEATHRUCTION: [Goal.WRECK_DRIVER, Goal.WRECKS, Goal.SLAMS],
	RaceConfig.Mode.DEMOLITION: [Goal.WRECK_DRIVER, Goal.WRECKS, Goal.SLAMS],
	RaceConfig.Mode.BALL: [Goal.GOALS],
}
const REWARDS: Dictionary[Goal, int] = {
	Goal.WRECK_DRIVER: 700, Goal.BEAT_DRIVER: 400, Goal.NO_PENALTY: 400, Goal.KEEP_HEALTH: 500,
	Goal.WRECKS: 600, Goal.SLAMS: 600, Goal.GOALS: 600,
}
const MIN_HEALTH: float = 0.7
const COUNT: int = 2

var goal: Goal
var sponsor: String
## Pilote désigné, vide si l'objectif n'en vise aucun.
var target: String = ""


## Contrat de cette manche, toujours le même si l'on reprend la partie.
static func offer(season: int, round_index: int, mode: RaceConfig.Mode) -> SponsorContract:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash("contrat %d %d" % [season, round_index])
	var goals: Array = MODE_GOALS[mode]
	var contract: SponsorContract = SponsorContract.new()
	contract.goal = goals[random.randi() % goals.size()]
	contract.sponsor = SPONSORS[random.randi() % SPONSORS.size()]
	if contract.goal in [Goal.WRECK_DRIVER, Goal.BEAT_DRIVER]:
		var drivers: Array[AIProfile] = Catalog.drivers()
		contract.target = drivers[random.randi() % drivers.size()].display_name
	return contract


func reward() -> int:
	return REWARDS[goal]


## Objectif en clair.
func text() -> String:
	match goal:
		Goal.WRECK_DRIVER:
			return "détruire %s" % target
		Goal.BEAT_DRIVER:
			return "finir devant %s" % target
		Goal.NO_PENALTY:
			return "finir sans pénalité"
		Goal.KEEP_HEALTH:
			return "finir avec %d %% de solidité" % roundi(MIN_HEALTH * 100.0)
		Goal.WRECKS:
			return "détruire %d voitures" % COUNT
		Goal.SLAMS:
			return "écraser %d voitures contre un mur" % COUNT
	return "marquer %d buts" % COUNT


## Ligne à afficher avant la manche.
func offer_text() -> String:
	return "Contrat %s : %s, %d €" % [sponsor, text(), reward()]


## Vrai si la manche remplit le contrat.
func is_met(report: RoundReport) -> bool:
	match goal:
		Goal.WRECK_DRIVER:
			return target in report.wrecked
		Goal.BEAT_DRIVER:
			return report.names.find(Career.PLAYER) < report.names.find(target)
		Goal.NO_PENALTY:
			return report.penalty <= 0.0 and report.is_arrived
		Goal.KEEP_HEALTH:
			return report.health >= MIN_HEALTH and report.is_arrived
		Goal.WRECKS:
			return report.wrecked.size() >= COUNT
		Goal.SLAMS:
			return report.slams >= COUNT
	return report.goals >= COUNT
