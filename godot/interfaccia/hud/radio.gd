extends "res://interfaccia/hud/pezzo.gd"
## La radio scritta: i sottotitoli della battuta che si sta dicendo (col nome di chi parla), solo se il giocatore li
## tiene accesi. Sta di lato, sotto l'obiettivo: poche parole piccole su un velo di vetro scuro grande quanto loro, che accompagnano
## la voce e spariscono da sole.
## Al centro dello schermo non si scrive mai niente (Davide, 22/12: «non mettere niente in faccia al giocatore»).

const DURATA: float = 7.0       ## s di una frase data con di()
const RESTA: float = 1.4        ## s che il sottotitolo resta dopo la voce, sfumatura compresa
const SFUMA: float = 1.0
const RIGHE: int = 3
const CORPO: int = 13
const ALTA: float = 56.0        ## punti: il posto di tre righe, anche in giapponese
const BORDO: float = 5.0        ## punti dal vetro alle parole, ai lati: il posto è largo tanto in più
const SBORDO: float = 3.0       ## e sopra e sotto il vetro esce di tanto dal posto, negli stacchi fra i pezzi
const CORPO_PIU_PICCOLO: int = 12

var messaggi: Array[Array] = []   ## [frase, secondi rimasti, chi parla ("" = una frase data con di())]
var riquadro: Rect2 = Rect2()     ## dove si è disegnata, in punti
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


## una frase che non sta nelle righe si mostra a pezzi, ognuno per il tempo che gli tocca
func _pagina(testo: String, nome: String, avanti: float) -> String:
	var chiave: String = "%s|%s|%d|%s" % [testo, nome, roundi(size.x), k]
	if chiave != _chiave_pagine:
		_chiave_pagine = chiave
		_corpo = CORPO
		while _corpo > CORPO_PIU_PICCOLO and not _ci_sta(_riga(nome, testo)):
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
		# in francese «!» e «?» hanno lo spazio davanti: non vanno mai a capo da soli; in giapponese nemmeno il punto a fine frase
		if pezzo in ["!", "?", ":", ";", "»", "。", "、", "！", "？", "」", "…"] and not pezzi.is_empty():
			pezzi[-1] += stacco + pezzo
		else:
			pezzi.append(pezzo)
	var ora: String = ""
	for pezzo: String in pezzi:
		var con: String = pezzo if ora == "" else ora + stacco + pezzo
		if ora != "" and not _ci_sta(_riga(nome, con)):
			pagine.append(ora)
			con = pezzo
		ora = con
	pagine.append(ora)
	return pagine


func _ci_sta(riga: String) -> bool:
	var p: TextParagraph = _paragrafo(riga, _corpo)
	return p.get_line_count() <= RIGHE and p.get_size().y / k <= dim().y + 0.5


static func _riga(nome: String, frase: String) -> String:
	return frase if nome == "" else nome + "  " + frase


func _paragrafo(riga: String, corpo: int) -> TextParagraph:
	var p: TextParagraph = TextParagraph.new()
	p.width = (dim().x - BORDO * 2.0) * k
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(riga, TemaUI.piccolo(), roundi(corpo * k))
	return p


## ciò che si mostra: il messaggio più nuovo e, se restano righe e posto, quello prima. Ognuno [paragrafo, nome, corpo]
func righe() -> Array[Array]:
	var t: Array[Array] = []
	var alto: float = 0.0
	var quante: int = 0
	for i: int in range(messaggi.size() - 1, -1, -1):
		var nome: String = messaggi[i][2]
		var riga: String = _riga(nome, messaggi[i][0] if nome != "" else Traduzioni.intera(messaggi[i][0]))
		var corpo: int = _corpo if nome != "" else CORPO
		var p: TextParagraph = _paragrafo(riga, corpo)
		if nome == "" and p.get_line_count() > RIGHE:
			corpo = CORPO_PIU_PICCOLO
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
		if (r[0] as TextParagraph).get_size().y / k > dim().y + 0.5:
			return PackedStringArray(["radio: un messaggio non sta nel suo posto"])
	return PackedStringArray()


## quanto posto prende davvero: i segni e le frecce gli girano attorno
func _misura() -> Array[Array]:
	var tutte: Array[Array] = righe()
	var alto: float = 0.0
	var lunga: float = 0.0
	for r: Array in tutte:
		var p: TextParagraph = r[0]
		alto += p.get_size().y / k
		lunga = maxf(lunga, minf(p.get_non_wrapped_size().x, p.width) / k)
	riquadro = Rect2(0, 0, minf(dim().x, lunga + BORDO * 2.0), minf(alto, dim().y))
	return tutte


func _draw() -> void:
	if messaggi.is_empty():
		return
	var tutte: Array[Array] = _misura()
	vetro(riquadro.grow_individual(0.0, SBORDO, 0.0, SBORDO), 6.0, VELO_VETRO, _alfa)
	var y: float = 0.0
	for i: int in tutte.size():
		var a: float = _alfa if i == tutte.size() - 1 else 0.6 * _alfa
		var p: TextParagraph = tutte[i][0]
		var pos: Vector2 = Vector2(BORDO, y) * k
		p.draw_outline(get_canvas_item(), pos, roundi(2.5 * k), Color(0.03, 0.06, 0.1, 0.6 * a))
		p.draw(get_canvas_item(), pos, Color(CREMA, a))
		var nome: String = tutte[i][1]
		if nome != "":
			draw_string(TemaUI.piccolo(), pos + Vector2(0.0, p.get_line_ascent(0)), nome, HORIZONTAL_ALIGNMENT_LEFT, -1,
					roundi(int(tutte[i][2]) * k), Color(AMBRA, a))
		y += p.get_size().y / k
