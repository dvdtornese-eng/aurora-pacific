extends "res://interfaccia/hud/pezzo.gd"
## La radio: una striscia sottile, al massimo due messaggi, che sparisce da sola.

const DURATA: float = 7.0
const SFUMA: float = 1.0

var messaggi: Array[Array] = []   ## [frase inglese, secondi rimasti]
var _alfa: float = 1.0


func _init() -> void:
	super()
	visible = false


func di(frase: String) -> void:
	if frase == "" or (not messaggi.is_empty() and messaggi.back()[0] == frase):
		return
	messaggi.append([frase, DURATA])
	if messaggi.size() > 2:
		messaggi.pop_front()
	visible = true
	_alfa = 1.0
	queue_redraw()


func zitta() -> void:
	messaggi.clear()
	visible = false


func scorri(delta: float) -> void:
	if messaggi.is_empty():
		return
	for m: Array in messaggi:
		m[1] -= delta
	if messaggi[0][1] <= 0.0:
		messaggi.pop_front()
		visible = not messaggi.is_empty()
		queue_redraw()
	if not messaggi.is_empty():
		var a: float = snappedf(clampf(messaggi.back()[1] / SFUMA, 0.0, 1.0), 0.1)
		if a != _alfa:
			_alfa = a
			queue_redraw()


func _paragrafo(frase: String, corpo: int) -> TextParagraph:
	var p: TextParagraph = TextParagraph.new()
	p.width = (dim().x - 30.0) * k
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(Traduzioni.intera(frase), TemaUI.testo(), roundi(corpo * k))
	return p


## le righe da mostrare: la più nuova intera (fino a due righe), la precedente solo se avanza posto
func _righe() -> Array[TextParagraph]:
	var t: Array[TextParagraph] = []
	var alto: float = 8.0
	for i: int in range(messaggi.size() - 1, -1, -1):
		var p: TextParagraph = _paragrafo(messaggi[i][0], 13)
		if p.get_line_count() > 2:
			p = _paragrafo(messaggi[i][0], 11)
		var h: float = p.get_size().y / k
		if not t.is_empty() and alto + h > dim().y:
			break
		alto += h
		t.push_front(p)
	return t


func testi_stretti() -> PackedStringArray:
	for p: TextParagraph in _righe():
		if p.get_size().y / k > dim().y - 6.0:
			return PackedStringArray(["radio: un messaggio non sta nella striscia"])
	return PackedStringArray()


func _draw() -> void:
	if messaggi.is_empty():
		return
	var righe: Array[TextParagraph] = _righe()
	var alto: float = 8.0
	var lunga: float = 0.0
	for p: TextParagraph in righe:
		alto += p.get_size().y / k
		lunga = maxf(lunga, p.get_non_wrapped_size().x / k)
	var w: float = minf(dim().x, lunga + 34.0)
	var x: float = (dim().x - w) / 2.0
	targa(Rect2(x, 0, w, minf(alto, dim().y)), 8.0, 0.5 * _alfa)
	disco(Vector2(x + 12.0, 13.0), 3.5, Color(AMBRA, _alfa))
	anello(Vector2(x + 12.0, 13.0), 6.0, Color(AMBRA, 0.45 * _alfa), 1.0)
	var y: float = 4.0
	for i: int in righe.size():
		var a: float = _alfa if i == righe.size() - 1 else 0.6 * _alfa
		var pos: Vector2 = Vector2(x + 24.0, y) * k
		righe[i].draw_outline(get_canvas_item(), pos, roundi(2.0 * k), Color(0, 0, 0, 0.7 * a))
		righe[i].draw(get_canvas_item(), pos, Color(CREMA, a))
		y += righe[i].get_size().y / k
