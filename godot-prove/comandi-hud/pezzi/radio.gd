extends "res://pezzi/pezzo.gd"
## La radio di bordo: al massimo tre righe, la più nuova in basso, bianche senza sfondo (come #radio del gioco).

var messaggi: Array = []      # [chi, frase tradotta, nemico]
var corpo: int = 13
var disegnati: int = 0


func _paragrafo(m: Array) -> TextParagraph:
	var p: TextParagraph = TextParagraph.new()
	p.width = size.x
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(str(m[0]) + "  ", TITOLO, corpo + 1)
	p.add_string(str(m[1]), MACCHINA, corpo)
	return p


func testi_stretti() -> PackedStringArray:
	for m: Array in messaggi:
		if _paragrafo(m).get_size().y > size.y:
			return PackedStringArray(["radio: «%s» non sta nel riquadro" % m[1]])
	return PackedStringArray()


func _draw() -> void:
	var y: float = size.y
	disegnati = 0
	var alfa: Array[float] = [1.0, 0.82, 0.6]
	for i: int in range(messaggi.size() - 1, -1, -1):
		var p: TextParagraph = _paragrafo(messaggi[i])
		var h: float = p.get_size().y
		if y - h < 0.0 or disegnati >= 3:
			break
		y -= h
		var a: float = alfa[disegnati]
		p.draw_outline(get_canvas_item(), Vector2(0, y), 5, Color(0, 0, 0, 0.30 * a))
		p.draw_outline(get_canvas_item(), Vector2(0, y), 2, Color(0, 0, 0, 0.75 * a))
		p.draw(get_canvas_item(), Vector2(0, y), Color(1, 1, 1, a))
		y -= 5.0
		disegnati += 1
