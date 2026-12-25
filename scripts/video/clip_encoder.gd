class_name ClipEncoder
extends RefCounted
## Compresse et écrit la vidéo dans un fil à part, pour ne pas freiner le jeu.

const QUALITY: float = 0.82

## Une image à répéter `repeats` fois, le son qui l'accompagne, et le silence à combler avant.
class Step:
	var image: Image
	var repeats: int = 1
	var sound: PackedVector2Array = []
	var silence: int = 0


var _writer: AviWriter
var _size: Vector2i
var _thread: Thread = Thread.new()
var _mutex: Mutex = Mutex.new()
var _semaphore: Semaphore = Semaphore.new()
var _steps: Array[Step] = []
var _length: int = 0


func start(writer: AviWriter, size: Vector2i) -> void:
	_writer = writer
	_size = size
	_thread.start(_work)


func push(step: Step) -> void:
	_mutex.lock()
	_steps.append(step)
	_mutex.unlock()
	_semaphore.post()


## Images en attente.
func backlog() -> int:
	_mutex.lock()
	var count: int = _steps.size()
	_mutex.unlock()
	return count


## Taille écrite (octets).
func length() -> int:
	_mutex.lock()
	var result: int = _length
	_mutex.unlock()
	return result


## Écrit ce qui reste, puis ferme le fichier.
func finish() -> Error:
	push(null)
	return _thread.wait_to_finish()


func _work() -> Error:
	while true:
		_semaphore.wait()
		_mutex.lock()
		var step: Step = _steps.pop_front()
		_mutex.unlock()
		if not step:
			break
		var sound: PackedByteArray = []
		sound.resize(step.silence * AviWriter.SAMPLE_BYTES)
		sound.append_array(_to_bytes(step.sound))
		_writer.add_sound(sound)
		var image: Image = step.image
		image.convert(Image.FORMAT_RGB8)
		if image.get_size() != _size:
			image.resize(_size.x, _size.y, Image.INTERPOLATE_BILINEAR)
		var jpeg: PackedByteArray = image.save_jpg_to_buffer(QUALITY)
		for i: int in step.repeats:
			_writer.add_frame(jpeg)
		_mutex.lock()
		_length = _writer.length()
		_mutex.unlock()
	return _writer.close()


static func _to_bytes(sound: PackedVector2Array) -> PackedByteArray:
	var bytes: PackedByteArray = []
	bytes.resize(sound.size() * AviWriter.SAMPLE_BYTES)
	for i: int in sound.size():
		bytes.encode_s16(i * 4, int(clampf(sound[i].x, -1.0, 1.0) * 32767.0))
		bytes.encode_s16(i * 4 + 2, int(clampf(sound[i].y, -1.0, 1.0) * 32767.0))
	return bytes
