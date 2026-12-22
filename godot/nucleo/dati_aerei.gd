class_name DatiAerei
extends RefCounted
## Legge dati/aerei/<id>.json, un file per aereo, con queste parti (chi ne ha bisogno prende la sua):
##   volo       numeri di maneggio e valori di riserva (SchedeVolo)       storico   dati con la fonte, che vincono sui precedenti
##   armamento  armi fisse e postazioni (Armi)                             sagoma    volumi da colpire e struttura (Sagome)
## Le sigle delle fonti sono spiegate in dati/volo/fonti.json.

const CARTELLA: String = "res://dati/aerei/"

static var _letti: Dictionary[StringName, Dictionary] = {}
static var _tipi: Array[StringName] = []


static func leggi_json(via: String) -> Dictionary:
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(via)) if FileAccess.file_exists(via) else null
	if letto is Dictionary:
		return letto as Dictionary
	push_error("dati illeggibili: " + via)
	return {}


## gli id che hanno un file, in ordine alfabetico (uguale su ogni sistema)
static func tipi() -> Array[StringName]:
	if _tipi.is_empty():
		_tipi = elenco(CARTELLA)
	return _tipi


static func elenco(cartella: String) -> Array[StringName]:
	var nomi: PackedStringArray = PackedStringArray()
	for f: String in DirAccess.get_files_at(cartella):
		if f.ends_with(".json"):
			nomi.append(f.get_basename())
	nomi.sort()
	var t: Array[StringName] = []
	for n: String in nomi:
		t.append(StringName(n))
	return t


## tutto il file di un aereo; vuoto (con un errore) se non esiste
static func di(tipo: StringName) -> Dictionary:
	if not _letti.has(tipo):
		_letti[tipo] = leggi_json(CARTELLA + tipo + ".json")
	return _letti[tipo]


## una parte del file; vuota se quell'aereo non ce l'ha
static func parte(tipo: StringName, nome: String) -> Dictionary:
	return di(tipo).get(nome, {})
