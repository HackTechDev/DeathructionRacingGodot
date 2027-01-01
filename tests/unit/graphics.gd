extends "res://tests/test_case.gd"
## Panneau des effets graphiques : chaque touche commande son effet, et l'état est gardé.

var _received: Array[bool] = []


func test_key_toggles_its_effect() -> void:
	_forget()
	GraphicsDebug.declare(KEY_1, "Essai", _receive)
	GraphicsDebug.toggle(KEY_1)
	GraphicsDebug.toggle(KEY_2)
	equal(_received, [true, false] as Array[bool], "états reçus")
	_forget()


func test_state_survives_a_new_scene() -> void:
	_forget()
	GraphicsDebug.declare(KEY_2, "Essai", _receive)
	GraphicsDebug.toggle(KEY_2)
	GraphicsDebug.declare(KEY_2, "Essai", _receive)
	equal(_received, [true, false, false] as Array[bool], "états reçus")
	_forget()


func test_lost_effect_is_ignored() -> void:
	_forget()
	var node: Node = Node.new()
	GraphicsDebug.declare(KEY_3, "Essai", node.set_process)
	node.free()
	GraphicsDebug.toggle(KEY_3)
	check(GraphicsDebug._states[2] == 1, "un effet disparu a changé d'état")
	_forget()


## Le soleil peint éclaire du même côté que la lumière, et bien plus que le blanc.
func test_painted_sun_is_where_the_light_comes_from() -> void:
	var sky: SkyPreset = SkyPreset.new()
	sky.cloud_cover = 0.0
	var image: Image = HdrPanorama.paint(sky, 64)
	var brightest: Vector2i = Vector2i.ZERO
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).r > image.get_pixelv(brightest).r:
				brightest = Vector2i(x, y)
	check(image.get_pixelv(brightest).r > 2.0, "soleil trop pâle")
	var tilt: float = PI * (brightest.y + 0.5) / image.get_height()
	var turn: float = TAU * (brightest.x + 0.5) / image.get_width()
	var way: Vector3 = Vector3(sin(turn) * sin(tilt), cos(tilt), -cos(turn) * sin(tilt))
	var sun: Node3D = Node3D.new()
	sun.rotation_degrees = Vector3(-sky.sun_elevation, sky.sun_azimuth, 0.0)
	check(way.dot(sun.basis.z) > 0.99, "soleil mal placé : %s" % way)
	sun.free()


func test_photo_is_dropped_between_two_skies() -> void:
	var sky: SkyPreset = SkyPreset.new()
	sky.panorama = PlaceholderTexture2D.new()
	check(sky.mixed(SkyPreset.new(), 0.0).panorama != null, "photo perdue")
	check(sky.mixed(SkyPreset.new(), 0.5).panorama == null, "photo gardée")


## Chaque objet reçoit son matériau du moment, et retrouve exactement l'ancien.
func test_materials_switch_both_ways() -> void:
	var before: bool = SurfaceLook.is_realistic
	var livery: CarLivery = CarLivery.new()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	var mesh: ArrayMesh = SceneryKit.building()
	var wanted: Array[float] = [CarLivery.FINISHES[0].y, CarLivery.REAL_FINISHES[0].y]
	for is_on: bool in [true, false] as Array[bool]:
		SurfaceLook.is_realistic = is_on
		livery.apply_finish(paint)
		SurfaceLook.refresh_mesh(mesh)
		check(is_equal_approx(paint.roughness, wanted[int(is_on)]), "peinture inchangée")
		equal(paint.clearcoat_enabled, is_on, "vernis")
		equal(mesh.surface_get_material(0) is StandardMaterial3D, is_on, "façade")
	SurfaceLook.is_realistic = before
	equal(CarLivery.REAL_FINISHES.size(), CarLivery.Finish.size(), "finitions réalistes")


## Une lampe ne porte d'ombres qu'à partir de sa qualité, et si l'effet est actif.
func test_lamp_shadows_follow_quality_and_switch() -> void:
	var quality: Settings.Quality = Settings.quality
	var before: bool = Sun.has_shadows
	var lamp: SpotLight3D = SpotLight3D.new()
	for is_on: bool in [true, false] as Array[bool]:
		Sun.has_shadows = is_on
		for level: int in Settings.Quality.values():
			Settings.quality = level as Settings.Quality
			Sun.lend_shadows(lamp, Settings.Quality.HIGH)
			equal(lamp.shadow_enabled, is_on and level == Settings.Quality.HIGH, "ombres, qualité %d" % level)
	lamp.free()
	Settings.quality = quality
	Sun.has_shadows = before


## Format OpenGL : une pente qui descend vers le haut de l'image regarde vers le haut, en vert.
func test_normal_maps_point_up() -> void:
	var height: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in 16:
		height.fill_rect(Rect2i(0, y, 16, 1), Color.WHITE * (y / 16.0))
	var normal: Color = SurfaceRelief.to_normal_map(height).get_pixel(8, 8)
	check(normal.g > 0.55, "format DirectX : vert %.2f" % normal.g)
	check(normal.b > 0.5, "normale retournée")


## Coupé, aucun relief ne reste, pas même celui de détail.
func test_relief_switch_covers_details() -> void:
	var before: bool = SurfaceRelief.is_on
	var road: StandardMaterial3D = RoadMaterial.BASE.duplicate()
	for is_on: bool in [false, true] as Array[bool]:
		SurfaceRelief.is_on = is_on
		SurfaceRelief._apply(road) if road.has_meta(SurfaceRelief.DETAIL_META) else SurfaceRelief.follow(road)
		equal(road.detail_normal != null, is_on, "relief de détail")
		equal(road.normal_enabled, is_on, "relief")
	SurfaceRelief.is_on = before


## Route et murs : chaque tangente suit U, et le haut de l'image suit -V.
func test_road_and_walls_have_tangents() -> void:
	var track: Track = (load("res://scenes/tracks/montagne.tscn") as PackedScene).instantiate()
	var line: TrackLine = TrackLine.new((track.get_node(^"Centerline") as Path3D).curve, 4.0, true)
	var white: Callable = func(_index: int) -> Color: return Color.WHITE
	for profile: PackedVector2Array in [
			PackedVector2Array([Vector2(6.0, 0.0), Vector2(-6.0, 0.0)]),
			PackedVector2Array([Vector2(8.0, 0.0), Vector2(8.0, 1.0), Vector2(7.6, 1.0), Vector2(7.6, 0.0)]),
			PackedVector2Array([Vector2(-7.6, 0.0), Vector2(-7.6, 1.0), Vector2(-8.0, 1.0), Vector2(-8.0, 0.0)]),
	] as Array[PackedVector2Array]:
		_check_tangents(TrackStrip.build(line, profile, white).surface_get_arrays(0))
	track.free()


func _check_tangents(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	check(arrays[Mesh.ARRAY_TANGENT] != null, "pas de tangentes")
	if arrays[Mesh.ARRAY_TANGENT] == null:
		return
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var wrong: int = 0
	for i: int in range(0, points.size(), 3):
		var sides: Array[Vector3] = [points[i + 1] - points[i], points[i + 2] - points[i]]
		var steps: Array[Vector2] = [uvs[i + 1] - uvs[i], uvs[i + 2] - uvs[i]]
		var area: float = steps[0].cross(steps[1])
		var along_u: Vector3 = (sides[0] * steps[1].y - sides[1] * steps[0].y) / area
		var along_v: Vector3 = (sides[1] * steps[0].x - sides[0] * steps[1].x) / area
		var tangent: Vector3 = Vector3(tangents[i * 4], tangents[i * 4 + 1], tangents[i * 4 + 2])
		var up: Vector3 = normals[i].cross(tangent) * tangents[i * 4 + 3]
		if absf(area) < 1e-6 or tangent.dot(along_u.normalized()) < 0.9 or up.dot(-along_v.normalized()) < 0.9:
			wrong += 1
	equal(wrong, 0, "triangles mal orientés sur %d" % [points.size() / 3.0])


## Découpe nette, visible des deux côtés, et réductions qui ne dégarnissent pas les arbres.
func test_cutout_materials() -> void:
	for material: StandardMaterial3D in [CutoutArt.foliage(), CutoutArt.fence()] as Array[StandardMaterial3D]:
		equal(material.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "découpe")
		equal(material.cull_mode, BaseMaterial3D.CULL_DISABLED, "deux faces")
		check(material.albedo_texture.get_image().has_mipmaps(), "pas de mipmaps")
	var limit: float = CutoutArt.FOLIAGE.alpha_scissor_threshold
	var image: Image = CutoutArt.foliage().albedo_texture.get_image()
	var full: float = _filled_share(image, 0, limit)
	check(full > 0.25 and full < 0.75, "image pleine à %.2f" % full)
	for level: int in [2, 4] as Array[int]:
		check(absf(_filled_share(image, level, limit) - full) < 0.08, "réduction %d dégarnie" % level)


func _filled_share(image: Image, level: int, limit: float) -> float:
	var data: PackedByteArray = image.get_data()
	var start: int = image.get_mipmap_offset(level)
	var end: int = image.get_mipmap_offset(level + 1)
	var filled: int = 0
	for i: int in range(start + 3, end, 4):
		filled += int(data[i] >= limit * 255.0)
	return filled * 4.0 / (end - start)


## La touche échange les modèles, sans alourdir le décor ni changer sa place.
func test_cutout_switch_swaps_models() -> void:
	var before: bool = AlphaCutout.is_on
	for mesh: ArrayMesh in [SceneryNature.conifer(), SceneryNature.leafy_tree(), SceneryNature.tuft(),
			SceneryNature.bush(), CoastPlants.palm(true), CoastPlants.umbrella_pine(true),
			CoastPlants.cypress(true), CoastPlants.olive_tree(true)] as Array[ArrayMesh]:
		check(mesh.has_meta(AlphaCutout.META), "plante sans découpe")
		var batch: SceneryBatch = SceneryBatch.new(mesh, [Transform3D.IDENTITY] as Array[Transform3D], [Color.WHITE])
		AlphaCutout.is_on = true
		batch.apply_cutout()
		var cut: Mesh = batch.multimesh.mesh
		check(cut != mesh, "pas d'échange")
		check(cut.get_faces().size() <= 700 * 3, "%d triangles" % [cut.get_faces().size() / 3.0])
		check(cut.get_aabb().size.distance_to(mesh.get_aabb().size) < 2.2, "taille %s au lieu de %s" % [
				cut.get_aabb().size, mesh.get_aabb().size])
		AlphaCutout.is_on = false
		batch.apply_cutout()
		equal(batch.multimesh.mesh, mesh, "retour au modèle d'origine")
		batch.free()
	AlphaCutout.is_on = before


## La touche fait défiler les réglages, puis coupe l'effet, puis recommence.
func test_key_cycles_choices() -> void:
	var ranks: Array[int] = []
	GraphicsDebug.declare_choices(KEY_6, "Essai", ["a", "b"], func(rank: int) -> void: ranks.append(rank))
	for i: int in 3:
		GraphicsDebug.toggle(KEY_6)
	equal(ranks, [0, 1, -1, 0] as Array[int], "réglages")
	_forget()


## Chaque état du vernis se pose et s'enlève sans trace, et respecte la finition du joueur.
func test_clearcoat_presets() -> void:
	var before: ClearcoatPreset = Clearcoat.current
	var was_realistic: bool = SurfaceLook.is_realistic
	SurfaceLook.is_realistic = true
	var livery: CarLivery = CarLivery.new()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	for id: String in ["use", "mat", "neuf"]:
		Clearcoat.current = load("res://resources/clearcoats/%s.tres" % id)
		for finish: CarLivery.Finish in [CarLivery.Finish.MATTE, CarLivery.Finish.CHROME, CarLivery.Finish.GLOSS] as Array[CarLivery.Finish]:
			livery.finish = finish
			livery.apply_finish(paint)
			equal(paint.clearcoat_enabled, finish == CarLivery.Finish.GLOSS, "vernis %s" % id)
		equal(paint.clearcoat_texture != null, id == "use", "usure %s" % id)
	check(paint.clearcoat_roughness < 0.1, "vernis neuf flou")
	check(is_equal_approx(paint.roughness, CarLivery.REAL_FINISHES[0].y), "peinture restée mate")
	Clearcoat.current = null
	livery.apply_finish(paint)
	check(not paint.clearcoat_enabled, "vernis non retiré")
	Clearcoat.current = before
	SurfaceLook.is_realistic = was_realistic


## Feux arrière : plus vifs au freinage, et la nuit. Liserés et câbles ne s'allument pas.
## Un faisceau part de chaque phare du joueur.
func test_car_lights_follow_brakes_and_night() -> void:
	var before: bool = LightGlow.is_on
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	# Une voiture agrandie, née la nuit : ses faisceaux doivent quand même partir des phares.
	car.specs = load("res://resources/cars/colosse.tres")
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
	var lights: CarLights = car.get_node(^"CarLights")
	for is_on: bool in [true, false] as Array[bool]:
		LightGlow.is_on = is_on
		lights.apply_night(false)
		lights._light_lenses(false, false, true)
		var day: float = lights._tail.emission_energy_multiplier
		lights.apply_night(true)
		lights._light_lenses(false, false, true)
		var night: float = lights._tail.emission_energy_multiplier
		lights._light_lenses(true, false, true)
		check(lights._tail.emission_energy_multiplier > night * 2.0, "freinage discret")
		equal(night > day, is_on, "feux de nuit")
		lights._is_player = true
		lights._light_road(true, 18.0)
		var lit: Array[SpotLight3D] = lights._beams.filter(func(beam: SpotLight3D) -> bool: return beam.visible)
		equal(lit.size(), 2 if is_on and not lights._has_few_lights else 1, "faisceaux")
		if lit.size() == 2:
			var lamp: Node3D = car.get_node(^"Body/HeadlightLeft")
			check(lit[0].global_position.distance_to(car.pose_of(lamp).origin) < 0.2, "faisceau loin du phare")
	lights._light_lenses(false, false, true)
	check((car.get_node(^"Body/TailLightLeft") as MeshInstance3D).material_override == lights._tail, "feu sans matériau")
	check(car.get_node(^"Body/Paint/Sleeper/Work1").material_override != null, "projecteur arrière éblouissant")
	check(car.get_node(^"Body/Paint/Trunk/Stop").material_override == lights._tail, "troisième feu sans matériau")
	LightGlow.is_on = before
	car.queue_free()


## Seules les lampes dépassent le seuil, même le soleil peint reste dessous.
func test_glow_keeps_to_the_lamps() -> void:
	var before: bool = LightGlow.is_on
	var glow: LightGlow = LightGlow.new()
	var lights: CarLights = CarLights.new()
	glow._environment = Environment.new()
	glow.switch(true)
	equal(glow._environment.glow_bloom, 0.0, "bloom")
	var red: float = CarLights.TAIL.emission.srgb_to_linear().r
	check(lights.tail_brake * red > glow._environment.glow_hdr_threshold, "freinage sans halo le jour")
	check(lights.tail_day * red < glow._environment.glow_hdr_threshold, "halo permanent le jour")
	for id: String in ["midi", "matin", "couchant"]:
		var sky: SkyPreset = load("res://resources/skies/%s.tres" % id)
		check(HdrPanorama.SUN_CORE * sky.sun_energy * (1.0 - sky.cloud_cover * 0.85) < glow._environment.glow_hdr_threshold,
				"le soleil a un halo : %s" % id)
	glow.set_darkness(1.0)
	check(lights.tail_night * red > glow._environment.glow_hdr_threshold, "feux sans halo la nuit")
	glow.switch(false)
	check(not glow._environment.glow_enabled, "halo non coupé")
	glow.switch(before)
	glow.free()
	lights.free()


## Les particules sont comptées, et leur volume d'affichage suit la traînée.
func test_particles_are_limited_and_boxed() -> void:
	var before: ParticleLook.Look = ParticleLook.look
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
	var smoke: TireSmoke = car.get_node(^"TireSmoke")
	for look: ParticleLook.Look in [ParticleLook.Look.RICH, ParticleLook.Look.PLAIN, ParticleLook.Look.NONE] as Array[ParticleLook.Look]:
		ParticleLook.look = look
		smoke.apply_particles()
		equal(smoke._puffs.size(), 0 if look == ParticleLook.Look.NONE else car.wheels.size(), "bouffées")
		if look == ParticleLook.Look.RICH:
			equal(smoke._puffs[0].amount, ParticleLook.smoke_amount, "fumée sans limite")
	car.linear_velocity = Vector3(0.0, 0.0, 30.0)
	var box: AABB = smoke._trail_box(1.5)
	check(box.has_point(Vector3(0.0, 1.0, -44.0)), "traînée hors du volume")
	check(not box.has_point(Vector3(0.0, 1.0, 30.0)), "volume trop grand devant")
	ParticleLook.look = ParticleLook.Look.RICH
	var spray: SparkSpray = car.get_node(^"CarScratches/Spray")
	spray.apply_particles()
	spray.hit(Vector3.ZERO, Vector3.ZERO, Vector3.RIGHT, 0.5)
	check(spray._burst_timer <= 0.0, "étincelles pour un frôlement")
	spray.hit(Vector3.ZERO, Vector3.BACK * 20.0, Vector3.RIGHT, 4.0)
	check(spray._burst_timer > 0.0, "choc sans étincelles")
	check(spray._burst.visibility_aabb.has_point(Vector3(0.0, 0.0, 8.0)), "gerbe hors du volume")
	ParticleLook.look = before
	car.queue_free()


## Le bitume devient lisse sous la pluie, et redevient celui d'origine une fois sec.
func test_road_soaks_and_dries() -> void:
	var material: StandardMaterial3D = RoadMaterial.BASE.duplicate()
	RoadMaterial.soak(material, false, 1.0, true)
	check(material.roughness_texture != null, "pas de flaques sous la pluie")
	check(material.albedo_color.v < 0.9, "bitume mouillé trop clair")
	RoadMaterial.soak(material, false, 0.0, true)
	equal(material.roughness_texture, null, "flaques au sec")
	equal(material.roughness, RoadMaterial.BASE.roughness, "rugosité au sec")
	equal(material.normal_scale, RoadMaterial.BASE.normal_scale, "relief au sec")
	check(RoadMaterial.soak_roughness(0.5) * RoadMaterial.WET_ROUGHNESS.y <= 1.0, "rugosité hors limites")


## Les sondes ne se mettent à jour qu'une fois, tiennent dans l'atlas et ignorent les voitures.
func test_road_probes_are_cheap() -> void:
	var track: Track = (load("res://scenes/tracks/classique.tscn") as PackedScene).instantiate()
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(track)
	var probes: RoadProbes = RoadProbes.new()
	root.add_child(probes)
	probes.lay(track)
	var count: int = probes.get_child_count()
	check(count > 1 and count <= int(ProjectSettings.get_setting(
			"rendering/reflections/reflection_atlas/reflection_count")), "%d sondes" % count)
	for probe: ReflectionProbe in probes.get_children():
		equal(probe.update_mode, ReflectionProbe.UPDATE_ONCE, "mise à jour")
		check(not probe.cull_mask & CarBatch.CAR_LAYER, "voitures figées dans les reflets")
	probes.set_active(false)
	check(not probes.visible, "sondes au sec")
	probes.free()
	track.queue_free()


## La brume reste légère, et la lune n'y marque presque pas.
func test_haze_stays_thin() -> void:
	var haze: LightHaze = LightHaze.new()
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	haze._environment = Environment.new()
	haze._sun = sun
	var sky: SkyPreset = SkyPreset.new()
	sky.sun_elevation = 60.0
	haze.show_sky(sky)
	var noon: float = sun.light_volumetric_fog_energy
	sky.sun_elevation = 10.0
	haze.show_sky(sky)
	check(sun.light_volumetric_fog_energy > noon * 2.0, "soleil de midi trop présent")
	var day: float = sun.light_volumetric_fog_energy
	check(haze._environment.volumetric_fog_density < 0.02, "brume trop dense le jour")
	sky.is_night = true
	haze.show_sky(sky)
	check(haze._environment.volumetric_fog_density < 0.02, "brume trop dense la nuit")
	check(sun.light_volumetric_fog_energy < day * 0.2, "lune trop présente")
	sun.free()
	haze.free()


## Chaque niveau de qualité décide de tous les effets, et reprend la main sur les touches.
func test_quality_sets_every_effect() -> void:
	var before: Settings.Quality = Settings.quality
	for quality: int in Settings.Quality.size():
		Settings.quality = quality as Settings.Quality
		for slot: int in GraphicsDebug.KEYS.size():
			check(QualityLevels.state_of(slot) in [0, 1, 2], "état %d de l'effet %d" % [QualityLevels.state_of(slot), slot])
	_forget()
	Settings.quality = Settings.Quality.HIGH
	GraphicsDebug.follow_quality()
	GraphicsDebug.declare(KEY_0, "Essai", _receive)
	GraphicsDebug.toggle(KEY_0)
	GraphicsDebug.follow_quality()
	equal(_received, [true, false] as Array[bool], "touche oubliée sans changement de qualité")
	Settings.quality = Settings.Quality.LOW
	GraphicsDebug.follow_quality()
	Settings.quality = Settings.Quality.HIGH
	GraphicsDebug.follow_quality()
	equal(_received, [true, false, false, true] as Array[bool], "états par qualité")
	Settings.quality = before
	_forget()


func _receive(is_on: bool) -> void:
	_received.append(is_on)


func _forget() -> void:
	_received.clear()
	GraphicsDebug._titles.clear()
	GraphicsDebug._switches.clear()
	GraphicsDebug._choices.clear()
	GraphicsDebug._states.clear()
	GraphicsDebug._quality = -1


## L'herbe en volume reste entre la bordure et le mur, hors des stands ; ni sable ni neige
## n'en portent.
func test_grass_keeps_off_the_road() -> void:
	for id: String in ["classique", "huit", "montagne", "canyon", "hiver"]:
		var track: Track = (load("res://scenes/tracks/%s.tscn" % id) as PackedScene).instantiate()
		(Engine.get_main_loop() as SceneTree).root.add_child(track)
		var is_green: bool = id != "canyon" and id != "hiver"
		equal(track.is_grassy(), is_green, "%s : herbe" % id)
		equal(track._turf.get_child_count() > 0, is_green, "%s : touffes" % id)
		var edge: float = track.road_width * 0.5 + track.curb_width
		var spots: PackedVector3Array = track._turf.spots(track)
		for i: int in range(0, spots.size(), 97):
			var offset: float = track.line.closest_offset(spots[i])
			var side: float = absf(track.lateral_of(spots[i], offset))
			check(side > edge and side < track.wall_distance(), "%s : touffe à %.1f m" % [id, side])
		track.free()
