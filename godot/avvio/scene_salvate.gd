class_name SceneSalvate
extends RefCounted
## «Salva» della Regia (laboratorio/): le sole differenze dallo scenario o dalla missione del gioco, confermate nella repo
## pubblica (regia/scene/) e pubblicate in `ChiamateTornil.SCENE`. Il menu le legge; da lì in poi quella scena si gioca così.
## Se sono state ritirate («Torna all'originale») vale quella del gioco. Un aggiornamento del gioco non le cancella: se una modifica non
## regge più il controllo delle bozze (Bozza) si perde solo quella, le altre restano.

const FILE: String = "user://scene_salvate.json"      ## l'ultima cosa letta dal sito: vale dal primo istante, anche senza rete

static var cambi: Dictionary = {}             ## { "midway": differenze, "op1-m1": { missione, testi, radio, apertura } }
static var _letto: bool = false
static var _pronti: Dictionary = {}           ## scenari e missioni già controllati, coi soli cambi che reggono: il menu li chiede a ogni ridisegno


static func _leggi() -> void:
	if _letto:
		return
	_letto = true
	if FileAccess.file_exists(FILE):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if v is Dictionary:
			cambi = v


## la missione di campagna com'è stata salvata: le differenze sopra quella del gioco e le parole riscritte, se regge i
## controlli di una bozza (se no `originale`). Con una bozza dello studio aperta vale la bozza
static func missione(id: String, originale: Dictionary) -> Dictionary:
	var p: Dictionary = _missione_pronta(id, originale)
	if p.is_empty():
		return originale
	Campagna.riscrivi(p["righe"])
	return (p["missione"] as Dictionary).duplicate(true)


## il filmato scelto per una missione salvata: {} = resta quello del gioco, {"apertura": null} = nessuno, se no le inquadrature
static func filmato(id: String) -> Dictionary:
	_leggi()
	var p: Dictionary = _pronti.get(id, {})
	return {} if Bozza.aperta or not p.has("apertura") else {"apertura": p["apertura"]}


static func _missione_pronta(id: String, originale: Dictionary) -> Dictionary:
	_leggi()
	if Bozza.aperta or originale.is_empty() or not cambi.get(id) is Dictionary or (cambi[id] as Dictionary).is_empty():
		return {}
	if not _pronti.has(id):
		_pronti[id] = _cio_che_regge(cambi[id], func(c: Dictionary) -> Dictionary: return _prova_missione(id, originale, c))
	return _pronti[id]


## {missione, righe} con quelle differenze, {} se non reggono
static func _prova_missione(id: String, originale: Dictionary, c: Dictionary) -> Dictionary:
	var documento: Dictionary = {"studio": 1, "base": id, "missione": applica(originale, c.get("missione", {}))}
	for k: String in ["testi", "radio"]:
		if c.has(k):
			documento[k] = c[k]
	if c.get("apertura") is Dictionary:
		documento["apertura"] = c["apertura"]
	var testo: String = JSON.stringify(documento)
	var letta: Dictionary = Bozza.leggi(testo) if documento["missione"] is Dictionary else {}
	if letta.is_empty():
		return {}
	var r: Dictionary = {"missione": documento["missione"], "righe": Bozza.testi(testo)}
	if c.has("apertura"):
		r["apertura"] = c["apertura"]
	return r


## tutte le differenze se reggono insieme; se no una voce alla volta (di una missione, anche dentro «missione»), tenendo quelle buone
static func _cio_che_regge(c: Dictionary, prova: Callable) -> Dictionary:
	var pronto: Dictionary = prova.call(c)
	if not pronto.is_empty():
		return pronto
	var tenute: Dictionary = {}
	var voci: Array = c.keys()
	voci.sort_custom(func(a: Variant, b: Variant) -> bool: return a != "missione" and b == "missione")      # prima le parole: la missione le nomina
	for k: Variant in voci:
		var dentro: Dictionary = c[k] if k == "missione" and c[k] is Dictionary else {}
		for d: Variant in dentro if not dentro.is_empty() else [null]:
			var tentate: Dictionary = tenute.duplicate()
			tentate[k] = c[k] if d == null else (tenute.get(k, {}) as Dictionary).merged({d: dentro[d]})
			var r: Dictionary = prova.call(tentate)
			if r.is_empty():
				push_warning("scena salvata: non regge più «%s»" % (k if d == null else d))
			else:
				tenute = tentate
				pronto = r
	return pronto


static func sopra(nome: String, originale: Dictionary) -> Dictionary:
	_leggi()
	if not cambi.get(nome) is Dictionary:
		return originale
	if not _pronti.has(nome):
		_pronti[nome] = _cio_che_regge(cambi[nome], func(c: Dictionary) -> Dictionary: return Bozza.scenario(JSON.stringify({"base": nome, "scenario": applica(originale, c)})))
	var q: Dictionary = _pronti[nome]
	return originale if q.is_empty() else q.duplicate(true)


## il contrario di laboratorio/differenze.mjs: gli elenchi di cose con un nome («id») si toccano una per una, così ciò che
## qualcun altro aggiunge o cambia dopo continua ad arrivare
static func applica(a: Variant, c: Variant) -> Variant:
	if not c is Dictionary:
		return c
	var d: Dictionary = c
	if d.get("§id") is Dictionary:
		var p: Dictionary = d["§id"]
		var per: Dictionary = p.get("per", {})
		var via: Array = p.get("via", [])
		var r: Array = []
		var ci: Dictionary = {}
		for x: Variant in (a if a is Array else []):
			var id: String = str((x as Dictionary).get("id")) if x is Dictionary else ""
			ci[id] = true
			if not via.has(id):
				r.append(applica(x, per[id]) if per.has(id) else x)
		for n: Variant in p.get("nuovi", []):
			if n is Dictionary and not ci.has(str((n as Dictionary).get("id"))):
				r.append(n)
		return r
	if not a is Dictionary:
		return d
	var t: Dictionary = (a as Dictionary).duplicate()
	for k: String in d:
		if k != "§via":
			t[k] = applica(t.get(k), d[k])
	for k: Variant in d.get("§via", []):
		t.erase(k)
	return t


## le scene pubblicate adesso: nessun file (404) = nessuna scena salvata; se il sito non risponde vale ciò che si sapeva
static func aggiorna(chiamate: ChiamateTornil) -> void:
	var r: Dictionary = await chiamate.scene_salvate()
	if r["codice"] != 200 and r["codice"] != 404:
		return
	_letto = true
	cambi = r["scene"]
	_pronti.clear()
	if not Bozza.aperta:
		Campagna.ripristina()      # le parole di una missione ritirata tornano quelle del gioco
	var f: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(cambi))
