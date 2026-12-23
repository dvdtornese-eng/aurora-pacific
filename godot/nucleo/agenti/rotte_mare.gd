class_name RotteMare
extends RefCounted
## Dove una nave può passare: una griglia sull'area della partita, chiusa dove c'è terra o ce n'è troppo vicina. Si calcola una volta per
## area e si condivide (Copia non la copia). La usa Flotta: prima la linea dritta, e se in mezzo c'è un'isola la strada attorno.

const PASSO: float = 250.0             ## m, il lato di una casella
const SONDA: float = 125.0             ## m fra una misura e l'altra: un'isoletta più piccola di così non c'è in nessuna mappa
const LARGO: float = 260.0             ## m d'acqua che si vogliono fra il centro della nave e la terra

static var _fatte: Dictionary[String, RotteMare] = {}

var _griglia: AStarGrid2D = AStarGrid2D.new()
var _da: Vector2 = Vector2.ZERO        ## l'angolo della griglia
var _lato: int = 0
var _terra: PackedByteArray = []       ## 1 = in quella casella c'è terra davvero, non solo troppo vicina


static func di(mondo: MondoSim, centro: Vector3, raggio: float) -> RotteMare:
	var chiave: String = "%s %.0f %.0f %.0f" % [mondo.mappa.get("id", ""), centro.x, centro.z, raggio]
	if not _fatte.has(chiave):
		_fatte.clear()                       # una sola in memoria: si gioca una partita per volta
		var r: RotteMare = RotteMare.new()
		r._misura(mondo, centro, raggio)
		_fatte[chiave] = r
	return _fatte[chiave]


func _misura(mondo: MondoSim, centro: Vector3, raggio: float) -> void:
	_lato = ceili(raggio * 2.0 / PASSO)
	_da = Vector2(centro.x - raggio, centro.z - raggio)
	_griglia.region = Rect2i(0, 0, _lato, _lato)
	_griglia.cell_size = Vector2(PASSO, PASSO)
	_griglia.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_griglia.update()
	_terra.resize(_lato * _lato)
	var attorno: int = ceili(LARGO / PASSO)
	var quante: int = ceili(raggio * 2.0 / SONDA)
	for i: int in quante:
		for k: int in quante:
			var p: Vector2 = Vector2(i, k) * SONDA
			if mondo.quota_suolo(_da.x + p.x, _da.y + p.y) <= 0.0:
				continue
			var c: Vector2i = Vector2i(p / PASSO)
			_terra[c.y * _lato + c.x] = 1
			for dx: int in range(-attorno, attorno + 1):
				for dy: int in range(-attorno, attorno + 1):
					var v: Vector2i = c + Vector2i(dx, dy)
					if _dentro(v) and _mezzo(v).distance_to(p) < LARGO + PASSO * 0.5:
						_griglia.set_point_solid(v)


func _dentro(v: Vector2i) -> bool:
	return v.x >= 0 and v.y >= 0 and v.x < _lato and v.y < _lato


func _mezzo(v: Vector2i) -> Vector2:
	return (Vector2(v) + Vector2(0.5, 0.5)) * PASSO


func _casella(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - _da.x) / PASSO), floori((p.z - _da.y) / PASSO))


## acqua larga abbastanza per una nave, e dentro l'area
func acqua(p: Vector3) -> bool:
	var v: Vector2i = _casella(p)
	return _dentro(v) and not _griglia.is_point_solid(v)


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
	for v: Vector2i in _griglia.get_id_path(da, fino, true):
		var m: Vector2 = _mezzo(v) + _da
		r.append(Vector3(m.x, 0.0, m.y))
	return r


## la casella aperta più vicina, (-1, -1) se attorno è tutto chiuso
func _aperta(v: Vector2i) -> Vector2i:
	v = v.clamp(Vector2i.ZERO, Vector2i(_lato - 1, _lato - 1))
	for r: int in 9:
		for dx: int in range(-r, r + 1):
			for dy: int in range(-r, r + 1):
				var q: Vector2i = v + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and _dentro(q) and not _griglia.is_point_solid(q):
					return q
	return Vector2i(-1, -1)
