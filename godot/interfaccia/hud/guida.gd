extends "res://interfaccia/hud/pezzo.gd"
## «Che cosa fare adesso», sempre in vista e di lato, sotto l'obiettivo (Davide, 22/12: «dai dei checkpoints in cui guidi l'utente verso
## quello che deve essere l'obiettivo, gli fai capire bene cosa deve fare... deve essere tutto facilitato e guidato»). Una riga sola: che cosa
## si fa e a che distanza (o quanti ne restano). Quando arriva un obiettivo nuovo compare sotto, per qualche secondo, con la
## casella vuota; quando è fatto lo dice in ambra, con un suono, e la casella si spunta. È tutto un pannello di vetro scuro in Barlow:
## la carta e la macchina da scrivere stanno nel taccuino a gioco fermo, mai in volo. Quelli già letti sul taccuino alla
## partenza non si ripetono. Il centro dello schermo resta vuoto. Il passo lo decide `PassoVolo`.

const Segni := preload("res://interfaccia/hud/segni.gd")

const ALTA: float = 30.0             ## punti: la riga da sola
const SOTTO: float = 17.0            ## in più quando la parola è lunga e la distanza va sotto
const CORPO: int = 15
const CORPO_FRASE: int = 13
const CORPO_FRASE_MINIMO: int = 12
const RIGHE_FRASE: int = 4
const MARGINE: float = 9.0
const MOSTRA_S: float = 7.0          ## s: quanto resta la frase dopo che l'obiettivo cambia
const ESITO_S: float = 2.4
const LAMPO_S: float = 0.5           ## s: la riga si accende quando la parola cambia
const LETTERA: float = 23.0          ## lo spazio della lettera dell'obiettivo davanti alla parola
const CASELLA: float = 17.0          ## lo spazio della casella accanto all'appunto

var passo: Dictionary = {}           ## vedi `PassoVolo.ora`
var senza_frase: bool = false        ## da fuori: non c'è posto (telefono in piedi, carta grande), resta la riga sola
var frase_s: float = 0.0             ## s che la frase resta ancora
var esito_s: float = 0.0             ## s che resta ancora «fatto» (o «mancato»)
var riuscito: bool = true
var in_alto: String = ""             ## il valore del riquadro in alto (quanti, o quanto è lontano): qui non si ripete
var _lampo_s: float = 0.0
var _stati: Dictionary[String, int] = {}
var _detto: String = ""              ## ciò che è disegnato: si ridisegna solo se cambia
var _quale: String = "\n"            ## l'obiettivo di cui si parlava: cambia = la frase torna
var _fatto: String = ""              ## il testo dell'obiettivo appena deciso: si mostra spuntato
var _letti: Dictionary[String, bool] = {}    ## gli obiettivi già letti sul taccuino
var _ristretta: bool = false         ## la frase è stata tolta da fuori: al prossimo giro chi sta attorno va rimesso a posto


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
	_fatto = ""
	_letti.clear()
	_ristretta = false
	visible = false


## il taccuino ha appena mostrato queste righe: la frase degli obiettivi già letti non torna
func letti(righe: Array[Dictionary]) -> void:
	for r: Dictionary in righe:
		if r["genere"] == "obiettivo":
			_letti[str(r["id"])] = true
	if _letti.has(_quale) and frase_s > 0.0:
		frase_s = 0.0
		_ristretta = true


## il passo di adesso e lo stato degli obiettivi; vero se è cambiata l'altezza (chi sta sotto va spostato). `altrui`: dato un obiettivo
## appena riuscito, vero se l'hanno compiuto gli altri senza chi gioca: allora non è lui che ha «fatto»
func metti(nuovo: Dictionary, stati: Dictionary, delta: float, dati: Dictionary = {}, altrui: Callable = Callable()) -> bool:
	var prima: float = altezza()
	var era: bool = visible
	for id: String in stati:
		var come: int = stati[id]
		if come < 0 and dati.has("infinita"):          # facoltativo: se è andata male non è una colpa
			pass
		elif _stati.get(id, 0) == 0 and come != 0 and _stati.has(id) and not (altrui.is_valid() and altrui.call(id)):
			riuscito = come > 0
			esito_s = ESITO_S
			_fatto = ""
			for o: Dictionary in dati.get("obiettivi", []):
				if str(o.get("id", "")) == id:
					_fatto = TestiMissione.testo(str(o.get("testo", "")))
			SuoniUI.suona(&"conferma" if riuscito else &"errore")
		_stati[id] = come
	if not nuovo.is_empty():
		var quale: String = str(nuovo.get("id", ""))
		if quale != _quale:
			_quale = quale
			frase_s = 0.0 if _letti.has(quale) else MOSTRA_S
			_lampo_s = LAMPO_S
		elif not passo.is_empty() and passo["azione"] != nuovo["azione"]:
			_lampo_s = LAMPO_S
	passo = nuovo
	frase_s = maxf(0.0, frase_s - delta) if esito_s <= 0.0 else frase_s     # la frase nuova aspetta che «fatto» sia passato
	esito_s = maxf(0.0, esito_s - delta)
	_lampo_s = maxf(0.0, _lampo_s - delta)
	visible = not passo.is_empty() or esito_s > 0.0
	var ora: String = "%s|%s|%s|%s|%s|%s|%d" % [_lettera(), _riga(), _destra(), _frase(), esito_s > 0.0, _lampo_s > 0.0, roundi(dim().x)]
	if ora != _detto:
		_detto = ora
		queue_redraw()
	var spostata: bool = _ristretta
	_ristretta = false
	return spostata or era != visible or absf(altezza() - prima) > 0.5


## la parola di adesso, tradotta
func _riga() -> String:
	if esito_s > 0.0:
		return Traduzioni.t("DONE!" if riuscito else "MISSED")
	if passo.is_empty():
		return ""
	return Traduzioni.t(PianoVolo.PAROLE[passo["azione"]])


## battaglia aperta: la lettera dell'obiettivo, la stessa del suo segno in volo
func _lettera() -> String:
	return str(passo.get("lettera", "")) if esito_s <= 0.0 else ""


func _destra() -> String:
	if passo.is_empty() or esito_s > 0.0:
		return ""
	var lontano: bool = in_alto.ends_with("M")                  # «4.2 KM», «850 M»
	if passo["quanti"] > 1 and (in_alto == "" or lontano):
		return "×%d" % passo["quanti"]
	return Segni.distanza(passo["distanza"]) if passo["distanza"] >= 0.0 and not lontano else ""


func _frase() -> String:
	if senza_frase:
		return ""
	if esito_s > 0.0:
		return _fatto
	return str(passo.get("testo", "")) if frase_s > 0.0 else ""


func _paragrafo(largo_p: float) -> TextParagraph:
	var testo: String = _frase()
	if testo == "":
		return null
	for c: int in range(CORPO_FRASE, CORPO_FRASE_MINIMO - 1, -1):
		var p: TextParagraph = TextParagraph.new()
		p.width = largo_p * k
		p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		p.add_string(testo, TemaUI.piccolo(), roundi(c * k))
		if p.get_line_count() <= RIGHE_FRASE or c == CORPO_FRASE_MINIMO:
			return p
	return null


## quanto è alta adesso, in punti
func altezza() -> float:
	var alta: float = ALTA + (SOTTO if _a_capo() else 0.0)
	var p: TextParagraph = _paragrafo(maxf(60.0, _largo_appunto()))
	return alta if p == null else alta + p.get_size().y / k + 11.0


func _largo_appunto() -> float:
	return dim().x - MARGINE * 2.0 - CASELLA


func testi_stretti() -> PackedStringArray:
	var male: PackedStringArray = []
	if _riga() != "" and corpo_per(_riga(), TemaUI.voci(), CORPO, _posto_parola()) < 0:
		male.append("guida: «%s» non sta nella riga" % _riga())
	var p: TextParagraph = _paragrafo(_largo_appunto())
	if p != null and p.get_line_count() > RIGHE_FRASE:
		male.append("guida: la frase passa le %d righe" % RIGHE_FRASE)
	return male


func _posto_parola() -> float:
	var d: String = _destra()
	var intero: float = dim().x - MARGINE * 2.0 - (18.0 if esito_s > 0.0 else 0.0) - (LETTERA if _lettera() != "" else 0.0)
	return intero - (largo(d, CORPO, TemaUI.voci()) + 8.0 if d != "" and not _a_capo() else 0.0)


## la parola e la distanza non stanno sulla stessa riga: la distanza va sotto
func _a_capo() -> bool:
	var d: String = _destra()
	if d == "":
		return false
	var resta: float = dim().x - MARGINE * 2.0 - largo(d, CORPO, TemaUI.voci()) - 8.0 - (LETTERA if _lettera() != "" else 0.0)
	return corpo_per(_riga(), TemaUI.voci(), CORPO, resta) < 0


func _draw() -> void:
	if passo.is_empty() and esito_s <= 0.0:
		return
	var d: Vector2 = dim()
	var tinta: Color = AMBRA
	if esito_s > 0.0:
		tinta = AMBRA if riuscito else SPENTO
	elif passo.get("amico", false):
		tinta = TemaUI.amico()
	vetro(Rect2(Vector2.ZERO, d))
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
	if _lettera() != "":
		rett(Rect2(x, ALTA / 2.0 - 8.0, 16.0, 16.0), Color(TemaUI.amico() if passo.get("amico", false) else TemaUI.nemico(), 0.9))
		_a_sinistra(_lettera(), Vector2(x + (16.0 - largo(_lettera(), 13, TemaUI.voci())) / 2.0, ALTA / 2.0), CREMA, 16.0)
		x += LETTERA
	_a_sinistra(_riga(), Vector2(x, ALTA / 2.0), tinta.lightened(0.15), _posto_parola())
	var destra: String = _destra()
	var capo: bool = _a_capo()
	if destra != "":
		var dove: Vector2 = Vector2(MARGINE, ALTA + SOTTO / 2.0 - 4.0) if capo else Vector2(d.x - MARGINE - largo(destra, CORPO, TemaUI.voci()), ALTA / 2.0)
		_a_sinistra(destra, dove, CREMA, 1000.0)
	var p: TextParagraph = _paragrafo(_largo_appunto())
	if p != null:
		_appunto(p, ALTA - 1.0 + (SOTTO if capo else 0.0))


## l'obiettivo per intero sotto un filo: la casella (vuota, o segnata quando è deciso) e la frase
func _appunto(p: TextParagraph, y: float) -> void:
	linea(Vector2(MARGINE, y + 0.5), Vector2(dim().x - MARGINE, y + 0.5), Color(BIANCO_CALDO, 0.16))
	var c: Vector2 = Vector2(MARGINE, y + 6.0)
	for lati: Array in [[0, 0, 11, 0], [11, 0, 11, 11], [11, 11, 0, 11], [0, 11, 0, 0]]:
		linea(c + Vector2(lati[0], lati[1]), c + Vector2(lati[2], lati[3]), BIANCO_CALDO, 1.3)
	if esito_s > 0.0:
		if riuscito:
			spezzata(PackedVector2Array([c + Vector2(1.5, 5.5), c + Vector2(4.5, 9.5), c + Vector2(13.5, -2.0)]), AMBRA, 2.4)
		else:
			linea(c, c + Vector2(11, 11), SPENTO, 2.2)
			linea(c + Vector2(11, 0), c + Vector2(0, 11), SPENTO, 2.2)
	p.draw(get_canvas_item(), Vector2(MARGINE + CASELLA, y + 4.0) * k, BIANCO_CALDO)


## una riga che comincia a `dove` (a metà altezza), rimpicciolita se serve
func _a_sinistra(testo: String, dove: Vector2, colore: Color, massimo: float) -> void:
	var f: Font = TemaUI.voci()
	var c: int = corpo_per(testo, f, CORPO, massimo)
	var px: int = roundi((c if c > 0 else int(TemaUI.CORPO_MINIMO)) * k)
	var p: Vector2 = Vector2(dove.x * k, dove.y * k + (f.get_ascent(px) - f.get_descent(px)) / 2.0).round()
	draw_string_outline(f, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(3.0 * k), Color(0, 0, 0, 0.6))
	draw_string(f, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colore)
