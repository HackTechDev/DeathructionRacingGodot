class_name Copilot
extends RefCounted
## Carnet de notes d'un circuit : ses virages et ses bosses, à annoncer avant d'y arriver.

enum Kind { FAST, MEDIUM, TIGHT, HAIRPIN, CREST }

const NAMES: PackedStringArray = ["Rapide", "Virage", "Serré", "Épingle", "Bosse"]
## Rayon le plus grand de chaque sorte de virage (m).
const RADII: Array[float] = [110.0, 60.0, 32.0, 24.0]
## Une épingle fait presque demi-tour (rad).
const HAIRPIN_ANGLE: float = 2.1
## Un coude plus léger que cela ne se dit pas (rad).
const MIN_ANGLE: float = 0.3
## Bosse qui déleste une voiture lancée (1/m).
const CREST_CURVATURE: float = 0.016
## Deux courbes de même sens plus proches que cela n'en font qu'une (m).
const MERGE_DISTANCE: float = 10.0
## Annonce en avance de ce temps (s), dans ces limites (m).
const LEAD_TIME: float = 3.6
const LEAD_DISTANCES: Vector2 = Vector2(35.0, 150.0)
## Le virage suivant est ajouté s'il s'enchaîne aussitôt (m).
const CHAIN_DISTANCE: float = 35.0


class Note:
	var kind: Kind
	## Début et fin, depuis la ligne (m).
	var start: float
	var end: float
	## 1 = à gauche, -1 = à droite, 0 = tout droit.
	var side: int
	## Angle total du virage (rad).
	var angle: float

	func text() -> String:
		if side == 0:
			return NAMES[kind]
		return "%s %s" % [NAMES[kind], "gauche" if side > 0 else "droite"]


## Dans l'ordre du parcours.
var notes: Array[Note] = []

var _length: float


func _init(line: TrackLine) -> void:
	_length = line.length
	_note_turns(line)
	_note_crests(line)
	notes.sort_custom(func(a: Note, b: Note) -> bool: return a.start < b.start)


## Note à annoncer à cette distance de la ligne (m) et à cette vitesse (m/s), ou null.
func next_note(offset: float, speed: float) -> Note:
	var lead: float = clampf(speed * LEAD_TIME, LEAD_DISTANCES.x, LEAD_DISTANCES.y)
	var best: Note = null
	var nearest: float = lead
	for note: Note in notes:
		var gap: float = distance_to(note, offset)
		if gap >= 0.0 and gap < nearest:
			nearest = gap
			best = note
	return best


func distance_to(note: Note, offset: float) -> float:
	return wrapf(note.start - offset, -_length * 0.5, _length * 0.5)


## Ce que dit le copilote : distance, et virage qui s'enchaîne.
func announcement(note: Note, offset: float) -> String:
	# À la dizaine : au mètre près, le texte défilerait trop vite pour être lu.
	var meters: int = roundi(distance_to(note, offset) / 10.0) * 10
	var text: String = "%s, %d m" % [note.text(), meters] if meters > 0 else note.text()
	var following: Note = notes[(notes.find(note) + 1) % notes.size()]
	var gap: float = fposmod(following.start - note.end, _length)
	if following != note and gap < CHAIN_DISTANCE:
		text += "\npuis %s" % following.text().to_lower()
	return text


func _note_turns(line: TrackLine) -> void:
	var threshold: float = 1.0 / RADII[Kind.FAST]
	var first: int = _straight_index(line, threshold)
	var note: Note = null
	var strongest: float = 0.0
	for i: int in range(first, first + line.count):
		var curvature: float = line.curvatures[i % line.count]
		if absf(curvature) < threshold:
			continue
		var place: float = i * line.spacing
		if line.course > 0.0 and fposmod(place, line.length) > line.course:
			continue
		if not note or note.side != int(signf(curvature)) or place - note.end > MERGE_DISTANCE:
			_keep(note, strongest)
			note = Note.new()
			note.side = int(signf(curvature))
			note.start = place
			strongest = 0.0
		note.end = place
		note.angle += absf(curvature) * line.spacing
		strongest = maxf(strongest, absf(curvature))
	_keep(note, strongest)


## Échantillon hors d'un virage : partir du milieu d'une courbe la couperait en deux.
func _straight_index(line: TrackLine, threshold: float) -> int:
	for i: int in line.count:
		if absf(line.curvatures[i]) < threshold:
			return i
	return 0


func _keep(note: Note, curvature: float) -> void:
	if not note or note.angle < MIN_ANGLE:
		return
	var radius: float = 1.0 / curvature
	note.kind = Kind.FAST
	if radius < RADII[Kind.HAIRPIN] and note.angle > HAIRPIN_ANGLE:
		note.kind = Kind.HAIRPIN
	elif radius < RADII[Kind.TIGHT]:
		note.kind = Kind.TIGHT
	elif radius < RADII[Kind.MEDIUM]:
		note.kind = Kind.MEDIUM
	note.start = fposmod(note.start, _length)
	note.end = fposmod(note.end, _length)
	notes.append(note)


func _note_crests(line: TrackLine) -> void:
	for i: int in line.count:
		var crest: float = line.crests[i]
		if crest < CREST_CURVATURE or crest < line.crests[i - 1] \
				or crest <= line.crests[(i + 1) % line.count]:
			continue
		if line.course > 0.0 and i * line.spacing > line.course:
			continue
		var note: Note = Note.new()
		note.kind = Kind.CREST
		note.start = i * line.spacing
		note.end = note.start
		notes.append(note)
