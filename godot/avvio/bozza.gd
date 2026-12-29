class_name Bozza
extends RefCounted
## La bozza dello studio delle missioni (laboratorio/, docs/godot/STUDIO.md): una missione della campagna, o lo scenario della
## battaglia aperta, cambiati da chi li gioca.
## Nel browser arriva con ?bozza=1 da localStorage «aurora_bozza» = {"base": "op3-m1", "missione": {…}, "testi": {…}} oppure
## {"base": "midway", "scenario": {…}}; da riga di comando con --bozza=<file>. «testi» (se c'è) riscrive titolo, luogo, briefing, obiettivi, stelle e finale della missione di
## partenza. «nuova»: la missione è stata fatta da zero nello studio e da quella di partenza prende solo mappa, voci e testi.
## «radio» (se c'è): le frasi nuove, {chiave: {voce, testo}}, dette dagli inneschi della missione. «apertura»: "originale" (il
## filmato della missione di partenza) o le inquadrature scelte nello studio (formato di regia/filmato.gd).
## Si gioca e basta: finché è aperta la carriera è vuota e sta solo in memoria (niente progressi, punti, stelle né account). Ciò che arriva da fuori non sceglie percorsi: solo nomi semplici, i campi di una missione e tipi che il gioco ha già.
## Se qualcosa non torna non si apre niente: c'è il menu di sempre.

const CHIAVE: String = "aurora_bozza"
const LUNGA_AL_MASSIMO: int = 400000      ## caratteri: la missione più lunga ne ha 50.000
const AEREI_AL_MASSIMO: int = 150
const MISSIONI: String = "res://dati/campagna/missioni/%s.json"
const TESTI: String = "res://dati/campagna/testi/%s.json"
const SCENARI: String = "res://dati/modi/%s.json"
const APPUNTI: Array[String] = ["nota", "fonti"]      ## di uno scenario: testo libero che non serve a giocare
const RIGHE_AL_MASSIMO: int = 12          ## frasi di un briefing
const RIGA_LUNGA: int = 300               ## caratteri di una frase
## i campi che una missione può avere anche se quella di partenza non li ha
const CAMPI: Dictionary[String, int] = {"navi": TYPE_ARRAY, "bersagli": TYPE_ARRAY, "contraerea": TYPE_ARRAY, "inneschi": TYPE_ARRAY,
	"punti": TYPE_DICTIONARY, "regole": TYPE_DICTIONARY, "ripiego_modelli": TYPE_DICTIONARY}
## elenchi di cose con un nome
const ELENCHI: Array[String] = ["gruppi", "navi", "bersagli", "contraerea", "obiettivi", "inneschi"]
## bersagli che il gioco disegna senza un modello loro: il fumogeno e gli aerei fermi sulle piazzole (VistaParcheggio.TIPI)
const SENZA_SCHEDA: Array[String] = ["fumogeno", "parcheggiati_f4f", "parcheggiati_sbd", "parcheggiati_tbf", "parcheggiati_pby", "parcheggiati_c47",
	"parcheggiato_f4f", "parcheggiato_sbd", "parcheggiato_tbf", "parcheggiato_c47", "parcheggiato_pby", "parcheggiati_a6m", "parcheggiati_b5n"]
## ciò che una missione nuova deve avere per giocarsi (una copia invece deve avere tutto ciò che ha l'originale)
const DELLA_NUOVA: Array[String] = ["id", "formato", "ambiente", "area", "regole", "giocatore", "gruppi", "obiettivi", "esito", "stelle", "inneschi"]
const PARTI_SCRITTE: Array[String] = ["titolo", "luogo", "briefing", "obiettivo", "stella", "debriefing", "fine", "storia", "radio"]
const FRASI_AL_MASSIMO: int = 24          ## frasi nuove alla radio
const FRASE_LUNGA: int = 200
const INQUADRATURE_AL_MASSIMO: int = 6
const APERTURA_S: float = 15.0
## ciò che un'inquadratura scritta nello studio può avere, e di che tipo
const DI_UNA_RIPRESA: Dictionary[String, int] = {"dura": TYPE_FLOAT, "camera": TYPE_STRING, "chi": TYPE_STRING, "assetto": TYPE_STRING,
	"da": TYPE_ARRAY, "a": TYPE_ARRAY, "fov": TYPE_ARRAY, "mano": TYPE_FLOAT, "arrivo": TYPE_STRING, "in_piedi": TYPE_DICTIONARY}

static var aperta: bool = false
static var apertura: Variant = null      ## il filmato della bozza aperta: "originale", un dizionario di inquadrature, o niente
static var _nomi: RegEx = null


## la carriera di chi prova una bozza: vuota, in memoria. Niente disco, niente rete
class Ospite:
	extends ServizioConto
	var _carriera: Dictionary = DocumentoCarriera.vuoto()

	func nome() -> String:
		return ""

	func leggi_carriera() -> Dictionary:
		return _carriera.duplicate(true)

	func scrivi_carriera(c: Dictionary) -> bool:
		_carriera = c.duplicate(true)
		return true

	func accedi(_utente: String, _password: String) -> Dictionary:
		return {"ok": false, "codice": 0}

	func esci() -> void:
		pass

	func avviso() -> String:
		return ""


## `righe` è ciò che dice testi(), le parole scritte nello studio; `missione` ciò che dice leggi()
static func apri(righe: Dictionary = {}, missione: Dictionary = {}, scenario_mio: Dictionary = {}, film: Variant = null) -> void:
	aperta = true
	apertura = film
	ModoAtollo.mio = scenario_mio
	Archivio.apri(Ospite.new())
	Campagna.riscrivi(righe)
	if not missione.is_empty():
		Campagna.sostituisci(missione)


## si torna al gioco di sempre: il conto vero rinasce alla prima richiesta
static func chiudi() -> void:
	if not aperta:
		return
	aperta = false
	apertura = null
	ModoAtollo.mio = {}
	Archivio.chiudi()
	Campagna.ripristina()


## il testo della bozza chiesta, "" se nessuno ne ha chiesta una
static func chiesta(opzioni: Dictionary) -> String:
	if opzioni.has("bozza"):
		var via: String = opzioni["bozza"]
		return FileAccess.get_file_as_string(via) if FileAccess.file_exists(via) else ""
	if not OS.has_feature("web"):
		return ""
	var posto: Variant = JavaScriptBridge.get_interface("location")
	if posto == null or not String(posto.search).trim_prefix("?").split("&").has("bozza=1"):
		return ""
	var memoria: Variant = JavaScriptBridge.get_interface("localStorage")
	var v: Variant = memoria.getItem(CHIAVE) if memoria != null else null
	return v if v is String else ""


## il documento di una bozza, {} se il testo non lo è
static func _documento(testo: String) -> Dictionary:
	if testo.is_empty() or testo.length() > LUNGA_AL_MASSIMO:
		return {}
	var j: JSON = JSON.new()              # JSON.parse_string scriverebbe un errore: un testo rotto qui è un caso normale
	if j.parse(testo) != OK or not j.data is Dictionary:
		return {}
	return j.data


## lo scenario della battaglia aperta pronto da giocare, {} se il testo non è uno scenario buono. Ciò che la bozza non scrive
## resta com'è nel gioco, così una bozza di ieri si apre anche dopo che lo scenario del gioco è cresciuto
static func scenario(testo: String) -> Dictionary:
	var d: Dictionary = _documento(testo)
	if not d.get("base") is String or not d.get("scenario") is Dictionary or not _semplice(d["base"]) or not FileAccess.file_exists(SCENARI % d["base"]):
		return {}
	var originale: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCENARI % d["base"]))
	if not originale is Dictionary or not (originale as Dictionary).has("flotte"):
		return {}
	var sua: Dictionary = d["scenario"]
	for k: String in sua:
		if typeof(sua[k]) != (typeof(originale[k]) if (originale as Dictionary).has(k) else (TYPE_ARRAY if k == "cieli" else TYPE_MAX)):
			return {}
	var q: Dictionary = (originale as Dictionary).merged(sua, true)
	for k: String in APPUNTI:
		q.erase(k)
	if not str(q.get("id")) == d["base"] or not _pulito(_senza_nomi(q.duplicate(true))) or not _mezzi_noti(q, originale):
		return {}
	return q


## i nomi da leggere («Convoglio d'invasione») possono avere apostrofi e accenti, non percorsi: controllati, non contano per il resto
static func _senza_nomi(v: Variant, fondo: int = 0) -> Variant:
	if fondo > 24:
		return v                       # ci pensa _pulito
	if v is Dictionary:
		for k: Variant in v:
			var x: Variant = v[k]
			if k is String and k == "nome" and x is String and x.length() <= 80 and not x.contains("/") and not x.contains("\\") and not x.contains(".."):
				v[k] = ""
			else:
				v[k] = _senza_nomi(x, fondo + 1)
	elif v is Array:
		for i: int in v.size():
			v[i] = _senza_nomi(v[i], fondo + 1)
	return v


## navi, edifici e aerei di uno scenario: solo quelli che il gioco ha (un modello che manca lo ha solo se c'era già lì)
static func _mezzi_noti(q: Dictionary, originale: Dictionary) -> bool:
	var navi: Array = []
	for f: Variant in q["flotte"]:
		if not f is Dictionary or not (f as Dictionary).get("navi") is Array:
			return false
		navi += f["navi"]
	var prima: Array = []
	for f: Dictionary in originale["flotte"]:
		prima += f["navi"]
	var aerei: Array = []
	for v: Variant in (q["ronde"] as Array) + (q["cacciatori"] as Dictionary).values() + (q["assi"] as Dictionary).values():
		if not v is Dictionary:
			return false
		aerei.append(v.get("tipo"))
		if v.has("altri"):
			aerei += (v["altri"] as Dictionary).values() if v["altri"] is Dictionary else [null]
	for ondata: Variant in (q["ondate"] as Dictionary).values():
		if not ondata is Dictionary or not (ondata as Dictionary).get("giro") is Array:
			return false
		for o: Variant in ondata["giro"]:
			if not o is Dictionary:
				return false
			aerei.append(o.get("tipo"))
			for chi: String in ["scorta", "insidia"]:
				if o.has(chi):
					aerei.append(o[chi].get("tipo") if o[chi] is Dictionary else null)
	var rose: Dictionary = q.get("rose", {})
	for rosa: Variant in rose.values():
		if not rosa is Array or (rosa as Array).is_empty():
			return false
		aerei += rosa
	aerei = aerei.filter(func(t: Variant) -> bool: return not (t is String and (t as String).begins_with("@") and rose.has((t as String).substr(1))))
	var tetto: float = maxf(q["tetto_aerei"], (q.get("computer", {}) as Dictionary).get("tetto_aerei", 0.0))
	return (tetto <= AEREI_AL_MASSIMO and aerei.all(_aereo)
		and navi.all(func(n: Variant) -> bool: return n is Dictionary and _mezzo("navi", "navi", n.get("tipo"), {}, {"navi": prima}))
		and (q["edifici"] as Array).all(func(b: Variant) -> bool: return b is Dictionary and _mezzo("edifici", "edifici", b.get("tipo"), {}, originale)))


## la missione pronta da giocare, {} se il testo non è una bozza buona
static func leggi(testo: String) -> Dictionary:
	var d: Dictionary = _documento(testo)
	if not d.get("base") is String or not d.get("missione") is Dictionary or not _semplice(d["base"]):
		return {}
	var base: String = d["base"]
	if not FileAccess.file_exists(MISSIONI % base):
		return {}
	var originale: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MISSIONI % base))
	var m: Dictionary = (d["missione"] as Dictionary).duplicate(true)
	# gli appunti di lavoro non servono a giocare, e sono testo libero
	m.erase("_come_si_legge")
	m.erase("storici")
	for k: String in ["senza_gregario", "gregario_al_suo_posto"]:     # del perché al gioco non serve niente: conta che ci sia
		if m.has(k):
			m[k] = "bozza"
	for o: Variant in m.get("obiettivi", []) if m.get("obiettivi") is Array else []:
		if o is Dictionary and (o as Dictionary).has("senza_segno"):
			o["senza_segno"] = "bozza"
	if not _pulito(m) or not _ha_la_forma(m, originale, d.get("nuova") == true) or not _tipi_noti(m, originale):
		return {}
	if (d.has("testi") and not _testi_buoni(d["testi"], base)) or not _obiettivi_scritti(m, d.get("testi"), base):
		return {}
	if (d.has("radio") and not _radio_buona(d["radio"], base)) or not _frasi_scritte(m, d.get("radio", {})):
		return {}
	if d.has("apertura") and not _apertura_buona(d["apertura"]):
		return {}
	m["id"] = base                         # testi, voci e filmati sono quelli della missione di partenza
	if d.get("nuova") == true:             # una partita nuova gioca con le regole di tutti (dati/volo/regole.json)
		m["motore_comune"] = true
		for i: Dictionary in m["inneschi"]:     # chi restava senza bombe perdeva: ora tornano (regola ricarica_s), e le bozze di prima non lo sanno
			if i["id"] == "a_vuoto":
				i["se"] = {"tipo": "tempo", "secondi": 1e6}
	return m


## le parole di una bozza buona, {} se non ne ha: quelle riscritte (chiave del testo → riga, o righe per il briefing) e le
## frasi nuove della radio (chiave → {voce, testo})
static func testi(testo: String) -> Dictionary:
	if leggi(testo).is_empty():
		return {}
	var d: Dictionary = JSON.parse_string(testo)
	var righe: Dictionary = (d.get("testi", {}) as Dictionary).duplicate()
	righe.merge(d.get("radio", {}), true)
	return righe


## il filmato d'apertura di una bozza buona: "originale", le sue inquadrature, o niente
static func filmato(testo: String) -> Variant:
	return null if leggi(testo).is_empty() else (JSON.parse_string(testo) as Dictionary).get("apertura")


static func _frase(r: Variant, lunga: int) -> bool:
	return r is String and not (r as String).strip_edges().is_empty() and (r as String).length() <= lunga


## frasi nuove: chiave «<base>.radio.studio_N», una voce che la missione di partenza ha già, e le parole
static func _radio_buona(radio: Variant, base: String) -> bool:
	if not radio is Dictionary or (radio as Dictionary).size() > FRASI_AL_MASSIMO or not FileAccess.file_exists(TESTI % base):
		return false
	var voci: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(TESTI % base)) as Dictionary).get("voci", {})
	var prima: String = base + ".radio.studio_"
	return (radio as Dictionary).keys().all(func(k: Variant) -> bool:
		var r: Variant = radio[k]
		return (String(k).begins_with(prima) and String(k).trim_prefix(prima).length() <= 3 and String(k).trim_prefix(prima).is_valid_int()
			and r is Dictionary and (r as Dictionary).size() == 2 and r.get("voce") is String and voci.has(r["voce"]) and _frase(r.get("testo"), FRASE_LUNGA)))


## ogni frase nuova che la missione dice ha le sue parole
static func _frasi_scritte(m: Dictionary, radio: Dictionary) -> bool:
	for i: Dictionary in m.get("inneschi", []):
		for a: Variant in i.get("allora", []) if i.get("allora") is Array else []:
			if not a is Dictionary or (a as Dictionary).get("tipo") != "radio":
				continue
			for c: Variant in a["battuta"] if a.get("battuta") is Array else [a.get("battuta")]:
				if not c is String or ((c as String).contains(".radio.studio_") and not radio.has(c)):
					return false
	return true


static func _numeri(v: Variant, quanti: int, da: float, a: float) -> bool:
	return v is Array and (v as Array).size() == quanti and (v as Array).all(func(x: Variant) -> bool: return x is float and x >= da and x <= a)


## la camera e il campo di una ripresa (anche della versione col telefono in piedi)
static func _inquadrata(q: Dictionary) -> bool:
	return ((not q.has("da") or _numeri(q["da"], 3, -5000.0, 5000.0)) and (not q.has("a") or _numeri(q["a"], 3, -5000.0, 5000.0))
		and (not q.has("fov") or _numeri(q["fov"], 2, 5.0, 120.0)))


static func _apertura_buona(v: Variant) -> bool:
	if v is String:
		return v == "originale"
	if not v is Dictionary or not (v as Dictionary).keys().all(func(k: Variant) -> bool: return k in ["riprese", "inquadrature"]):
		return false
	var riprese: Variant = (v as Dictionary).get("inquadrature")
	if not riprese is Array or (riprese as Array).is_empty() or (riprese as Array).size() > INQUADRATURE_AL_MASSIMO:
		return false
	var chi: RegEx = RegEx.create_from_string("\\A(giocatore|(gregario|nemico|nave)_[0-9]{1,3})\\z")
	var durata: float = 0.0
	for q: Variant in riprese:
		if not q is Dictionary or not (q as Dictionary).keys().all(func(k: Variant) -> bool: return typeof(q[k]) == DI_UNA_RIPRESA.get(k, TYPE_MAX)):
			return false
		var sotto: Dictionary = q.get("in_piedi", {})
		if (not q.has("dura") or q.get("camera") != "legata" or not q.has("da") or chi.search(str(q.get("chi", ""))) == null
				or not q.get("assetto", "volo") in ["aereo", "volo", "rotta"] or q.get("arrivo", "gioco") != "gioco"
				or q["dura"] < 1.0 or q["dura"] > 8.0 or q.get("mano", 0.0) < 0.0 or q.get("mano", 0.0) > 1.0
				or not sotto.keys().all(func(k: Variant) -> bool: return k in ["da", "a", "fov"]) or not _inquadrata(q) or not _inquadrata(sotto)):
			return false
		durata += q["dura"]
	return durata <= APERTURA_S + 0.001 and Filmato.errori({"id": "bozza", "inquadrature": riprese}).is_empty()


## la chiave di un obiettivo aggiunto nello studio: «<base>.obiettivo.studio_N»
static func _obiettivo_nuovo(chiave: String, base: String) -> bool:
	var prima: String = base + ".obiettivo.studio_"
	return chiave.begins_with(prima) and chiave.trim_prefix(prima).length() <= 3 and chiave.trim_prefix(prima).is_valid_int()


## ogni obiettivo aggiunto ha le sue parole
static func _obiettivi_scritti(m: Dictionary, testi_suoi: Variant, base: String) -> bool:
	return (m.get("obiettivi", []) as Array).all(func(o: Dictionary) -> bool:
		return not _obiettivo_nuovo(str(o.get("testo")), base) or (testi_suoi is Dictionary and (testi_suoi as Dictionary).has(o["testo"])))


## solo chiavi che la missione di partenza ha già, o di obiettivi aggiunti (le frasi nuove stanno in «radio»), e solo frasi da leggere
static func _testi_buoni(scritti: Variant, base: String) -> bool:
	if not scritti is Dictionary or not FileAccess.file_exists(TESTI % base):
		return false
	var originali: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(TESTI % base)) as Dictionary).get("testi", {})
	for k: Variant in scritti:
		if not (originali.has(k) or _obiettivo_nuovo(String(k), base)) or not String(k).get_slice(".", 1) in PARTI_SCRITTE:
			return false
		var di_piu_righe: bool = String(k) == base + ".briefing"
		if scritti[k] is Array != di_piu_righe:
			return false
		var righe: Array = scritti[k] if di_piu_righe else [scritti[k]]
		if righe.is_empty() or righe.size() > RIGHE_AL_MASSIMO or not righe.all(func(r: Variant) -> bool:
				return r is String and not (r as String).strip_edges().is_empty() and (r as String).length() <= RIGA_LUNGA):
			return false
	return true


static func _semplice(t: String) -> bool:
	if _nomi == null:
		_nomi = RegEx.create_from_string("\\A@?[A-Za-z0-9_. *-]{0,200}\\z")      # la chiocciola davanti: «uno di questa rosa»
	return _nomi.search(t) != null and not t.contains("..")


## solo nomi semplici (niente percorsi), numeri finiti, misure ragionevoli
static func _pulito(v: Variant, fondo: int = 0) -> bool:
	if fondo > 24:                     # le missioni del gioco arrivano a 14
		return false
	match typeof(v):
		TYPE_DICTIONARY:
			var d: Dictionary = v
			return d.size() <= 500 and d.keys().all(func(k: Variant) -> bool: return k is String and _semplice(k) and _pulito(d[k], fondo + 1))
		TYPE_ARRAY:
			var a: Array = v
			return a.size() <= 2000 and a.all(func(x: Variant) -> bool: return _pulito(x, fondo + 1))
		TYPE_STRING:
			return _semplice(v)
		TYPE_FLOAT:
			return is_finite(v) and absf(v) < 1.0e7
		TYPE_INT, TYPE_BOOL, TYPE_NIL:
			return true
	return false


static func _ha_la_forma(m: Dictionary, originale: Dictionary, nuova: bool) -> bool:
	for k: String in m:
		var atteso: int = typeof(originale[k]) if originale.has(k) else CAMPI.get(k, TYPE_MAX)
		if typeof(m[k]) != atteso:
			return false
	for k: String in (DELLA_NUOVA if nuova else originale.keys()):
		if not k in ["_come_si_legge", "storici", "navi", "bersagli", "contraerea"] and not m.has(k):
			return false
	for k: String in ELENCHI:
		for x: Variant in m.get(k, []):
			if not x is Dictionary or not (x as Dictionary).get("id") is String:
				return false
	return m.get("giocatore") is Dictionary and m.get("ambiente") is Dictionary and (m["ambiente"] as Dictionary).get("mappa") is String


static func _scheda(cartella: String, tipo: String) -> bool:
	return FileAccess.file_exists("res://mezzi/%s/%s/scheda.json" % [cartella, tipo])


static func _aereo(tipo: Variant) -> bool:
	return tipo is String and FileAccess.file_exists("res://dati/aerei/%s.json" % tipo)


## navi e bersagli: hanno il modello, o un ripiego che ce l'ha, o sono quelli della missione di partenza
static func _mezzo(cartella: String, elenco: String, tipo: Variant, m: Dictionary, originale: Dictionary) -> bool:
	if not tipo is String:
		return false
	var ripiego: Variant = (m.get("ripiego_modelli", {}) as Dictionary).get(tipo)
	return (_scheda(cartella, tipo) or tipo in SENZA_SCHEDA or (cartella == "edifici" and VistaParcheggio.ha(StringName(tipo)))
		or (ripiego is String and _scheda(cartella, ripiego))
		or (originale.get(elenco, []) as Array).any(func(x: Variant) -> bool: return (x as Dictionary).get("tipo") == tipo))


static func _tipi_noti(m: Dictionary, originale: Dictionary) -> bool:
	var mappa: String = m["ambiente"]["mappa"]
	if mappa != "mare" and not FileAccess.file_exists("res://dati/mappe/%s.json" % mappa):
		return false
	var aerei: int = 1
	if not _aereo((m["giocatore"] as Dictionary).get("tipo")):
		return false
	for g: Dictionary in m.get("gruppi", []):
		var quanti: Variant = g.get("quanti")
		if not _aereo(g.get("tipo")) or not (quanti is float or quanti is int) or quanti < 1:
			return false
		aerei += int(quanti)
	return (aerei <= AEREI_AL_MASSIMO
		and (m.get("navi", []) as Array).all(func(n: Variant) -> bool: return _mezzo("navi", "navi", n.get("tipo"), m, originale))
		and (m.get("bersagli", []) as Array).all(func(b: Variant) -> bool: return _mezzo("edifici", "bersagli", b.get("tipo"), m, originale)))


## la scritta che resta su ogni schermata finché si gioca qualcosa dello studio
static func marchio(dice: String = "Draft: nothing is saved") -> CanvasLayer:
	var strato: CanvasLayer = CanvasLayer.new()
	strato.name = "Bozza"
	strato.layer = 110
	var l: Marchio = Marchio.new()
	l.text = Traduzioni.t(dice)
	strato.add_child(l)
	return strato


## in basso a sinistra (al centro c'è la barra della salute), con le lettere grandi uguali su ogni schermo (11 punti); con la
## barra Home sta appena sopra di lei
class Marchio:
	extends Label

	func _ready() -> void:
		add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
		add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		get_viewport().size_changed.connect(_misura)
		_misura()

	func _misura() -> void:
		var u: float = maxf(0.25, get_viewport().get_final_transform().get_scale().x)      # pixel per unità del disegno
		var punto: float = maxf(1.0, DisplayServer.screen_get_scale()) / u
		add_theme_font_size_override("font_size", maxi(8, roundi(11.0 * punto)))
		add_theme_constant_override("outline_size", maxi(2, roundi(4.0 * punto)))
		var margini: Vector4 = Schermo.margini(get_window())
		set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, roundi(maxf(1.0 * punto, margini.w / u - 18.0 * punto)))
		offset_left = roundi(margini.x / u + 10.0 * punto)
		grow_vertical = Control.GROW_DIRECTION_BEGIN
