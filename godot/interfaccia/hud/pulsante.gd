extends "res://interfaccia/hud/pezzo.gd"
## Un pulsante tondo a tocco (o i due in alto). Il tocco lo smistano i comandi, qui si disegna.

var testo: String = ""          ## chiave inglese, tradotta al disegno
var colore: Color = CREMA
var corpo: int = 13
var icona: StringName = &""     ## "", mirino, pausa, freni, torretta, occhio
## il carico appeso, una sagoma per ordigno nell'ordine in cui parte: GRANDE, PICCOLA, SILURO o RAZZO (una coppia)
var sagome: PackedByteArray = []
var restano: int = 0
var spento: bool = false        ## carico finito: il tasto resta, non fa niente
var acceso: bool = false        ## freni di picchiata aperti, o la bomba che adesso andrebbe a segno
var premuto: bool = false:
	set(v):
		if v != premuto:
			premuto = v
			queue_redraw()


const GRANDE: int = 0
const PICCOLA: int = 1
const SILURO: int = 2
const RAZZO: int = 3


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


## mollando adesso si colpisce: il tasto si accende come quando lo si preme
func metti_a_segno(si: bool) -> void:
	if si != acceso:
		acceso = si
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
	timbro(_fondo(r, 1 if acceso_o_premuto else (2 if spento else 0)), c)
	timbro(_filo(r), c, AMBRA if acceso_o_premuto else Color(col, col.a * 0.9))
	var chiaro: Color = TemaUI.INCHIOSTRO if acceso_o_premuto else CREMA
	if not sagome.is_empty():
		_carico(c, r, chiaro)
		return
	match icona:
		&"freni":
			timbro(_freni_figura(r, acceso, chiaro), c)
		&"pausa":
			timbro(_icona("pausa", r), c, chiaro)
		&"torretta":
			timbro(_icona("torretta", r), c, chiaro)
		&"occhio":
			timbro(_icona("occhio", r), c if testo == "" else c - Vector2(0, r * 0.22), chiaro)
	if testo == "":
		return
	var dove: Vector2 = c
	if icona == &"mirino":
		timbro(_icona("mirino", r), c, chiaro)
		dove = c + Vector2(0, r * 0.32)
	elif icona == &"torretta":
		dove = c + Vector2(0, r * 0.42)
	elif icona == &"occhio":
		dove = c + Vector2(0, r * 0.36)
	var massimo: float = r * 1.72
	var righe: PackedStringArray = _righe(massimo)
	var cp: int = corpo
	for riga: String in righe:
		var a: int = corpo_per(riga, TemaUI.titoli(), corpo, massimo)
		cp = mini(cp, a if a > 0 else 11)
	for i: int in righe.size():
		parola(righe[i], dove + Vector2(0, (i - (righe.size() - 1) / 2.0) * (cp + 1)), cp, Color(chiaro, col.a), massimo, null, not premuto)


## tutte le facce che questo tasto può avere: le scritte, premuto e no, il carico che scende, i freni aperti e chiusi
func cataloga() -> void:
	var r: float = dim().x / 2.0
	for stato: int in 2:
		_fondo(r, stato)
	_filo(r)
	if not sagome.is_empty():
		_fondo(r, 2)
		_ordigni(r)
		return
	if icona == &"freni":
		for caso: Array in [[false, CREMA], [false, TemaUI.INCHIOSTRO], [true, TemaUI.INCHIOSTRO]]:
			_freni_figura(r, caso[0], caso[1])
	if icona == &"pausa" or icona == &"mirino" or icona == &"torretta" or icona == &"occhio":
		_icona(String(icona), r)
	if testo != "":
		var massimo: float = r * 1.72
		var righe: PackedStringArray = _righe(massimo)
		var cp: int = corpo
		for riga: String in righe:
			var a: int = corpo_per(riga, TemaUI.titoli(), corpo, massimo)
			cp = mini(cp, a if a > 0 else 11)
		for riga: String in righe:
			var c: int = corpo_per(riga, TemaUI.titoli(), cp, massimo)
			for ombra: bool in [true, false]:
				tela.parola(riga, c if c > 0 else 11, TemaUI.titoli(), ombra)


## il tondo senza il filo colorato: 0 com'è, 1 premuto o acceso (ambra), 2 spento
func _fondo(r: float, stato: int) -> TelaHud.Figura:
	return figura("fondo|%.1f|%d" % [r, stato], Rect2(-r, -r, r * 2.0, r * 2.0 + 2.0), func(p: Control) -> void:
		p.call(&"disco", Vector2(0, 1.5), r - 1.0, Color(0, 0, 0, 0.22))
		p.call(&"disco", Vector2.ZERO, r - 1.0, Color(AMBRA, 0.85) if stato == 1 else Color(NOTTE, 0.3 if stato == 2 else 0.45))
		p.call(&"anello", Vector2.ZERO, r - 4.6, Color(NOTTE, 0.45), 2.4)
		p.call(&"anello", Vector2.ZERO, r - 6.4, Color(CARTA, 0.2), 1.0))


func _filo(r: float) -> TelaHud.Figura:
	return anello_figura(r - 1.6, 2.0)


func _icona(nome: String, r: float) -> TelaHud.Figura:
	return figura("icona|%s|%.1f" % [nome, r], Rect2(-r, -r, r * 2.0, r * 2.0), func(p: Control) -> void: _disegna_icona(p, nome, r))


## le icone, bianche: si tingono del colore del tasto
static func _disegna_icona(p: Control, nome: String, r: float) -> void:
	var chiaro: Color = Color.WHITE
	match nome:
		"pausa":
			p.call(&"rett", Rect2(Vector2(-7, -8), Vector2(4.5, 16)), chiaro)
			p.call(&"rett", Rect2(Vector2(2.5, -8), Vector2(4.5, 16)), chiaro)
		"torretta":
			# la cupola di una torretta con le due canne
			var base: Vector2 = Vector2(0, -r * 0.06)
			p.call(&"disco", base + Vector2(0, -r * 0.17), r * 0.23, chiaro)
			p.call(&"rett", Rect2(base + Vector2(-r * 0.40, -r * 0.14), Vector2(r * 0.80, r * 0.14)), chiaro)
			for dx: float in [-r * 0.07, r * 0.07]:
				p.call(&"linea", base + Vector2(dx, -r * 0.22), base + Vector2(dx + r * 0.34, -r * 0.55), chiaro, 2.2)
		"occhio":
			# l'occhio: due palpebre ad arco e la pupilla rossa del nemico
			var mezzo: float = r * 0.56
			for verso: float in [-1.0, 1.0]:
				var prima: Vector2 = Vector2(-mezzo, 0.0)
				for i: int in range(1, 9):
					var x: float = -mezzo + mezzo * 2.0 * i / 8.0
					var dopo: Vector2 = Vector2(x, verso * r * 0.34 * (1.0 - (x / mezzo) * (x / mezzo)))
					p.call(&"linea", prima, dopo, chiaro, 2.0)
					prima = dopo
			p.call(&"disco", Vector2.ZERO, r * 0.17, TemaUI.nemico())
		"mirino":
			var m: Vector2 = Vector2(0, -r * 0.30)
			p.call(&"anello", m, r * 0.19, chiaro, 1.6)
			for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				p.call(&"linea", m + v * r * 0.10, m + v * r * 0.30, chiaro, 1.6)
			p.call(&"disco", m, 1.6, chiaro)


## le sagome degli ordigni: piene quelle appese, un contorno spento quelle già partite. Niente numeri, niente parole
func _carico(c: Vector2, r: float, chiaro: Color) -> void:
	var s: float = r / 31.0
	var figure: Array[TelaHud.Figura] = _ordigni(r)
	# in due stanno alla pari; in tre la prima a partire sta al centro, le altre ai lati
	var posti: PackedFloat32Array = [0.0]
	if sagome.size() > 1:
		posti = [[7.5, -7.5], [0.0, -15.0, 15.0], [-7.0, 7.0, -19.0, 19.0]][mini(sagome.size(), 4) - 2]
	for i: int in mini(sagome.size(), posti.size()):
		var appesa: bool = i >= sagome.size() - restano
		var f: TelaHud.Figura = figure[sagome[i] * 2 + (0 if appesa else 1)]
		var dove: Vector2 = c if sagome[i] == SILURO else c + Vector2(posti[i] * s, 0)
		timbro(f, dove, chiaro if appesa else Color.WHITE)


## per ogni sagoma la figura piena (da tingere) e quella vuota (già del suo colore): grande, piccola, siluro
func _ordigni(r: float) -> Array[TelaHud.Figura]:
	var s: float = r / 31.0
	var v: Array[TelaHud.Figura] = []
	for tipo: int in 4:
		for vuota: int in 2:
			if not sagome.has(tipo):
				v.append(null)
				continue
			v.append(figura("ordigno|%d|%d|%.1f" % [tipo, vuota, r], Rect2(-r, -r, r * 2.0, r * 2.0), func(p: Control) -> void:
				var col: Color = Color(TemaUI.SPENTO, 0.45) if vuota == 1 else Color.WHITE
				if tipo == SILURO:
					_siluro(p, s, col, vuota == 0)
				elif tipo == RAZZO:
					_razzo(p, s, col, vuota == 0)
				else:
					_bomba(p, s * (1.0 if tipo == GRANDE else 0.66), col, vuota == 0)))
	return v


static func _forma(p: Control, punti: PackedVector2Array, col: Color, piena: bool) -> void:
	if piena:
		p.call(&"poli", punti, col, Color(0, 0, 0, 0.55), 1.0)
	else:
		punti.append(punti[0])
		p.call(&"spezzata", punti, col, 1.2)


## una bomba col muso in giù e le alette in alto
static func _bomba(p: Control, s: float, col: Color, piena: bool) -> void:
	var t: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO)
	_forma(p, t * PackedVector2Array([Vector2(-4, -9), Vector2(4, -9), Vector2(7, -3), Vector2(7, 7), Vector2(4, 14), Vector2(0, 17),
			Vector2(-4, 14), Vector2(-7, 7), Vector2(-7, -3)]), col, piena)
	for lato: float in [-1.0, 1.0]:
		_forma(p, t * PackedVector2Array([Vector2(3 * lato, -10), Vector2(8 * lato, -18), Vector2(8 * lato, -10), Vector2(4 * lato, -5)]), col, piena)
	_forma(p, t * PackedVector2Array([Vector2(-1.2, -18), Vector2(1.2, -18), Vector2(1.2, -9), Vector2(-1.2, -9)]), col, piena)


## un razzo col muso in su: tubo sottile, ogiva e quattro alette in coda
static func _razzo(p: Control, s: float, col: Color, piena: bool) -> void:
	var t: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO)
	_forma(p, t * PackedVector2Array([Vector2(0, -19), Vector2(2.8, -13), Vector2(2.8, 14), Vector2(-2.8, 14), Vector2(-2.8, -13)]), col, piena)
	for lato: float in [-1.0, 1.0]:
		_forma(p, t * PackedVector2Array([Vector2(3.2 * lato, 6), Vector2(6.0 * lato, 10), Vector2(6.0 * lato, 17), Vector2(3.2 * lato, 15)]), col, piena)


## un siluro di traverso: testa tonda, coda con le alette e l'elica
static func _siluro(p: Control, s: float, col: Color, piena: bool) -> void:
	var t: Transform2D = Transform2D(-0.35, Vector2(s, s), 0.0, Vector2.ZERO)
	_forma(p, t * PackedVector2Array([Vector2(-17, -3), Vector2(-9, -5.5), Vector2(13, -5.5), Vector2(19, -3.5), Vector2(22, 0),
			Vector2(19, 3.5), Vector2(13, 5.5), Vector2(-9, 5.5), Vector2(-17, 3)]), col, piena)
	for lato: float in [-1.0, 1.0]:
		_forma(p, t * PackedVector2Array([Vector2(-18, 2 * lato), Vector2(-20, 10 * lato), Vector2(-15, 10 * lato), Vector2(-10, 4.5 * lato)]), col, piena)
	_forma(p, t * PackedVector2Array([Vector2(-22, -6), Vector2(-20, -6), Vector2(-20, 6), Vector2(-22, 6)]), col, piena)


## l'ala vista di taglio: chiusi, il bordo d'uscita è intero; aperti, i due ipersostentatori forati si spalancano
func _freni_figura(r: float, aperti: bool, chiaro: Color) -> TelaHud.Figura:
	return figura("freni|%.1f|%d|%s" % [r, int(aperti), chiaro.to_html()], Rect2(-r, -r, r * 2.0, r * 2.0), func(p: Control) -> void:
		var s: float = r / 31.0
		var t: Transform2D = Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO)
		_forma(p, t * PackedVector2Array([Vector2(-20, 0), Vector2(-17, -5), Vector2(-9, -7), Vector2(2, -5), Vector2(2, 5),
				Vector2(-10, 5), Vector2(-17, 3)]), chiaro, true)
		var giro: float = 0.72 if aperti else 0.09
		for lato: float in [-1.0, 1.0]:
			var perno: Vector2 = Vector2(3, 3.0 * lato)
			var v: Vector2 = Vector2.from_angle(giro * lato)
			var n: Vector2 = v.orthogonal() * 2.6
			_forma(p, t * PackedVector2Array([perno + n, perno + v * 19.0 + n * 0.5, perno + v * 19.0 - n * 0.5, perno - n]), chiaro, true)
			for q: float in [0.3, 0.56, 0.82]:
				p.call(&"disco", t * (perno + v * 19.0 * q), 1.25 * s, TemaUI.AMBRA if aperti else NOTTE))
