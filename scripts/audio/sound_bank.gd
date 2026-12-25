class_name SoundBank
extends RefCounted
## Sons du jeu, synthétisés au premier usage puis partagés entre les voitures.

const SAMPLE_RATE: int = 22050
## Régime auquel les boucles moteur sont enregistrées. Le lecteur ajuste la hauteur.
const ENGINE_RPM: float = 3000.0
const CYLINDERS: int = 4
const ENGINE_CYCLES: int = 6

## Faux sans affichage : personne n'écoute, et Godot laisserait des lectures ouvertes
## en quittant.
static var is_audible: bool = DisplayServer.get_name() != "headless"
static var _cache: Dictionary[String, AudioStreamWAV] = {}


## Moteur en charge : explosions franches et riches en aigus.
static func engine_load() -> AudioStreamWAV:
	return _cached("engine_load", func() -> PackedFloat32Array:
		return _engine_loop(38.0, [140.0, 310.0, 720.0], [1.0, 0.7, 0.35], 0.16), true)


## Moteur au lever de pied : plus sourd.
static func engine_coast() -> AudioStreamWAV:
	return _cached("engine_coast", func() -> PackedFloat32Array:
		return _engine_loop(60.0, [95.0, 210.0], [1.0, 0.35], 0.05), true)


static func skid() -> AudioStreamWAV:
	return _cached("skid", func() -> PackedFloat32Array:
		var hiss: PackedFloat32Array = _band_noise(1.0, 1050.0, 7.0)
		var body: PackedFloat32Array = _band_noise(1.0, 620.0, 4.0)
		return _loopable(_mix(hiss, body, 0.5)), true)


static func wind() -> AudioStreamWAV:
	return _cached("wind", func() -> PackedFloat32Array:
		return _loopable(_band_noise(1.6, 260.0, 0.8)), true)


static func rain() -> AudioStreamWAV:
	return _cached("rain", func() -> PackedFloat32Array:
		return _loopable(_mix(_band_noise(2.0, 2600.0, 0.6), _band_noise(2.0, 700.0, 0.7), 0.5)), true)


## Ressac : une vague enfle, se brise puis se retire.
static func waves() -> AudioStreamWAV:
	return _cached("waves", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = _mix(
				_band_noise(8.0, 420.0, 0.5), _band_noise(8.0, 1900.0, 0.5), 0.5)
		for i: int in samples.size():
			var part: float = fposmod(float(i) / SAMPLE_RATE, 3.5) / 3.5
			samples[i] *= 0.22 + smoothstep(0.0, 0.35, part) * pow(1.0 - part, 1.4) * 1.8
		return _loopable(samples), true)


## Cigales : un souffle aigu, haché très vite.
static func cicadas() -> AudioStreamWAV:
	return _cached("cicadas", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = _band_noise(2.0, 4600.0, 9.0)
		for i: int in samples.size():
			var time: float = float(i) / SAMPLE_RATE
			samples[i] *= 0.35 + 0.65 * absf(sin(time * 90.0)) * (0.7 + 0.3 * sin(time * 6.3))
		return _loopable(samples), true)


## Grillons : trois stridulations, puis un silence.
static func crickets() -> AudioStreamWAV:
	return _cached("crickets", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = []
		for i: int in roundi(2.4 * SAMPLE_RATE):
			var time: float = float(i) / SAMPLE_RATE
			var value: float = 0.0
			for voice: int in 3:
				var beat: float = fposmod(time + voice * 0.31, 0.8 if voice > 0 else 0.6)
				var chirp: float = absf(sin(beat * PI / 0.055)) if beat < 0.165 else 0.0
				value += sin(TAU * (3900.0 + voice * 230.0) * time) * chirp * (1.0 - 0.25 * voice)
			samples.append(value)
		return samples, true)


## Sirène à deux tons, en boucle.
static func siren() -> AudioStreamWAV:
	return _cached("siren", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = []
		var phase: float = 0.0
		# Des nombres entiers de périodes : la boucle se referme sans claquer.
		for tone: float in [435.0, 580.0] as Array[float]:
			for i: int in roundi(0.6 * SAMPLE_RATE):
				phase += tone / SAMPLE_RATE
				samples.append(sin(TAU * phase) + 0.35 * sin(TAU * phase * 3.0))
		return samples, true)


static func impact() -> AudioStreamWAV:
	return _cached("impact", _impact_samples, false)


static func gunshot() -> AudioStreamWAV:
	return _cached("gunshot", _gunshot_samples, false)


## Craquement, puis grondement qui roule et s'éloigne.
static func thunder() -> AudioStreamWAV:
	return _cached("thunder", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = _mix(_band_noise(3.2, 70.0, 0.9), _band_noise(3.2, 170.0, 0.8), 0.5)
		var crack: PackedFloat32Array = _band_noise(3.2, 1400.0, 0.7)
		for i: int in samples.size():
			var time: float = float(i) / SAMPLE_RATE
			samples[i] *= minf(time * 30.0, 1.0) * exp(-time * 1.15) * (1.0 + 0.6 * sin(time * 11.0) * sin(time * 4.3))
			samples[i] += crack[i] * exp(-time * 11.0) * 0.5
		return samples, false)


## Cloche d'un passage qui se ferme.
static func bell() -> AudioStreamWAV:
	return _cached("bell", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = []
		for i: int in roundi(0.55 * SAMPLE_RATE):
			var time: float = float(i) / SAMPLE_RATE
			var value: float = 0.0
			for partial: float in [880.0, 1310.0, 2210.0] as Array[float]:
				value += sin(TAU * partial * time) * exp(-time * 9.0) * 440.0 / partial
			samples.append(value)
		return samples, false)


## Murmure d'une foule, en boucle.
static func crowd() -> AudioStreamWAV:
	return _cached("crowd", func() -> PackedFloat32Array:
		return _loopable(_crowd_samples(3.0)), true)


## Clameur qui monte puis retombe.
static func cheer() -> AudioStreamWAV:
	return _cached("cheer", func() -> PackedFloat32Array:
		var samples: PackedFloat32Array = _crowd_samples(2.4)
		for i: int in samples.size():
			var time: float = float(i) / SAMPLE_RATE
			samples[i] *= minf(time * 5.0, 1.0) * exp(-maxf(time - 0.5, 0.0) * 1.9)
		return samples, false)


static func beep(frequency: float, duration: float) -> AudioStreamWAV:
	return _cached("beep_%d_%d" % [frequency, duration * 1000.0], func() -> PackedFloat32Array:
		return _beep_samples(frequency, duration), false)


static func _cached(key: String, synthesize: Callable, looping: bool) -> AudioStreamWAV:
	if not _cache.has(key):
		_cache[key] = to_stream(synthesize.call(), looping)
	return _cache[key]


## Chaque cylindre produit une impulsion amortie, un peu différente des autres.
## `decay` : amortissement ; `tones` et `levels` : résonances ; `grit` : part de bruit.
static func _engine_loop(
		decay: float, tones: Array[float], levels: Array[float], grit: float
) -> PackedFloat32Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	var firings: int = CYLINDERS * ENGINE_CYCLES
	# Un cycle quatre temps dure deux tours.
	var duration: float = ENGINE_CYCLES * 120.0 / ENGINE_RPM
	var count: int = roundi(duration * SAMPLE_RATE)
	var samples: PackedFloat32Array = []
	samples.resize(count)
	# `resize` ne met pas à zéro.
	samples.fill(0.0)
	var tail: int = roundi(SAMPLE_RATE * 0.05)
	for firing: int in firings:
		var start: int = roundi(float(firing) / firings * count)
		var cylinder_level: float = 1.0 + 0.14 * sin(firing % CYLINDERS * 2.3)
		cylinder_level *= random.randf_range(0.94, 1.06)
		for i: int in tail:
			var time: float = float(i) / SAMPLE_RATE
			var value: float = 0.0
			for tone: int in tones.size():
				value += sin(TAU * tones[tone] * time) * levels[tone]
			value += random.randf_range(-1.0, 1.0) * grit * exp(-time * 160.0) * 4.0
			# Repli en début de boucle : la fin s'enchaîne sans coupure.
			samples[(start + i) % count] += value * cylinder_level * exp(-time * decay)
	return samples


static func _impact_samples() -> PackedFloat32Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var samples: PackedFloat32Array = []
	for i: int in roundi(0.5 * SAMPLE_RATE):
		var time: float = float(i) / SAMPLE_RATE
		var value: float = sin(TAU * 68.0 * time) * exp(-time * 16.0) * 1.2
		value += random.randf_range(-1.0, 1.0) * exp(-time * 28.0)
		for partial: float in [410.0, 673.0, 1130.0] as Array[float]:
			value += sin(TAU * partial * time) * exp(-time * 13.0) * 0.16
		samples.append(value)
	return samples


## Claquement sec, puis souffle grave très court.
static func _gunshot_samples() -> PackedFloat32Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 11
	var samples: PackedFloat32Array = []
	for i: int in roundi(0.16 * SAMPLE_RATE):
		var time: float = float(i) / SAMPLE_RATE
		var value: float = random.randf_range(-1.0, 1.0) * exp(-time * 55.0)
		value += sin(TAU * (150.0 - 500.0 * time) * time) * exp(-time * 38.0) * 0.9
		samples.append(value)
	return samples


static func _beep_samples(frequency: float, duration: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = []
	for i: int in roundi(duration * SAMPLE_RATE):
		var time: float = float(i) / SAMPLE_RATE
		var fade: float = minf(time * 200.0, 1.0) * minf((duration - time) * 40.0, 1.0)
		samples.append((sin(TAU * frequency * time) + sin(TAU * frequency * 2.0 * time) * 0.25) * fade)
	return samples


## Bruit blanc passé dans un filtre passe-bande résonant.
static func _band_noise(duration: float, center: float, quality: float) -> PackedFloat32Array:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = int(center)
	var omega: float = TAU * center / SAMPLE_RATE
	var alpha: float = sin(omega) / (2.0 * quality)
	var gain: float = 1.0 / (1.0 + alpha)
	var samples: PackedFloat32Array = []
	var input_1: float = 0.0
	var input_2: float = 0.0
	var output_1: float = 0.0
	var output_2: float = 0.0
	for i: int in roundi(duration * SAMPLE_RATE):
		var input: float = random.randf_range(-1.0, 1.0)
		var output: float = gain * (alpha * (input - input_2)
				+ 2.0 * cos(omega) * output_1 - (1.0 - alpha) * output_2)
		input_2 = input_1
		input_1 = input
		output_2 = output_1
		output_1 = output
		samples.append(output)
	return samples


## Bruit teinté comme des voix, dont le volume ondule.
static func _crowd_samples(duration: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = _mix(
			_band_noise(duration, 520.0, 2.2), _band_noise(duration, 1150.0, 2.8), 0.7)
	samples = _mix(samples, _band_noise(duration, 2500.0, 2.0), 0.2)
	for i: int in samples.size():
		var time: float = float(i) / SAMPLE_RATE
		samples[i] *= 1.0 + 0.22 * sin(time * 9.7) + 0.16 * sin(time * 23.3 + 1.0)
	return samples


static func _mix(
		first: PackedFloat32Array, second: PackedFloat32Array, second_level: float
) -> PackedFloat32Array:
	var samples: PackedFloat32Array = first.duplicate()
	for i: int in samples.size():
		samples[i] += second[i] * second_level
	return samples


## Fond la fin dans le début pour que la boucle ne claque pas.
static func _loopable(samples: PackedFloat32Array) -> PackedFloat32Array:
	var overlap: int = floori(samples.size() / 8.0)
	var count: int = samples.size() - overlap
	var result: PackedFloat32Array = samples.slice(0, count)
	for i: int in overlap:
		var ratio: float = float(i) / overlap
		result[i] = samples[i] * sqrt(ratio) + samples[count + i] * sqrt(1.0 - ratio)
	return result


## Normalise puis convertit en 16 bits.
static func to_stream(samples: PackedFloat32Array, looping: bool) -> AudioStreamWAV:
	# Composante continue : inaudible, mais elle use la marge et claque au démarrage.
	var mean: float = 0.0
	if looping:
		for sample: float in samples:
			mean += sample / samples.size()
	var peak: float = 0.001
	for sample: float in samples:
		peak = maxf(peak, absf(sample - mean))
	var bytes: PackedByteArray = []
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, roundi((samples[i] - mean) / peak * 29000.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
	return stream
