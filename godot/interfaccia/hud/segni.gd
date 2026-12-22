extends "res://interfaccia/hud/pezzo.gd"
## I segni sulla scena: collimatore, punto d'anticipo, riquadri dei nemici con distanza e quota, amici, frecce ai bordi per
## chi è fuori vista, e il segno ambra su chi è l'obiettivo. Si ricalcolano a ogni fotogramma dalla partita: di un mezzo
## che sparisce non resta niente.

const VEL_COLPO: float = 870.0         ## m/s, .50 Browning come nel gioco di oggi [DA VERIFICARE con dati/armi]
const CADUTA: float = 9.8
const PORTATA_MIRA: float = 1500.0     ## fin qui il nemico principale ha l'anticipo
const CONO: float = 0.7                ## rad dal muso entro cui si sceglie il principale
const RAGGIO_MIRA: float = 6.0 + 2.6   ## m: entro questo scarto i colpi prendono un caccia
const QUANTE_FRECCE: int = 3

enum Specie { RIQUADRO, PUNTO, AMICO, FRECCIA, MIRA, ANTICIPO, OBIETTIVO, OBIETTIVO_FUORI }


class Segno extends RefCounted:
	var specie: int = 0
	var id: int = -1
	var p: Vector2 = Vector2.ZERO      ## punti
	var lato: float = 0.0
	var angolo: float = 0.0
	var dist: float = 0.0
	var quota: float = 0.0
	var scarto: float = 0.0            ## quota sua meno la mia
	var scritta: bool = false
	var giu: float = 0.0             ## dove comincia la scritta rispetto al segno (negativo: sta sopra)
	var nave: bool = false             ## di una nave la quota non si scrive
	var colore: Color = Color.WHITE
	var acceso: bool = false           ## anticipo: mira giusta


var segni: Array[Segno] = []           ## riusati di fotogramma in fotogramma
var quanti: int = 0
var occupati: Array[Rect2] = []        ## gli elementi dell'HUD, in punti: niente scritte sopra
var bersaglio: int = -1                ## id del nemico principale
var cloche: Vector2 = Vector2.ZERO
var max_scritte: int = 4
var obiettivi: PackedInt32Array = []   ## id dei mezzi da segnare
var senza_frecce: bool = false         ## bussola e carta guaste: niente frecce verso ciò che non si vede
var _dist_mira: float = 300.0
var _colore_mira: Color = CREMA
var _scritte: Dictionary[int, Array] = {}   ## id -> [distanza, quota, testo distanza, testo quota]
var _vuoto: bool = true
var _messe: Array[Rect2] = []


func _segno(specie: int, id: int, p: Vector2) -> Segno:
	if quanti == segni.size():
		segni.append(Segno.new())
	var s: Segno = segni[quanti]
	quanti += 1
	s.specie = specie
	s.id = id
	s.p = p
	s.scritta = false
	s.nave = false
	s.acceso = false
	return s


func azzera() -> void:
	quanti = 0
	bersaglio = -1
	obiettivi.clear()
	senza_frecce = false
	_scritte.clear()
	queue_redraw()


## dove sta in scena: la vista (già morbida fra due passi) se c'è, altrimenti la posizione della simulazione
func _in_scena(m: Mezzo, scena: ScenaVolo) -> Vector3:
	if scena != null and scena.viste.has(m.id):
		return scena.viste[m.id].global_position
	return Mondo.in_scena(m.pos)


func _schermo(camera: Camera3D, p: Vector3) -> Vector2:
	return camera.unproject_position(p) / k


func aggiorna(partita: Partita, camera: Camera3D, scena: ScenaVolo, sicura: Rect2, delta: float) -> void:
	quanti = 0
	bersaglio = -1
	var io: Aereo = partita.giocatore if partita != null else null
	if io == null or camera == null or partita.finita:
		if not _vuoto:
			_vuoto = true
			queue_redraw()
		return
	var qui: Vector3 = _in_scena(io, scena)
	var muso: Vector3 = io.avanti()
	if scena != null and scena.viste.has(io.id):
		muso = -scena.viste[io.id].global_basis.z
	var occhio: Transform3D = camera.global_transform.affine_inverse()
	var schermo: Rect2 = Rect2(Vector2.ZERO, dim())
	var dentro: Rect2 = sicura.grow(-6.0)
	var principale: Mezzo = null
	var migliore: float = INF
	var vicini: Array = []
	var fuori: Array = []
	for lista: Array in [partita.aerei, partita.navi, partita.altri]:
		for m: Mezzo in lista:
			if m == io or not m.vivo:
				continue
			var p: Vector3 = _in_scena(m, scena)
			var v: Vector3 = p - qui
			var d: float = v.length()
			var nemico: bool = m.squadra != io.squadra
			if nemico and m is Aereo and d < PORTATA_MIRA and d > 1.0:
				var a: float = muso.angle_to(v / d)
				if a < CONO and a + d / 4000.0 < migliore and io.vivo:
					migliore = a + d / 4000.0
					principale = m
			var davanti: bool = not camera.is_position_behind(p)
			var s2: Vector2 = _schermo(camera, p) if davanti else Vector2.ZERO
			if davanti and schermo.grow(-14.0).has_point(s2):
				var s: Segno
				if nemico:
					# la grandezza del riquadro segue quella vera sullo schermo, fra 16 e 64 punti
					var raggio: float = 90.0 if m is Nave else 7.0
					var lato: float = _schermo(camera, p + camera.global_basis.x * raggio).distance_to(s2) * 2.0
					s = _segno(Specie.RIQUADRO if d < 1500.0 else Specie.PUNTO, m.id, s2)
					s.lato = clampf(lato + 8.0, 18.0, 72.0)
					s.colore = TemaUI.nemico()
					s.nave = m is Nave
					vicini.append(s)
				elif d < 6000.0:
					s = _segno(Specie.AMICO, m.id, s2)
					s.lato = clampf(_schermo(camera, p + camera.global_basis.x * 7.0).distance_to(s2), 6.0, 24.0)
					s.colore = TemaUI.amico()
				else:
					continue
				s.dist = d
				s.quota = m.pos.y
				s.scarto = m.pos.y - io.pos.y
			elif nemico and not senza_frecce and not obiettivi.has(m.id):
				var l: Vector3 = occhio * p
				var verso: Vector2 = Vector2(l.x, -l.y)
				if verso.length() < 0.001:
					verso = Vector2.DOWN
				fuori.append([d, m.id, verso.angle(), m.pos.y - io.pos.y, m.pos.y, m is Nave])
	# le scritte solo ai più vicini
	vicini.sort_custom(func(a: Segno, b: Segno) -> bool: return a.dist < b.dist)
	_messe.clear()
	for o: Segno in vicini:
		_messe.append(Rect2(o.p - Vector2(7, 7), Vector2(14, 14)))
	for i: int in mini(vicini.size(), max_scritte):
		var s: Segno = vicini[i]
		if s.dist > 8000.0:
			continue
		# sotto il segno; se lì c'è altro, sopra. Il bersaglio principale si scrive comunque
		for y: float in [_sotto(s), -_sotto(s) - 27.0]:
			var posto: Rect2 = Rect2(s.p.x - 38.0, s.p.y + y, 76.0, 27.0)
			if _libero(posto, dentro):
				s.scritta = true
				s.giu = y
				_messe.append(posto)
				break
		if not s.scritta and principale != null and s.id == principale.id:
			s.scritta = true
			s.giu = _sotto(s)
	# frecce: i nemici fuori vista più vicini
	fuori.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var angoli: PackedFloat32Array = PackedFloat32Array()
	for f: Array in fuori:
		if angoli.size() >= QUANTE_FRECCE:
			break
		var a: float = f[2]
		var troppo: bool = false
		for altro: float in angoli:
			troppo = troppo or absf(angle_difference(a, altro)) < 0.4
		if troppo:
			continue
		angoli.append(a)
		var s: Segno = _segno(Specie.FRECCIA, f[1], _sul_bordo(a, dentro))
		s.angolo = a
		s.dist = f[0]
		s.scarto = f[3]
		s.quota = f[4]
		s.nave = f[5]
		s.colore = TemaUI.nemico()
		s.lato = 1.25 if angoli.size() == 1 else 1.0
		var testa: Rect2 = Rect2(s.p - Vector2(38, 13), Vector2(76, 27))
		testa.position -= Vector2.from_angle(a) * Vector2(52, 30)
		s.scritta = _libero(testa, dentro)
		if s.scritta:
			_messe.append(testa)
	_obiettivi(partita, io, camera, scena, dentro, occhio)
	# collimatore e anticipo
	if io.vivo and not io.a_terra:
		_mira(partita, io, principale, camera, scena, qui, muso, delta)
	_dimentica()
	_vuoto = quanti == 0
	queue_redraw()


## il segno ambra sugli obiettivi: sopra il mezzo se è in vista, altrimenti una freccia al bordo (se ancora si può)
func _obiettivi(partita: Partita, io: Aereo, camera: Camera3D, scena: ScenaVolo, dentro: Rect2, occhio: Transform3D) -> void:
	for id: int in obiettivi:
		var m: Mezzo = partita.mezzo(id)
		if m == null or not m.vivo:
			continue
		var p: Vector3 = _in_scena(m, scena)
		var davanti: bool = not camera.is_position_behind(p)
		var s2: Vector2 = _schermo(camera, p) if davanti else Vector2.ZERO
		if davanti and dentro.has_point(s2):
			var s: Segno = _segno(Specie.OBIETTIVO, id, s2)
			var raggio: float = 90.0 if m is Nave else 7.0
			s.lato = clampf(_schermo(camera, p + camera.global_basis.x * raggio).distance_to(s2) * 2.0 + 8.0, 18.0, 72.0)
		elif not senza_frecce:
			var l: Vector3 = occhio * p
			var verso: Vector2 = Vector2(l.x, -l.y)
			var a: float = verso.angle() if verso.length() > 0.001 else PI / 2.0
			var s: Segno = _segno(Specie.OBIETTIVO_FUORI, id, _sul_bordo(a, dentro))
			s.angolo = a


## dove comincia la scritta sotto un segno
static func _sotto(s: Segno) -> float:
	return (s.lato / 2.0 if s.specie == Specie.RIQUADRO else 7.0) + 3.0


func _libero(r: Rect2, dentro: Rect2) -> bool:
	if not dentro.encloses(r):
		return false
	for o: Rect2 in occupati:
		if o.intersects(r):
			return false
	for o: Rect2 in _messe:
		if o.intersects(r):
			return false
	return true


## il punto della freccia: su un'ellisse dentro l'area sicura, ritirata finché non scansa gli elementi dell'HUD
func _sul_bordo(angolo: float, dentro: Rect2) -> Vector2:
	var c: Vector2 = dim() / 2.0
	var raggi: Vector2 = Vector2(minf(c.x - dentro.position.x, dentro.end.x - c.x), minf(c.y - dentro.position.y, dentro.end.y - c.y)) - Vector2(22, 26)
	var t: float = 1.0
	var p: Vector2 = c
	while t > 0.3:
		p = c + Vector2(cos(angolo), sin(angolo)) * raggi * t
		var freccia: Rect2 = Rect2(p - Vector2(18, 18), Vector2(36, 36))
		var tocca: bool = false
		for o: Rect2 in occupati:
			tocca = tocca or o.intersects(freccia)
		if not tocca:
			break
		t -= 0.05
	return p


func _mira(partita: Partita, io: Aereo, principale: Mezzo, camera: Camera3D, scena: ScenaVolo, qui: Vector3, muso: Vector3, delta: float) -> void:
	var voluta: float = 300.0
	var anticipo: Vector3 = Vector3.ZERO
	var dentro: bool = false
	if principale != null:
		bersaglio = principale.id
		var p: Vector3 = _in_scena(principale, scena)
		voluta = qui.distance_to(p)
		# dove sarà il nemico quando arrivano i colpi, più la loro caduta (due giri bastano)
		var v: float = VEL_COLPO + io.tas
		var meta: Vector3 = p
		for giro: int in 2:
			var t: float = qui.distance_to(meta) / v
			meta = p + principale.vel * t + Vector3(0.0, 0.5 * CADUTA * t * t, 0.0)
		anticipo = meta
		var lungo: float = (meta - qui).dot(muso)
		dentro = lungo > 0.0 and ((meta - qui) - muso * lungo).length() < RAGGIO_MIRA
	_dist_mira += (clampf(voluta, 100.0, PORTATA_MIRA) - _dist_mira) * (1.0 - exp(-delta * 6.0))
	var centro: Vector3 = qui + muso * _dist_mira
	if camera.is_position_behind(centro):
		return
	_colore_mira = TemaUI.ROSSO if dentro else (AMBRA if principale != null and voluta < 600.0 else CREMA)
	var m: Segno = _segno(Specie.MIRA, -1, _schermo(camera, centro))
	m.acceso = dentro
	m.colore = _colore_mira
	if principale != null and not camera.is_position_behind(anticipo):
		var a: Segno = _segno(Specie.ANTICIPO, principale.id, _schermo(camera, anticipo))
		a.acceso = dentro
		a.colore = TemaUI.nemico()


func _dimentica() -> void:
	if _scritte.is_empty():
		return
	var vivi: Dictionary[int, bool] = {}
	for i: int in quanti:
		vivi[segni[i].id] = true
	for id: int in _scritte.keys():
		if not vivi.has(id):
			_scritte.erase(id)


static func distanza(d: float) -> String:
	if d < 1000.0:
		return "%d M" % maxi(10, roundi(d / 10.0) * 10)
	return "%.1f KM" % (d / 1000.0)


## due scritte sotto il segno: distanza, e quota con il triangolo (su = più alto di me, giù = più basso)
func _etichetta(s: Segno, centro: Vector2) -> void:
	var c: Array = _scritte.get_or_add(s.id, [-1, -1, "", ""])
	var d: int = roundi(s.dist / 10.0)
	var q: int = roundi(s.quota / 10.0)
	if c[0] != d:
		c[0] = d
		c[2] = distanza(s.dist)
	if c[1] != q:
		c[1] = q
		c[3] = str(q * 10)
	scritta(c[2], centro + Vector2(0, 7), 13, s.colore)
	if s.nave:
		return
	var l: float = largo(c[3], 11, TemaUI.titoli())
	scritta(c[3], centro + Vector2(5, 20), 11, CREMA)
	var t: Vector2 = centro + Vector2(5 - l / 2.0 - 7.0, 20)
	if absf(s.scarto) < 50.0:
		rett(Rect2(t - Vector2(3, 1), Vector2(6, 2)), CREMA)
	else:
		var v: float = -4.0 if s.scarto > 0.0 else 4.0
		poli(PackedVector2Array([t + Vector2(0, v), t + Vector2(-4, -v), t + Vector2(4, -v)]), CREMA, Color(0, 0, 0, 0.8))


## un tratto scuro sotto e uno colorato sopra: si legge sul cielo chiaro come sul mare
func _doppio(a: Vector2, b: Vector2, col: Color, spesso: float) -> void:
	linea(a, b, Color(0.02, 0.04, 0.05, 0.7 * col.a), spesso + 1.8)
	linea(a, b, col, spesso)


func _cerchio(c: Vector2, r: float, col: Color, spesso: float) -> void:
	anello(c, r, Color(0.02, 0.04, 0.05, 0.65 * col.a), spesso + 1.6)
	anello(c, r, col, spesso)


func _draw() -> void:
	for i: int in quanti:
		var s: Segno = segni[i]
		var p: Vector2 = s.p
		match s.specie:
			Specie.RIQUADRO:
				var h: float = s.lato / 2.0
				var l: float = maxf(5.0, s.lato * 0.28)
				var forte: float = 2.4 if s.id == bersaglio else 1.6
				for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var a: Vector2 = p + v * h
					_doppio(a, a - Vector2(v.x * l, 0), s.colore, forte)
					_doppio(a, a - Vector2(0, v.y * l), s.colore, forte)
				if s.scritta:
					_etichetta(s, p + Vector2(0, s.giu))
			Specie.PUNTO:
				if s.nave:
					poli(PackedVector2Array([p + Vector2(-8, -1), p + Vector2(8, -1), p + Vector2(5, 4), p + Vector2(-6, 4)]), s.colore, Color(0, 0, 0, 0.8), 1.2)
					rett(Rect2(p + Vector2(-2, -5), Vector2(4, 4)), s.colore)
				else:
					poli(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), s.colore, Color(0, 0, 0, 0.8), 1.2)
				if s.scritta:
					_etichetta(s, p + Vector2(0, s.giu))
			Specie.OBIETTIVO:
				# due frecce ambra che indicano in giù, sopra il mezzo
				var q: Vector2 = p + Vector2(0, -s.lato / 2.0 - 9.0)
				for y: float in [-9.0, 0.0]:
					var v: PackedVector2Array = PackedVector2Array([q + Vector2(-9, y - 6), q + Vector2(0, y + 1), q + Vector2(9, y - 6)])
					spezzata(v, Color(0.02, 0.04, 0.05, 0.8), 5.4)
					spezzata(v, AMBRA, 3.0)
			Specie.OBIETTIVO_FUORI:
				var verso: Transform2D = Transform2D(s.angolo, p)
				_cerchio(p, 16.0, AMBRA, 2.0)
				poli(verso * PackedVector2Array([Vector2(9, 0), Vector2(-5, -7), Vector2(-1, 0), Vector2(-5, 7)]), AMBRA, Color(0.02, 0.04, 0.05, 0.85), 1.2)
			Specie.AMICO:
				var q: Vector2 = p + Vector2(0, -s.lato / 2.0 - 7.0)
				poli(PackedVector2Array([q + Vector2(-6, -5), q + Vector2(0, -1), q + Vector2(6, -5), q + Vector2(0, 4)]), s.colore, Color(0, 0, 0, 0.8), 1.2)
			Specie.FRECCIA:
				var punta: Transform2D = Transform2D(s.angolo, Vector2(s.lato, s.lato), 0.0, p)
				poli(punta * PackedVector2Array([Vector2(16, 0), Vector2(-7, -11), Vector2(-2, 0), Vector2(-7, 11)]), s.colore, Color(0.02, 0.04, 0.05, 0.85), 1.6)
				if s.scritta:
					var dove: Vector2 = p - Vector2.from_angle(s.angolo) * Vector2(52, 30)
					_etichetta(s, dove + Vector2(0, -14))
			Specie.MIRA:
				var col: Color = s.colore
				if s.acceso:
					col.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 70.0)
				_cerchio(p, 24.0, col, 1.4)
				for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					_doppio(p + v * 20.0, p + v * 30.0, col, 1.4)
				disco(p, 2.9, Color(0.02, 0.04, 0.05, 0.7))
				disco(p, 1.7, col)
				# quanto si tira la cloche: una tacca fuori dall'anello, lunga quanto è piegata
				var f: float = minf(1.0, cloche.length())
				if f >= 0.05:
					var a: float = atan2(-cloche.y, cloche.x)
					var alone: Color = Color(col, 0.35 + 0.6 * f)
					arco(p, 40.0, a - 0.3, a + 0.3, alone, 1.2)
					_doppio(p + Vector2.from_angle(a) * 40.0, p + Vector2.from_angle(a) * (44.0 + 8.0 * f), alone, 2.2)
			Specie.ANTICIPO:
				var r: float = 8.0
				var rombo: PackedVector2Array = PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
				if s.acceso:
					poli(rombo, s.colore, Color(0.02, 0.04, 0.05, 0.85), 1.4)
				else:
					rombo.append(rombo[0])
					spezzata(rombo, Color(0.02, 0.04, 0.05, 0.7), 3.6)
					spezzata(rombo, s.colore, 1.8)
					disco(p, 1.8, s.colore)
