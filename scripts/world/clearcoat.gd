class_name Clearcoat
extends Node
## Vernis des carrosseries, parmi plusieurs états. Seules les finitions vernies en ont un :
## la mate et la chromée restent nues. Sans effet sur les matériaux d'origine.

const TITLE: String = "Vernis"
## Voitures à revernir, par leur méthode `apply_look`.
const GROUP: StringName = &"clearcoat"

## État du moment, ou null sans vernis.
static var current: ClearcoatPreset = preload("res://resources/clearcoats/neuf.tres")

@export var presets: Array[ClearcoatPreset] = []


func _ready() -> void:
	var names: PackedStringArray = []
	for preset: ClearcoatPreset in presets:
		names.append(preset.display_name)
	GraphicsDebug.declare_choices(KEY_6, TITLE, names, choose)


## `rank` : rang dans `presets`, ou -1 pour aucun vernis.
func choose(rank: int) -> void:
	current = presets[rank] if rank >= 0 else null
	get_tree().call_group(GROUP, &"apply_look")
