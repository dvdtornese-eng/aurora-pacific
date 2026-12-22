extends "res://interfaccia/hud/pezzo.gd"
## Un pulsante tondo a tocco (o i due in alto). Il tocco lo smistano i comandi, qui si disegna.

var testo: String = ""          ## chiave inglese, tradotta al disegno
var colore: Color = CREMA
var corpo: int = 13
var icona: StringName = &""     ## "", mirino, pausa, visuale, freni
## il carico appeso, una sagoma per ordigno nell'ordine in cui parte: GRANDE, PICCOLA o SILURO
var sagome: PackedByteArray = []
var restano: int = 0
var spento: bool = false        ## carico finito: il tasto resta, non fa niente
var acceso: bool = false        ## freni di picchiata aperti
var premuto: bool = false:
	set(v):
		if v != premuto:
			premuto = v
			queue_redraw()


const GRANDE: int = 0
const PICCOLA: int = 1
const SILURO: int = 2


func _init() -> void:
	super()
	tondo = true
	tocco = true


func metti_testo(chiave: String) -> void:
	if chiave != testo:
		testo = chiave
		queue_redraw()


func metti_carico(s: PackedByteArray, quanti: int) -> void:
	quanti = clampi(quanti, 0, s.size())
	if s != sagome or quanti != restano:
		sagome = s.duplicate()
		restano = quanti
		spento = quanti == 0
		queue_redraw()


## icona al posto della scritta (i freni di picchiata), e il suo stato
func metti_icona(nome: StringName, aperto: bool) -> void:
	if nome != icona or aperto != acceso:
		icona = nome
		acceso = aperto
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
	var acceso_o_premuto: bool = (premuto and not spento) or acceso
	var col: Color = Color(TemaUI.SPENTO, 0.45) if spento else colore
	disco(c + Vector2(0, 1.5), r - 1.0, Color(0, 0, 0, 0.22))
	disco(c, r - 1.0, Color(AMBRA, 0.85) if acceso_o_premuto else Color(NOTTE, 0.3 if spento else 0.45))
	anello(c, r - 1.6, AMBRA if acceso_o_premuto else Color(col, col.a * 0.9), 2.0)
	anello(c, r - 4.6, Color(NOTTE, 0.45), 2.4)
	anello(c, r - 6.4, Color(CARTA, 0.2), 1.0)
	var chiaro: Color = TemaUI.INCHIOSTRO if acceso_o_premuto else CREMA
	if not sagome.is_empty():
		_carico(c, r, chiaro)
		return
	match icona:
		&"freni":
			_freni(c, r, chiaro)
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
	for i: int in righe.size():
		scritta(righe[i], dove + Vector2(0, (i - (righe.size() - 1) / 2.0) * (cp + 1)), cp, Color(chiaro, col.a), massimo, null, not premuto)


## le sagome degli ordigni: piene quelle appese, un contorno spento quelle già partite. Niente numeri, niente parole
func _carico(c: Vector2, r: float, chiaro: Color) -> void:
	var s: float = r / 31.0
	# la prima a partire sta al centro, le altre ai lati
	var posti: PackedFloat32Array = [0.0]
	if sagome.size() > 1:
		posti = [0.0, -15.0, 15.0] if sagome.size() < 4 else [-7.0, 7.0, -19.0, 19.0]
	for i: int in mini(sagome.size(), posti.size()):
		var appesa: bool = i >= sagome.size() - restano
		var col: Color = chiaro if appesa else Color(TemaUI.SPENTO, 0.45)
		if sagome[i] == SILURO:
			_siluro(c, s, col, appesa)
		else:
			_bomba(c + Vector2(posti[i] * s, 0), s * (1.0 if sagome[i] == GRANDE else 0.66), col, appesa)


func _forma(punti: PackedVector2Array, col: Color, piena: bool) -> void:
	if piena:
		poli(punti, col, Color(0, 0, 0, 0.55), 1.0)
	else:
		punti.append(punti[0])
		spezzata(punti, col, 1.2)


## una bomba col muso in giù e le alette in alto
func _bomba(c: Vector2, s: float, col: Color, piena: bool) -> void:
	var t: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, c)
	_forma(t * PackedVector2Array([Vector2(-4, -9), Vector2(4, -9), Vector2(7, -3), Vector2(7, 7), Vector2(4, 14), Vector2(0, 17),
			Vector2(-4, 14), Vector2(-7, 7), Vector2(-7, -3)]), col, piena)
	for lato: float in [-1.0, 1.0]:
		_forma(t * PackedVector2Array([Vector2(3 * lato, -10), Vector2(8 * lato, -18), Vector2(8 * lato, -10), Vector2(4 * lato, -5)]), col, piena)
	_forma(t * PackedVector2Array([Vector2(-1.2, -18), Vector2(1.2, -18), Vector2(1.2, -9), Vector2(-1.2, -9)]), col, piena)


## un siluro di traverso: testa tonda, coda con le alette e l'elica
func _siluro(c: Vector2, s: float, col: Color, piena: bool) -> void:
	var t: Transform2D = Transform2D(-0.35, Vector2(s, s), 0.0, c)
	_forma(t * PackedVector2Array([Vector2(-17, -3), Vector2(-9, -5.5), Vector2(13, -5.5), Vector2(19, -3.5), Vector2(22, 0),
			Vector2(19, 3.5), Vector2(13, 5.5), Vector2(-9, 5.5), Vector2(-17, 3)]), col, piena)
	for lato: float in [-1.0, 1.0]:
		_forma(t * PackedVector2Array([Vector2(-18, 2 * lato), Vector2(-20, 10 * lato), Vector2(-15, 10 * lato), Vector2(-10, 4.5 * lato)]), col, piena)
	_forma(t * PackedVector2Array([Vector2(-22, -6), Vector2(-20, -6), Vector2(-20, 6), Vector2(-22, 6)]), col, piena)


## l'ala vista di taglio: chiusi, il bordo d'uscita è intero; aperti, i due ipersostentatori forati si spalancano
func _freni(c: Vector2, r: float, chiaro: Color) -> void:
	var s: float = r / 31.0
	var t: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, c)
	_forma(t * PackedVector2Array([Vector2(-20, 0), Vector2(-17, -5), Vector2(-9, -7), Vector2(2, -5), Vector2(2, 5),
			Vector2(-10, 5), Vector2(-17, 3)]), chiaro, true)
	var giro: float = 0.72 if acceso else 0.09
	for lato: float in [-1.0, 1.0]:
		var perno: Vector2 = Vector2(3, 3.0 * lato)
		var v: Vector2 = Vector2.from_angle(giro * lato)
		var n: Vector2 = v.orthogonal() * 2.6
		_forma(t * PackedVector2Array([perno + n, perno + v * 19.0 + n * 0.5, perno + v * 19.0 - n * 0.5, perno - n]), chiaro, true)
		for q: float in [0.3, 0.56, 0.82]:
			disco(t * (perno + v * 19.0 * q), 1.25 * s, TemaUI.AMBRA if acceso else NOTTE)
