# Lingua del gioco in Godot 4.8. È l'autoload «Lingua» (vedi project.godot) e la classe Traduzioni per le prove.
# Dati: testi.csv (generato da converti.mjs) → traduzioni .translation importate da Godot, più le chiavi lette dal CSV
# (serve l'ordine dei modelli con i buchi {}, come in src/lingua.js: lunghezza decrescente, a parità l'ordine del file).
# Lingua: scelta salvata > lingua del dispositivo > inglese. In prova: --lingua=it nella riga di comando.
# Due modi di tradurre, uguali al gioco:
#   frase(chiave, pezzi)  la chiave è la frase inglese col buco {} («ALT {} M»); i pezzi riempiono i buchi, tradotti se sono parole note.
#   traduci(testo)        una frase intera in inglese (com'è nel gioco): cerca la chiave esatta, poi il modello con i buchi.
class_name Traduzioni
extends Node

signal lingua_cambiata(nuova: String)

const LINGUE: Array[String] = ["en", "it", "es", "fr", "de", "ja", "pt"]
const CSV := "res://testi.csv"
const FILE_SCELTA := "user://lingua.cfg"
const ROSA := {"en": "NESW", "it": "NESO", "es": "NESO", "fr": "NESO", "de": "NOSW", "ja": "北東南西", "pt": "NLSO"}   # le lettere della rosa dei venti, come in lingua.js
const DA_ESCAPARE := ".*+?^${}()|[]\\"
var FONT_LATINO: FontFile = preload("res://font/courier-prime-latin-400-normal.woff2")
var FONT_TITOLI: FontFile = preload("res://font/stardos-stencil-latin-700-normal.woff2")
var FONT_GIAPPONESE: FontFile = preload("res://font/noto-sans-jp-400.woff2")
var FONT_GIAPPONESE_GRASSETTO: FontFile = preload("res://font/noto-sans-jp-700.woff2")
# Simboli che i caratteri sopra non hanno (→ ★ ▶ Ⓐ ↑ · … ecc.): sottoinsieme di Inter, licenza OFL (font/LICENZA-inter-simboli.txt)
var FONT_SIMBOLI: FontFile = preload("res://font/simboli-inter-subset.woff2")

# Un modello con i buchi: la chiave, la sua espressione regolare e la posizione nel CSV.
class Modello extends RefCounted:
	var chiave: String
	var lunga: int
	var ordine: int
	var re: RegEx

var lingua: String = "en"
var _semplici: Dictionary = {}      # chiave senza {} → true
var _modelli: Array[Modello] = []   # già ordinati per lunghezza decrescente, a parità per ordine del CSV
var _cache: Dictionary = {}
var _re_lettere: RegEx
var _re_romani: RegEx
var _re_punteggiatura: RegEx
var _pronto := false


func _ready() -> void:
	inizializza()


## Carica il CSV e le traduzioni, poi sceglie la lingua. Chiamarla una volta sola (è sicura da richiamare).
func inizializza() -> void:
	if _pronto:
		return
	_pronto = true
	_re_lettere = RegEx.create_from_string("[A-Za-z]{2}")
	_re_romani = RegEx.create_from_string("\\A\\s*[IVX]{1,4}[\\s·.:)-]*\\z")
	_re_punteggiatura = RegEx.create_from_string("\\A(.*?)([.…:!?]+)\\z")
	_leggi_csv()
	# ripieghi: un carattere che il font non ha si cerca nel font di simboli, poi in quello giapponese
	var ripiego: Array[Font] = [FONT_SIMBOLI, FONT_GIAPPONESE]
	FONT_LATINO.fallbacks = ripiego
	FONT_TITOLI.fallbacks = ripiego
	var ripiego_ja: Array[Font] = [FONT_SIMBOLI]
	FONT_GIAPPONESE.fallbacks = ripiego_ja
	FONT_GIAPPONESE_GRASSETTO.fallbacks = ripiego_ja
	for l in LINGUE:
		var f := "res://testi.%s.translation" % l
		if ResourceLoader.exists(f):
			var t := load(f) as Translation
			if t:
				TranslationServer.add_translation(t)
	imposta(_lingua_iniziale(), false)


## Cambia lingua in corsa: nessun riavvio. Salva la scelta sul dispositivo, se `salva` è vero.
func imposta(nuova: String, salva: bool = true) -> void:
	if not LINGUE.has(nuova):
		return
	lingua = nuova
	TranslationServer.set_locale(nuova)
	_cache.clear()
	if salva:
		var cfg := ConfigFile.new()
		cfg.set_value("lingua", "scelta", nuova)
		cfg.save(FILE_SCELTA)
	lingua_cambiata.emit(nuova)


## La frase con i suoi pezzi. Esempio: frase("Guns level {} of {}", ["2", "4"]) → la frase in lingua attiva.
## Come in lingua.js: se la frase intera non ha due lettere di fila (es. «B&W»), resta com'è.
func frase(chiave: String, pezzi: Array = []) -> String:
	var inglese := _riempi(chiave, pezzi)
	if lingua == "en" or not _traducibile(inglese):
		return inglese
	var testo := TranslationServer.translate(chiave)
	if pezzi.is_empty():
		return testo
	var tradotti: Array[String] = []
	for p: Variant in pezzi:
		tradotti.append(traduci(str(p)))
	return testo.format(tradotti)


## Una frase in una lingua precisa, senza cambiare quella attiva (utile per una pagina con tutte le lingue).
func frase_in(l: String, chiave: String, pezzi: Array = []) -> String:
	var prima := lingua
	lingua = l
	TranslationServer.set_locale(l)
	var r := frase(chiave, pezzi)
	lingua = prima
	TranslationServer.set_locale(prima)
	return r


## Una frase intera in inglese (come la scrive il gioco): la traduce se la conosce.
func traduci(testo: String) -> String:
	if lingua == "en" or not _traducibile(testo):
		return testo
	var chiave_cache := lingua + "|" + testo   # la cache è per lingua: la stessa frase cambia da una lingua all'altra
	if _cache.has(chiave_cache):
		return _cache[chiave_cache]
	var t := testo.strip_edges()
	var inizio := testo.find(t)
	var prefisso := testo.substr(0, inizio)
	var suffisso := testo.substr(inizio + t.length())
	var r: Variant = _cerca(t)
	if r == null:
		# il solo nome, senza punto finale o puntini: «MISSIONE.» → traduzione di «MISSIONE» + «.»
		var m := _re_punteggiatura.search(t)
		if m:
			var base: Variant = _cerca(m.get_string(1))
			if base != null:
				r = str(base) + m.get_string(2)
	if r == null:
		r = testo
	else:
		r = prefisso + str(r) + suffisso
	# Niente scorciatoia «il testo già tradotto non si riprova» (lingua.js la usa): così la stessa frase dà sempre la stessa risposta.
	_cache[chiave_cache] = r
	return r


func _traducibile(s: String) -> bool:
	return not s.is_empty() and _re_lettere.search(s) != null and _re_romani.search(s) == null


func _riempi(chiave: String, pezzi: Array) -> String:
	var parti := chiave.split("{}")
	var out := parti[0]
	for i in range(1, parti.size()):
		out += (str(pezzi[i - 1]) if i - 1 < pezzi.size() else "{}") + parti[i]
	return out


## Una lettera per ogni lingua della rosa dei venti (N E S W nelle lingue che lo dicono così).
func rosa() -> String:
	return rosa_di(lingua)


func rosa_di(l: String) -> String:
	return ROSA[l]


## Il carattere per il testo normale e per i titoli, secondo la lingua attiva o una lingua scelta.
func font_testo(l: String = "") -> FontFile:
	var q := l if l != "" else lingua
	return FONT_GIAPPONESE if q == "ja" else FONT_LATINO


func font_titoli(l: String = "") -> FontFile:
	var q := l if l != "" else lingua
	return FONT_GIAPPONESE_GRASSETTO if q == "ja" else FONT_TITOLI


func _cerca(s: String) -> Variant:
	if _semplici.has(s):
		return TranslationServer.translate(s)
	for m in _modelli:
		var r := m.re.search(s)
		if r == null:
			continue
		var pezzi: Array[String] = []
		for i: int in range(1, r.get_group_count() + 1):
			pezzi.append(traduci(r.get_string(i)))
		return TranslationServer.translate(m.chiave).format(pezzi)
	return null


func _leggi_csv() -> void:
	var f := FileAccess.open(CSV, FileAccess.READ)
	if f == null:
		push_error("Manca %s: esegui converti.mjs" % CSV)
		return
	f.get_csv_line()   # intestazione: keys,en,it,…
	var ordine := 0
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() == 0 or r[0] == "":
			continue
		var chiave := r[0]
		if chiave.contains("{}"):
			var m := Modello.new()
			m.chiave = chiave
			m.lunga = chiave.length()
			m.ordine = ordine
			m.re = _regex_del_modello(chiave)
			_modelli.append(m)
		else:
			_semplici[chiave] = true
		ordine += 1
	_modelli.sort_custom(func(a: Modello, b: Modello) -> bool:
		if a.lunga != b.lunga:
			return a.lunga > b.lunga
		return a.ordine < b.ordine)


func _regex_del_modello(chiave: String) -> RegEx:
	var parti: PackedStringArray = []
	for p: String in chiave.split("{}"):
		parti.append(_escapa(p))
	# (?s): il punto prende anche il a capo; \A e \z: inizio e fine vera (il $ di Godot accetta anche un a capo finale)
	return RegEx.create_from_string("(?s)\\A" + "(.+?)".join(parti) + "\\z")


func _escapa(s: String) -> String:
	var out := ""
	for c: String in s:
		if DA_ESCAPARE.contains(c):
			out += "\\"
		out += c
	return out


func _lingua_iniziale() -> String:
	for a: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--lingua="):
			var q := a.trim_prefix("--lingua=")
			if LINGUE.has(q):
				return q
	var cfg := ConfigFile.new()
	if cfg.load(FILE_SCELTA) == OK:
		var s: String = cfg.get_value("lingua", "scelta", "")
		if LINGUE.has(s):
			return s
	var dispositivo := OS.get_locale_language()
	return dispositivo if LINGUE.has(dispositivo) else "en"
