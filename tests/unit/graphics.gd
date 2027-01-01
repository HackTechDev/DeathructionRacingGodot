extends "res://tests/test_case.gd"
## Panneau des effets graphiques : chaque touche commande son effet, et l'état est gardé.

var _received: Array[bool] = []


func test_key_toggles_its_effect() -> void:
	_forget()
	GraphicsDebug.declare(KEY_0, "Essai", _receive)
	GraphicsDebug.toggle(KEY_0)
	GraphicsDebug.toggle(KEY_1)
	equal(_received, [true, false] as Array[bool], "états reçus")
	_forget()


func test_state_survives_a_new_scene() -> void:
	_forget()
	GraphicsDebug.declare(KEY_2, "Essai", _receive, false)
	GraphicsDebug.toggle(KEY_2)
	GraphicsDebug.declare(KEY_2, "Essai", _receive, false)
	equal(_received, [false, true, true] as Array[bool], "états reçus")
	_forget()


func test_lost_effect_is_ignored() -> void:
	_forget()
	var node: Node = Node.new()
	GraphicsDebug.declare(KEY_3, "Essai", node.set_process)
	node.free()
	GraphicsDebug.toggle(KEY_3)
	check(GraphicsDebug._states[2], "un effet disparu a changé d'état")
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


func _receive(is_on: bool) -> void:
	_received.append(is_on)


func _forget() -> void:
	_received.clear()
	GraphicsDebug._titles.clear()
	GraphicsDebug._switches.clear()
	GraphicsDebug._states.clear()
