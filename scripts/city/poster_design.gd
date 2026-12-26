@tool
class_name PosterDesign
extends RefCounted
## Une affiche d'Ocean Drive, lue dans un fichier JSON : un slogan et son dessin, ou une image.

enum Decor {
	NONE, CHIP, TOKENS, TELEVISION, METAL, SITE, TRIBUNE, SUN, FLAMINGO, SAILBOAT, CAR, COCKTAIL, RADIO }

const NO_POSE: int = -1
const POSES: Dictionary[String, int] = {
	"aucune": NO_POSE, "puce": PosterHero.Pose.CHIP, "mendiant": PosterHero.Pose.BEGGING,
	"calme": PosterHero.Pose.CALM, "cornes": PosterHero.Pose.HORNS, "plan": PosterHero.Pose.PLAN,
	"orateur": PosterHero.Pose.ORATOR,
}
const DECORS: Dictionary[String, Decor] = {
	"aucun": Decor.NONE, "puce": Decor.CHIP, "jetons": Decor.TOKENS, "television": Decor.TELEVISION,
	"metal": Decor.METAL, "chantier": Decor.SITE, "tribune": Decor.TRIBUNE, "soleil": Decor.SUN,
	"flamant": Decor.FLAMINGO, "voilier": Decor.SAILBOAT, "voiture": Decor.CAR,
	"cocktail": Decor.COCKTAIL, "radio": Decor.RADIO,
}
## Décor de chaque pose, sauf avis contraire.
const POSE_DECORS: Array[Decor] = [
	Decor.CHIP, Decor.TOKENS, Decor.TELEVISION, Decor.METAL, Decor.SITE, Decor.TRIBUNE]
const MAX_LINES: int = 6
const MAX_LETTERS: int = 24
const SIZES: Vector2 = Vector2(0.4, 3.0)
const STARRED_SIZE: float = 1.4

## Lignes et leur hauteur relative, puis les mêmes pour les panneaux où le texte a toute la largeur.
var lines: PackedStringArray = []
var sizes: PackedFloat32Array = []
var broad_lines: PackedStringArray = []
var broad_sizes: PackedFloat32Array = []
var pose: int = NO_POSE
var decor: Decor = Decor.NONE
## Fond, rayons, texte et texte mis en valeur, en « #rrggbb ».
var colors: PackedStringArray = ["#c8201a", "#dd4326", "#f3e3bd", "#e9a227"]
## Image du joueur, à la place du dessin.
var picture: Image
## Distingue deux affiches, pour ne dessiner chacune qu'une fois.
var key: String = ""


## Remplit l'affiche. Renvoie ce qui ne va pas, ou rien.
func read(values: Dictionary, place: String) -> String:
	key = JSON.stringify(values).md5_text()
	if values.has("image"):
		return _read_picture(str(values["image"]), place)
	var problem: String = _read_lines(values.get("texte"), values.get("tailles"), lines, sizes)
	if problem:
		return problem
	if values.has("texte_large"):
		problem = _read_lines(values["texte_large"], values.get("tailles_large"), broad_lines, broad_sizes)
		if problem:
			return problem
	else:
		broad_lines = lines
		broad_sizes = sizes
	var pose_name: String = str(values.get("pose", "aucune")).to_lower()
	if not POSES.has(pose_name):
		return "pose « %s » inconnue" % pose_name.left(MAX_LETTERS)
	pose = POSES[pose_name]
	var decor_name: String = str(values.get("decor", "aucun")).to_lower()
	if not DECORS.has(decor_name):
		return "décor « %s » inconnu" % decor_name.left(MAX_LETTERS)
	decor = DECORS[decor_name] if values.has("decor") or pose == NO_POSE else POSE_DECORS[pose]
	return _read_colors(values)


func has_drawing() -> bool:
	return pose != NO_POSE or decor != Decor.NONE


func _read_picture(path: String, place: String) -> String:
	var full: String = PlayerFolder.find(path, place, PosterPicture.EXTENSIONS)
	if full.is_empty():
		return "%s introuvable, ou ni PNG ni JPG" % path.get_file()
	key = ("%s|%d" % [full, FileAccess.get_modified_time(full)]).md5_text()
	picture = PosterPicture.open(full)
	return "" if picture else "%s illisible ou trop grande" % path.get_file()


func _read_lines(
		texts: Variant, heights: Variant, into: PackedStringArray, into_sizes: PackedFloat32Array
) -> String:
	if texts is not Array or (texts as Array).is_empty():
		return "sans texte ni image"
	if (texts as Array).size() > MAX_LINES:
		return "%d lignes au plus" % MAX_LINES
	for text: Variant in texts as Array:
		var line: String = PosterLetters.clean(str(text))
		if line.replace("*", "").strip_edges().is_empty():
			return "une ligne est vide"
		if line.length() > MAX_LETTERS:
			return "« %s… » dépasse %d lettres" % [line.left(12), MAX_LETTERS]
		var unknown: String = PosterLetters.unknown_letter(line.replace("*", ""))
		if unknown:
			return "le signe « %s » n'existe pas" % unknown
		var height: float = STARRED_SIZE if line.begins_with("*") else 1.0
		if heights is Array and (heights as Array).size() > into.size():
			height = clampf(str(heights[into.size()]).to_float(), SIZES.x, SIZES.y)
		into.append(line)
		into_sizes.append(height)
	return ""


func _read_colors(values: Dictionary) -> String:
	var names: PackedStringArray = ["fond", "couleur_rayons", "couleur_texte", "couleur_accent"]
	for i: int in names.size():
		if values.has(names[i]):
			var color: String = html(values[names[i]])
			if color.is_empty():
				return "%s n'est pas une couleur, comme \"#c8201a\"" % names[i]
			colors[i] = color
	# Des rayons à peine plus clairs que le fond choisi.
	if values.has("fond") and not values.has("couleur_rayons"):
		colors[1] = "#" + Color(colors[0]).lightened(0.12).to_html(false)
	return ""


## Couleur « #rrggbb », ou rien si ce n'en est pas une.
static func html(value: Variant) -> String:
	var text: String = str(value).strip_edges()
	return "#" + Color.html(text).to_html(false) if Color.html_is_valid(text) else ""
