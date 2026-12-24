extends SceneTree
## Lance les tests unitaires de tests/unit/. Code de sortie : 1 au moindre échec.

const FOLDER: String = "res://tests/unit/"


func _initialize() -> void:
	# Une fois l'arbre prêt : les réglages en ont besoin.
	_run.call_deferred()


func _run() -> void:
	var count: int = 0
	var failures: PackedStringArray = []
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != "gd":
			continue
		var suite: RefCounted = (load(FOLDER + file) as GDScript).new()
		var ran: int = suite.call("run_all")
		if ran == 0:
			failures.append("%s : aucun test" % file)
		count += ran
		for failure: String in suite.get("failures") as PackedStringArray:
			failures.append("%s, %s" % [file, failure])
	for failure: String in failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT %d tests, %d échecs" % [count, failures.size()])
	quit(1 if not failures.is_empty() else 0)
