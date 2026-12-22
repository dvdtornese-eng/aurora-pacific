extends "res://interfaccia/hud/pezzo.gd"
## La radio scritta: i sottotitoli della battuta che si sta dicendo (col nome di chi parla), solo se il giocatore li
## tiene accesi. Una striscia sottile, mai più di due righe, che sparisce da sola e non copre mai il mirino.

const Segni := preload("res://interfaccia/hud/segni.gd")

const DURATA: float = 7.0       ## s di una frase data con di()
const RESTA: float = 1.4        ## s che il sottotitolo resta dopo la voce, sfumatura compresa
const SFUMA: float = 1.0
const RIGHE: int = 2
const CORPO: int = 13
const SPAZIO_MIRINO: float = 26.0   ## punti liberi attorno al mirino

var messaggi: Array[Array] = []   ## [frase, secondi rimasti, chi parla ("" = una frase data con di())]
var sposta: float = 0.0           ## punti di cui la striscia scende per lasciare libero il mirino
var riquadro: Rect2 = Rect2()     ## dove si è disegnata, in punti e senza lo spostamento
var _alfa: float = 1.0
var _pagine: PackedStringArray = PackedStringArray()
var _corpo: int = CORPO
var _chiave_pagine: String = ""


func _init() -> void:
	super()
	visible = false


func di(frase: String) -> void:
	if not _accesi() or frase == "" or (not messaggi.is_empty() and messaggi.back()[0] == frase):
		return
	messaggi.append([frase, DURATA, ""])
	if messaggi.size() > 2:
		messaggi.pop_front()
	_mostra()


func zitta() -> void:
	messaggi.clear()
	sposta = 0.0
	riquadro = Rect2()
	visible = false


func scorri(delta: float) -> void:
	if not _accesi():
		if visible:
			zitta()
		return
	_ascolta()
	if messaggi.is_empty():
		return
	for m: Array in messaggi:
		m[1] -= delta
	if messaggi[0][1] <= 0.0:
		messaggi.pop_front()
		visible = not messaggi.is_empty()
		_misura()
		queue_redraw()
	if not messaggi.is_empty():
		var a: float = snappedf(clampf(messaggi.back()[1] / SFUMA, 0.0, 1.0), 0.1)
		if a != _alfa:
			_alfa = a
			queue_redraw()
		_scansa_il_mirino()


func _accesi() -> bool:
	return Impostazioni.leggi("accesso/sottotitoli")


func _mostra() -> void:
	visible = true
	_alfa = 1.0
	_misura()
	queue_redraw()


## la frase che la radio sta dicendo adesso
func _ascolta() -> void:
	var audio: DirettoreAudio = DirettoreAudio.attivo
	var s: Dictionary = audio.coda_radio.sottotitolo() if audio != null else {}
	if s.is_empty():
		return
	var testo: String = _pagina(s["testo"], s["nome"], s["avanti"])
	if messaggi.size() != 1 or messaggi[0][0] != testo or messaggi[0][2] != s["nome"]:
		messaggi = [[testo, RESTA, s["nome"]]]
		_mostra()
	messaggi[0][1] = RESTA


## una frase che non sta in due righe si mostra a pezzi, ognuno per il tempo che gli tocca
func _pagina(testo: String, nome: String, avanti: float) -> String:
	var chiave: String = "%s|%s|%d|%s" % [testo, nome, roundi(size.x), k]
	if chiave != _chiave_pagine:
		_chiave_pagine = chiave
		_corpo = CORPO
		while _corpo > int(TemaUI.CORPO_MINIMO) and _paragrafo(_riga(nome, testo), _corpo).get_line_count() > RIGHE:
			_corpo -= 1
		_pagine = _dividi(testo, nome)
	var lettere: int = 0
	for p: String in _pagine:
		lettere += p.length()
	var fin_qui: int = 0
	for p: String in _pagine:
		fin_qui += p.length()
		if avanti * lettere < fin_qui:
			return p
	return _pagine[-1]


func _dividi(testo: String, nome: String) -> PackedStringArray:
	var stacco: String = "" if Traduzioni.lingua == "ja" else " "
	var pagine: PackedStringArray = PackedStringArray()
	var pezzi: PackedStringArray = PackedStringArray()
	for pezzo: String in testo.split(stacco, false):
		# in francese «!» e «?» hanno lo spazio davanti: non vanno mai a capo da soli
		if pezzo in ["!", "?", ":", ";", "»"] and not pezzi.is_empty():
			pezzi[-1] += stacco + pezzo
		else:
			pezzi.append(pezzo)
	var ora: String = ""
	for pezzo: String in pezzi:
		var con: String = pezzo if ora == "" else ora + stacco + pezzo
		if ora != "" and _paragrafo(_riga(nome, con), _corpo).get_line_count() > RIGHE:
			pagine.append(ora)
			con = pezzo
		ora = con
	pagine.append(ora)
	return pagine


static func _riga(nome: String, frase: String) -> String:
	return frase if nome == "" else nome + "  " + frase


func _paragrafo(riga: String, corpo: int) -> TextParagraph:
	var p: TextParagraph = TextParagraph.new()
	p.width = (dim().x - 30.0) * k
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(riga, TemaUI.testo(), roundi(corpo * k))
	return p


## ciò che si mostra: il messaggio più nuovo e, se restano righe e posto, quello prima. Ognuno [paragrafo, nome, corpo]
func righe() -> Array[Array]:
	var t: Array[Array] = []
	var alto: float = 8.0
	var quante: int = 0
	for i: int in range(messaggi.size() - 1, -1, -1):
		var nome: String = messaggi[i][2]
		var riga: String = _riga(nome, messaggi[i][0] if nome != "" else Traduzioni.intera(messaggi[i][0]))
		var corpo: int = _corpo if nome != "" else CORPO
		var p: TextParagraph = _paragrafo(riga, corpo)
		if nome == "" and p.get_line_count() > RIGHE:
			corpo = int(TemaUI.CORPO_MINIMO)
			p = _paragrafo(riga, corpo)
		var h: float = p.get_size().y / k
		if not t.is_empty() and (alto + h > dim().y or quante + p.get_line_count() > RIGHE):
			break
		alto += h
		quante += p.get_line_count()
		t.push_front([p, nome, corpo])
	return t


func testi_stretti() -> PackedStringArray:
	for r: Array in righe():
		if (r[0] as TextParagraph).get_size().y / k > dim().y - 6.0:
			return PackedStringArray(["radio: un messaggio non sta nella striscia"])
	return PackedStringArray()


## se il mirino (lo mettono i segni) finisce sotto la striscia, la striscia gli passa sotto
func _scansa_il_mirino() -> void:
	var segni: Segni = get_parent().get_node_or_null(^"Segni") as Segni
	var giu: float = 0.0
	if segni != null and riquadro.has_area():
		for i: int in segni.quanti:
			if segni.segni[i].specie == Segni.Specie.MIRA:
				var mirino: Vector2 = segni.segni[i].p - position / k
				if riquadro.grow(SPAZIO_MIRINO).has_point(mirino):
					giu = ceilf(mirino.y + SPAZIO_MIRINO - riquadro.position.y)
	if giu != sposta:
		sposta = giu
		queue_redraw()


## la targa sta stretta attorno al testo
func _misura() -> Array[Array]:
	var tutte: Array[Array] = righe()
	var alto: float = 8.0
	var lunga: float = 0.0
	for r: Array in tutte:
		var p: TextParagraph = r[0]
		alto += p.get_size().y / k
		lunga = maxf(lunga, minf(p.get_non_wrapped_size().x, p.width) / k)
	var w: float = minf(dim().x, lunga + 34.0)
	riquadro = Rect2((dim().x - w) / 2.0, 0, w, minf(alto, dim().y))
	return tutte


func _draw() -> void:
	if messaggi.is_empty():
		return
	var tutte: Array[Array] = _misura()
	var x: float = riquadro.position.x
	draw_set_transform(Vector2(0.0, sposta * k))
	targa(riquadro, 8.0, 0.5 * _alfa)
	disco(Vector2(x + 12.0, 13.0), 3.5, Color(AMBRA, _alfa))
	anello(Vector2(x + 12.0, 13.0), 6.0, Color(AMBRA, 0.45 * _alfa), 1.0)
	var y: float = 4.0
	for i: int in tutte.size():
		var a: float = _alfa if i == tutte.size() - 1 else 0.6 * _alfa
		var p: TextParagraph = tutte[i][0]
		var pos: Vector2 = Vector2(x + 24.0, y) * k
		p.draw_outline(get_canvas_item(), pos, roundi(2.0 * k), Color(0, 0, 0, 0.7 * a))
		p.draw(get_canvas_item(), pos, Color(CREMA, a))
		var nome: String = tutte[i][1]
		if nome != "":
			draw_string(TemaUI.testo(), pos + Vector2(0.0, p.get_line_ascent(0)), nome, HORIZONTAL_ALIGNMENT_LEFT, -1,
					roundi(int(tutte[i][2]) * k), Color(AMBRA, a))
		y += p.get_size().y / k
