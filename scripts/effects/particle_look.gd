class_name ParticleLook
extends Node
## Fumée des pneus et étincelles des chocs : soignées, ou d'origine. Coupées, il n'en reste
## rien, ce qui permet de mesurer leur coût.

enum Look { NONE, RICH, PLAIN }

const TITLE: String = "Fumée et étincelles"
const NAMES: PackedStringArray = ["soignées", "d'origine"]
## Nœuds à prévenir quand l'aspect ou la qualité change : `apply_particles()`.
const GROUP: StringName = &"particle_look"

static var look: Look = Look.RICH
## Nombre de particules du moment : par roue, puis par gerbe.
static var smoke_amount: int = 36
static var spark_amount: int = 40

## Bouffées en vie au plus, par roue, en qualité basse, moyenne puis haute.
@export var smoke_amounts: PackedInt32Array = [16, 36, 48]
## Étincelles en vie au plus, par gerbe, en qualité basse, moyenne puis haute.
@export var spark_amounts: PackedInt32Array = [20, 40, 64]
@export var smoke: StandardMaterial3D


func _ready() -> void:
	smoke.albedo_texture = PuffArt.sheet()
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()
	GraphicsDebug.declare_choices(KEY_8, TITLE, NAMES, choose)


func apply_quality() -> void:
	smoke_amount = smoke_amounts[Settings.quality]
	spark_amount = spark_amounts[Settings.quality]
	get_tree().call_group(GROUP, &"apply_particles")


## `rank` : rang dans `NAMES`, ou -1 pour aucune particule.
func choose(rank: int) -> void:
	look = (rank + 1) as Look
	get_tree().call_group(GROUP, &"apply_particles")
