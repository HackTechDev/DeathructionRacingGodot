class_name FileExchange
extends Node
## Enregistre un fichier hors du jeu, ou en ouvre un reçu : fantôme, circuit ou arène. Dans
## un navigateur, passe par le téléchargement et le choix de fichier de la page.

signal opened(bytes: PackedByteArray)

## Aucun fichier du jeu n'atteint cette taille (octets).
const MAX_SIZE: int = 4_000_000
## Ouvre le sélecteur de fichier du navigateur et rend le contenu en base 64.
const WEB_PICKER: String = """
window.deathructionPickFile = function (accept, done) {
	const input = document.createElement('input');
	input.type = 'file';
	input.accept = accept;
	input.onchange = function () {
		const reader = new FileReader();
		reader.onload = function () { done(reader.result.split(',')[1]); };
		if (input.files.length) { reader.readAsDataURL(input.files[0]); }
	};
	input.click();
};
"""

@export var extension: String = "lap"
## Nom du type de fichier dans la fenêtre de choix.
@export var file_label: String = "Fantôme"

var _dialog: FileDialog
var _pending: PackedByteArray = []
## Gardé en vie tant que la page peut l'appeler.
var _web_callback: JavaScriptObject


func save(bytes: PackedByteArray, file_name: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, file_name)
		return
	_pending = bytes
	_open_dialog(FileDialog.FILE_MODE_SAVE_FILE, file_name)


func pick() -> void:
	if not OS.has_feature("web"):
		_open_dialog(FileDialog.FILE_MODE_OPEN_FILE, "")
		return
	_web_callback = JavaScriptBridge.create_callback(func(arguments: Array) -> void:
		opened.emit(Marshalls.base64_to_raw(str(arguments[0]))))
	JavaScriptBridge.eval(WEB_PICKER, true)
	JavaScriptBridge.get_interface("window").call(
			"deathructionPickFile", ".%s" % extension, _web_callback)


func _open_dialog(mode: FileDialog.FileMode, file_name: String) -> void:
	if not _dialog:
		_dialog = FileDialog.new()
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.use_native_dialog = true
		_dialog.filters = ["*.%s;%s" % [extension, file_label]]
		_dialog.file_selected.connect(_on_file_selected)
		add_child(_dialog)
	_dialog.file_mode = mode
	_dialog.current_file = file_name
	_dialog.popup_centered_ratio(0.7)


func _on_file_selected(path: String) -> void:
	if _dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_buffer(_pending)
		else:
			push_warning("Fichier non exporté : %s" % error_string(FileAccess.get_open_error()))
		return
	var source: FileAccess = FileAccess.open(path, FileAccess.READ)
	# Un fichier démesuré ne vient pas du jeu : son contenu coupé sera refusé.
	opened.emit(source.get_buffer(mini(source.get_length(), MAX_SIZE + 1))
			if source else PackedByteArray())
