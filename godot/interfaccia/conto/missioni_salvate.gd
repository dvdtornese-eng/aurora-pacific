class_name MissioniSalvate
extends RefCounted
## Le missioni e le campagne nuove fatte nella Regia (laboratorio/): confermate nella repo pubblica (regia/missioni/) e
## pubblicate in `ChiamateTornil.MISSIONI`. Il menu le legge e ne tiene l'ultima copia; quelle che il gioco non sa leggere
## (Bozza) si saltano. L'ordine è quello del file: campagne per capitolo e numero, le partite singole in fondo.

const FILE: String = "user://missioni_salvate.json"      ## l'ultima cosa letta dal sito: vale dal primo istante, anche senza rete

static var _pubblicate: Array = []            ## l'elenco com'è arrivato dal sito
static var _letto: bool = false
static var _si_legge: Dictionary = {}         ## documento → il gioco lo sa leggere: controllarlo costa, e il menu rinasce a ogni volo


## → [{ chiave, titolo, campagna, capitolo, numero, documento }], solo quelle che si possono giocare
static func tutte() -> Array[Dictionary]:
	if not _letto:
		_letto = true
		if FileAccess.file_exists(FILE):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if v is Array:
				_pubblicate = v
	var r: Array[Dictionary] = []
	for x: Variant in _pubblicate:
		var documento: Variant = Carriera.voce(x, "documento")
		var titolo: String = Carriera.pulisci_testo(Carriera.voce(x, "titolo"), 80)
		if titolo == "" or not documento is String:
			continue
		if not _si_legge.has(documento):
			_si_legge[documento] = not (Bozza.leggi(documento).is_empty() and Bozza.scenario(documento).is_empty())
		if _si_legge[documento]:
			r.append({"chiave": Carriera.pulisci_testo(Carriera.voce(x, "chiave"), 20), "titolo": titolo,
				"campagna": Carriera.pulisci_testo(Carriera.voce(x, "campagna"), 60),
				"capitolo": Carriera.pulisci_testo(Carriera.voce(x, "capitolo"), 60),
				"numero": Carriera.intero(Carriera.voce(x, "numero"), 999), "documento": documento})
	return r


## le missioni pubblicate adesso: nessun file (404) = nessuna; se il sito non risponde vale ciò che si sapeva
static func aggiorna(chiamate: ChiamateTornil) -> void:
	var r: Dictionary = await chiamate.missioni_salvate()
	if r["codice"] != 200:
		return
	_letto = true
	_pubblicate = r["missioni"]
	var f: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_pubblicate))
		f.close()      # subito su disco: chi aspetta questa funzione riparte prima che il file si chiuda da sé
