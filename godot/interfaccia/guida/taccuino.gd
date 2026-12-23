class_name Taccuino
extends Control
## Il taccuino del pilota: una pagina di appunti del 1942 con gli obiettivi come caselle da spuntare (Davide, 23/12: «quando parte una
## missione delle campagne mostra sempre una specie di taccuino con gli appunti in cui si vede chiaramente gli obiettivi della missione
## tipo checkbox da spuntare»). Righe e tappe vengono dai dati della missione (le 80 della campagna e quelle fatte nello studio), le
## spunte dallo stato vero degli obiettivi (0 aperto, 1 riuscito, -1 fallito). Si disegna da solo a qualunque larghezza: lo usano la
## partenza e il volo (`foglio_missione.gd`), la pausa e il rapporto.

const CARTA_PAGINA: Color = Color("efe7cf")
const RIGATURA: Color = Color(0.45, 0.6, 0.72, 0.38)
const MARGINE_ROSSO: Color = Color(0.74, 0.34, 0.27, 0.55)
const INCHIOSTRO: Color = Color("1d2b36")
const TENUE: Color = Color(0.11, 0.17, 0.21, 0.66)
const PENNA_BLU: Color = Color("2a4f86")
const MATITA_ROSSA: Color = Color("b3321f")

const RIGO: float = 21.0             ## punti: la distanza fra due righe stampate
const CORPO: float = 14.0
const CORPO_TITOLO: float = 21.0
const CORPO_PICCOLO: float = 11.5
const SINISTRA: float = 58.0         ## dove comincia il testo: prima ci sono la riga rossa e la casella
const RIGA_ROSSA: float = 32.0
const DESTRA: float = 12.0
const ALTO: float = 17.0             ## lo spazio degli anelli
const SPUNTA_S: float = 0.45         ## s: quanto ci mette la matita a fare il segno
const SCALE: PackedFloat32Array = [1.0, 0.92, 0.85, 0.78]     ## se la pagina non ci sta in altezza, si scrive un po' più piccolo

var righe: Array[Dictionary] = []    ## vedi `voci`
var titolo: String = ""
var luogo: String = ""
var _k: float = 1.0                  ## unità per punto, già con la scala
var _largo: float = 0.0              ## punti (alla scala scelta)
var _alto: float = 0.0
var _disposte: Array[Dictionary] = []    ## [{riga, paragrafo, y (linea di base della prima riga)}]
var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## le righe della pagina: gli obiettivi principali (e quelli arrivati in volo), le condizioni delle stelle che non ripetono un
## obiettivo, le tappe del piano di volo. `prese` = le stelle già guadagnate (nel rapporto)
static func voci(m: Dictionary, stati: Dictionary, con_stelle: bool = true, con_piano: bool = true, prese: Array = []) -> Array[Dictionary]:
	var v: Array[Dictionary] = []
	var principali: PackedStringArray = []
	var tutti: Array = m.get("obiettivi", [])
	for o: Dictionary in tutti:
		var id: String = str(o.get("id", ""))
		var principale: bool = o.get("genere", "") == "principale"
		if principale:
			principali.append(id)
		var subito: bool = principale and not o.has("quando")
		var testo: String = TestiMissione.testo(str(o.get("testo", "")))
		if testo != "" and (subito or stati.has(id)):
			v.append({"genere": "obiettivo", "id": id, "testo": testo, "stato": int(stati.get(id, 0))})
	if v.is_empty():          # l'obiettivo principale arriva dopo e niente è ancora comparso: si scrive lo stesso
		for o: Dictionary in tutti:
			var testo: String = TestiMissione.testo(str(o.get("testo", "")))
			if o.get("genere", "") == "principale" and testo != "":
				v.append({"genere": "obiettivo", "id": str(o.get("id", "")), "testo": testo, "stato": 0})
	if con_stelle:
		var stelle: Array = m.get("stelle", [])
		var altre: Array[Dictionary] = []
		for i: int in stelle.size():
			var s: Dictionary = stelle[i]
			var se: Dictionary = s.get("se", {})
			var testo: String = TestiMissione.testo(str(s.get("testo", "")))
			if testo == "" or (se.get("tipo", "") == "obiettivo" and principali.has(str(se.get("id", "")))):
				continue
			altre.append({"genere": "stella", "id": "stella%d" % i, "testo": testo, "stato": 1 if i < prese.size() and bool(prese[i]) else 0})
		if not altre.is_empty():
			v.append({"genere": "capo", "id": "", "testo": Traduzioni.t("FOR THE STARS"), "stato": 0})
			v.append_array(altre)
	if con_piano:
		var tappe: PackedStringArray = []
		for t: Dictionary in PianoVolo.tappe(m):
			tappe.append("%d %s" % [tappe.size() + 1, Traduzioni.t(PianoVolo.PAROLE[t["azione"]])])
		if not tappe.is_empty():
			v.append({"genere": "piano", "id": "", "testo": "  ›  ".join(tappe), "stato": 0})
	return v


func metti(m: Dictionary, stati: Dictionary, con_stelle: bool = true, con_piano: bool = true, prese: Array = []) -> void:
	var id: String = str(m.get("id", ""))
	titolo = TestiMissione.testo(id + ".titolo")
	luogo = TestiMissione.testo(id + ".luogo")
	righe = voci(m, stati, con_stelle, con_piano, prese)
	_t = 0.0
	set_process(da_spuntare())
	queue_redraw()


## c'è qualche casella già decisa: la matita la segna davanti a chi guarda
func da_spuntare() -> bool:
	return righe.any(func(r: Dictionary) -> bool: return r["stato"] != 0)


## quante caselle degli obiettivi portano il segno (o la croce)
func spunte() -> int:
	return righe.filter(func(r: Dictionary) -> bool: return r["genere"] == "obiettivo" and r["stato"] != 0).size()


## impagina alla larghezza data (in punti) e dice quanto è alta la pagina, in punti dello schermo
func disponi(largo: float, punto: float, alto_massimo: float = 0.0) -> float:
	var scala: float = 1.0
	for s: float in SCALE:
		scala = s
		_k = punto * s
		_largo = largo / s
		_alto = _impagina()
		if alto_massimo <= 0.0 or _alto * s <= alto_massimo:
			break
	size = Vector2(_largo, _alto) * _k
	custom_minimum_size = size
	queue_redraw()
	return _alto * scala


func _paragrafo(testo: String, font: Font, corpo: float, largo: float) -> TextParagraph:
	var p: TextParagraph = TextParagraph.new()
	p.width = largo * _k
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(testo, font, roundi(corpo * _k))
	return p


func _impagina() -> float:
	_disposte.clear()
	var y: float = ALTO
	if luogo != "":
		var p: TextParagraph = _paragrafo(luogo, TemaUI.testo(), CORPO_PICCOLO, _largo - RIGA_ROSSA - DESTRA - 6.0)
		_disposte.append({"riga": {"genere": "luogo"}, "p": p, "y": y + 12.0})
		y += 15.0 * p.get_line_count()
	if titolo != "":
		var p: TextParagraph = _paragrafo(titolo, TemaUI.titoli(), CORPO_TITOLO, _largo - RIGA_ROSSA - DESTRA - 6.0)
		_disposte.append({"riga": {"genere": "titolo"}, "p": p, "y": y + 20.0})
		y += 24.0 * p.get_line_count() + 7.0
	var base: float = y + RIGO - 3.0             # da qui in giù ogni riga di testo poggia su una riga stampata
	for r: Dictionary in righe:
		var rientro: float = SINISTRA if r["genere"] in ["obiettivo", "stella"] else RIGA_ROSSA + 8.0
		var corpo: float = CORPO if r["genere"] == "obiettivo" else CORPO - 1.5
		if r["genere"] == "piano":
			base += RIGO * 0.35
		var p: TextParagraph = _paragrafo(str(r["testo"]), TemaUI.testo(), corpo, _largo - rientro - DESTRA)
		_disposte.append({"riga": r, "p": p, "y": base, "x": rientro})
		base += RIGO * p.get_line_count()
	return base - RIGO + 14.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > SPUNTA_S + 0.3 * righe.size() + 0.2:
		set_process(false)


func _pt(x: float, y: float) -> Vector2:
	return Vector2(x, y) * _k


func _draw() -> void:
	if _largo <= 0.0:
		return
	var foglio: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(_pt(4, 6), size), Color(0, 0, 0, 0.32))
	draw_rect(foglio, CARTA_PAGINA)
	draw_rect(Rect2(Vector2.ZERO, _pt(_largo, 5)), Color(0.45, 0.33, 0.18, 0.18))
	var y: float = ALTO + RIGO * 2.0
	while y < _alto - 4.0:
		draw_line(_pt(6, y), _pt(_largo - 5, y), RIGATURA, maxf(1.0, _k))
		y += RIGO
	draw_line(_pt(RIGA_ROSSA, 8), _pt(RIGA_ROSSA, _alto - 5), MARGINE_ROSSO, maxf(1.0, 1.2 * _k))
	var x: float = 17.0
	while x < _largo - 12.0:                       # gli anelli in cima
		draw_circle(_pt(x, 9), 3.2 * _k, Color(0.12, 0.1, 0.08, 0.75))
		draw_line(_pt(x, -6), _pt(x, 9), Color(0.55, 0.57, 0.6), 2.6 * _k, true)
		draw_line(_pt(x - 0.7, -5), _pt(x - 0.7, 7), Color(0.85, 0.86, 0.88), 0.8 * _k, true)
		x += 24.0
	var ordine: int = 0
	for d: Dictionary in _disposte:
		var r: Dictionary = d["riga"]
		var p: TextParagraph = d["p"]
		var genere: String = r["genere"]
		var tinta: Color = INCHIOSTRO
		var da_x: float = float(d.get("x", RIGA_ROSSA + 8.0))
		var passo_righe: float = RIGO
		match genere:
			"luogo":
				tinta = TENUE
				passo_righe = 15.0
			"titolo":
				passo_righe = 24.0
			"capo":
				tinta = TENUE
			"piano":
				tinta = PENNA_BLU
			"obiettivo", "stella":
				if r["stato"] != 0:
					tinta = TENUE
		for i: int in p.get_line_count():
			var base: float = float(d["y"]) + passo_righe * i
			p.draw_line(get_canvas_item(), Vector2(da_x * _k, base * _k - p.get_line_ascent(i)).round(), i, tinta)
		var quanto: float = clampf((_t - 0.3 * ordine - 0.15) / SPUNTA_S, 0.0, 1.0)
		if genere == "obiettivo":
			_casella(Vector2(RIGA_ROSSA + 8.0, float(d["y"]) - 11.5), int(r["stato"]), quanto, ordine)
		elif genere == "stella":
			_stella(Vector2(RIGA_ROSSA + 14.5, float(d["y"]) - 4.5), r["stato"] == 1 and quanto >= 1.0)
		if genere in ["obiettivo", "stella"] and r["stato"] != 0:
			ordine += 1
		if genere == "titolo":
			var sotto: float = float(d["y"]) + 24.0 * (p.get_line_count() - 1) + 6.0
			draw_line(_pt(RIGA_ROSSA + 8.0, sotto), _pt(_largo - DESTRA, sotto), MARGINE_ROSSO, 1.4 * _k)
			draw_line(_pt(RIGA_ROSSA + 8.0, sotto + 2.6), _pt(_largo - DESTRA, sotto + 2.6), MARGINE_ROSSO, 0.7 * _k)


## la casella a mano (un po' storta, sempre uguale per la stessa riga) e il segno a matita rossa che la riempie
func _casella(angolo: Vector2, stato: int, quanto: float, n: int) -> void:
	var s: float = 13.0
	var t: float = 0.7 if n % 2 == 0 else -0.6
	var v: PackedVector2Array = [_pt(angolo.x, angolo.y + t), _pt(angolo.x + s, angolo.y), _pt(angolo.x + s - t, angolo.y + s),
		_pt(angolo.x + t, angolo.y + s - 0.4), _pt(angolo.x, angolo.y + t - 0.4)]
	draw_polyline(v, INCHIOSTRO, 1.4 * _k, true)
	if stato > 0:
		_tratto([angolo + Vector2(1.5, 6.5), angolo + Vector2(5.5, 11.5), angolo + Vector2(16.5, -3.0)], quanto, 2.6)
	elif stato < 0:
		_tratto([angolo + Vector2(-1.0, -1.0), angolo + Vector2(14.0, 14.0)], clampf(quanto * 2.0, 0.0, 1.0), 2.4)
		_tratto([angolo + Vector2(14.0, -1.0), angolo + Vector2(-1.0, 14.0)], clampf(quanto * 2.0 - 1.0, 0.0, 1.0), 2.4)


## una linea spezzata disegnata fino a `quanto` della sua lunghezza
func _tratto(punti: Array[Vector2], quanto: float, spesso: float) -> void:
	if quanto <= 0.0:
		return
	var lungo: float = 0.0
	for i: int in range(1, punti.size()):
		lungo += punti[i - 1].distance_to(punti[i])
	var resta: float = lungo * quanto
	var v: PackedVector2Array = [_pt(punti[0].x, punti[0].y)]
	for i: int in range(1, punti.size()):
		var d: float = punti[i - 1].distance_to(punti[i])
		var q: Vector2 = punti[i] if resta >= d else punti[i - 1].lerp(punti[i], resta / d)
		v.append(_pt(q.x, q.y))
		resta -= d
		if resta <= 0.0:
			break
	draw_polyline(v, MATITA_ROSSA, spesso * _k, true)


func _stella(centro: Vector2, piena: bool) -> void:
	var v: PackedVector2Array = []
	for i: int in 10:
		var a: float = -PI / 2.0 + i * PI / 5.0
		var r: float = 6.8 if i % 2 == 0 else 3.0
		v.append(_pt(centro.x + cos(a) * r, centro.y + sin(a) * r))
	if piena:
		draw_colored_polygon(v, Color("c98a1c"))
	v.append(v[0])
	draw_polyline(v, INCHIOSTRO if not piena else Color("8a5d0e"), 1.1 * _k, true)
