extends "res://pezzi/pezzo.gd"
## Un pulsante a schermo. Il tocco lo smista Comandi (così due pollici valgono insieme), qui si disegna.

var testo: String = ""
var colore: Color = CREMA
var corpo: int = 13
var premuto: bool = false
var conta: int = -1          # >= 0: armi, col numero rimasto
var carica: float = -1.0     # 0..1: anello di ricarica dell'acrobazia
var mirino: bool = false     # FIRE: un mirino sopra la scritta


func _init() -> void:
	tondo = true
	tocco = true


func _largo_testo() -> float:
	if not tondo:
		return size.x - 26.0
	return size.x * (0.82 if conta < 0 else 0.78)


## Una riga, oppure due se ci sono due parole e in una verrebbero piccole.
func _righe() -> PackedStringArray:
	var taglio: int = testo.find(" ")
	if taglio > 0 and corpo_adatto(testo, TITOLO, corpo, corpo, _largo_testo()) < 0:
		return PackedStringArray([testo.substr(0, taglio), testo.substr(taglio + 1)])
	return PackedStringArray([testo])


func testi_stretti() -> PackedStringArray:
	for riga: String in _righe():
		if riga != "" and corpo_adatto(riga, TITOLO, corpo, 8, _largo_testo()) < 0:
			return PackedStringArray(["«%s» non sta in %d pt" % [testo, int(size.x)]])
	return PackedStringArray()


func _etichetta(centro: Vector2, colore_testo: Color, ombra: bool) -> void:
	var righe: PackedStringArray = _righe()
	var c: int = corpo
	for riga: String in righe:
		var adatto: int = corpo_adatto(riga, TITOLO, corpo, 8, _largo_testo())
		c = mini(c, adatto if adatto > 0 else 8)
	for i: int in righe.size():
		scritta(righe[i], centro + Vector2(0, (i - (righe.size() - 1) / 2.0) * (c + 2)), c, colore_testo, _largo_testo(), TITOLO, 8, ombra)


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var spento_arma: bool = conta == 0
	var col: Color = Color(colore, 0.35) if spento_arma else colore
	if not tondo:
		targa(Rect2(Vector2.ZERO, size), 8, 0.7)
		scritta(testo, c, corpo, AMBRA, _largo_testo(), TITOLO, 8)
		return
	var r: float = size.x / 2.0
	disco(c + Vector2(0, 2), r - 1.0, Color(0, 0, 0, 0.25))
	disco(c, r - 1.0, Color(AMBRA, 0.72) if premuto else Color(NOTTE, 0.52))
	if carica >= 0.0:
		var pieno: PackedVector2Array = PackedVector2Array([c])
		for i: int in 49:
			var a: float = -PI / 2.0 + TAU * carica * i / 48.0
			pieno.append(c + Vector2(cos(a), sin(a)) * (r - 6.0))
		if carica > 0.02:
			draw_colored_polygon(pieno, Color(CIELO, 0.24))
	anello(c, r - 1.5, AMBRA if premuto else col, 2.2)
	anello(c, r - 5.0, Color(NOTTE, 0.55), 3.0)
	anello(c, r - 7.0, Color(CARTA, 0.24), 1.0)
	var chiaro: Color = INCHIOSTRO if premuto else (Color(CREMA, 0.4) if spento_arma else CREMA)
	if conta >= 0:
		scritta(str(conta), c + Vector2(0, -6), int(size.x * 0.38), chiaro, size.x * 0.7, TITOLO, 7, not premuto)
		_etichetta(c + Vector2(0, size.x * 0.22), chiaro, not premuto)
		return
	var dove: Vector2 = c
	if mirino:
		var m: Vector2 = c + Vector2(0, -r * 0.34)
		anello(m, r * 0.17, chiaro, 1.6)
		for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(m + v * r * 0.09, m + v * r * 0.26, chiaro, 1.6, true)
		dove = c + Vector2(0, r * 0.22)
	_etichetta(dove, chiaro, not premuto)
