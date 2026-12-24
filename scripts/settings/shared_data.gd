class_name SharedData
extends RefCounted
## Données échangées entre joueurs : un dictionnaire marqué de son format et de sa version.

const MAX_SIZE: int = 1_000_000


static func encode(format: String, version: int, values: Dictionary) -> PackedByteArray:
	return var_to_bytes(values.merged({"format": format, "version": version}, true))


## Contenu d'un fichier reçu, ou un dictionnaire vide s'il est d'un autre type.
static func decode(bytes: PackedByteArray, format: String, version: int) -> Dictionary:
	if bytes.size() < 16 or bytes.size() > MAX_SIZE or bytes.decode_u32(0) != TYPE_DICTIONARY:
		return {}
	# Sans objets : un fichier modifié ne peut pas exécuter de code.
	var content: Variant = bytes_to_var(bytes)
	if content is not Dictionary:
		return {}
	var data: Dictionary = content
	return data if data.get("format") == format and data.get("version") == version else {}
