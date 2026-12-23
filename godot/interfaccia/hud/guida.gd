extends "res://interfaccia/hud/pezzo.gd"
## «Che cosa fare adesso», sempre in vista e di lato, sotto l'obiettivo (Davide, 22/12: «dai dei checkpoints in cui guidi l'utente verso
## quello che deve essere l'obiettivo, gli fai capire bene cosa deve fare... deve essere tutto facilitato e guidato»). Una riga sola: che cosa
## si fa e a che distanza (o quanti ne restano). Quando cambia compare sotto, per qualche secondo, la frase della missione; quando un
## obiettivo è fatto lo dice in verde, con un suono. Il centro dello schermo resta vuoto. Il passo lo decide `PassoVolo`.

const Segni := preload("res://interfaccia/hud/segni.gd")

const ALTA: float = 30.0             ## punti: la riga da sola
const SOTTO: float = 17.0            ## in più quando la parola è lunga e la distanza va sotto
const CORPO: int = 15
const CORPO_FRASE: int = 12
const RIGHE_FRASE: int = 4
const MARGINE: float = 9.0
const MOSTRA_S: float = 7.0          ## s: quanto resta la frase dopo che l'obiettivo cambia
const ESITO_S: float = 2.4
const LAMPO_S: float = 0.5           ## s: la riga si accende quando la parola cambia

var passo: Dictionary = {}           ## vedi `PassoVolo.ora`
var frase_s: float = 0.0             ## s che la frase resta ancora
var esito_s: float = 0.0             ## s che resta ancora «fatto» (o «mancato»)
var riuscito: bool = true
var in_alto: String = ""             ## il valore del riquadro in alto (quanti, o quanto è lontano): qui non si ripete
var _lampo_s: float = 0.0
var _stati: Dictionary[String, int] = {}
var _detto: String = ""              ## ciò che è disegnato: si ridisegna solo se cambia
var _quale: String = "\n"            ## l'obiettivo di cui si parlava: cambia = la frase torna


func _init() -> void:
	super()
	visible = false


func azzera() -> void:
	passo = {}
	_stati.clear()
	frase_s = 0.0
	esito_s = 0.0
	_lampo_s = 0.0
	_detto = ""
	_quale = "\n"
	visible = false


## il passo di adesso e lo stato degli obiettivi; vero se è cambiata l'altezza (chi sta sotto va spostato)
func metti(nuovo: Dictionary, stati: Dictionary, delta: float) -> bool:
	var prima: float = altezza()
	var era: bool = visible
	for id: String in stati:
		var come: int = stati[id]
		if _stati.get(id, 0) == 0 and come != 0 and _stati.has(id):
			riuscito = come > 0
			esito_s = ESITO_S
			SuoniUI.suona(&"conferma" if riuscito else &"errore")
		_stati[id] = come
	if not nuovo.is_empty():
		var quale: String = str(nuovo.get("id", ""))
		if quale != _quale:
			_quale = quale
			frase_s = MOSTRA_S
			_lampo_s = LAMPO_S
		elif not passo.is_empty() and passo["azione"] != nuovo["azione"]:
			_lampo_s = LAMPO_S
	passo = nuovo
	frase_s = maxf(0.0, frase_s - delta) if esito_s <= 0.0 else frase_s     # la frase nuova aspetta che «fatto» sia passato
	esito_s = maxf(0.0, esito_s - delta)
	_lampo_s = maxf(0.0, _lampo_s - delta)
	visible = not passo.is_empty() or esito_s > 0.0
	var ora: String = "%s|%s|%s|%s|%s|%d" % [_riga(), _destra(), _frase(), esito_s > 0.0, _lampo_s > 0.0, roundi(dim().x)]
	if ora != _detto:
		_detto = ora
		queue_redraw()
	return era != visible or absf(altezza() - prima) > 0.5


## la parola di adesso, tradotta
func _riga() -> String:
	if esito_s > 0.0:
		return Traduzioni.t("DONE!" if riuscito else "MISSED")
	return Traduzioni.t(PianoVolo.PAROLE[passo["azione"]]) if not passo.is_empty() else ""


func _destra() -> String:
	if passo.is_empty() or esito_s > 0.0:
		return ""
	var lontano: bool = in_alto.ends_with("M")                  # «4.2 KM», «850 M»
	if passo["quanti"] > 1 and (in_alto == "" or lontano):
		return "×%d" % passo["quanti"]
	return Segni.distanza(passo["distanza"]) if passo["distanza"] >= 0.0 and not lontano else ""


func _frase() -> String:
	return str(passo.get("testo", "")) if frase_s > 0.0 and esito_s <= 0.0 else ""


func _paragrafo(largo_p: float) -> TextParagraph:
	var testo: String = _frase()
	if testo == "":
		return null
	for c: int in range(CORPO_FRASE, int(TemaUI.CORPO_MINIMO) - 1, -1):
		var p: TextParagraph = TextParagraph.new()
		p.width = largo_p * k
		p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		p.add_string(testo, TemaUI.piccolo(), roundi(c * k))
		if p.get_line_count() <= RIGHE_FRASE or c == int(TemaUI.CORPO_MINIMO):
			return p
	return null


## quanto è alta adesso, in punti
func altezza() -> float:
	var alta: float = ALTA + (SOTTO if _a_capo() else 0.0)
	var p: TextParagraph = _paragrafo(maxf(60.0, dim().x - MARGINE * 2.0))
	return alta if p == null else alta + p.get_size().y / k + 5.0


func testi_stretti() -> PackedStringArray:
	var male: PackedStringArray = []
	if _riga() != "" and corpo_per(_riga(), TemaUI.voci(), CORPO, _posto_parola()) < 0:
		male.append("guida: «%s» non sta nella riga" % _riga())
	var p: TextParagraph = _paragrafo(dim().x - MARGINE * 2.0)
	if p != null and p.get_line_count() > RIGHE_FRASE:
		male.append("guida: la frase passa le %d righe" % RIGHE_FRASE)
	return male


func _posto_parola() -> float:
	var d: String = _destra()
	var intero: float = dim().x - MARGINE * 2.0 - (18.0 if esito_s > 0.0 else 0.0)
	return intero - (largo(d, CORPO, TemaUI.voci()) + 8.0 if d != "" and not _a_capo() else 0.0)


## la parola e la distanza non stanno sulla stessa riga: la distanza va sotto
func _a_capo() -> bool:
	var d: String = _destra()
	if d == "":
		return false
	var resta: float = dim().x - MARGINE * 2.0 - largo(d, CORPO, TemaUI.voci()) - 8.0
	return corpo_per(_riga(), TemaUI.voci(), CORPO, resta) < 0


func _draw() -> void:
	if passo.is_empty() and esito_s <= 0.0:
		return
	var d: Vector2 = dim()
	var tinta: Color = AMBRA
	if esito_s > 0.0:
		tinta = TemaUI.VERDE if riuscito else TemaUI.ROSSO
	elif passo.get("amico", false):
		tinta = TemaUI.amico()
	targa(Rect2(Vector2.ZERO, d), 6.0, 0.55)
	rett(Rect2(0.0, 4.0, 3.0, d.y - 8.0), tinta)
	if _lampo_s > 0.0:
		rett(Rect2(3.0, 1.0, d.x - 4.0, ALTA - 2.0), Color(tinta, 0.35 * _lampo_s / LAMPO_S))
	var x: float = MARGINE
	if esito_s > 0.0:
		if riuscito:
			spezzata(PackedVector2Array([Vector2(x, 15), Vector2(x + 4, 19.5), Vector2(x + 12, 10)]), tinta, 2.6)
		else:
			linea(Vector2(x + 1, 10), Vector2(x + 11, 20), tinta, 2.6)
			linea(Vector2(x + 11, 10), Vector2(x + 1, 20), tinta, 2.6)
		x += 18.0
	_a_sinistra(_riga(), Vector2(x, ALTA / 2.0), tinta.lightened(0.15), _posto_parola())
	var destra: String = _destra()
	var capo: bool = _a_capo()
	if destra != "":
		var dove: Vector2 = Vector2(MARGINE, ALTA + SOTTO / 2.0 - 4.0) if capo else Vector2(d.x - MARGINE - largo(destra, CORPO, TemaUI.voci()), ALTA / 2.0)
		_a_sinistra(destra, dove, CREMA, 1000.0)
	var p: TextParagraph = _paragrafo(d.x - MARGINE * 2.0)
	if p != null:
		var pos: Vector2 = Vector2(MARGINE, ALTA - 2.0 + (SOTTO if capo else 0.0)) * k
		p.draw_outline(get_canvas_item(), pos, roundi(2.5 * k), Color(0.03, 0.06, 0.1, 0.6))
		p.draw(get_canvas_item(), pos, CREMA)


## una riga che comincia a `dove` (a metà altezza), rimpicciolita se serve
func _a_sinistra(testo: String, dove: Vector2, colore: Color, massimo: float) -> void:
	var f: Font = TemaUI.voci()
	var c: int = corpo_per(testo, f, CORPO, massimo)
	var px: int = roundi((c if c > 0 else int(TemaUI.CORPO_MINIMO)) * k)
	var p: Vector2 = Vector2(dove.x * k, dove.y * k + (f.get_ascent(px) - f.get_descent(px)) / 2.0).round()
	draw_string_outline(f, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(3.0 * k), Color(0, 0, 0, 0.6))
	draw_string(f, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colore)
