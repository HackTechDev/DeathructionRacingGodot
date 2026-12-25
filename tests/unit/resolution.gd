extends "res://tests/test_case.gd"
## Résolution du jeu : choix proposés, taille de la fenêtre et finesse en plein écran.

const SCREEN: Vector2i = Vector2i(1920, 1200)


func test_choices_fit_the_screen() -> void:
	equal(GameResolution.heights(SCREEN), PackedInt32Array([0, 540, 720, 900, 1080]), "choix proposés")
	equal(GameResolution.name_of(900), "1600 × 900", "nom d'une résolution")


func test_window_and_fullscreen() -> void:
	var before: int = GameResolution.height
	GameResolution.height = GameResolution.AUTOMATIC
	equal(GameResolution.window_size(SCREEN, Vector2i.ZERO), Vector2i(1280, 720), "fenêtre automatique")
	equal(GameResolution.render_scale(SCREEN, true), 1.0, "plein écran automatique")
	GameResolution.height = 1080
	equal(GameResolution.window_size(Vector2i(1920, 1080), Vector2i(0, 37)), Vector2i(1920, 1043),
			"fenêtre plus haute que l'écran")
	equal(GameResolution.render_scale(SCREEN, true), 0.9, "finesse en plein écran")
	equal(GameResolution.render_scale(SCREEN, false), 1.0, "finesse en fenêtre")
	GameResolution.height = before


func test_bad_saved_value_is_ignored() -> void:
	var before: int = GameResolution.height
	GameResolution.restore(123)
	equal(GameResolution.height, GameResolution.AUTOMATIC, "valeur inconnue")
	GameResolution.restore(900)
	equal(GameResolution.height, 900, "valeur connue")
	GameResolution.height = before
