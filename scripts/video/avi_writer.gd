class_name AviWriter
extends RefCounted
## Écrit une vidéo AVI : images JPEG et son 16 bits stéréo, lisibles partout sans rien installer.
## Les tailles, inconnues au début, sont complétées à la fermeture.

const VIDEO: String = "00dc"
const AUDIO: String = "01wb"
const KEYFRAME: int = 0x10
const HAS_INDEX: int = 0x110
const SAMPLE_BYTES: int = 4

var frame_count: int = 0

var _file: FileAccess
var _index: PackedByteArray = []
var _sample_count: int = 0
var _largest: int = 0
## Endroits à compléter.
var _frames_at: PackedInt64Array = []
var _samples_at: int = 0
var _largest_at: int = 0
var _movie_at: int = 0


## Faux si le fichier ne peut pas être créé.
func open(path: String, size: Vector2i, fps: int, rate: int) -> bool:
	_file = FileAccess.open(path, FileAccess.WRITE)
	if not _file:
		return false
	_text("RIFF")
	_file.store_32(0)
	_text("AVI LIST")
	# En-tête général, puis une piste vidéo et une piste audio.
	_file.store_32(4 + 64 + 124 + 102)
	_text("hdrlavih")
	_file.store_32(56)
	_numbers([floori(1000000.0 / fps), 0, 0, HAS_INDEX])
	_frames_at.append(_file.get_position())
	_numbers([0, 0, 2])
	_largest_at = _file.get_position()
	_numbers([0, size.x, size.y, 0, 0, 0, 0])
	_text("LIST")
	_file.store_32(116)
	_text("strlstrh")
	_file.store_32(56)
	_text("vidsMJPG")
	_numbers([0, 0, 0, 1, fps, 0])
	_frames_at.append(_file.get_position())
	_numbers([0, 0, -1, 0, 0])
	_file.store_16(size.x)
	_file.store_16(size.y)
	_text("strf")
	_numbers([40, 40, size.x, size.y])
	_file.store_16(1)
	_file.store_16(24)
	_text("MJPG")
	_numbers([size.x * size.y * 3, 0, 0, 0, 0])
	_text("LIST")
	_file.store_32(94)
	_text("strlstrh")
	_file.store_32(56)
	_text("auds")
	_numbers([0, 0, 0, 0, SAMPLE_BYTES, rate * SAMPLE_BYTES, 0])
	_samples_at = _file.get_position()
	_numbers([0, 0, -1, SAMPLE_BYTES, 0, 0])
	_text("strf")
	_file.store_32(18)
	_file.store_16(1)
	_file.store_16(2)
	_numbers([rate, rate * SAMPLE_BYTES])
	_file.store_16(SAMPLE_BYTES)
	_file.store_16(16)
	_file.store_16(0)
	_text("LIST")
	_movie_at = _file.get_position()
	_file.store_32(0)
	_text("movi")
	return true


func add_frame(jpeg: PackedByteArray) -> void:
	_chunk(VIDEO, jpeg)
	_largest = maxi(_largest, jpeg.size())
	frame_count += 1


## `samples` : gauche et droite alternées, sur 16 bits.
func add_sound(samples: PackedByteArray) -> void:
	if samples.is_empty():
		return
	_chunk(AUDIO, samples)
	_sample_count += floori(samples.size() / float(SAMPLE_BYTES))


## Taille du fichier (octets).
func length() -> int:
	return _file.get_position()


func close() -> Error:
	var movie_end: int = _file.get_position()
	_text("idx1")
	_file.store_32(_index.size())
	_file.store_buffer(_index)
	var end: int = _file.get_position()
	_patch(4, end - 8)
	_patch(_movie_at, movie_end - _movie_at - 4)
	for place: int in _frames_at:
		_patch(place, frame_count)
	_patch(_samples_at, _sample_count)
	_patch(_largest_at, _largest)
	var error: Error = _file.get_error()
	_file.close()
	return error


func _chunk(id: String, data: PackedByteArray) -> void:
	var entry: PackedByteArray = id.to_ascii_buffer()
	entry.resize(16)
	entry.encode_u32(4, KEYFRAME)
	entry.encode_u32(8, _file.get_position() - _movie_at - 4)
	entry.encode_u32(12, data.size())
	_index.append_array(entry)
	_text(id)
	_file.store_32(data.size())
	_file.store_buffer(data)
	if data.size() % 2 == 1:
		_file.store_8(0)


func _patch(place: int, value: int) -> void:
	_file.seek(place)
	_file.store_32(value)


func _text(text: String) -> void:
	_file.store_buffer(text.to_ascii_buffer())


func _numbers(values: Array[int]) -> void:
	for value: int in values:
		_file.store_32(value)
