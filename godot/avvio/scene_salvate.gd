class_name SceneSalvate
extends RefCounted
## «Salva» della Regia (laboratorio/): le sole differenze dallo scenario del gioco, pubblicate nello studio con la campagna
## CAMPAGNA e `base` = lo scenario. Il menu le legge; da lì in poi quella scena si gioca così. Se non reggono il controllo delle
## bozze (Bozza.scenario), o sono state ritirate («Torna all'originale»), vale lo scenario del gioco.

const CAMPAGNA: String = "Regia: per tutti"
const FILE: String = "user://scene_salvate.json"      ## l'ultima cosa letta dal sito: vale dal primo istante, anche senza rete

static var cambi: Dictionary = {}             ## { "midway": differenze }
static var _letto: bool = false
static var _pronti: Dictionary = {}           ## scenari già controllati: il menu li chiede a ogni ridisegno


static func sopra(nome: String, originale: Dictionary) -> Dictionary:
	if not _letto:
		_letto = true
		if FileAccess.file_exists(FILE):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if v is Dictionary:
				cambi = v
	if not cambi.get(nome) is Dictionary:
		return originale
	if not _pronti.has(nome):
		_pronti[nome] = Bozza.scenario(JSON.stringify({"base": nome, "scenario": applica(originale, cambi[nome])}))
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


## le scene salvate che il sito dà a chi è entrato (oggi solo all'amministratore: agli altri risponde 404, e vale l'originale)
static func aggiorna(chiamate: ChiamateTornil) -> void:
	var r: Dictionary = await chiamate.studio_pubblicate()
	if r["codice"] != 200 and r["codice"] != 404:
		return                                 # il sito non risponde: vale ciò che si sapeva
	var nuovi: Dictionary = {}
	for m: Dictionary in r.get("missioni", []):
		if m["campagna"] != CAMPAGNA:
			continue
		var d: Dictionary = await chiamate.studio_pubblicata(m["id"])
		if d["codice"] != 200:
			return
		var doc: Variant = JSON.parse_string(d["documento"])
		if doc is Dictionary and (doc as Dictionary).get("cambi") is Dictionary:
			nuovi[str((doc as Dictionary).get("base"))] = (doc as Dictionary)["cambi"]
	_letto = true
	cambi = nuovi
	_pronti.clear()
	var f: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(cambi))
