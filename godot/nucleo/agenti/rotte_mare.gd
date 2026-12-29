class_name RotteMare
extends RefCounted
## Dove una nave può passare: una griglia sull'area della partita, chiusa dove c'è terra o ce n'è troppo vicina. Si calcola una volta per
## area e si condivide (Copia non la copia). La usa Flotta: prima la linea dritta, e se in mezzo c'è un'isola la strada attorno.
## La strada si cerca qui e non con AStarGrid2D, che nel motore del browser non c'è.

const PASSO: float = 250.0             ## m, il lato di una casella
const SONDA: float = 125.0             ## m fra una misura e l'altra: un'isoletta più piccola di così non c'è in nessuna mappa
const LARGO: float = 260.0             ## m d'acqua che si vogliono fra il centro della nave e la terra
const SECCA: float = -5.0              ## m: dove l'acqua è meno fonda di così non si passa, anche se la terra è lontana
const LARGO_SECCA: float = 100.0       ## m fra il centro della nave e l'acqua bassa
const CASELLE_MAX: int = 5000          ## guardate in una ricerca: oltre si va verso il punto migliore trovato, senza fermare il gioco
const VICINI: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const DRITTO: int = 10                 ## il costo di un passo, e di uno in diagonale
const STORTO: int = 14

static var _fatte: Dictionary[String, RotteMare] = {}

var _da: Vector2 = Vector2.ZERO        ## l'angolo della griglia
var _lato: int = 0
var _chiusa: PackedByteArray = []      ## 1 = terra, o troppo vicino alla terra per una nave
var _terra: PackedByteArray = []       ## 1 = in quella casella c'è terra davvero, non solo troppo vicina


static func di(mondo: MondoSim, centro: Vector3, raggio: float) -> RotteMare:
	var chiave: String = "%s %s %.0f %.0f %.0f" % [mondo.mappa.get("id", ""), mondo.mappa.get("contorno", ""), centro.x, centro.z, raggio]
	if not _fatte.has(chiave):
		_fatte.clear()                       # una sola in memoria: si gioca una partita per volta
		var r: RotteMare = RotteMare.new()
		r._misura(mondo, centro, raggio)
		_fatte[chiave] = r
	return _fatte[chiave]


func _misura(mondo: MondoSim, centro: Vector3, raggio: float) -> void:
	_lato = ceili(raggio * 2.0 / PASSO)
	_da = Vector2(centro.x - raggio, centro.z - raggio)
	_chiusa.resize(_lato * _lato)
	_terra.resize(_lato * _lato)
	var attorno: int = ceili(LARGO / PASSO)
	var quante: int = ceili(raggio * 2.0 / SONDA)
	for i: int in quante:
		for k: int in quante:
			var p: Vector2 = Vector2(i, k) * SONDA
			var c: Vector2i = Vector2i(p / PASSO)
			var largo: float = LARGO
			if mondo.quota_suolo(_da.x + p.x, _da.y + p.y) > 0.0:
				_terra[c.y * _lato + c.x] = 1
			elif mondo.fondale(_da.x + p.x, _da.y + p.y) > SECCA:
				largo = LARGO_SECCA
			else:
				continue
			for dx: int in range(-attorno, attorno + 1):
				for dy: int in range(-attorno, attorno + 1):
					var v: Vector2i = c + Vector2i(dx, dy)
					if _dentro(v) and _mezzo(v).distance_to(p) < largo + PASSO * 0.5:
						_chiusa[v.y * _lato + v.x] = 1


func _dentro(v: Vector2i) -> bool:
	return v.x >= 0 and v.y >= 0 and v.x < _lato and v.y < _lato


func _passa(v: Vector2i) -> bool:
	return _dentro(v) and _chiusa[v.y * _lato + v.x] == 0


func _mezzo(v: Vector2i) -> Vector2:
	return (Vector2(v) + Vector2(0.5, 0.5)) * PASSO


func _casella(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - _da.x) / PASSO), floori((p.z - _da.y) / PASSO))


## acqua larga abbastanza per una nave, e dentro l'area
func acqua(p: Vector3) -> bool:
	return _passa(_casella(p))


## si va dritti da `a` a `c` senza toccare niente? Chi è già troppo sotto costa può uscirne: il primo tratto chiuso non conta, se è acqua
func libera(a: Vector3, c: Vector3) -> bool:
	var n: int = maxi(1, ceili(Compiti.piano(a, c) / (PASSO * 0.5)))
	var uscita: bool = acqua(a)
	for i: int in range(1, n + 1):
		var p: Vector3 = a.lerp(c, float(i) / n)
		var ok: bool = acqua(p)
		if not ok and (uscita or _e_terra(p)):
			return false
		uscita = uscita or ok
	return uscita


func _e_terra(p: Vector3) -> bool:
	var v: Vector2i = _casella(p)
	return _dentro(v) and _terra[v.y * _lato + v.x] == 1


## la strada da `a` a `c` attorno alle isole: i punti da toccare, l'ultimo il più vicino possibile a `c`. Vuota se non si passa
func via(a: Vector3, c: Vector3) -> PackedVector3Array:
	var da: Vector2i = _aperta(_casella(a))
	var fino: Vector2i = _aperta(_casella(c))
	var r: PackedVector3Array = []
	if da.x < 0 or fino.x < 0:
		return r
	for v: Vector2i in _cerca(da, fino):
		var m: Vector2 = _mezzo(v) + _da
		r.append(Vector3(m.x, 0.0, m.y))
	return r


## la strada più corta fra due caselle aperte (A*); se non si passa, quella che arriva più vicino. In diagonale solo se i due lati sono liberi
func _cerca(da: Vector2i, fino: Vector2i) -> Array[Vector2i]:
	var costo: Dictionary[Vector2i, int] = {da: 0}
	var prima: Dictionary[Vector2i, Vector2i] = {}
	var fatte: Dictionary[Vector2i, bool] = {}
	var mucchio: Array[Vector3i] = [Vector3i(_stima(da, fino), da.x, da.y)]      # x = costo fin lì + stima; il più piccolo sta in cima
	var meglio: Vector2i = da
	while not mucchio.is_empty() and fatte.size() < CASELLE_MAX:
		var cima: Vector3i = _togli(mucchio)
		var v: Vector2i = Vector2i(cima.y, cima.z)
		if fatte.has(v):
			continue
		fatte[v] = true
		if _stima(v, fino) < _stima(meglio, fino):
			meglio = v
		if v == fino:
			break
		for k: int in VICINI.size():
			var d: Vector2i = VICINI[k]
			var q: Vector2i = v + d
			if fatte.has(q) or not _passa(q) or (k >= 4 and not (_passa(v + Vector2i(d.x, 0)) and _passa(v + Vector2i(0, d.y)))):
				continue
			var c: int = costo[v] + (STORTO if k >= 4 else DRITTO)
			if c < int(costo.get(q, c + 1)):
				costo[q] = c
				prima[q] = v
				_metti(mucchio, Vector3i(c + _stima(q, fino), q.x, q.y))
	var r: Array[Vector2i] = [meglio]
	while prima.has(r[-1]):
		r.append(prima[r[-1]])
	r.reverse()
	return r


static func _stima(a: Vector2i, c: Vector2i) -> int:
	var d: Vector2i = (a - c).abs()
	return DRITTO * maxi(d.x, d.y) + (STORTO - DRITTO) * mini(d.x, d.y)


static func _metti(m: Array[Vector3i], x: Vector3i) -> void:
	m.append(x)
	var i: int = m.size() - 1
	while i > 0 and m[i] < m[(i - 1) / 2]:
		var su: int = (i - 1) / 2
		m[i] = m[su]
		m[su] = x
		i = su


static func _togli(m: Array[Vector3i]) -> Vector3i:
	var cima: Vector3i = m[0]
	var x: Vector3i = m.pop_back()
	if m.is_empty():
		return cima
	var i: int = 0
	while true:
		var giu: int = i * 2 + 1
		if giu >= m.size():
			break
		if giu + 1 < m.size() and m[giu + 1] < m[giu]:
			giu += 1
		if not m[giu] < x:
			break
		m[i] = m[giu]
		i = giu
	m[i] = x
	return cima


## la casella aperta più vicina, (-1, -1) se attorno è tutto chiuso
func _aperta(v: Vector2i) -> Vector2i:
	v = v.clamp(Vector2i.ZERO, Vector2i(_lato - 1, _lato - 1))
	for r: int in 9:
		for dx: int in range(-r, r + 1):
			for dy: int in range(-r, r + 1):
				var q: Vector2i = v + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and _passa(q):
					return q
	return Vector2i(-1, -1)
