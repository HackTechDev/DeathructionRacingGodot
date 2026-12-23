class_name TimeFormat
extends RefCounted
## Mise en forme des chronos.


## Temps en m:ss.mmm, ou tirets s'il n'existe pas encore.
static func lap(seconds: float) -> String:
	if not is_finite(seconds):
		return "-:--.---"
	var milliseconds: int = roundi(seconds * 1000.0)
	@warning_ignore("integer_division")
	return "%d:%02d.%03d" % [
		milliseconds / 60000, (milliseconds / 1000) % 60, milliseconds % 1000]
