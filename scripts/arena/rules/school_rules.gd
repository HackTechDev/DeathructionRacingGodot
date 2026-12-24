class_name SchoolRules
extends ArenaRules
## École de conduite : des leçons à réussir l'une après l'autre.

const MAX_ATTEMPTS: int = 3
## Temps pour lire le verdict, voiture à l'arrêt (s).
const PAUSE: float = 2.5

var _arena: Arena
var _site: Node3D
var _lessons: Array[Lesson] = LessonPlan.create()
var _index: int = 0
var _attempts: int = 0
var _pause: float = 0.0
var _is_over: bool = false
## Essais utilisés pour chaque leçon, 0 si elle est ratée.
var _grades: Array[int] = []


func prepare(arena: Arena) -> void:
	_arena = arena


func setup(player: Car, opponents: Array[Car]) -> void:
	super(player, opponents)
	_begin()


func update(delta: float) -> void:
	super(delta)
	if _is_over:
		return
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_begin()
			_player.is_held = false
		return
	match _lesson().update(delta):
		Lesson.Result.PASSED:
			_grades.append(_attempts)
			_conclude("Leçon réussie !")
			_index += 1
			_attempts = 0
		Lesson.Result.FAILED:
			_conclude("Raté\n%s" % _lesson().advice)
			if _attempts >= MAX_ATTEMPTS:
				_grades.append(0)
				_index += 1
				_attempts = 0
	if _index == _lessons.size():
		_is_over = true
		PlayerStats.raise(&"lessons", _passed_count())
		finished.emit("Diplôme obtenu !" if is_victory() else "École terminée", is_victory())


func id() -> String:
	return "ecole"


func starting_opponents(_available: int) -> int:
	return 0


func start_text() -> String:
	return "En route !"


func hint() -> String:
	if _is_over or _pause > 0.0:
		return ""
	return "Leçon %d/%d : %s   (essai %d/%d)\n%s\n%s" % [
		_index + 1, _lessons.size(), _lesson().title, _attempts, MAX_ATTEMPTS,
		_lesson().instructions, _lesson().progress_text()]


func wrecks_title() -> String:
	return "Réussies"


func wrecks_text() -> String:
	return "%d/%d" % [_passed_count(), _lessons.size()]


func is_victory() -> bool:
	return _passed_count() == _lessons.size()


func result_headers() -> PackedStringArray:
	return ["", "Leçon", "", "Essais"]


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for i: int in _grades.size():
		rows.append(PackedStringArray([str(i + 1), _lessons[i].title,
				"réussie" if _grades[i] > 0 else "ratée",
				str(_grades[i]) if _grades[i] > 0 else "-"]))
	return rows


func _passed_count() -> int:
	return _grades.size() - _grades.count(0)


func _lesson() -> Lesson:
	return _lessons[_index]


## Remet le parcours à neuf et la voiture au départ.
func _begin() -> void:
	if _site:
		_site.queue_free()
	_site = Node3D.new()
	_arena.add_child(_site)
	_attempts += 1
	_player.damage.repair()
	_player.place_at(_arena.global_transform * _lesson().start)
	_lesson().begin(_player, _site)


func _conclude(text: String) -> void:
	_pause = PAUSE
	_player.is_held = true
	announced.emit(text)


## On apprend sans casser sa voiture.
func _set_intensities() -> void:
	_player.damage.intensity = 0.0
