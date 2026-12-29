class_name Campagna
extends RefCounted
## Legge i dati della campagna: missioni giocabili, testi in due lingue, sequenze d'apertura. Solo lettura, tutto statico.
## Il formato è in docs/godot/g1/campagna/FORMATO-MISSIONI.md. La missione passa intera al motore:
##   partita.prepara(Campagna.missione(&"op3-m1"), seme)

const CARTELLA: String = "res://dati/campagna/"

static var _letti: Dictionary[String, Dictionary] = {}
static var _riscritte: Dictionary[StringName, String] = {}   ## battuta → file, delle parole riscritte dalla bozza dello studio
static var _sostituite: Array[String] = []                    ## le missioni che per ora sono quelle della bozza


## le missioni che hanno già i dati per giocare, in ordine
static func giocabili() -> Array[StringName]:
	var ids: Array[StringName] = []
	for f: String in DirAccess.get_files_at(CARTELLA + "missioni"):
		if f.ends_with(".json"):
			ids.append(StringName(f.trim_suffix(".json")))
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a).naturalnocasecmp_to(String(b)) < 0)
	return ids


## i dati di una missione; vuoto se non è ancora giocabile. È una copia: chi la riceve può cambiarla
static func missione(id: StringName) -> Dictionary:
	return SceneSalvate.missione(String(id), _leggi("missioni/%s.json" % id)).duplicate(true)


## la bozza dello studio prende il posto della sua missione di partenza finché non si ripristina(): chi la cerca per id (HUD,
## schermata d'attesa, radio) deve vedere ciò che si sta giocando, non ciò che c'è nel file
static func sostituisci(dati: Dictionary) -> void:
	var file: String = "missioni/%s.json" % dati["id"]
	_letti[file] = dati.duplicate(true)
	_sostituite.append(file)


## una missione che non sta in un file: la scrive chi genera i voli liberi (godot/modi). Da qui in poi si legge come le altre
static func metti(id: StringName, dati: Dictionary, testi: Dictionary) -> void:
	_letti["missioni/%s.json" % id] = dati
	_letti["testi/%s.json" % id] = testi


## le parole della bozza dello studio al posto di quelle della missione (avvio/bozza.gd le ha già controllate): la stessa
## frase in ogni lingua. ripristina() le toglie
static func riscrivi(righe: Dictionary) -> void:
	for chiave: String in righe:
		var file: String = "testi/%s.json" % chiave.get_slice(".", 0)
		var dati: Dictionary = _leggi(file).duplicate(true)
		var voce_testo: Dictionary = dati["testi"].get_or_add(chiave, {})      # nuova se è un obiettivo aggiunto nello studio
		if righe[chiave] is Dictionary:    # una frase nuova alla radio: chi la dice e che cosa
			dati["testi"][chiave] = {"voce": righe[chiave]["voce"], "en": righe[chiave]["testo"], "it": righe[chiave]["testo"]}
		elif righe[chiave] is Array:
			voce_testo["frasi"] = (righe[chiave] as Array).map(func(r: String) -> Dictionary: return {"en": r, "it": r})
		else:
			voce_testo.erase("frasi")          # chi parla resta, le parole sono quelle scritte
			voce_testo["en"] = righe[chiave]
			voce_testo["it"] = righe[chiave]
		_letti[file] = dati
		_riscritte[battuta(StringName(chiave))] = file


## vero se questa battuta dice parole riscritte: la voce registrata non vale più
static func riscritta(b: StringName) -> bool:
	return _riscritte.has(b)


static func ripristina() -> void:
	for file: String in _riscritte.values() + _sostituite:
		_letti.erase(file)
	_riscritte.clear()
	_sostituite.clear()


static func ha_testo(chiave: StringName) -> bool:
	return (_leggi("testi/%s.json" % String(chiave).get_slice(".", 0)).get("testi", {}) as Dictionary).has(String(chiave))


## la sequenza d'apertura di una missione, null se non c'è:  regia.proietta(Campagna.apertura(&"op3-m1"))
static func apertura(id: StringName) -> Filmato:
	var via: String = CARTELLA + "filmati/%s.json" % id
	return Filmato.da_file(via) if FileAccess.file_exists(via) else null


## un testo nella lingua chiesta, in inglese se manca. La chiave comincia con la missione: &"op3-m1.radio.aiuto"
static func testo(chiave: StringName, lingua: StringName = &"en") -> String:
	return " ".join(frasi(chiave, lingua))


## come testo(), ma diviso nelle frasi con cui è recitato
static func frasi(chiave: StringName, lingua: StringName = &"en") -> PackedStringArray:
	var voce_testo: Dictionary = _voce(chiave)
	var righe: PackedStringArray = PackedStringArray()
	for r: Dictionary in voce_testo.get("frasi", [voce_testo]):
		righe.append(r.get(String(lingua), r.get("en", "")))
	return righe


## le battute di un'azione «radio»: quasi sempre una; più d'una se l'innesco si ripete, e si dicono a turno
static func battute(azione: Dictionary) -> Array[StringName]:
	var chiavi: Array[StringName] = []
	for c: String in (azione["battuta"] if azione["battuta"] is Array else [azione["battuta"]]):
		chiavi.append(StringName(c))
	return chiavi


## chi la dice: controllo, capo, tre, quattro… Vuoto = è un testo da leggere
static func voce_di(chiave: StringName) -> StringName:
	return StringName(_voce(chiave).get("voce", ""))


## come si chiama alla radio chi parla in questa missione («nome» in testi/<id>.json → voci), vuoto se vale il nome di sempre
static func nome_alla_radio(missione_id: StringName, chi: StringName, lingua: StringName = &"en") -> String:
	var voci: Dictionary = _leggi("testi/%s.json" % missione_id).get("voci", {})
	var nome: Dictionary = (voci.get(String(chi), {}) as Dictionary).get("nome", {})
	return nome.get(String(lingua), nome.get("en", ""))


## una battuta che chi sta a bordo dice alla radio, non all'interfono
static func via_radio(chiave: StringName) -> bool:
	return _voce(chiave).get("via_radio", false)


## la battuta recitata ha lo stesso nome della chiave, con _ al posto dei punti (Personaggio.parla, voci/<lingua>/…)
static func battuta(chiave: StringName) -> StringName:
	return StringName(String(chiave).replace(".", "_"))


## gradi bussola → verso nel mondo: 0 = nord = -z, 90 = est = +x. Stessi numeri su ogni dispositivo
static func verso(gradi: float) -> Vector3:
	return Vector3(Numeri.sen(gradi * Numeri.GRADI), 0.0, -Numeri.coseno(gradi * Numeri.GRADI))


## dove comincia il capo di un gruppo (o il giocatore, o una nave). «accanto» = [avanti, destra, su] rispetto a chi ha una posizione sua
static func partenza(dati: Dictionary, id: StringName) -> Vector3:
	var g: Dictionary = gruppo(dati, id)
	if g.has("pos"):
		return punto(g["pos"])
	if g.has("sul_ponte"):                 # il posto preciso glielo dà Portaerei, quando la nave c'è
		return partenza(dati, StringName((g["sul_ponte"] as Dictionary)["nave"]))
	var accanto: Dictionary = g["accanto"]
	var capo: Dictionary = gruppo(dati, StringName(accanto["a"]))
	var s: Vector3 = punto(accanto["scarto"])
	var f: Vector3 = verso(capo["rotta"])
	return punto(capo["pos"]) + f * s.x + f.cross(Vector3.UP) * s.y + Vector3.UP * s.z


## la rotta di partenza in gradi bussola: la sua, o quella di chi ha accanto
static func rotta(dati: Dictionary, id: StringName) -> float:
	var g: Dictionary = gruppo(dati, id)
	if g.has("rotta"):
		return g["rotta"]
	var altro: Dictionary = g["sul_ponte"] if g.has("sul_ponte") else g["accanto"]
	return rotta(dati, StringName(altro.get("nave", altro.get("a", ""))))


## un gruppo di aerei, il giocatore o una nave, per nome
static func gruppo(dati: Dictionary, id: StringName) -> Dictionary:
	if id == &"giocatore":
		return dati["giocatore"]
	for g: Dictionary in (dati["gruppi"] as Array) + (dati.get("navi", []) as Array):
		if g["id"] == String(id):
			return g
	push_error("gruppo sconosciuto: " + id)
	return {}


static func _voce(chiave: StringName) -> Dictionary:
	var testi: Dictionary = _leggi("testi/%s.json" % String(chiave).get_slice(".", 0)).get("testi", {})
	if not testi.has(String(chiave)):
		push_error("testo mancante: " + chiave)
		return {}
	return testi[String(chiave)]


static func _leggi(file: String) -> Dictionary:
	if _letti.has(file):
		return _letti[file]
	if not FileAccess.file_exists(CARTELLA + file):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + file))
	if not d is Dictionary:
		push_error("dati illeggibili: " + CARTELLA + file)
		return {}
	_letti[file] = d
	return _letti[file]


## tre numeri del JSON → un punto o uno scarto
static func punto(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
