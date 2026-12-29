class_name Traduzioni
extends RefCounted
## Le lingue del gioco. La chiave è la frase inglese; un buco `{}` nella chiave si riempie coi pezzi, in ordine.
##   Traduzioni.t("Guns level {} of {}", [2, 4])   una frase coi suoi pezzi (è il modo normale)
##   Traduzioni.intera("ALT 1200 M")               una frase già composta: cerca la chiave esatta, poi il modello coi buchi
## Le traduzioni stanno in lingue/<gruppo>.csv (keys,en,it,es,fr,de,ja,pt). `testi` viene dal gioco di oggi e lo scrive
## strumenti/interfaccia/converti-testi.mjs; gli altri gruppi sono le frasi nuove, scritte a mano. Nelle traduzioni i buchi sono {0}, {1}…
## La lingua si sceglie con Impostazioni «gioco/lingua». Quando cambia, ogni Control riceve NOTIFICATION_TRANSLATION_CHANGED.

const LINGUE: Array[String] = ["en", "it", "es", "fr", "de", "ja", "pt"]
const GRUPPI: Array[String] = ["testi", "hud", "menu", "conto", "voci"]
const CARTELLA: String = "res://lingue/"
const DA_ESCAPARE: String = ".*+?^${}()|[]\\"
## le lettere della rosa dei venti
const ROSA: Dictionary[String, String] = {"en": "NESW", "it": "NESO", "es": "NESO", "fr": "NESO", "de": "NOSW", "ja": "北東南西", "pt": "NLSO"}


class Modello extends RefCounted:
	var chiave: String
	var ordine: int
	var re: RegEx


static var lingua: String = "en"
static var _semplici: Dictionary[String, bool] = {}
static var _modelli: Array[Modello] = []            # i più lunghi per primi
static var _cache: Dictionary[String, String] = {}
static var _re_lettere: RegEx
static var _re_romani: RegEx
static var _re_punteggiatura: RegEx
static var _pronto: bool = false
static var _voci: Array[String] = []                # le lingue dei sottotitoli già aggiunte: nel browser arriva solo quella di chi gioca


## carica le traduzioni e applica la lingua scelta. Si può chiamare quante volte si vuole
static func prepara() -> void:
	if _pronto:
		return
	_pronto = true
	_re_lettere = RegEx.create_from_string("[A-Za-z]{2}")
	_re_romani = RegEx.create_from_string("\\A\\s*[IVX]{1,4}[\\s·.:)-]*\\z")
	_re_punteggiatura = RegEx.create_from_string("\\A(.*?)([.…:!?]+)\\z")
	var chiavi: PackedStringArray = []
	for g: String in GRUPPI:
		if g == "voci":
			continue
		for l: String in LINGUE:
			var via: String = "%s%s.%s.translation" % [CARTELLA, g, l]
			if not ResourceLoader.exists(via):
				continue
			var tr_lingua: Translation = load(via) as Translation
			TranslationServer.add_translation(tr_lingua)
			if l == "en":
				chiavi.append_array(tr_lingua.get_message_list())
	_dividi(chiavi)
	voci()
	Impostazioni.cambiata.connect(func(gruppo: StringName, chiave: StringName) -> void:
		if gruppo == &"gioco" and chiave == &"lingua":
			_applica())
	_applica()


## i sottotitoli della radio e dei briefing. Sono chiavi, non frasi inglesi: non entrano fra i modelli. Lo richiama Pacchetti quando
## arrivano; dove il gioco è intero entrano tutte le lingue al primo colpo
static func voci() -> void:
	if not _pronto:
		return
	for l: String in LINGUE:
		var via: String = "%svoci.%s.translation" % [CARTELLA, l]
		if l in _voci or Pacchetti.deve_arrivare(via) or not ResourceLoader.exists(via):
			continue
		_voci.append(l)
		TranslationServer.add_translation(load(via) as Translation)


static func _applica() -> void:
	var scelta: String = Impostazioni.leggi("gioco/lingua")
	if not LINGUE.has(scelta):
		scelta = OS.get_locale_language()
	imposta(scelta if LINGUE.has(scelta) else "en")


## cambia la lingua senza salvarla (la scelta vera si scrive in Impostazioni)
static func imposta(nuova: String) -> void:
	assert(LINGUE.has(nuova), "lingua sconosciuta: " + nuova)
	prepara()
	lingua = nuova
	_cache.clear()
	TranslationServer.set_locale(nuova)
	# lingua cambiata a volo già caricato: i suoi sottotitoli vanno presi adesso, non alla missione dopo
	var suoi: Array[StringName] = [StringName("lingua-" + nuova)]
	if not _voci.is_empty() and not Pacchetti.mancano(suoi).is_empty():
		Pacchetti.prendi(suoi)


## la frase coi suoi pezzi, nella lingua attiva. I pezzi che sono parole note si traducono anche loro
static func t(chiave: String, pezzi: Array = []) -> String:
	prepara()
	var inglese: String = _riempi(chiave, pezzi)
	if lingua == "en" or not _traducibile(inglese):
		return inglese
	var tradotta: String = TranslationServer.translate(chiave)
	if pezzi.is_empty():
		return tradotta
	var tradotti: Array[String] = []
	for p: Variant in pezzi:
		tradotti.append(intera(str(p)))
	return tradotta.format(tradotti)


## una frase inglese già composta: la traduce se la conosce, altrimenti la restituisce com'è
static func intera(frase: String) -> String:
	prepara()
	if lingua == "en" or not _traducibile(frase):
		return frase
	if _cache.has(frase):
		return _cache[frase]
	var netta: String = frase.strip_edges()
	var inizio: int = frase.find(netta)
	var r: String = _cerca(netta)
	if r.is_empty():
		# la stessa frase senza punto finale o puntini: «MISSION.» vale «MISSION» più il punto
		var m: RegExMatch = _re_punteggiatura.search(netta)
		if m != null:
			var base: String = _cerca(m.get_string(1))
			if not base.is_empty():
				r = base + m.get_string(2)
	var esito: String = frase if r.is_empty() else frase.substr(0, inizio) + r + frase.substr(inizio + netta.length())
	if _cache.size() > 2000:
		_cache.clear()
	_cache[frase] = esito
	return esito


static func rosa() -> String:
	return ROSA[lingua]


static func _traducibile(s: String) -> bool:
	return not s.is_empty() and _re_lettere.search(s) != null and _re_romani.search(s) == null


static func _riempi(chiave: String, pezzi: Array) -> String:
	var parti: PackedStringArray = chiave.split("{}")
	var esito: String = parti[0]
	for i: int in range(1, parti.size()):
		esito += (str(pezzi[i - 1]) if i - 1 < pezzi.size() else "{}") + parti[i]
	return esito


## "" se la frase non è nota
static func _cerca(s: String) -> String:
	if _semplici.has(s):
		return TranslationServer.translate(s)
	for m: Modello in _modelli:
		var r: RegExMatch = m.re.search(s)
		if r == null:
			continue
		var pezzi: Array[String] = []
		for i: int in range(1, r.get_group_count() + 1):
			pezzi.append(intera(r.get_string(i)))
		return TranslationServer.translate(m.chiave).format(pezzi)
	return ""


static func _dividi(chiavi: PackedStringArray) -> void:
	# a parità di lunghezza decide l'ordine del gioco di oggi, scritto in modelli.json (il file .csv non entra nel gioco esportato)
	var ordine: Array = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "modelli.json"))
	var posti: Dictionary[String, int] = {}
	for i: int in ordine.size():
		posti[ordine[i]] = i
	for chiave: String in chiavi:
		if not chiave.contains("{}"):
			_semplici[chiave] = true
			continue
		var m: Modello = Modello.new()
		m.chiave = chiave
		m.ordine = posti.get(chiave, ordine.size() + _modelli.size())
		m.re = _regex_del_modello(chiave)
		_modelli.append(m)
	_modelli.sort_custom(func(a: Modello, b: Modello) -> bool:
		if a.chiave.length() != b.chiave.length():
			return a.chiave.length() > b.chiave.length()
		return a.ordine < b.ordine)


static func _regex_del_modello(chiave: String) -> RegEx:
	var parti: PackedStringArray = []
	for p: String in chiave.split("{}"):
		parti.append(_escapa(p))
	# (?s): il punto prende anche l'a capo; \A e \z sono l'inizio e la fine veri ($ accetterebbe un a capo finale)
	return RegEx.create_from_string("(?s)\\A" + "(.+?)".join(parti) + "\\z")


static func _escapa(s: String) -> String:
	var esito: String = ""
	for c: String in s:
		if DA_ESCAPARE.contains(c):
			esito += "\\"
		esito += c
	return esito
