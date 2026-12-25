class_name BallRules
extends ArenaRules
## Bagnole-ball : deux équipes, un ballon géant et deux buts.

const DURATION: float = 150.0
## Écart entre un but et l'enceinte (m).
const GOAL_MARGIN: float = 7.0
## Le ballon revient au centre après ce temps (s).
const KICKOFF_DELAY: float = 2.5
## Un ballon plus lent que cela pendant ce temps (s) est bloqué : remise en jeu.
const STILL_SPEED: float = 1.5
const STILL_DELAY: float = 7.0
const INTENSITY: float = 0.0

var _arena: Arena
## Créé avec la partie : le menu consulte aussi ces règles, sans jamais jouer.
var _ball: ArenaBall
## But défendu par les bleus, puis par les rouges.
var _goals: Array[BallGoal] = []
var _scores: Array[int] = [0, 0]
var _blues: Array[Car] = []
var _reds: Array[Car] = []
var _blue_count: int = 0
var _still_time: float = 0.0
var _kickoff_timer: float = 0.0
var _scorers: Dictionary[Car, int] = {}


func prepare(arena: Arena) -> void:
	_arena = arena
	for side: float in [-1.0, 1.0] as Array[float]:
		var goal: BallGoal = BallGoal.new()
		arena.add_child(goal)
		var toward: Vector3 = Vector3(0.0, 0.0, side)
		goal.transform = Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI),
				toward * (arena.extent_towards(toward) - GOAL_MARGIN))
		goal.build(TeamRules.BLUE if side < 0.0 else TeamRules.RED)
		_goals.append(goal)
	_ball = ArenaBall.new()
	arena.add_child(_ball)
	_ball.drop_at(arena.global_position)


func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	_blue_count = floori((profiles.size() - 1) / 2.0)
	return profiles


func livery_for(profile: AIProfile, index: int) -> CarLivery:
	var livery: CarLivery = profile.livery()
	livery.color = TeamRules.BLUE if index < _blue_count else TeamRules.RED
	return livery


func setup(player: Car, opponents: Array[Car]) -> void:
	_blues.append(player)
	player.gadget.allies = _blues
	super(player, opponents)
	var livery: CarLivery = CarLivery.from_dictionary(player.livery.to_dictionary())
	livery.color = TeamRules.BLUE
	player.repaint(livery)
	for team: Array in [_blues, _reds]:
		for i: int in team.size():
			_scorers[team[i]] = 0
			_place_on_side(team[i] as Car, i, team.size(), team == _blues)


## Chaque équipe part de son camp, face au ballon.
func _place_on_side(car: Car, index: int, count: int, is_blue: bool) -> void:
	var side: float = -1.0 if is_blue else 1.0
	var place: Vector3 = Vector3((index - (count - 1) * 0.5) * 7.0, 0.0, side * 26.0)
	car.place_at(_arena.global_transform
			* Transform3D(Basis(Vector3.UP, 0.0 if is_blue else PI), place))


func update(delta: float) -> void:
	super(delta)
	if _kickoff_timer > 0.0:
		_kickoff_timer -= delta
		if _kickoff_timer <= 0.0:
			_ball.drop_at(_arena.global_position)
	else:
		_watch_ball()
		_watch_stillness(delta)
	if elapsed >= DURATION and _kickoff_timer <= 0.0:
		finished.emit(_result_title(), true)


func id() -> String:
	return "ballon"


func create_pilot() -> ArenaPilot:
	return BallController.new()


func brief(pilot: ArenaPilot, car: Car) -> void:
	var is_blue: bool = _blues.size() < _blue_count
	var team: Array[Car] = _blues if is_blue else _reds
	# Le dernier de chaque équipe garde le but, sauf s'il est seul.
	(pilot as BallController).play(_ball, _goals[0 if is_blue else 1],
			_goals[1 if is_blue else 0], team.size() == 1)
	team.append(car)
	car.gadget.allies = team


func clock() -> float:
	return maxf(DURATION - elapsed, 0.0)


func is_victory() -> bool:
	return _scores[0] > _scores[1]


func start_text() -> String:
	return "Coup d'envoi !"


func wrecks_title() -> String:
	return "Bleus / Rouges"


func wrecks_text() -> String:
	return "%d / %d" % [_scores[0], _scores[1]]


## Écart de buts.
func score() -> float:
	return _scores[0] - _scores[1]


func score_name() -> String:
	return "Écart"


func format_score(value: float) -> String:
	return "%+d" % roundi(value) if is_finite(value) else "-"


func is_better(value: float, record: float) -> bool:
	return value > 0.0 and (value > record or not is_finite(record))


func result_headers() -> PackedStringArray:
	return ["", "Pilote", "Équipe", "Buts"]


func player_goals() -> int:
	return _scorers[_player]


## L'équipe gagnante d'abord ; dans une équipe ou à égalité, les buteurs.
func ranked_cars() -> Array[Car]:
	var ranked: Array[Car] = _scorers.keys()
	var lead: int = _scores[0] - _scores[1]
	ranked.sort_custom(func(a: Car, b: Car) -> bool:
		if lead != 0 and (a in _blues) != (b in _blues):
			return (a in _blues) == (lead > 0)
		if _scorers[a] != _scorers[b]:
			return _scorers[a] > _scorers[b]
		return a == _player and b != _player)
	return ranked


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in ranked_cars():
		rows.append(PackedStringArray(["", car.driver_name,
				"Bleus" if car in _blues else "Rouges", str(_scorers[car])]))
	return rows


func _result_title() -> String:
	if _scores[0] == _scores[1]:
		return "Match nul"
	return "Les bleus gagnent !" if is_victory() else "Les rouges gagnent"


func _watch_ball() -> void:
	for i: int in _goals.size():
		if _goals[i].contains(_ball.global_position):
			_count_goal(1 - i)
			return
	# Passé par-dessus l'enceinte : remise en jeu.
	if _arena.wall_margin(_arena.to_local(_ball.global_position)) < -1.0:
		_ball.drop_at(_arena.global_position)


func _watch_stillness(delta: float) -> void:
	var is_still: bool = _ball.linear_velocity.length() < STILL_SPEED
	_still_time = _still_time + delta if is_still else 0.0
	if _still_time > STILL_DELAY:
		_still_time = 0.0
		_ball.drop_at(_arena.global_position)
		announced.emit("Remise en jeu")


func _count_goal(team: int) -> void:
	_scores[team] += 1
	_kickoff_timer = KICKOFF_DELAY
	var text: String = "But des bleus !" if team == 0 else "But des rouges !"
	var scorer: Car = _ball.last_car
	if scorer and (scorer in _blues) == (team == 0):
		_scorers[scorer] += 1
		text += "\n%s" % scorer.driver_name
	announced.emit(text)


func _set_intensities() -> void:
	for car: Car in _scorers:
		car.damage.intensity = INTENSITY


## Point à montrer sur la carte.
func ball() -> Node3D:
	return _ball
