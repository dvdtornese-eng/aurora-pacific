extends "res://interfaccia/hud/pezzo.gd"
## Un pulsante tondo a tocco (o i due in alto). Il tocco lo smistano i comandi, qui si disegna.

var testo: String = ""          ## chiave inglese, tradotta al disegno
var colore: Color = CREMA
var corpo: int = 13
var icona: StringName = &""     ## "", mirino, pausa, visuale
var conta: int = -1             ## >= 0: quanti ne restano
var premuto: bool = false:
	set(v):
		if v != premuto:
			premuto = v
			queue_redraw()


func _init() -> void:
	super()
	tondo = true
	tocco = true


func metti_testo(chiave: String, quanti: int = -1) -> void:
	if chiave != testo or quanti != conta:
		testo = chiave
		conta = quanti
		queue_redraw()


func _righe(massimo: float) -> PackedStringArray:
	var t: String = Traduzioni.t(testo)
	var taglio: int = t.find(" ")
	if taglio > 0 and largo(t, corpo, TemaUI.titoli()) > massimo:
		return PackedStringArray([t.substr(0, taglio), t.substr(taglio + 1)])
	return PackedStringArray([t])


func testi_stretti() -> PackedStringArray:
	if testo == "":
		return PackedStringArray()
	var massimo: float = dim().x * 0.86
	for riga: String in _righe(massimo):
		if corpo_per(riga, TemaUI.titoli(), corpo, massimo) < 0:
			return PackedStringArray(["«%s» non sta in %d pt" % [riga, int(dim().x)]])
	return PackedStringArray()


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = dim().x / 2.0
	var col: Color = Color(colore, 0.4) if conta == 0 else colore
	disco(c + Vector2(0, 1.5), r - 1.0, Color(0, 0, 0, 0.22))
	disco(c, r - 1.0, Color(AMBRA, 0.75) if premuto else Color(NOTTE, 0.45))
	anello(c, r - 1.6, AMBRA if premuto else Color(col, col.a * 0.9), 2.0)
	anello(c, r - 4.6, Color(NOTTE, 0.45), 2.4)
	anello(c, r - 6.4, Color(CARTA, 0.2), 1.0)
	var chiaro: Color = TemaUI.INCHIOSTRO if premuto else CREMA
	match icona:
		&"pausa":
			rett(Rect2(c + Vector2(-7, -8), Vector2(4.5, 16)), chiaro)
			rett(Rect2(c + Vector2(2.5, -8), Vector2(4.5, 16)), chiaro)
		&"visuale":
			var su: PackedVector2Array = PackedVector2Array()
			var giu: PackedVector2Array = PackedVector2Array()
			for i: int in 17:
				var t: float = i / 16.0
				su.append(c + Vector2(lerpf(-12.0, 12.0, t), -7.0 * sin(PI * t)))
				giu.append(c + Vector2(lerpf(-12.0, 12.0, t), 7.0 * sin(PI * t)))
			spezzata(su, chiaro, 2.0)
			spezzata(giu, chiaro, 2.0)
			disco(c, 3.6, chiaro)
	if testo == "":
		return
	var dove: Vector2 = c
	if icona == &"mirino":
		var m: Vector2 = c + Vector2(0, -r * 0.30)
		anello(m, r * 0.19, chiaro, 1.6)
		for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			linea(m + v * r * 0.10, m + v * r * 0.30, chiaro, 1.6)
		disco(m, 1.6, chiaro)
		dove = c + Vector2(0, r * 0.32)
	var massimo: float = r * 1.72
	var righe: PackedStringArray = _righe(massimo)
	var cp: int = corpo
	for riga: String in righe:
		var a: int = corpo_per(riga, TemaUI.titoli(), corpo, massimo)
		cp = mini(cp, a if a > 0 else 11)
	if conta >= 0:
		scritta(str(conta), c + Vector2(0, -8), 18, chiaro, massimo, null, not premuto)
		dove = c + Vector2(0, 11)
		righe = righe.slice(0, 1)
	for i: int in righe.size():
		scritta(righe[i], dove + Vector2(0, (i - (righe.size() - 1) / 2.0) * (cp + 1)), cp, Color(chiaro, col.a), massimo, null, not premuto)
