# La copia di lavoro della carriera su questo dispositivo (in PAC: localStorage in carriera.js).
# Scrittura atomica: prima un file a parte, poi la riserva, poi il cambio di nome. Un file rotto non si butta:
# si riprende dalla riserva (o dal file a parte) e quello rotto resta come «.rotto».
extends RefCounted

const Carriera = preload("res://carriera.gd")

signal cambiata(carriera: Dictionary)

var percorso: String
var percorso_conto: String
# da dove è arrivata l'ultima lettura: "principale", "riserva", "temporaneo", "nuova"
var origine_lettura: String = ""

var _cache: Variant = null
var _ospite: bool = false


func _init(cartella: String = "user://") -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	percorso = cartella.path_join("carriera.json")
	percorso_conto = cartella.path_join("conto.txt")


# senza account: carriera vuota solo in memoria, quella su disco non si legge e non si tocca
func modo_ospite(si: bool) -> void:
	if _ospite == si:
		return
	_ospite = si
	_cache = Carriera.carriera_vuota() if si else null


func da_ospite() -> bool:
	return _ospite


# restituisce SEMPRE una copia: per cambiare la carriera si passa da scrivi()
func leggi() -> Dictionary:
	if _cache == null:
		if _ospite:
			_cache = Carriera.carriera_vuota()
		else:
			var d: Variant = _carica()
			if d == null:
				origine_lettura = "nuova"
				_cache = Carriera.carriera_vuota()
				_salva(_cache)
			else:
				_cache = Carriera.pulisci(d)
	return (_cache as Dictionary).duplicate(true)


func scrivi(c: Dictionary, zitto: bool = false) -> void:
	_cache = c.duplicate(true)
	if _ospite:
		return
	_salva(_cache)
	if not zitto:
		cambiata.emit(c)


func sostituisci(c: Variant, zitto: bool = false) -> bool:
	var pulita: Variant = Carriera.pulisci(c)
	if pulita == null:
		return false
	scrivi(pulita, zitto)
	return true


# di quale account è la carriera di questo dispositivo ("" = di nessuno)
func conto() -> String:
	return FileAccess.get_file_as_string(percorso_conto) if FileAccess.file_exists(percorso_conto) else ""


func segna_conto(nome: String) -> void:
	_scrivi_atomico(percorso_conto, nome)


static func _leggi_file(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var byte: PackedByteArray = FileAccess.get_file_as_bytes(file)
	if byte.is_empty() or byte.find(0) >= 0:
		return null
	var j: JSON = JSON.new()
	if j.parse(byte.get_string_from_utf8()) != OK or typeof(j.data) != TYPE_DICTIONARY or not (j.data as Dictionary).has("v"):
		return null
	return j.data


func _carica() -> Variant:
	var candidati: Array = [["principale", percorso], ["riserva", percorso + ".bak"], ["temporaneo", percorso + ".tmp"]]
	for c: Array in candidati:
		var d: Variant = _leggi_file(c[1])
		if d != null:
			origine_lettura = c[0]
			if c[0] != "principale":
				if FileAccess.file_exists(percorso):
					DirAccess.rename_absolute(percorso, percorso + ".rotto")
				push_warning("[salvataggio] file principale non leggibile: ripreso da " + String(c[0]))
				_scrivi_atomico(percorso, Carriera.testo_json(Carriera.pulisci(d)))
			return d
	if FileAccess.file_exists(percorso):
		DirAccess.rename_absolute(percorso, percorso + ".rotto")
		push_warning("[salvataggio] carriera non leggibile e nessuna riserva: si riparte, il file resta come .rotto")
	return null


func _salva(c: Dictionary) -> void:
	# la riserva è l'ultima versione BUONA: un principale rotto non la sovrascrive
	if _leggi_file(percorso) != null:
		_scrivi_atomico(percorso + ".bak", FileAccess.get_file_as_string(percorso))
	_scrivi_atomico(percorso, Carriera.testo_json(c))


static func _scrivi_atomico(file: String, testo: String) -> bool:
	var provvisorio: String = file + ".tmp"
	var f: FileAccess = FileAccess.open(provvisorio, FileAccess.WRITE)
	if f == null:
		push_warning("[salvataggio] non si riesce a scrivere (errore %d)" % FileAccess.get_open_error())
		return false
	var fatto: bool = f.store_string(testo)
	f.flush()
	fatto = fatto and f.get_error() == OK
	f.close()
	if not fatto:
		push_warning("[salvataggio] scrittura incompleta: resta il file di prima")
		return false
	return DirAccess.rename_absolute(provvisorio, file) == OK
