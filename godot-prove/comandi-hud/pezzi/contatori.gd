extends "res://pezzi/pezzo.gd"
## Contatori, salute, carico delle armi, carburante e munizioni: una sola targa in alto.

var voci: Array = []          # [etichetta tradotta, valore]; la voce "armi" ha valore vuoto
var salute: float = 0.72
var livello_armi: int = 2
var carico: Array = [2, 1, 6]
var etichette: Dictionary = {"LOAD": "LOAD", "FUEL": "FUEL", "AMMO": "AMMO", "SERVICE": "SERVICE"}
var carburante: float = 0.63
var munizioni: float = 0.41
var servizio: bool = false    # fermi in pista: la barra è l'avanzamento del pieno


static func altezza(largo: float) -> float:
	return 128.0 if largo < 300.0 else 94.0


func colonne() -> int:
	return 2 if size.x < 300.0 else 4


func testi_stretti() -> PackedStringArray:
	var male: PackedStringArray = PackedStringArray()
	var cella: float = (size.x - 16.0) / colonne()
	for v: Array in voci:
		if corpo_adatto(v[0], TITOLO, 10, 8, cella - 10.0) < 0:
			male.append("«%s» non sta nella cella" % v[0])
		if corpo_adatto(v[1], TITOLO, 21, 14, cella - 10.0) < 0:
			male.append("«%s» non sta nella cella" % v[1])
	var riga: float = _largo_barre()
	if riga < 24.0:
		male.append("carburante e munizioni: barre ridotte a %d pt" % int(riga))
	return male


func _w(t: String, c: int) -> float:
	return TITOLO.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x


func _largo_barre() -> float:
	var primo: String = etichette["SERVICE"] if servizio else etichette["FUEL"]
	return (size.x - 20.0 - _w(primo, 10) - _w(etichette["AMMO"], 10) - 18.0) / 2.0


func _sinistra(t: String, p: Vector2, c: int, colore: Color) -> float:
	var w: float = _w(t, c)
	scritta(t, p + Vector2(w / 2.0, 0), c, colore, w + 1.0)
	return w


func _draw() -> void:
	targa(Rect2(Vector2.ZERO, size), 6, 0.56)
	var n: int = colonne()
	var cella: float = (size.x - 16.0) / n
	for i: int in voci.size():
		var o: Vector2 = Vector2(8.0 + cella * (i % n), 7.0 + 34.0 * floorf(float(i) / n))
		draw_rect(Rect2(o + Vector2(0, 3), Vector2(2, 27)), Color(AMBRA, 0.8))
		var valore: String = voci[i][1]
		if valore == "":
			# le tre tacche delle mitragliatrici, inclinate
			for t: int in 3:
				var x: float = o.x + 8.0 + t * 15.0
				draw_colored_polygon(PackedVector2Array([Vector2(x + 4, o.y + 4), Vector2(x + 15, o.y + 4), Vector2(x + 11, o.y + 16), Vector2(x, o.y + 16)]),
					AMBRA if t < livello_armi else Color(CARTA, 0.2))
		else:
			var c: int = corpo_adatto(valore, TITOLO, 21, 14, cella - 10.0)
			_sinistra(valore, o + Vector2(8, 11), maxi(c, 14), CREMA)
		var ce: int = corpo_adatto(voci[i][0], TITOLO, 10, 8, cella - 10.0)
		_sinistra(voci[i][0], o + Vector2(8, 27), maxi(ce, 8), SPENTO)
	var y: float = 7.0 + 34.0 * ceilf(float(voci.size()) / n) + 5.0
	# salute: barra a tacche
	var col: Color = VERDE if salute > 0.5 else (AMBRA if salute > 0.25 else ROSSO)
	var tacche: int = 20
	var passo: float = (size.x - 16.0) / tacche
	for i: int in tacche:
		draw_rect(Rect2(8.0 + i * passo, y, passo - 2.0, 6.0), col if (i + 0.5) / tacche < salute else Color(CARTA, 0.14))
	y += 18.0
	# carico: B bombe, C grappolo, R razzi
	var x0: float = 8.0 + _sinistra(etichette["LOAD"], Vector2(8, y), 10, SPENTO) + 12.0
	for i: int in 3:
		x0 += _sinistra("%s%d" % [["B", "C", "R"][i], carico[i]], Vector2(x0, y), 13, CREMA if int(carico[i]) > 0 else Color(SPENTO, 0.5)) + 12.0
	y += 18.0
	# carburante e munizioni
	var lb: float = _largo_barre()
	var primo: String = etichette["SERVICE"] if servizio else etichette["FUEL"]
	var cf: Color = VERDE if servizio else (ROSSO if carburante <= 0.08 else (AMBRA if carburante <= 0.25 else CREMA))
	var x: float = 8.0
	x += _sinistra(primo, Vector2(x, y), 10, VERDE if servizio else SPENTO) + 4.0
	_barra(Rect2(x, y - 3.0, lb, 6.0), carburante, cf)
	x += lb + 10.0
	x += _sinistra(etichette["AMMO"], Vector2(x, y), 10, SPENTO) + 4.0
	_barra(Rect2(x, y - 3.0, lb, 6.0), munizioni, ROSSO if munizioni <= 0.1 else (AMBRA if munizioni <= 0.25 else CREMA))


func _barra(r: Rect2, v: float, col: Color) -> void:
	draw_rect(r, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0.0, 1.0), r.size.y)), col)
	draw_rect(r, Color(CARTA, 0.3), false, 1.0)
