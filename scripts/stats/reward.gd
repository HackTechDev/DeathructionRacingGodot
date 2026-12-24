class_name Reward
extends RefCounted
## Décoration d'atelier gagnée avec un succès.

enum Kind { STRIPE, TINT, FINISH }

const LABELS: PackedStringArray = ["bandes", "teinte", "peinture"]

var kind: Kind
## Rang dans CarLivery : bandes, teintes ou finitions.
var index: int


func _init(new_kind: Kind, new_index: int) -> void:
	kind = new_kind
	index = new_index


func text() -> String:
	return "%s « %s »" % [LABELS[kind], names_of(kind)[index]]


static func names_of(of_kind: Kind) -> PackedStringArray:
	match of_kind:
		Kind.STRIPE:
			return CarLivery.STRIPE_NAMES
		Kind.TINT:
			return CarLivery.TINT_NAMES
	return CarLivery.FINISH_NAMES


## Rangs disponibles à l'atelier : tout ce qu'aucun succès à venir ne réserve.
static func available(of_kind: Kind) -> PackedInt32Array:
	var locked: PackedInt32Array = []
	for item: Achievement in Achievement.all():
		if item.reward.kind == of_kind and not item.is_done():
			locked.append(item.reward.index)
	var result: PackedInt32Array = []
	for i: int in names_of(of_kind).size():
		if not locked.has(i):
			result.append(i)
	return result
