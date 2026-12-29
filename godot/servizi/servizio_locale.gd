class_name ServizioLocale
extends ServizioConto
## La carriera su questo dispositivo, senza rete. È la copia che comanda: scrittura atomica (file a parte, poi cambio di
## nome), una riserva con l'ultima versione buona, il formato numerato. Un file rovinato non si butta (resta «.rotto»).
## File: { formato, conto (di chi è; "" = di nessuno), uscito, carriera }.

const FORMATO: int = 1

var percorso: String
var conto: String = ""
var uscito: bool = false
## da dove è arrivata l'ultima lettura: "principale", "riserva", "temporaneo", "nuova"
var origine: String = ""

var _cartella: String
var _carriera: Dictionary = {}
var _avviso: String = ""


func _init(cartella: String = "user://") -> void:
	_cartella = cartella
	DirAccess.make_dir_recursive_absolute(cartella)
	percorso = cartella.path_join("carriera.json")
	_apri()


func nome() -> String:
	return conto


## un altro file di questo dispositivo, accanto alla carriera (FineVolo)
func accanto(file: String) -> String:
	return _cartella.path_join(file)


func leggi_carriera() -> Dictionary:
	return _carriera.duplicate(true)


func scrivi_carriera(c: Dictionary) -> bool:
	var pulita: Variant = DocumentoCarriera.pulisci(c)
	if pulita == null:
		return false
	_carriera = pulita
	return _salva()


func accedi(_utente: String, _password: String) -> Dictionary:
	return {"ok": false, "codice": 0}


func esci() -> void:
	pass


func avviso() -> String:
	return _avviso


func segna_uscito() -> void:
	uscito = true
	_salva()


## dopo l'accesso: la carriera dell'ospite diventa di quell'account; quella di un ALTRO account si mette da parte e si
## prende la sua (o una vuota). Vero se la carriera in uso è cambiata
func passa_a(nuovo: String) -> bool:
	if conto == nuovo:
		if uscito:
			uscito = false
			_salva()
		return false
	if conto == "":
		conto = nuovo
		uscito = false
		_salva()
		return false
	_scrivi_atomico(_archivio_di(conto), _testo())
	var suo: Variant = _leggi_file(_archivio_di(nuovo))
	if suo != null:
		_prendi(suo)
	else:
		_carriera = DocumentoCarriera.vuoto()
	conto = nuovo
	uscito = false
	# la riserva è dell'altro account: non deve poter tornare al suo posto
	DirAccess.remove_absolute(percorso + ".bak")
	_salva(false)
	return true


func _archivio_di(chi: String) -> String:
	return _cartella.path_join("carriera-%s.json" % chi.sha256_text().left(16))


func _apri() -> void:
	var candidati: Array = [["principale", percorso], ["riserva", percorso + ".bak"], ["temporaneo", percorso + ".tmp"]]
	for c: Array in candidati:
		var d: Variant = _leggi_file(c[1])
		if d == null:
			continue
		origine = c[0]
		_prendi(d)
		if origine != "principale":
			_da_parte()
			_avviso = "riserva"
			push_warning("[carriera] file principale non leggibile: ripreso da " + origine)
			_salva()
		return
	origine = "nuova"
	_carriera = DocumentoCarriera.vuoto()
	if candidati.any(func(c: Array) -> bool: return FileAccess.file_exists(c[1])):
		_da_parte()
		_avviso = "persa"
		push_warning("[carriera] salvataggio non leggibile e nessuna riserva: si riparte, il file resta come .rotto")


func _da_parte() -> void:
	if FileAccess.file_exists(percorso):
		DirAccess.rename_absolute(percorso, percorso + ".rotto")


func _prendi(d: Dictionary) -> void:
	var formato: int = Carriera.intero(d["formato"])
	if formato > FORMATO:
		# scritto da un gioco più nuovo: l'originale si tiene da parte, intatto
		var copia: String = _cartella.path_join("carriera.formato%d.json" % formato)
		if not FileAccess.file_exists(copia):
			_scrivi_atomico(copia, JSON.stringify(d))
		_avviso = "futura"
	conto = str(d.get("conto", ""))
	uscito = Carriera.vero(d.get("uscito"))
	_carriera = DocumentoCarriera.pulisci(d["carriera"])


func _testo() -> String:
	return Carriera.testo_json({"formato": FORMATO, "conto": conto, "uscito": uscito, "carriera": _carriera})


func _salva(con_riserva: bool = true) -> bool:
	# la riserva è l'ultima versione BUONA: un principale rotto non la sovrascrive
	if con_riserva and _leggi_file(percorso) != null:
		_scrivi_atomico(percorso + ".bak", FileAccess.get_file_as_string(percorso))
	var fatto: bool = _scrivi_atomico(percorso, _testo())
	if not fatto:
		_avviso = "non_salvata"
	elif _avviso == "non_salvata":
		_avviso = ""
	return fatto


static func _leggi_file(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var byte: PackedByteArray = FileAccess.get_file_as_bytes(file)
	if byte.is_empty() or byte.find(0) >= 0:
		return null
	var j: JSON = JSON.new()
	if j.parse(byte.get_string_from_utf8()) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = j.data
	if Carriera.intero(d.get("formato")) < 1 or typeof(d.get("carriera")) != TYPE_DICTIONARY:
		return null
	return d


static func _scrivi_atomico(file: String, testo: String) -> bool:
	var provvisorio: String = file + ".tmp"
	var f: FileAccess = FileAccess.open(provvisorio, FileAccess.WRITE)
	if f == null:
		push_warning("[carriera] non si riesce a scrivere (errore %d)" % FileAccess.get_open_error())
		return false
	var fatto: bool = f.store_string(testo)
	f.flush()
	fatto = fatto and f.get_error() == OK
	f.close()
	if not fatto:
		push_warning("[carriera] scrittura incompleta: resta il file di prima")
		return false
	return DirAccess.rename_absolute(provvisorio, file) == OK
