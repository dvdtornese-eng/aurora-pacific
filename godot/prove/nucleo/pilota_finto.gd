class_name PilotaFinto
extends RefCounted
## Un giocatore automatico per le prove: gli stessi comandi di una mano vera (sticks e grilletto), nessun trucco.
## `bravura` 0 = lascia stare i comandi, 1 = mira pulita. Attacca il nemico che `scelta` preferisce (il più vicino se manca).

var bravura: float = 1.0
var preferiti: Array[StringName] = []      ## gruppi da attaccare, nell'ordine; poi chiunque
var comandi: ComandiVolo = ComandiVolo.new()
var preda: Aereo = null

var _caso: Caso = Caso.new(4242)
var _tremo: Vector2 = Vector2.ZERO


func decidi(b: Battaglia) -> ComandiVolo:
	var c: ComandiVolo = comandi
	c.azzera()
	var io: Aereo = b.giocatore
	if bravura <= 0.0 or not io.vivo:
		return c
	if preda == null or not preda.vivo or b.aereo_di(preda.id) == null or b.passo_n % 90 == 0:
		preda = _scegli(b)
	var meta: Vector3 = io.pos + io.avanti() * 1000.0
	var dist: float = INF
	if preda != null:
		var d: Vector3 = preda.pos - io.pos
		dist = d.length()
		var t: float = dist / 850.0
		meta = preda.pos + (preda.vel - io.vel) * t if dist < 900.0 else preda.pos + Vector3(0.0, 60.0, 0.0)
		c.emergenza = dist > 380.0
		c.freno = dist < 130.0
	else:
		# niente nemici: segue il capo, se c'è
		var capo: Aereo = b.primo_di(&"rosso1")
		if capo != null:
			meta = capo.pos + Vector3(-60.0, 10.0, 60.0)
			c.emergenza = (meta - io.pos).length() > 400.0
	var libera: float = io.pos.y - b.mondo.quota_suolo(io.pos.x, io.pos.z)
	if libera < 220.0 + maxf(0.0, -io.vel.y) * 3.0:
		meta = io.pos + Vector3(io.vel.x, 60.0, io.vel.z)
	if b.passo_n % 25 == 0:
		_tremo = Vector2(_caso.tra(-1.0, 1.0), _caso.tra(-1.0, 1.0)) * (0.004 + 0.05 * (1.0 - bravura))
	var l: Vector3 = (io.assetto_volo if io.assetto_volo.length_squared() > 0.5 else io.assetto).inverse() * (meta - io.pos).normalized()
	var di_lato: float = Numeri.arcotan2(l.x, -l.z) + _tremo.x
	var in_su: float = l.y + _tremo.y
	c.rollio = clampf(di_lato * 3.2, -1.0, 1.0)
	c.beccheggio = clampf(in_su * 3.2, -1.0, 1.0) if absf(di_lato) < 2.2 else 0.4
	c.fuoco = dist < 420.0 and absf(di_lato) < 0.05 and absf(in_su) < 0.05
	return c


func _scegli(b: Battaglia) -> Aereo:
	for g: StringName in preferiti:
		var t: Aereo = _vicino(b, b.in_scena(g))
		if t != null:
			return t
	return _vicino(b, b.nemici_di(b.giocatore.squadra))


func _vicino(b: Battaglia, fra: Array[Aereo]) -> Aereo:
	var meglio: Aereo = null
	var vicino: float = INF
	for a: Aereo in fra:
		var d: float = (a.pos - b.giocatore.pos).length()
		if d < vicino:
			vicino = d
			meglio = a
	return meglio
