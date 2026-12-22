# Prova lingue (Godot 4.8, headless): confronta Godot con i risultati veri di src/lingua.js (attesi.json).
# 1) ogni chiave ha la traduzione in ogni lingua (sta nel CSV) e lo stesso numero di pezzi {}
# 2) frase(chiave, pezzi) e traduci(frase intera) danno la stessa frase del gioco, per il campione a seme fisso,
#    per tutte le frasi semplici e per ogni modello con i buchi
# 3) ogni carattere del testo di quella lingua esiste nel suo font (o nel ripiego di simboli / giapponese)
# 4) il cambio lingua in corsa emette il segnale e la frase cambia
# Esito: uscita 0 = VERDE, 1 = ROSSO. Lancio: vedi prova.sh.
extends SceneTree

const ATTESI := "res://attesi.json"
const MAX_STAMPATI := 40

var _errori: int = 0
var _controlli: int = 0
var _stampati: int = 0


func _init() -> void:
	var t := Traduzioni.new()
	t.inizializza()
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ATTESI))
	if dati.is_empty():
		_segna("attesi.json manca o non si legge: esegui attesi.mjs")
		quit(1)
		return
	var lingue: Array = Traduzioni.LINGUE
	var chiavi: Array = dati["chiavi"]

	# 1) ogni chiave: presente nel CSV della lingua, con lo stesso numero di pezzi
	for l: String in lingue:
		if l == "en":
			continue
		t.imposta(l, false)
		var presenti: Array = TranslationServer.get_translation_object(l).get_message_list()
		var assenti := 0
		var pezziDiversi := 0
		for c: Dictionary in chiavi:
			var chiave: String = c["chiave"]
			var n: int = c["pezzi"]
			_controlli += 1
			if not presenti.has(chiave):
				assenti += 1
				_segna("[%s] manca la traduzione: «%s»" % [l, chiave])
				continue
			var tr_chiave := TranslationServer.translate(chiave)
			if tr_chiave.count("{") != n:
				pezziDiversi += 1
				_segna("[%s] pezzi diversi (%d nella chiave): «%s» → «%s»" % [l, n, chiave, tr_chiave])
		print("[%s] chiavi senza traduzione: %d, con pezzi diversi: %d" % [l, assenti, pezziDiversi])

	# 2) stessa frase del gioco
	for l: String in lingue:
		t.imposta(l, false)
		var casi: Array = dati["lingue"][l]["casi"]
		var diversi := 0
		for caso: Dictionary in casi:
			var chiave: String = caso["chiave"]
			var pezzi: Array = caso["pezzi"]
			var pieno: String = caso["filled"]
			var atteso: String = caso["atteso"]
			var ottenuto: String = t.frase(chiave, pezzi)
			var ottenuto2: String = t.traduci(pieno)
			_controlli += 2
			if ottenuto != atteso or ottenuto2 != atteso:
				diversi += 1
				_segna("[%s] %s «%s»: frase()=«%s» traduci()=«%s» gioco=«%s»" % [l, caso["tipo"], chiave, ottenuto, ottenuto2, atteso])
		print("[%s] confronti con il gioco: %d, diversi: %d" % [l, casi.size(), diversi])

	# 3) font: ogni carattere del testo della lingua esiste nel font assegnato (o nel suo ripiego)
	for l: String in lingue:
		t.imposta(l, false)
		var testo := t.rosa()
		for c: Dictionary in chiavi:
			var tr_chiave := TranslationServer.translate(c["chiave"])
			testo += tr_chiave
		var manca_testo := _caratteri_senza_font(testo, t.font_testo())
		var manca_titoli := _caratteri_senza_font(testo, t.font_titoli())
		_controlli += 2
		if manca_testo != "":
			_segna("[%s] testo: caratteri senza font: %s" % [l, manca_testo])
		if manca_titoli != "":
			_segna("[%s] titoli: caratteri senza font: %s" % [l, manca_titoli])
		print("[%s] font testo: %s · titoli: %s" % [l, t.font_testo(l).get_font_name(), t.font_titoli(l).get_font_name()])

	# 4) cambio lingua in corsa
	var emessi := [0]
	t.lingua_cambiata.connect(func(_nuova: String) -> void: emessi[0] += 1)
	emessi[0] = 0
	t.imposta("it", false)
	var ita := t.frase("Guns level {} of {}", ["2", "4"])
	t.imposta("ja", false)
	var jap := t.frase("Guns level {} of {}", ["2", "4"])
	t.imposta("en", false)
	var ing := t.frase("Guns level {} of {}", ["2", "4"])
	_controlli += 4
	if emessi[0] != 3:
		_segna("il segnale lingua_cambiata è arrivato %d volte, attese 3" % emessi[0])
	if ing != "Guns level 2 of 4" or ita == ing or jap == ing:
		_segna("cambio in corsa: it=«%s» ja=«%s» en=«%s»" % [ita, jap, ing])
	print("cambio in corsa: it=«%s» ja=«%s» en=«%s»" % [ita, jap, ing])
	# la pagina di prova (foto) usa frase_in: deve dare lo stesso risultato di imposta + frase
	for l: String in lingue:
		t.imposta(l, false)
		var con_imposta := t.frase("MISSION BRIEFING")
		var con_in := t.frase_in(l, "MISSION BRIEFING")
		_controlli += 1
		if con_imposta != con_in:
			_segna("frase_in(%s) = «%s», imposta+frase = «%s»" % [l, con_in, con_imposta])
	t.imposta("en", false)

	t.free()
	print("controlli: %d, errori: %d" % [_controlli, _errori])
	print("ESITO: %s" % ("VERDE" if _errori == 0 else "ROSSO"))
	quit(0 if _errori == 0 else 1)


# Il carattere è coperto se il font lo ha o se lo ha un ripiego del font.
func _copre(c: String, f: Font) -> bool:
	var code := c.unicode_at(0)
	if f.has_char(code):
		return true
	for r: Font in f.fallbacks:
		if r.has_char(code):
			return true
	return false


func _caratteri_senza_font(testo: String, f: Font) -> String:
	var visti := {}
	var manca := ""
	for c: String in testo:
		if c == "\n" or c == " " or visti.has(c):
			continue
		visti[c] = true
		if not _copre(c, f):
			manca += c
	return manca


func _segna(msg: String) -> void:
	_errori += 1
	if _stampati < MAX_STAMPATI:
		_stampati += 1
		print("  ERRORE: " + msg)
	elif _stampati == MAX_STAMPATI:
		_stampati += 1
		print("  ...altri errori non stampati")
