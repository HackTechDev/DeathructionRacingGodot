class_name MusicBank
extends RefCounted
## Musiques en boucle, composées note par note. Le calcul prend environ une seconde : il
## se fait à part, sans bloquer le jeu, et une seule fois par lancement. Sur le web, qui
## n'a pas de fils d'exécution, il avance un peu à chaque image.

enum Tune { MENU, RACE, RIDE, NEON, TROPIC, CHROME }

const RATE: int = SoundBank.SAMPLE_RATE
const BEATS_PER_BAR: int = 4
## Notes en demi-tons au-dessus du la grave (55 Hz) : la mineur, ou do majeur en balade.
const ROOT_FREQUENCY: float = 55.0
## Tableaux ordinaires : Godot 4.7 relit mal un tableau compact dans une constante typée.
const RACE_CHORDS: Array[Array] = [
	[0, 3, 7], [0, 3, 7], [8, 12, 15], [10, 14, 17], [0, 3, 7], [5, 8, 12], [8, 12, 15], [7, 11, 14],
]
const MENU_CHORDS: Array[Array] = [
	[0, 3, 7], [8, 12, 15], [3, 7, 10], [10, 14, 17],
]
## Accords de septième : fa, do, la mineur, sol.
const RIDE_CHORDS: Array[Array] = [
	[8, 12, 15, 19], [3, 7, 10, 14], [0, 3, 7, 10], [10, 14, 17, 21],
]
## Balade en ville : la mineur, fa, do, sol, puis fa, sol, la mineur.
const NEON_CHORDS: Array[Array] = [
	[0, 3, 7, 12], [8, 12, 15, 20], [3, 7, 10, 15], [10, 14, 17, 22],
	[8, 12, 15, 20], [10, 14, 17, 22], [0, 3, 7, 12], [0, 3, 7, 10],
]
## Mélodie, en demi-tons, une note par temps ; -1 = silence.
const NEON_LEAD: PackedInt32Array = [
	12, -1, 15, 19, 20, -1, 19, 15, 22, -1, 19, -1, 17, 14, 17, -1,
	15, -1, 20, 19, 17, -1, 22, 26, 24, -1, -1, 19, 15, -1, 12, -1,
]
## Rang de la note jouée dans l'accord, par double croche ; -1 = silence.
const RACE_RIFF: PackedInt32Array = [0, -1, 1, 2, -1, 1, 0, 2, -1, 0, 1, -1, 2, 1, -1, 2]
const MENU_RIFF: PackedInt32Array = [0, -1, -1, 1, -1, -1, 2, -1, 1, -1, -1, 2, -1, -1, 1, -1]
const NEON_RIFF: PackedInt32Array = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 3, 2, 1]
const RIDE_RIFF: PackedInt32Array = [0, -1, -1, 2, -1, -1, 1, -1, -1, 3, -1, -1, 2, -1, -1, -1]

## Radio des îles : do, fa, sol, en majeur.
const TROPIC_CHORDS: Array[Array] = [
	[3, 7, 10, 15], [8, 12, 15, 20], [10, 14, 17, 22], [3, 7, 10, 15],
	[0, 3, 7, 12], [8, 12, 15, 20], [10, 14, 17, 20], [3, 7, 10, 15],
]
const TROPIC_RIFF: PackedInt32Array = [3, -1, 2, 3, -1, 1, -1, 2, 3, -1, 1, 2, -1, 0, 1, -1]
const TROPIC_LEAD: PackedInt32Array = [
	-1, 15, 19, 22, 20, -1, 19, 15, 17, -1, 22, 17, 19, -1, 15, -1,
	12, 15, 19, -1, 20, 24, 20, 19, 22, -1, 20, 17, 15, -1, -1, -1,
]
## Radio rapide : la mineur, sol, fa, mi.
const CHROME_CHORDS: Array[Array] = [
	[0, 3, 7, 12], [0, 3, 7, 12], [10, 14, 17, 22], [10, 14, 17, 22],
	[8, 12, 15, 20], [8, 12, 15, 20], [7, 11, 14, 19], [7, 11, 14, 17],
]
const CHROME_RIFF: PackedInt32Array = [0, -1, 3, -1, 2, -1, 3, 1, 0, -1, 3, -1, 2, 1, 3, 2]
const CHROME_LEAD: PackedInt32Array = [
	24, -1, 22, 19, -1, 19, 22, -1, 22, -1, 19, 17, -1, 14, 17, -1,
	20, -1, 19, 15, -1, 15, 20, -1, 19, -1, 23, -1, 26, 23, 19, -1,
]

## Temps de calcul par image quand il n'y a pas de fils d'exécution (ms).
const SLICE: int = 6

static var _has_threads: bool = OS.has_feature("threads")
static var _slice_start: int = 0
static var _streams: Dictionary[int, AudioStreamWAV] = {}
static var _tasks: Dictionary[int, int] = {}


## Lance la composition si elle n'est pas faite. Renvoie null tant qu'elle n'est pas prête.
static func request(tune: Tune) -> AudioStreamWAV:
	if _streams.has(tune):
		return _streams[tune]
	if not _tasks.has(tune):
		if _has_threads:
			_tasks[tune] = WorkerThreadPool.add_task(_compose.bind(tune))
		else:
			_tasks[tune] = 0
			_compose(tune)
	elif _has_threads and WorkerThreadPool.is_task_completed(_tasks[tune]):
		WorkerThreadPool.wait_for_task_completion(_tasks[tune])
		return _streams[tune]
	return null


static func _compose(tune: Tune) -> void:
	var samples: PackedFloat32Array
	match tune:
		Tune.RACE:
			samples = await _race()
		Tune.RIDE:
			samples = await _ride()
		Tune.NEON:
			samples = await _neon()
		Tune.TROPIC:
			samples = await _station(108.0, TROPIC_CHORDS, TROPIC_RIFF, TROPIC_LEAD,
					[0, 8], [4, 12], [0, 3, 6, 10, 12], 7.0)
		Tune.CHROME:
			samples = await _station(126.0, CHROME_CHORDS, CHROME_RIFF, CHROME_LEAD,
					[0, 4, 8, 12], [4, 12], [2, 3, 6, 7, 10, 11, 14, 15], 4.0)
		_:
			samples = await _menu()
	_streams[tune] = SoundBank.to_stream(samples, true)
	# Le menu laisse le temps de préparer la musique de la course.
	if not _has_threads and tune == Tune.MENU:
		request(Tune.RACE)


## Rend la main au jeu si le calcul a assez duré. Sans effet dans un fil séparé.
static func _breathe() -> void:
	if _has_threads or Time.get_ticks_msec() - _slice_start < SLICE:
		return
	await (Engine.get_main_loop() as SceneTree).process_frame
	_slice_start = Time.get_ticks_msec()


static func _race() -> PackedFloat32Array:
	var beat: int = roundi(RATE * 60.0 / 134.0)
	var bars: int = RACE_CHORDS.size() * 2
	var mix: PackedFloat32Array = _silence(beat * BEATS_PER_BAR * bars)
	var kick: PackedFloat32Array = _kick()
	var snare: PackedFloat32Array = _noise_hit(0.14, 26.0)
	var hat: PackedFloat32Array = _noise_hit(0.04, 90.0)
	for bar: int in bars:
		var start: int = bar * BEATS_PER_BAR * beat
		var chord: Array = RACE_CHORDS[bar % RACE_CHORDS.size()]
		var bass: PackedFloat32Array = _pluck(chord[0] as int, 0.19, 9.0, 6)
		for step: int in 16:
			await _breathe()
			var at: int = start + floori(step * beat / 4.0)
			if step % 4 == 0:
				_add(mix, kick, at, 0.9)
			if step % 8 == 4:
				_add(mix, snare, at, 0.38)
			if step % 2 == 0:
				_add(mix, hat, at, 0.16)
				_add(mix, bass, at, 0.5)
		# La seconde moitié ajoute la mélodie.
		if bar >= RACE_CHORDS.size():
			await _add_riff(mix, start, beat, chord, RACE_RIFF, 24, 0.2)
		else:
			await _add_riff(mix, start, beat, chord, MENU_RIFF, 12, 0.16)
	return mix


static func _menu() -> PackedFloat32Array:
	var beat: int = roundi(RATE * 60.0 / 92.0)
	var bars: int = MENU_CHORDS.size() * 2
	var mix: PackedFloat32Array = _silence(beat * BEATS_PER_BAR * bars)
	for bar: int in bars:
		var start: int = bar * BEATS_PER_BAR * beat
		var chord: Array = MENU_CHORDS[bar % MENU_CHORDS.size()]
		for note: int in chord:
			await _breathe()
			_add(mix, _pad(note + 12, float(beat) * BEATS_PER_BAR / RATE), start, 0.16)
		for half: int in 2:
			await _breathe()
			_add(mix, _pluck(chord[0] as int, 0.9, 3.0, 3), start + half * beat * 2, 0.4)
		await _add_riff(mix, start, beat, chord, MENU_RIFF, 24, 0.14 if bar < 4 else 0.2)
	return mix


## Balade : nappes lentes, basse ronde et guitare qui s'égrène. Aucune percussion.
static func _ride() -> PackedFloat32Array:
	var beat: int = roundi(RATE * 60.0 / 74.0)
	var bars: int = RIDE_CHORDS.size() * 2
	var mix: PackedFloat32Array = _silence(beat * BEATS_PER_BAR * bars)
	for bar: int in bars:
		var start: int = bar * BEATS_PER_BAR * beat
		var chord: Array = RIDE_CHORDS[bar % RIDE_CHORDS.size()]
		for note: int in chord:
			await _breathe()
			# Les nappes se chevauchent : un accord fond dans le suivant.
			_add(mix, _pad(note + 12, float(beat) * (BEATS_PER_BAR + 1.5) / RATE), start, 0.12)
		for half: int in 2:
			await _breathe()
			_add(mix, _pluck(chord[0] as int, 1.4, 2.2, 2), start + half * beat * 2, 0.34)
		await _add_riff(mix, start, beat, chord, RIDE_RIFF, 24, 0.13)
		if bar >= RIDE_CHORDS.size():
			await _breathe()
			_add(mix, _pluck((chord[3 if bar % 2 == 0 else 2] as int) + 36, 1.6, 2.4, 3),
					start + beat * 2, 0.12)
	return mix


## Balade en ville : basse de synthétiseur en croches, arpège, batterie électronique, puis
## une mélodie sur la seconde moitié.
static func _neon() -> PackedFloat32Array:
	var beat: int = roundi(RATE * 60.0 / 98.0)
	var bars: int = NEON_CHORDS.size() * 2
	var mix: PackedFloat32Array = _silence(beat * BEATS_PER_BAR * bars)
	var kick: PackedFloat32Array = _kick()
	# Caisse claire à longue traîne, coupée net.
	var snare: PackedFloat32Array = _noise_hit(0.26, 9.0)
	var hat: PackedFloat32Array = _noise_hit(0.04, 90.0)
	for bar: int in bars:
		var start: int = bar * BEATS_PER_BAR * beat
		var chord: Array = NEON_CHORDS[bar % NEON_CHORDS.size()]
		for note: int in chord:
			await _breathe()
			_add(mix, _pad(note + 12, float(beat) * (BEATS_PER_BAR + 0.7) / RATE), start, 0.055)
		var bass: PackedFloat32Array = _pluck(chord[0] as int, 0.26, 6.0, 7)
		for step: int in 16:
			await _breathe()
			var at: int = start + floori(step * beat / 4.0)
			if step % 8 == 0 or step == 10:
				_add(mix, kick, at, 0.7)
			if step % 8 == 4:
				_add(mix, snare, at, 0.26)
			if step % 2 == 0:
				_add(mix, hat, at, 0.1)
				_add(mix, bass, at, 0.4)
		await _add_riff(mix, start, beat, chord, NEON_RIFF, 24, 0.085)
		if bar < NEON_CHORDS.size():
			continue
		for step: int in BEATS_PER_BAR:
			var note: int = NEON_LEAD[(bar - NEON_CHORDS.size()) * BEATS_PER_BAR + step]
			if note >= 0:
				await _breathe()
				_add(mix, _pluck(note + 24, 0.95, 2.6, 5), start + step * beat, 0.15)
	return mix


## Station de radio. Grosse caisse, caisse claire et basse : doubles croches où elles jouent.
## `softness` : amorti de la mélodie, une note sèche ou tenue.
static func _station(
		tempo: float, chords: Array[Array], riff: PackedInt32Array, lead: PackedInt32Array,
		kicks: Array[int], snares: Array[int], basses: Array[int], softness: float
) -> PackedFloat32Array:
	var beat: int = roundi(RATE * 60.0 / tempo)
	var bars: int = chords.size() * 2
	var mix: PackedFloat32Array = _silence(beat * BEATS_PER_BAR * bars)
	var kick: PackedFloat32Array = _kick()
	var snare: PackedFloat32Array = _noise_hit(0.16, 18.0)
	var hat: PackedFloat32Array = _noise_hit(0.05, 70.0)
	for bar: int in bars:
		var start: int = bar * BEATS_PER_BAR * beat
		var chord: Array = chords[bar % chords.size()]
		for note: int in chord:
			await _breathe()
			_add(mix, _pad(note + 12, float(beat) * (BEATS_PER_BAR + 0.5) / RATE), start, 0.045)
		var bass: PackedFloat32Array = _pluck(chord[0] as int, 0.24, 7.0, 6)
		for step: int in 16:
			await _breathe()
			var at: int = start + floori(step * beat / 4.0)
			if step in kicks:
				_add(mix, kick, at, 0.72)
			if step in snares:
				_add(mix, snare, at, 0.26)
			if step in basses:
				_add(mix, bass, at, 0.42)
			_add(mix, hat, at, 0.1 if step % 4 == 2 else 0.035)
		await _add_riff(mix, start, beat, chord, riff, 24, 0.1)
		if bar < chords.size():
			continue
		for step: int in BEATS_PER_BAR:
			var note: int = lead[(bar - chords.size()) * BEATS_PER_BAR + step]
			if note >= 0:
				await _breathe()
				_add(mix, _pluck(note + 24, 0.7, softness, 4), start + step * beat, 0.16)
	return mix


static func _add_riff(
		mix: PackedFloat32Array, start: int, beat: int, chord: Array,
		riff: PackedInt32Array, transpose: int, gain: float
) -> void:
	var notes: Array[PackedFloat32Array] = []
	for note: int in chord:
		await _breathe()
		notes.append(_pluck(note + transpose, 0.3, 10.0, 4))
	for step: int in riff.size():
		if riff[step] >= 0:
			await _breathe()
			_add(mix, notes[riff[step]], start + floori(step * beat / 4.0), gain)


static func _silence(count: int) -> PackedFloat32Array:
	var samples: PackedFloat32Array = []
	samples.resize(count)
	# `resize` ne met pas à zéro.
	samples.fill(0.0)
	return samples


## Ajoute une note ; ce qui dépasse la fin revient au début de la boucle.
static func _add(mix: PackedFloat32Array, note: PackedFloat32Array, at: int, gain: float) -> void:
	var count: int = mix.size()
	for i: int in note.size():
		mix[(at + i) % count] += note[i] * gain


static func _frequency(note: int) -> float:
	return ROOT_FREQUENCY * pow(2.0, note / 12.0)


## Corde pincée : `partials` harmoniques qui s'éteignent d'autant plus vite.
static func _pluck(
		note: int, duration: float, decay: float, partials: int
) -> PackedFloat32Array:
	var samples: PackedFloat32Array = _silence(roundi(duration * RATE))
	var pulse: float = TAU * _frequency(note) / RATE
	for i: int in samples.size():
		var time: float = float(i) / RATE
		var value: float = 0.0
		for partial: int in range(1, partials + 1):
			value += sin(pulse * partial * i) / partial * exp(-time * decay * (0.6 + 0.4 * partial))
		samples[i] = value * minf(time * 300.0, 1.0) * minf((duration - time) * 60.0, 1.0)
	return samples


## Nappe : deux sons légèrement désaccordés, qui montent et descendent doucement.
static func _pad(note: int, duration: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = _silence(roundi(duration * RATE))
	var pulse: float = TAU * _frequency(note) / RATE
	for i: int in samples.size():
		var swell: float = sin(PI * i / samples.size())
		samples[i] = (sin(pulse * i) + sin(pulse * 1.005 * i) + 0.3 * sin(pulse * 2.0 * i)) \
				* sqrt(swell)
	return samples


static func _kick() -> PackedFloat32Array:
	var samples: PackedFloat32Array = _silence(roundi(0.2 * RATE))
	var phase: float = 0.0
	for i: int in samples.size():
		var time: float = float(i) / RATE
		phase += TAU * (48.0 + 130.0 * exp(-time * 40.0)) / RATE
		samples[i] = sin(phase) * exp(-time * 14.0)
	return samples


static func _noise_hit(duration: float, decay: float) -> PackedFloat32Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 5
	var samples: PackedFloat32Array = _silence(roundi(duration * RATE))
	for i: int in samples.size():
		samples[i] = random.randf_range(-1.0, 1.0) * exp(-float(i) / RATE * decay)
	return samples
