extends "res://interfaccia/hud/pezzo.gd"
## Strumenti tondi di bordo: anemometro (km/h, o nodi), manetta del motore e altimetro (metri, o piedi; due lancette).

const NODI: float = 1.943844     ## da m/s a nodi
const PIEDI: float = 3.28084     ## da m a piedi
const NODI_FONDO: int = 500      ## nodi in fondo alla scala
const PICCOLO: float = 26.0     ## sotto questo raggio (telefono, attaccato alla carta) restano lancetta e numero

var tipo: StringName = &"kmh"   ## kmh, motore, alt
var anglo: bool = false         ## Battaglia aperta (Davide, 29/12): velocità in nodi e quota in piedi. `valore` arriva già convertito
var valore: int = -1            ## km/h o nodi, percento, metri o piedi: si ridisegna solo quando cambia
var rosso: bool = false         ## potenza d'emergenza
var grande: bool = false        ## altimetro in picchiata: il numero a tutto quadrante
var pericolo: bool = false      ## altimetro: troppo vicino al suolo, la ghiera si accende
var radente: bool = false       ## si vola a pochi metri: velocità e quota col numero grande, a colpo d'occhio


func _init() -> void:
	super()
	tondo = true


func metti(v: int, r: bool = false) -> void:
	# rotto: lancette ferme dov'erano
	if guasto < 0.0 and (v != valore or r != rosso):
		valore = v
		rosso = r
		queue_redraw()


func metti_anglo(si: bool) -> void:
	if si != anglo:
		anglo = si
		valore = -1
		queue_redraw()


func metti_radente(si: bool) -> void:
	if si != radente:
		radente = si
		queue_redraw()


func metti_picchiata(in_picchiata: bool, troppo_basso: bool) -> void:
	if in_picchiata != grande or troppo_basso != pericolo:
		grande = in_picchiata
		pericolo = troppo_basso
		queue_redraw()


## il riquadro del numero, in punti del pezzo: resta sempre dritto e dentro il quadrante
func riquadro_numero() -> Rect2:
	var c: Vector2 = dim() / 2.0
	var r: float = dim().x / 2.2
	var corpo: int = _corpo_numero(grande or radente)
	var l: float = largo(_testo(), corpo, TemaUI.titoli()) + (9.0 if grande or radente else 7.0)
	var y: float = c.y if grande else c.y + r * (0.48 if radente else 0.56)
	return Rect2(c.x - l / 2.0, y - corpo * 0.6, l, corpo * 1.2)


func _testo() -> String:
	return str(maxi(0, valore)) + ("%" if tipo == &"motore" else "")


static func _p(c: Vector2, a: float, r: float) -> Vector2:
	return c + Vector2(sin(a), -cos(a)) * r   # 0 = in alto, senso orario


## le lancette: una sagoma bianca col perno nell'origine, da girare e tingere, e la sua ombra
func _lancetta(c: Vector2, a: float, lunga: float, coda: float, mezza: float, col: Color) -> void:
	girato(_ago(lunga, coda, mezza, true), c + Vector2(1.0, 1.6), a)
	girato(_ago(lunga, coda, mezza, false), c, a, col)


func _ago(lunga: float, coda: float, mezza: float, ombra: bool) -> TelaHud.Figura:
	var lato: float = mezza + 2.0
	return figura("ago|%.2f|%.2f|%.2f|%d" % [lunga, coda, mezza, int(ombra)], Rect2(-lato, -lunga - 2.0, lato * 2.0, lunga + coda + 4.0), func(p: Control) -> void:
		var q: PackedVector2Array = PackedVector2Array([Vector2(0, -lunga), Vector2(mezza, 0), Vector2(0, coda), Vector2(-mezza, 0)])
		p.call(&"poli", q, Color(0, 0, 0, 0.45) if ombra else Color.WHITE))


## tutto ciò che nel quadrante non si muove
func _faccia(r: float) -> TelaHud.Figura:
	var tp: StringName = tipo
	var nodi: bool = anglo
	return figura("faccia|%s|%d|%.2f" % [tp, int(nodi), r], Rect2(-r * 1.12, -r * 1.12, r * 2.24, r * 2.24 + 3.0), func(p: Control) -> void:
		var c: Vector2 = Vector2.ZERO
		p.call(&"disco", c + Vector2(0, 2.0), r * 1.1, Color(0, 0, 0, 0.28))
		p.call(&"disco", c, r * 1.1, TemaUI.OTTONE_SCURO)
		p.call(&"disco", c, r * 1.06, OTTONE)
		p.call(&"disco", c, r, TemaUI.QUADRANTE)
		# gli angoli: velocità e motore su tre quarti di giro, altimetro sul giro intero
		var a0: float = 0.0 if tp == &"alt" else -PI * 0.75
		var a1: float = TAU if tp == &"alt" else PI * 0.75
		var tacche: int = 50 if tp == &"alt" else ((NODI_FONDO / 25 if nodi else 14) if tp == &"kmh" else 10)
		var ogni: int = 5 if tp == &"alt" else 2
		if tp == &"alt" and r < 34.0:
			tacche = 20
			ogni = 2
		for i: int in tacche + (0 if tp == &"alt" else 1):
			var a: float = lerpf(a0, a1, float(i) / tacche)
			var lunga: bool = i % ogni == 0
			p.call(&"linea", _p(c, a, r * (0.74 if lunga else 0.83)), _p(c, a, r * 0.93), Color(CREMA, 1.0 if lunga else 0.55), 1.6 if lunga else 1.0)
		if tp == &"motore":
			p.call(&"arco", c, r * 0.88, a1 - PI * 0.5 - PI * 0.2, a1 - PI * 0.5, Color(TemaUI.ROSSO, 0.85), r * 0.1)
			# un'elica al posto della parola: si legge in ogni lingua
			var e: Vector2 = c + Vector2(0, -r * 0.34)
			for i: int in 3:
				var v: Vector2 = Vector2.UP.rotated(i * TAU / 3.0)
				p.call(&"poli", PackedVector2Array([e, e + v * r * 0.24 + v.orthogonal() * r * 0.07, e + v * r * 0.27, e + v * r * 0.22 - v.orthogonal() * r * 0.03]), Color(CREMA, 0.75))
			p.call(&"disco", e, r * 0.05, OTTONE)
		elif nodi and r < PICCOLO:   # sul telefono dietro la lancetta: nodi e piedi sono nuovi, bisogna sapere che cosa si legge
			p.call(&"scritta", "KN" if tp == &"kmh" else "FT", c + Vector2(0, -r * 0.4), 11, Color(CREMA, 0.75), r * 1.4, null, false)
		elif r >= PICCOLO:   # attaccato alla carta la lancetta coprirebbe l'unità: la si legge ingrandendo
			p.call(&"scritta", ("KN" if nodi else "KM/H") if tp == &"kmh" else ("FT" if nodi else "M"), c + Vector2(0, -r * (0.34 if tp == &"kmh" else 0.24)), 11, Color(CREMA, 0.75), r * 1.4, null, false)
		# i numeri sul giro solo negli strumenti grandi, e solo dove non coprono l'unità e la finestrella
		if r >= 40.0 and tp != &"motore":
			var quali: PackedInt32Array = ([4, 16] if nodi else [2, 12]) if tp == &"kmh" else [0, 10, 40]
			for i: int in quali:
				p.call(&"scritta", str(i * (25 if nodi else 50)) if tp == &"kmh" else str(i / 5), _p(c, lerpf(a0, a1, float(i) / tacche), r * 0.57), 11, CREMA, r, null, false)
		p.call(&"arco", c, r * 0.9, PI * 1.05, PI * 1.45, Color(1, 1, 1, 0.07), r * 0.12))   # il riflesso del vetro


func _mozzo(r: float) -> TelaHud.Figura:
	return figura("mozzo|%.2f" % r, Rect2(-r * 0.11, -r * 0.11, r * 0.22, r * 0.22), func(p: Control) -> void:
		p.call(&"disco", Vector2.ZERO, r * 0.09, OTTONE)
		p.call(&"disco", Vector2.ZERO, r * 0.035, TemaUI.QUADRANTE))


func _raggio() -> float:
	return dim().x / 2.2


## [lunghezza, coda, mezza larghezza] di ogni lancetta, in raggi
func _misure_lancette() -> Array:
	if tipo == &"alt":
		return [[0.5, 0.12, 0.085], [0.84, 0.18, 0.05]]
	return [[0.8, 0.16, 0.07]]


func _corpo_numero(in_grande: bool) -> int:
	var r: float = _raggio()
	if r < PICCOLO:   # attaccato alla carta, sul telefono
		return 15 if in_grande else 11
	return (20 if r < 34.0 else 24) if in_grande else (13 if r < 34.0 else 15)


func cataloga() -> void:
	var r: float = _raggio()
	_faccia(r)
	_mozzo(r)
	for m: Array in _misure_lancette():
		for ombra: bool in [true, false]:
			_ago(r * m[0], r * m[1], r * m[2], ombra)
	cifre(_corpo_numero(false), "0123456789%")
	if tipo != &"motore":
		cifre(_corpo_numero(true), "0123456789")
		crepe_figura(r)
		tondo_figura(r)
		anello_figura(r * 1.05, r * 0.11)


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = _raggio()
	timbro(_faccia(r), c)
	var a0: float = -PI * 0.75
	var a1: float = PI * 0.75
	var v: float = maxf(0.0, valore)
	match tipo:
		&"kmh":
			_lancetta(c, lerpf(a0, a1, clampf(v / (float(NODI_FONDO) if anglo else 700.0), 0.0, 1.0)), r * 0.8, r * 0.16, r * 0.07, TemaUI.LANCETTA)
		&"motore":
			_lancetta(c, lerpf(a0, a1, clampf(v / 100.0 * 0.8 + (0.2 if rosso else 0.0), 0.0, 1.0)), r * 0.8, r * 0.16, r * 0.07, TemaUI.ROSSO if rosso else TemaUI.LANCETTA)
		&"alt":
			_lancetta(c, v / 10000.0 * TAU, r * 0.5, r * 0.12, r * 0.085, CREMA)
			_lancetta(c, fmod(v, 1000.0) / 1000.0 * TAU, r * 0.84, r * 0.18, r * 0.05, TemaUI.LANCETTA)
	timbro(_mozzo(r), c)
	# la finestrella col numero (rotto: resta buia)
	var box: Rect2 = riquadro_numero()
	barra(box, Color(0.015, 0.02, 0.02, 0.95))
	cornice(box, TemaUI.ROSSO if pericolo else TemaUI.OTTONE_SCURO, 2.0 if pericolo else 1.0)
	if guasto < 0.0 or lampo():
		numero(_testo(), box.get_center(), roundi(box.size.y / 1.2), TemaUI.ROSSO if rosso or pericolo else (Color.WHITE if grande or radente else CREMA), false)
	if pericolo:
		cerchio_vuoto(c, r * 1.05, TemaUI.ROSSO, r * 0.11)
	if guasto >= 0.0:
		if not lampo():
			tondo_pieno(c, r, Color(0, 0, 0, 0.34))
		timbro(crepe_figura(r), c)
