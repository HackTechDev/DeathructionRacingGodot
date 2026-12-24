extends RefCounted
## Base des tests unitaires : les méthodes `test_…` sont lancées une à une.

var failures: PackedStringArray = []

var _current: String = ""


## Lance tous les tests du script. Renvoie leur nombre.
func run_all() -> int:
	var count: int = 0
	for method: Dictionary in get_script().get_script_method_list():
		var title: String = method["name"]
		if title.begins_with("test_"):
			_current = title
			call(title)
			count += 1
	return count


func check(condition: bool, text: String) -> void:
	if not condition:
		failures.append("%s : %s" % [_current, text])


func equal(actual: Variant, expected: Variant, text: String) -> void:
	check(actual == expected, "%s : %s au lieu de %s" % [text, actual, expected])
