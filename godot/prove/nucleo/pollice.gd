class_name Pollice
extends PilotaFinto
## Una persona che gioca col pollice, per misurare ciò che i piloti finti non vedono: vede in ritardo, tiene la leva con un errore che
## vaga, e punta il muso addosso all'aereo che ha davanti invece che sul punto d'anticipo. Nessuna persona è stata misurata: i numeri
## sono scelti larghi apposta, chi gioca meglio trova il gioco più facile.

const RITARDO: int = 13             ## passi fra ciò che si vede e ciò che il dito fa (0,22 s)
const VAGA: float = 0.026           ## rad: quanto la mano sta fuori dal punto, in media
const PIENA: float = 0.42           ## rad di errore a cui il pollice porta la leva in fondo
const A_TIRO: float = 550.0         ## m: da qui comincia a sparare

var sul_segno: bool = false         ## vero = insegue il punto d'anticipo invece dell'aereo
var _visto: Array[Vector2] = []     ## errori visti, dal più vecchio
var _vaga: Vector2 = Vector2.ZERO
var _verso_dove: Vector2 = Vector2.ZERO


func decidi(b: Battaglia) -> ComandiVolo:
	var c: ComandiVolo = comandi
	c.azzera()
	var io: Aereo = b.giocatore
	if not io.vivo or io.modello is Rullaggio:
		return c
	if preda == null or not preda.vivo or b.aereo_di(preda.id) == null or b.passo_n % 180 == 0:
		preda = _davanti(b)
	if b.passo_n % 24 == 0:
		_verso_dove = Vector2(_caso.tra(-1.0, 1.0), _caso.tra(-1.0, 1.0)) * VAGA * 1.7
	_vaga = _vaga.lerp(_verso_dove, 0.12)
	var meta: Vector3 = io.pos + io.avanti() * 1000.0
	var d: float = INF
	if preda != null:
		d = io.pos.distance_to(preda.pos)
		meta = preda.pos + ((preda.vel - io.vel) * d / 850.0 if sul_segno else Vector3.ZERO)
	if io.pos.y - _suolo_davanti(b, io) < 160.0 + maxf(0.0, -io.vel.y) * 3.0:
		meta = io.pos + Vector3(io.vel.x, 80.0, io.vel.z)
	var l: Vector3 = (io.assetto_volo if io.assetto_volo.length_squared() > 0.5 else io.assetto).inverse() * (meta - io.pos).normalized()
	_visto.append(Vector2(Numeri.arcotan2(l.x, -l.z), l.y))
	if _visto.size() > RITARDO:
		_visto.pop_front()
	var e: Vector2 = _visto[0] + _vaga
	c.rollio = _leva(e.x)
	c.beccheggio = _leva(e.y) if absf(e.x) < 1.6 else 0.3
	c.fuoco = d < A_TIRO and _visto[0].length() < 0.09
	return c


## il pollice: più l'errore è grande più spinge. La curva della leva è quella del gioco
static func _leva(errore: float) -> float:
	return ComandiGiocatore.curva(clampf(errore / PIENA, -1.0, 1.0))


## chi si sceglie a occhio: vicino e davanti
func _davanti(b: Battaglia) -> Aereo:
	var meglio: Aereo = null
	var voto: float = INF
	for a: Aereo in b.aerei:
		if not a.vivo or a.squadra == b.giocatore.squadra:
			continue
		var r: Vector3 = a.pos - b.giocatore.pos
		var v: float = r.length() * (2.0 - r.normalized().dot(b.giocatore.avanti()))
		if v < voto:
			voto = v
			meglio = a
	return meglio
