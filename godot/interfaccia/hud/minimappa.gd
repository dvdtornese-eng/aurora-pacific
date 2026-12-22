extends "res://interfaccia/hud/pezzo.gd"
## La carta tonda, muso in su: nemici rossi, amici blu, navi rettangolini, un anello ambra per chi non è ancora riconosciuto. I contatti più lontani stanno sul bordo.
## Attorno, come sul cruscotto, stanno attaccati i tre quadranti: toccandola si ingrandiscono tutti insieme (`HudVolo.ingrandisci`).

const PORTATA: float = 4000.0

var contatti: PackedVector3Array = PackedVector3Array()   ## x destra e y avanti in raggi, z = 0 nemico, 1 amico, 2 nave nemica, 3 nave amica, 4 non si sa ancora
var nord: float = 0.0                                     ## angolo del nord sulla carta, rad in senso orario dall'alto
var ago: float = -1.0       ## la bussola: secondi da quando si è rotta; < 0 = sana (lo schermo è `guasto`)


func _init() -> void:
	super()
	tondo = true
	tocco = true


func rompi_bussola(si: bool) -> void:
	if si != (ago >= 0.0):
		ago = 0.0 if si else -1.0
		queue_redraw()


func invecchia(delta: float) -> void:
	super(delta)
	if ago >= 0.0 and ago < SFARFALLIO:
		ago += delta
		queue_redraw()


func metti(c: PackedVector3Array, n: float) -> void:
	n = nord if ago >= 0.0 else snappedf(n, 0.02)
	if guasto >= 0.0:
		c = contatti
	if c != contatti or n != nord:
		contatti = c.duplicate()
		nord = n
		queue_redraw()


func _raggio() -> float:
	return dim().x / 2.0 - 4.0


func _misura_segni() -> float:
	return clampf(_raggio() * 0.075, 3.5, 5.5)


## la carta vuota: accesa, o lo schermo spento
func _fondo(r: float, spenta: bool) -> TelaHud.Figura:
	return figura("carta|%.2f|%d" % [r, int(spenta)], Rect2(-r - 4.0, -r - 4.0, r * 2.0 + 8.0, r * 2.0 + 10.0), func(p: Control) -> void:
		var c: Vector2 = Vector2.ZERO
		p.call(&"disco", c + Vector2(0, 2), r + 3.0, Color(0, 0, 0, 0.25))
		p.call(&"disco", c, r + 3.0, Color(OTTONE, 0.9))
		if spenta:
			p.call(&"disco", c, r, Color(0.015, 0.02, 0.025, 0.96))
			p.call(&"arco", c, r * 0.82, PI * 1.08, PI * 1.42, Color(1, 1, 1, 0.08), r * 0.14)
			return
		p.call(&"disco", c, r, Color(0.07, 0.17, 0.22, 0.82))
		for q: float in [0.33, 0.66]:
			p.call(&"anello", c, r * q, Color(CARTA, 0.14), 1.0)
		p.call(&"linea", c + Vector2(-r, 0), c + Vector2(r, 0), Color(CARTA, 0.09), 1.0)
		p.call(&"linea", c + Vector2(0, -r), c + Vector2(0, r), Color(CARTA, 0.09), 1.0))


## rombo dei nemici e disco degli amici, da tingere
func _contatto(amico: bool, s: float) -> TelaHud.Figura:
	return figura("contatto|%d|%.2f" % [int(amico), s], Rect2(-s - 2.0, -s - 2.0, s * 2.0 + 4.0, s * 2.0 + 4.0), func(p: Control) -> void:
		if amico:
			p.call(&"disco", Vector2.ZERO, s * 0.8, Color.WHITE)
		else:
			p.call(&"poli", PackedVector2Array([Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)]), Color.WHITE, Color(0, 0, 0, 0.8), 0.8))


## un anello vuoto: qualcosa c'è, di chi sia non si sa. La forma lo distingue anche per chi vede male i colori
func _ignoto(s: float) -> TelaHud.Figura:
	return figura("ignoto|%.2f" % s, Rect2(-s - 2.0, -s - 2.0, s * 2.0 + 4.0, s * 2.0 + 4.0), func(p: Control) -> void:
		p.call(&"anello", Vector2.ZERO, s * 0.85, Color(0, 0, 0, 0.8), 3.2)
		p.call(&"anello", Vector2.ZERO, s * 0.85, Color.WHITE, 1.8))


## la punta che segna il proprio aereo
func _punta(s: float) -> TelaHud.Figura:
	return figura("punta|%.2f" % s, Rect2(-s, -s - 2.0, s * 2.0, s * 2.0 + 3.0), func(p: Control) -> void:
		p.call(&"poli", PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, s * 0.8), Vector2(0, s * 0.35), Vector2(-s * 0.75, s * 0.8)]),
				Color.WHITE, Color(0, 0, 0, 0.8), 0.8))


## l'ago della bussola rotta, da girare: fermo di traverso, dove si è bloccato
func _ago(r: float) -> TelaHud.Figura:
	return figura("bussola|%.2f" % r, Rect2(-r * 0.15 - 2.0, -r * 0.75, r * 0.3 + 4.0, r * 1.5), func(p: Control) -> void:
		var v: Vector2 = Vector2.UP * r * 0.72
		var lato: Vector2 = v.orthogonal().normalized() * r * 0.12
		p.call(&"poli", PackedVector2Array([v, lato, -lato]), Color(TemaUI.ROSSO, 0.75), Color(0, 0, 0, 0.8))
		p.call(&"poli", PackedVector2Array([-v, lato, -lato]), Color(CARTA, 0.6), Color(0, 0, 0, 0.8))
		p.call(&"disco", Vector2.ZERO, r * 0.07, OTTONE))


func _nome_del_nord() -> String:
	return "N" if Traduzioni.lingua != "ja" else "北"


func cataloga() -> void:
	var r: float = _raggio()
	var s: float = _misura_segni()
	_fondo(r, false)
	_fondo(r, true)
	for amico: bool in [false, true]:
		_contatto(amico, s)
	_ignoto(s)
	_punta(s * 1.5)
	_ago(r)
	crepe_figura(r)
	tela.parola(_nome_del_nord(), 11, TemaUI.titoli(), true)


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = _raggio()
	if guasto >= 0.0 and not lampo():
		# schermo spento: resta il vetro, con l'ago della bussola se anche lei è ferma
		timbro(_fondo(r, true), c)
		if ago >= 0.0:
			girato(_ago(r), c, nord + 0.7)
		timbro(crepe_figura(r), c)
		return
	timbro(_fondo(r, false), c)
	var s: float = _misura_segni()
	var colori: Array[Color] = [TemaUI.nemico(), TemaUI.amico()]
	for v: Vector3 in contatti:
		var p: Vector2 = c + Vector2(v.x, -v.y).limit_length(0.92) * r
		var lato: int = int(v.z) % 2
		if v.z >= 4.0:
			timbro(_ignoto(s), p, AMBRA)
		elif v.z >= 2.0:
			barra(Rect2(p - Vector2(s, s * 0.5), Vector2(s * 2.0, s)), colori[lato])
		else:
			timbro(_contatto(lato == 1, s), p, colori[lato])
	timbro(_punta(s * 1.5), c)
	if ago >= 0.0:
		girato(_ago(r), c, nord + 0.7)
		timbro(crepe_figura(r), c)
	else:
		parola(_nome_del_nord(), c + Vector2(sin(nord), -cos(nord)) * (r - 9.0), 11, CREMA)
