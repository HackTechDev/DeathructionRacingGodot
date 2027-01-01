extends SceneTree
## Joue une partie sans affichage, la termine de force et vérifie ses résultats.
## Usage : --script res://tests/simulate.gd -- <mode> [variante]
## Variantes : pluie, piege, huit, dessin, defi, arrestation, detruit, sortie, camion, tumbler, rallye, hiver, simulation.

const PLAY_TIME: float = 24.0
## Un changement de temps demande une partie plus longue (s).
const RAIN_TIME: float = 75.0
const RESULTS_TIMEOUT: float = 40.0

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var variant: String = arguments[1] if arguments.size() > 1 else ""
	if variant == "simulation":
		DrivingStyle.choice = DrivingStyle.Kind.SIMULATION
	var config: RaceConfig = _config(arguments[0].to_int() as RaceConfig.Mode, variant)
	ArenaMatch.next_config = config
	Race.next_config = config
	change_scene_to_file("res://scenes/arena/arena_match.tscn" if config.is_arena()
			else "res://scenes/race.tscn")
	await create_timer(RAIN_TIME if variant == "pluie" else PLAY_TIME).timeout
	if variant == "sortie":
		await _throw_out(current_scene as GameSession)
	if config.is_arena():
		await _finish_arena(current_scene as ArenaMatch, variant)
	else:
		await _finish_race(current_scene as Race, variant)
	if variant == "sortie":
		await _watch_replay(current_scene as GameSession)
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT mode %s %s, %d échecs" % [arguments[0], variant, _failures.size()])
	# Laisse la scène se fermer proprement.
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.5).timeout
	quit(1 if not _failures.is_empty() else 0)


func _config(mode: RaceConfig.Mode, variant: String) -> RaceConfig:
	if variant == "defi":
		return DailyChallenge.config_for(DailyChallenge.today())
	if variant == "championnat":
		Career.reset()
		Career.round_index = Career.calendar().find_custom(
				func(stage: CareerRound) -> bool: return stage.mode == mode)
		Career.story.bonds = {"Vega": -1.0, "Orion": 1.0}
		return Career.race_config()
	var config: RaceConfig = RaceConfig.new()
	config.mode = mode
	config.sky = Catalog.skies()[0]
	config.lap_count = 3
	config.player_car = Catalog.cars()[0]
	if variant == "camion":
		config.player_car = load("res://resources/cars/colosse.tres")
	elif variant == "tumbler":
		config.player_car = load("res://resources/cars/tumbler.tres")
	config.track_scene = load("res://scenes/tracks/%s.tscn"
			% (variant if variant in ["huit", "rallye", "hiver"] else "anneau"))
	if mode == RaceConfig.Mode.CLIMB:
		config.track_scene = Catalog.climbs()[0]
	if mode == RaceConfig.Mode.RIDE:
		config.track_scene = load("res://scenes/tracks/%s.tscn"
				% ("ocean_drive" if variant in ["ville", "missions"] else "corniche"))
	if mode not in [RaceConfig.Mode.STUNTS, RaceConfig.Mode.TIME_TRIAL, RaceConfig.Mode.SCHOOL,
			RaceConfig.Mode.CLIMB]:
		config.opponents = Catalog.drivers()
	config.player_grid_slot = config.opponents.size()
	config.has_pickups = mode != RaceConfig.Mode.SCHOOL
	if mode == RaceConfig.Mode.SCHOOL:
		config.arena_scene = load("res://scenes/arenas/ecole.tscn")
	config.has_changing_weather = variant == "pluie"
	config.has_lasting_debris = variant == "piege"
	if variant == "dessin":
		config.arena_design = _drawn_arena()
	return config


## Une pièce de chaque modèle, en rond.
func _drawn_arena() -> ArenaDesign:
	var design: ArenaDesign = ArenaDesign.new()
	design.radius = 110.0
	for i: int in ArenaPiece.KINDS.size():
		var angle: float = TAU * i / ArenaPiece.KINDS.size()
		design.pieces.append(ArenaPiece.new(
				i, Vector3(sin(angle), 0.0, cos(angle)) * 60.0, rad_to_deg(angle)))
	_check(design.problems().is_empty(), "arène refusée : %s" % "\n".join(design.problems()))
	return design


## Une voiture jetée par-dessus les murs doit revenir en jeu toute seule.
func _throw_out(session: GameSession) -> void:
	var car: Car = session._cars[-1]
	car.place_at(car.global_transform.translated(Vector3(2000.0, 0.0, 0.0)))
	await physics_frame
	_check(session._is_outside(car), "sortie non détectée")
	await create_timer(GameSession.OUTSIDE_DELAY + 0.5).timeout
	_check(not session._is_outside(car), "voiture jamais replacée")


## Le ralenti doit cacher les résultats, puis y revenir.
func _watch_replay(session: GameSession) -> void:
	var has_moments: bool = not session._recorder.highlights().is_empty()
	session._results.replay_requested.emit()
	_check(session._results.visible != has_moments, "ralenti non lancé")
	if has_moments:
		session._replay.stop()
		await process_frame
	_check(session._results.visible, "résultats perdus après le ralenti")
	print("INFO  ralenti joué : %s" % has_moments)


func _finish_race(race: Race, variant: String) -> void:
	_check(race.phase != Race.Phase.COUNTDOWN, "course jamais partie")
	_check(_has_moved(race), "personne n'avance")
	if variant == "piege":
		await _provoke_spills(race)
	await _check_variant(race, variant)
	if race.phase == Race.Phase.PLAYING:
		match variant:
			"arrestation":
				race.player_car.damage.wrecked.emit()
			"detruit":
				race.trackers[0].car.damage.wrecked.emit()
			_:
				var paced: LapTracker = race._mode.paced_tracker()
				paced.current_lap = paced.lap_count
				paced._complete_lap(0.0)
	await _wait_results(race._results)
	if variant == "championnat":
		_check_career(race)
	_check(race.phase == Race.Phase.FINISHED, "course non terminée")
	if race.config.mode == RaceConfig.Mode.SPECIAL:
		_check_rally(race)
	var mode: int = race.config.mode
	if mode == RaceConfig.Mode.AMBUSH:
		_check(race._mode.is_victory() == (variant == "detruit"), "victoire mal jugée")
	if mode in [RaceConfig.Mode.PURSUIT, RaceConfig.Mode.CONVOY]:
		_check(race._mode.is_victory() == (variant in ["", "huit", "rallye"]),
				"victoire mal jugée : %s" % race._mode.result_title(1))


## La spéciale suivante change de circuit, et garde les temps et les dégâts.
func _check_rally(race: Race) -> void:
	var rally: RallyEvent = race.config.rally
	var before: PackedScene = race.config.track_scene
	_check(race.trackers.all(func(tracker: LapTracker) -> bool:
		return tracker.start_delay <= 0.0), "une voiture n'est jamais partie")
	race.player_car.damage.start_worn(0.6)
	race._mode._healths.erase(race._player_tracker)
	race._mode.advance(race.config)
	_check(rally.stage == 2 and race.config.track_scene != before, "pas de spéciale suivante")
	_check(is_equal_approx(rally.health_of(race.player_car.driver_name), 0.6), "dégâts oubliés")
	_check(race.trackers.all(func(tracker: LapTracker) -> bool:
		return rally.time_of(tracker.car.driver_name) > 0.0), "temps oubliés")


## Un gros choc pour chaque voiture : celles qui roulent loin du départ perdent de l'huile.
func _provoke_spills(race: Race) -> void:
	for tracker: LapTracker in race.trackers:
		tracker.car.impacted.emit(Vector3.FORWARD * TrackTraps.LEAK_IMPACT * 2.0)
	await create_timer(OilSpill.LIFETIME + 2.0).timeout


## Posée juste avant l'arrivée, avec tous ses points de passage, la voiture finit seule.
func _finish_climb(race: Race) -> void:
	var tracker: LapTracker = race._player_tracker
	race.player_car.place_at(race.track.ground_transform(race.track.line.course - 15.0))
	tracker.resume_here()
	race.player_car.thrust(race.player_car.global_basis.z * 20.0)
	for wheel: CarWheel in race.player_car.wheels:
		wheel.spin = 20.0 / race.player_car.specs.wheel_radius
	await create_timer(1.5).timeout
	_check(tracker.is_finished, "arrivée au sommet non vue")
	_check(tracker.lap_times.size() == 1, "%d passages" % tracker.lap_times.size())
	await create_timer(8.0).timeout
	_check(race.player_car.linear_velocity.length() < 1.0, "la voiture ne s'arrête pas")
	_check(race.track.line.has_road(tracker.offset), "la voiture a quitté la route")


## Le jour tombe, les phares s'allument, et la circulation reste lente et à droite.
func _check_ride(race: Race) -> void:
	if race.track.is_open_world:
		if "missions" in OS.get_cmdline_user_args():
			await _check_missions(race)
		else:
			await _check_city(race)
		return
	var ride: RideMode = race._mode as RideMode
	_check(race.player_car.get_node(^"CarLights")._beams.is_empty(), "phares allumés en plein jour")
	for tracker: LapTracker in race.trackers:
		if tracker == race._player_tracker:
			continue
		var name_of_car: String = tracker.car.driver_name
		_check(tracker.car.forward_speed < RideMode.FASTEST + 1.5, "%s roule trop vite" % name_of_car)
		_check(tracker.car.forward_speed > 8.0, "%s se traîne" % name_of_car)
		_check(tracker.lateral < -0.8, "%s n'est pas à droite" % name_of_car)
	# Posé juste après la première voiture : elle est doublée, puis reparaît devant.
	var slow: LapTracker = race.trackers[1]
	race.player_car.place_at(race.track.ground_transform(slow.offset + 20.0, 2.0))
	await create_timer(0.3).timeout
	_check(ride.overtaken >= 1, "dépassement non compté")
	race.player_car.place_at(race.track.ground_transform(slow.offset + RideMode.LOST_DISTANCE + 60.0))
	await create_timer(0.5).timeout
	_check(race.track.signed_distance(race._player_tracker.offset, slow.offset) > 300.0,
			"la voiture doublée ne reparaît pas devant")
	race.player_car.impacted.emit(Vector3.FORWARD * 30.0)
	_check(race.player_car.damage.health() == 1.0, "une balade abîme la voiture")
	race._dusk._elapsed = race._dusk.duration * 0.95
	await create_timer(0.8).timeout
	_check(Daylight.current.is_night, "la nuit ne tombe pas")
	_check(not race.player_car.get_node(^"CarLights")._beams.is_empty(), "phares éteints la nuit")


## La ville ouverte : on roule partout, sans alerte ni tour, et l'eau rend la voiture.
## Un lampadaire arrête la voiture, qu'il borde le circuit ou une rue.
func _check_lamps(race: Race) -> void:
	var car: Car = race.player_car
	var intensity: float = car.damage.intensity
	car.damage.intensity = 0.0
	var posts: Array[Transform3D] = []
	for node: Node in race.track.get_children():
		if node is LampPost and CityPlan.is_land((node as LampPost).position):
			posts.append((node as LampPost).global_transform)
	_check(posts.size() > 20, "%d lampadaires au bord du circuit" % posts.size())
	var street_lamps: Array[Transform3D] = race.track.get_scenery().lamps
	for post: Transform3D in [posts[3], posts[10], street_lamps[5], street_lamps[40]] as Array[Transform3D]:
		var ahead: Vector3 = -post.basis.z
		car.place_at(Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), post.origin - ahead * 5.0 + Vector3.UP * 0.3))
		car.thrust(ahead * 14.0)
		await create_timer(0.8).timeout
		var passed: float = (car.global_position - post.origin).dot(ahead)
		_check(passed < 0.0, "lampadaire traversé en %s, de %.1f m" % [post.origin, passed])
	car.damage.intensity = intensity


func _check_city(race: Race) -> void:
	var car: Car = race.player_car
	var tracker: LapTracker = race._player_tracker
	var ride: CityRideMode = race._mode as CityRideMode
	_check(ride != null and tracker.is_free, "la ville n'est pas ouverte")
	var starts: Dictionary[LapTracker, Vector3] = {}
	for other: LapTracker in ride._drivers:
		starts[other] = other.car.global_position
	await create_timer(5.0).timeout
	var moving: int = 0
	for other: LapTracker in ride._drivers:
		# Attendre au feu, c'est rouler normalement.
		moving += int(other.car.global_position.distance_to(starts[other]) > 15.0 or ride._drivers[other].is_held)
		_check(race.track.streets().lane_near(other.car.global_transform).origin.distance_to(
				other.car.global_position) < 6.0, "%s roule hors des rues" % other.car.driver_name)
	_check(moving >= ride._drivers.size() - 1, "circulation arrêtée : %d roulent" % moving)
	# À contresens, sur le trottoir, sur le sable et dans une rue : la voiture tient au sol.
	var back: Transform3D = race.track.ground_transform(300.0)
	back.basis = back.basis.rotated(Vector3.UP, PI)
	var street: CityStreets = race.track.streets()
	for place: Transform3D in [back, Transform3D(Basis.IDENTITY, Vector3(560.0, 2.1, -100.0)),
			Transform3D(Basis.IDENTITY, Vector3(655.0, 2.1, 0.0)),
			CityStreets.lane(street.point_at(0, 400.0), street.way_at(0, 400.0))] as Array[Transform3D]:
		car.place_at(place)
		car.thrust(car.global_basis.z * 8.0)
		await create_timer(1.0).timeout
		_check(not tracker.is_wrong_way and tracker.current_lap == 0, "alerte ou tour en ville ouverte")
		_check(car.global_position.y > 1.4 and car.global_basis.y.y > 0.8,
				"pas de sol en %s : %s" % [place.origin, car.global_position])
	# Contre un immeuble, elle s'arrête ; à l'eau, elle revient dans une rue.
	car.place_at(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, -500.0)))
	await create_timer(GameSession.OUTSIDE_DELAY + 1.5).timeout
	_check(street.lane_near(car.global_transform).origin.distance_to(car.global_position) < 6.0,
			"voiture restée à l'eau")
	_check(race._dusk.clock_text() > "19:40", "l'heure n'avance pas")
	(race._ambience.get_children().filter(func(node: Node) -> bool: return node is CarRadio)[0] as CarRadio).next()
	await _check_lamps(race)
	# Un objet du trottoir cède, et l'orage mouille la route.
	var loose: CityBreakables = race.track.get_scenery().breakables
	_check(loose.count() > 200, "%d objets à renverser" % loose.count())
	var item: CityBreakables.Item = loose.nearest_hydrant(street.point_at(0, 500.0))
	car.place_at(Transform3D(Basis.IDENTITY, item.place.origin - Vector3.BACK * 3.5))
	car.thrust(Vector3.BACK * 14.0)
	await create_timer(0.8).timeout
	_check(item.down_time > 0.0, "objet resté debout en %s, voiture en %s" % [item.place.origin, car.global_position])
	# Le pont se lève, sert de tremplin, puis se referme.
	var span: DrawSpan = race.track.span
	span.phase = DrawSpan.Phase.RISING
	span.time = DrawSpan.TIMES[DrawSpan.Phase.RISING] - 0.2
	car.place_at(span.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -34.0)))
	await create_timer(0.4).timeout
	car.thrust(car.global_basis.z * 32.0)
	var highest: float = 0.0
	for i: int in 30:
		await create_timer(0.1).timeout
		highest = maxf(highest, span.to_local(car.global_position).y)
	_check(highest > 3.0 and span.to_local(car.global_position).z > DrawSpan.LEAF, "saut du pont : %.1f m de haut, arrivée %s" % [
			highest, span.to_local(car.global_position)])
	car.damage.repair()
	ride._storm.begin(car.global_position)
	await create_timer(CityStorm.FRONT + 1.0).timeout
	_check(CarWheel.wetness > 0.5, "route sèche sous l'orage")
	ride._storm._strike(car.global_position)
	# Le jour revient après la nuit.
	race._dusk._elapsed = race._dusk.duration + Dusk.NIGHT_TIME + Dusk.DAWN_TIME * 0.8
	await create_timer(1.0).timeout
	_check(not Daylight.current.is_night, "l'aube ne vient pas")
	_check(race._dusk.clock_text() > "05:30" and race._dusk.clock_text() < "08:00", race._dusk.clock_text())
	# Un vrai choc contre un hôtel laisse des traces ; une épave repart réparée.
	car.damage.repair()
	var wall: Vector3 = Vector3.ZERO
	for hotel: Vector3 in (race.track._scenery as CityScenery)._taken:
		if hotel.x > 500.0 and hotel.x < 590.0:
			wall = Vector3(hotel.x, CityPlan.GROUND, hotel.y)
			break
	var from: Vector3 = Vector3(race.track.line.position_at(race.track.line.closest_offset(wall)).x, 2.3, wall.z)
	car.place_at(Transform3D(Basis(Vector3.UP, -PI * 0.5), from))
	car.thrust(Vector3.LEFT * 25.0)
	await create_timer(1.5).timeout
	print("INFO  solidité après le mur : %.2f" % car.damage.health())
	_check(car.damage.health() < 1.0, "aucun dégât contre un immeuble")
	car.damage.receive(5.0, Vector3.BACK)
	_check(car.is_held, "épave encore conduite")
	await create_timer(CityRideMode.REPAIR_DELAY + 1.0).timeout
	_check(not car.is_held and car.damage.health() > 0.95, "épave non réparée")
	_check(street.lane_near(car.global_transform).origin.distance_to(car.global_position) < 8.0,
			"épave réparée hors de la rue")


## Taxi, colis, duel, police, peinture, flamants et carte.
func _check_missions(race: Race) -> void:
	var car: Car = race.player_car
	var ride: CityRideMode = race._mode as CityRideMode
	var city: CityActivities = ride._activities
	var jobs: CityJobs = city.jobs
	car.damage.intensity = 0.0
	_check(race._hud._objective.text.contains("$"), "argent non affiché")
	for wanted: CityJobs.Kind in [CityJobs.Kind.TAXI, CityJobs.Kind.DELIVERY] as Array[CityJobs.Kind]:
		var before: int = CityWallet.cash()
		var marker: CityMarker = jobs._offers.find_key(wanted)
		car.place_at(marker.global_transform)
		await create_timer(0.6).timeout
		_check(jobs.kind == wanted, "mission %d non commencée" % wanted)
		if jobs.kind != wanted:
			return
		await create_timer(0.6).timeout
		_check(city.route.size() > 5, "pas d'itinéraire")
		if wanted == CityJobs.Kind.DELIVERY:
			car.impacted.emit(Vector3.BACK * 5.0)
			_check(jobs._quality < 0.9, "colis incassable")
		car.place_at(jobs.goal.global_transform)
		await create_timer(0.6).timeout
		_check(jobs.kind == CityJobs.Kind.NONE and CityWallet.cash() > before, "mission %d non payée" % wanted)
	_check(jobs._offers.size() == CityJobs.CUSTOMERS + CityJobs.PARCELS, "%d offres" % jobs._offers.size())
	# Un cercle est présenté à l'approche, une seule fois.
	var hints: PackedStringArray = []
	city.announced.connect(func(text: String) -> void: hints.append(text))
	car.place_at(city._garages[0].global_transform.translated_local(Vector3(0.0, 0.0, -20.0)))
	await create_timer(1.5).timeout
	_check(hints.count(CityActivities.GARAGE_HINT) == 1, "atelier présenté %d fois" % hints.count(CityActivities.GARAGE_HINT))
	for i: int in 300:
		var spot_of_job: Vector3 = jobs._place_away(car.global_position, CityJobs.TRIP).origin
		_check(city._garages.all(func(garage: CityMarker) -> bool:
			return garage.global_position.distance_to(spot_of_job) > CityMarker.RADIUS * 4.0), "mission sur un atelier")
	# La carte pose un repère, et l'itinéraire suit.
	city._map.open()
	_check(paused and city._map.visible, "carte non ouverte")
	city._map.choose(city._map._plan.map_of(ride._streets.nodes[3]))
	city._map.close()
	_check(not paused and city.waypoint.distance_to(ride._streets.nodes[3]) < 12.0, "repère mal posé")
	_check(city.route.size() > 1, "pas d'itinéraire vers le repère")
	city.set_waypoint(Vector3.INF)
	# Duel : l'autre file vers l'arrivée.
	var racer: LapTracker = ride._drivers.keys()[0]
	var link: CityStreets.Link = ride._streets.links[ride._drivers[racer]._link]
	var half: int = floori(link.points.size() * 0.5)
	car.place_at(CityStreets.lane(link.points[half], (link.points[half - 1] - link.points[half]).normalized()))
	racer.car.place_at(car.global_transform.translated_local(Vector3(0.0, -0.4, 12.0)))
	city.police.calm_down()
	city.flash()
	_check(jobs.kind == CityJobs.Kind.DUEL, "duel refusé")
	if jobs.kind == CityJobs.Kind.DUEL:
		var start: float = CityNavigator.length_of(jobs.rival._path)
		await create_timer(12.0).timeout
		if jobs.kind == CityJobs.Kind.DUEL:
			var left: float = CityNavigator.length_of(jobs.rival._path)
			print("INFO  duel : %d m puis %d m" % [start, left])
			_check(left < start - 100.0, "adversaire lent : %d m puis %d m" % [start, left])
			var prize: int = CityWallet.cash()
			car.place_at(jobs.goal.global_transform)
			await create_timer(0.3).timeout
			_check(CityWallet.cash() == prize + CityJobs.DUEL_PRIZE, "duel non payé")
	# Police : une infraction vue lance la chasse, qui rejoint puis arrête le joueur.
	var police: CityPolice = city.police
	_check(police._patrols.size() == 2, "%d patrouilles" % police._patrols.size())
	var patrol: Car = police._patrols.keys()[0]
	# Sur une rue plate : dans la pente d'une digue, la voiture roulerait toute seule.
	var roads: CityStreets = ride._streets
	patrol.place_at(CityStreets.lane(roads.point_at(0, 400.0), roads.way_at(0, 400.0)))
	car.place_at(CityStreets.lane(roads.point_at(0, 460.0), roads.way_at(0, 460.0)))
	police._grace = 0.0
	police.report("Accrochage")
	_check(police.is_hunting, "infraction ignorée")
	var cash: int = CityWallet.cash()
	for i: int in 40:
		await create_timer(0.5).timeout
		if not police.is_hunting:
			break
	_check(not police.is_hunting and CityWallet.cash() < cash, "joueur jamais arrêté, police à %d m" % police._nearest())
	# Hors de vue, une peinture neuve suffit.
	police._grace = 0.0
	car.place_at(patrol.global_transform.translated_local(Vector3(0.0, 0.0, 20.0)))
	police.report("Accrochage")
	for other: Car in police._patrols:
		other.place_at(Transform3D(Basis.IDENTITY, city._garages[0].global_position + Vector3(0.0, 0.0, 130.0)))
	var color: Color = car.body_color
	car.place_at(city._garages[0].global_transform)
	await create_timer(0.5).timeout
	_check(not police.is_hunting and car.body_color != color, "peinture sans effet")
	# Un flamant trouvé le reste.
	# Il a pu en ramasser en chemin.
	var found: int = city.flamingos.found.size()
	car.place_at(Transform3D(Basis.IDENTITY, city.flamingos.places_left()[0]))
	await create_timer(0.3).timeout
	_check(city.flamingos.found.size() == found + 1 and CityFlamingos._load() == city.flamingos.found, "flamant perdu")
	# La circulation reprend sa vie.
	await create_timer(4.0).timeout
	for tracker: LapTracker in ride._drivers:
		_check(not ride._drivers[tracker].is_guided or police.is_hunting, "%s encore guidé" % tracker.car.driver_name)


func _check_variant(race: Race, variant: String) -> void:
	if race.config.mode == RaceConfig.Mode.CLIMB:
		await _finish_climb(race)
	if race.config.mode == RaceConfig.Mode.RIDE:
		await _check_ride(race)
	match variant:
		"tumbler":
			await _check_rival_tumbler(race)
		"rallye":
			_check(race.player_car.wheels.any(func(wheel: CarWheel) -> bool:
				return wheel.surface and wheel.surface.display_name == "terre"), "pas de terre")
			_check(race.trackers.any(func(tracker: LapTracker) -> bool:
				return tracker.car.mud.level > 0.1), "les voitures restent propres")
			race.player_car.mud.wash()
			_check(race.player_car.mud.level == 0.0, "voiture mal lavée")
		"hiver":
			_check(race.player_car.wheels.any(func(wheel: CarWheel) -> bool:
				return wheel.surface and wheel.surface.display_name == "neige"), "pas de neige")
			_check(race.player_car.compound == PitOrder.Compound.DIRT, "pas de pneus terre")
			var spot: Vector3 = race.track.ice_patches[0]
			race.player_car.place_at(race.track.ground_transform(spot.x, spot.y))
			await create_timer(0.3).timeout
			_check(race.player_car.wheels.any(func(wheel: CarWheel) -> bool:
				return wheel.surface and wheel.surface.display_name == "glace"), "pas de verglas")
		"huit":
			_check(race.track.crossings.size() == 1, "croisement absent")
		"pluie":
			_check(race._forecast.wetness > 0.0, "la pluie n'est pas arrivée")
			_check(is_equal_approx(CarWheel.wetness, race._forecast.wetness), "sol resté sec")
			print("INFO  pluie %.2f, en pneus pluie : %d" % [CarWheel.wetness, race.trackers.filter(
					func(tracker: LapTracker) -> bool:
						return tracker.car.compound == PitOrder.Compound.RAIN).size()])
		"piege":
			_check(Remains.are_lasting, "débris non conservés")
			_check(race._traps.spill_count() > 0, "aucune flaque après de gros chocs")
			_check(race._traps._spills.all(is_instance_valid), "flaque disparue")
			print("INFO  débris %d, flaques %d" % [Remains._debris.size(), race._traps.spill_count()])


func _finish_arena(arena_match: ArenaMatch, variant: String) -> void:
	_check(arena_match.phase != ArenaMatch.Phase.COUNTDOWN, "partie jamais lancée")
	if variant == "tumbler" and arena_match.phase == ArenaMatch.Phase.PLAYING:
		await _check_rival_tumbler(arena_match)
	if arena_match.config.mode == RaceConfig.Mode.HILL:
		await _check_hill(arena_match)
	if arena_match.config.mode == RaceConfig.Mode.STUNTS:
		await _check_stunts(arena_match)
	if arena_match.phase == ArenaMatch.Phase.PLAYING:
		arena_match._rules.finished.emit("Fin du test", false)
	await _wait_results(arena_match._results)
	if variant == "championnat":
		_check_career(arena_match)


## Quitter pour le menu propose de revoir les cascades ; y renoncer rend la partie intacte.
func _check_stunts(arena_match: ArenaMatch) -> void:
	var screen: StuntScreen = arena_match._stunt_screen
	var rules: StuntRules = arena_match._rules as StuntRules
	rules._meter.moment_age = 0.0
	rules._on_landed(300.0, "Petit saut")
	await create_timer(1.0).timeout
	rules._meter.moment_age = 0.0
	rules._on_landed(900.0, "Grand saut")
	_check(arena_match._recorder.stunts()[0].title == "Grand saut", "cascades mal classées")
	var car: Car = arena_match.player_car
	var points: float = rules.score()
	arena_match._pause_menu.reopen()
	arena_match._leave()
	var place: Vector3 = car.global_position
	var velocity: Vector3 = car.linear_velocity
	_check(screen.visible and paused, "cascades non proposées")
	screen._replay_button.pressed.emit()
	await create_timer(1.0).timeout
	_check(arena_match._replay._moments.size() >= 2, "cascades non rejouées")
	_check(arena_match._replay._moments[0].title != "Grand saut", "cascades rejouées en désordre")
	arena_match._replay.stop()
	_check(screen.visible and paused, "pas de retour aux cascades")
	screen.close()
	_check(arena_match._pause_menu.visible and paused, "pas de retour à la pause")
	_check(car.global_position.distance_to(place) < 0.01
			and car.linear_velocity.distance_to(velocity) < 0.01, "voiture déplacée par le ralenti")
	arena_match._pause_menu._set_paused(false)
	await create_timer(0.5).timeout
	_check(rules.score() == points and arena_match.phase == ArenaMatch.Phase.PLAYING,
			"partie non reprise")
	await _check_landings(arena_match.player_car)
	await _check_rollover(arena_match)


## Restée sur le toit, puis sur le flanc, la voiture ouvre un menu qui la redresse.
func _check_rollover(arena_match: ArenaMatch) -> void:
	var menu: PauseMenu = arena_match._pause_menu
	var car: Car = arena_match.player_car
	for roll: float in [PI, PI * 0.5] as Array[float]:
		car.damage.repair()
		car.place_at(Transform3D(Basis(Vector3.BACK, roll), Vector3(20.0, 1.0, 20.0)))
		await create_timer(1.0).timeout
		_check(not menu.visible, "menu de retournement trop tôt")
		await create_timer(4.0).timeout
		_check(menu.visible and paused and menu._title.text == PauseMenu.ROLLOVER_TITLE,
				"voiture retournée sans menu")
		menu._upright_button.pressed.emit()
		await create_timer(1.0).timeout
		_check(not paused and not menu.visible and car.global_basis.y.y > 0.9,
				"voiture non redressée")
	menu.reopen()
	_check(menu._title.text == PauseMenu.TITLE and not menu._upright_button.visible,
			"pause ordinaire mal nommée")
	menu._set_paused(false)


## Une chute abîme la voiture : à plat elle froisse, sur le toit elle fait plus mal.
func _check_landings(car: Car) -> void:
	var losses: PackedFloat32Array = []
	for roll: float in [0.0, PI] as Array[float]:
		car.damage.repair()
		car.place_at(Transform3D(Basis(Vector3.BACK, roll), Vector3(20.0, 6.0, 20.0)))
		await create_timer(2.5).timeout
		losses.append(1.0 - car.damage.health())
		_check(not car.crumple._crumpled.is_empty(), "atterrissage sans tôle froissée")
	print("INFO  chutes de 6 m : dégâts %.2f à plat, %.2f sur le toit" % [losses[0], losses[1]])
	_check(losses[0] > 0.01 and losses[0] < 0.2, "chute à plat : dégâts %.2f" % losses[0])
	_check(losses[1] > losses[0], "chute sur le toit sans plus de casse")


## La manche est comptée une fois, avec des points pour tout le monde.
func _check_career(session: GameSession) -> void:
	_check(session._is_round_closed, "manche non enregistrée")
	_check(Career.round_index == Career.calendar().find_custom(func(stage: CareerRound) -> bool:
		return stage.mode == session.config.mode) + 1, "manche %d" % Career.round_index)
	_check(Career.points.size() == session.config.opponents.size() + 1,
			"%d pilotes classés" % Career.points.size())


## Les pilotes rejoignent la zone ; le joueur, posé dedans, la tient ou la dispute.
func _check_hill(arena_match: ArenaMatch) -> void:
	var rules: HillRules = arena_match._rules as HillRules
	var held: float = 0.0
	for car: Car in rules._times:
		held += rules._times[car]
	print("INFO  zone tenue %.1f s en %.1f s" % [held, rules.elapsed])
	_check(held > 0.5, "personne ne rejoint la zone")
	var place: Vector3 = rules._zone.position
	rules._move_count = 1
	_check(rules._find_place().distance_to(place) > 5.0, "la zone reste sur place")
	rules._move_count = 0
	var before: float = rules._times[arena_match.player_car]
	arena_match.player_car.place_at(rules._zone.global_transform)
	for car: Car in rules._times:
		if car != arena_match.player_car and rules._zone.holds(car):
			arena_match._bring_back(car)
	await create_timer(0.3).timeout
	_check(rules._is_disputed or rules._times[arena_match.player_car] > before, "zone non comptée")


## Une Tumbler adverse frappe la voiture qui roule à côté d'elle.
func _check_rival_tumbler(session: GameSession) -> void:
	var rivals: Array[Car] = session._cars.filter(func(car: Car) -> bool:
		return car != session.player_car and car.specs.ram_impulse > 0.0)
	_check(rivals.size() == 1, "%d Tumbler adverses" % rivals.size())
	if rivals.is_empty() or rivals[0].is_held or session.player_car.is_retired:
		return
	var rival: Car = rivals[0]
	var hits: Array[Car] = []
	rival.ram.struck.connect(func(target: Car) -> void: hits.append(target))
	# Le bélier vise la voiture la plus proche : les autres ne comptent plus.
	for car: Car in session._cars:
		car.is_held = car != rival and car != session.player_car
	var place: Transform3D = rival.global_transform
	place.origin -= Vector3.UP * rival.specs.center_of_mass_height
	# À l'arrêt aussi : lancée, elle serait déjà loin quand le bélier part.
	rival.place_at(place)
	# Du côté libre : contre un mur, le bélier prendrait appui dessus au lieu de frapper.
	var left: Vector3 = place.basis.x
	var eye: Vector3 = rival.global_position
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			eye, eye + left * 5.0, 1)
	var is_left_free: bool = session.get_world_3d().direct_space_state.intersect_ray(
			query).is_empty()
	place.origin += left * (2.7 if is_left_free else -2.7)
	session.player_car.place_at(place)
	rival.ram.charge = 1.0
	await create_timer(0.5).timeout
	_check(session.player_car in hits, "la Tumbler adverse garde son bélier")


func _wait_results(results: ResultsScreen) -> void:
	var waited: float = 0.0
	while not results.visible and waited < RESULTS_TIMEOUT:
		await create_timer(0.25).timeout
		waited += 0.25
	_check(results.visible, "résultats jamais affichés")


func _has_moved(race: Race) -> bool:
	return race.config.opponents.is_empty() or race.trackers.any(
			func(tracker: LapTracker) -> bool:
				return tracker.car != race.player_car and tracker.car.linear_velocity.length() > 3.0)


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures.append(text)
