extends SceneTree
## Le quote delle mappe, più strette nella copia per il browser: gli stessi numeri in un WebP senza perdita (byte basso nel rosso, alto nel verde),
## un terzo in meno del gzip. Era il file più pesante di quasi ogni mappa. Le mappe del progetto restano come le scrive chi le cuoce: le apre
## tutte GrigliaQuote.leggi, che guarda come comincia il file. Si lancia su quella copia, già importata:
##   godot --headless --path godot-prove/.lavoro/gioco-web -s <questo file>

const CARTELLA: String = "res://dati/mappe/"
const METODO: String = "rendering/textures/webp_compression/compression_method"
const SFORZO: String = "rendering/textures/webp_compression/lossless_compression_factor"

var _mappe: Array[Dictionary] = []
var _esiti: PackedStringArray = []


func _initialize() -> void:
	ProjectSettings.set_setting(METODO, 4)
	ProjectSettings.set_setting(SFORZO, 80.0)
	for f: String in DirAccess.get_files_at(CARTELLA):
		var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + f)) if f.ends_with(".json") else null
		if m is Dictionary and (m as Dictionary).has("file"):
			_mappe.append(m)
	_esiti.resize(_mappe.size())
	var gruppo: int = WorkerThreadPool.add_group_task(_una, _mappe.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(gruppo)
	var guasti: PackedStringArray = []
	for e: String in _esiti:
		if not e.is_empty():
			guasti.append(e)
	if guasti.is_empty() and not _mappe.is_empty():
		print("QUOTE: PASS · %d mappe strette" % _mappe.size())
		quit(0)
		return
	printerr("QUOTE: FAIL · %d mappe: %s" % [_mappe.size(), ", ".join(guasti)])
	quit(1)


func _una(i: int) -> void:
	var m: Dictionary = _mappe[i]
	var via: String = CARTELLA + String(m["file"])
	var griglia: GDScript = load("res://isole/griglia_quote.gd")
	var prima: PackedByteArray = griglia.leggi(via)
	var f: FileAccess = FileAccess.open(via, FileAccess.WRITE)
	f.store_buffer(stretta(prima, int(m["lati"][0]), int(m["lati"][1])))
	f.close()
	if griglia.leggi(via) != prima:
		_esiti[i] = String(m["file"]) + " riletta è diversa"


static func stretta(quote: PackedByteArray, colonne: int, righe: int) -> PackedByteArray:
	var im: Image = Image.create_from_data(colonne, righe, false, Image.FORMAT_RG8, quote)
	im.convert(Image.FORMAT_RGB8)
	return im.save_webp_to_buffer(false)
