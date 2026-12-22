class_name Navigazione
extends RefCounted
## Il compito «naviga» (FORMATO-MISSIONI.md, capitolo 7): una nave tiene rotta e nodi della missione; se un siluro o un aereo che
## porta siluri o bombe arriva sotto `schiva_m` vira più stretto che può per offrirgli la prua o la poppa, poi torna in rotta.
## Qui sta anche la posa sull'onda lunga e come affonda.

const NODO: float = 0.5144              ## m/s
const GUARDA: int = 30                  ## ogni quanti passi si riguarda da che parte arriva il pericolo
const TIMONE_S: float = 7.0             ## secondi per portare il timone tutto da una parte
const FRENA_VIRANDO: float = 0.3        ## quanta velocità costa una virata stretta
const ACQUA_CHE_ENTRA: float = 0.0044   ## rad/s: un quarto di grado al secondo, quanto è svelta una nave ferita a inclinarsi [scelta di gioco]
const PENDE: float = 0.1                ## rad: da qui in su una nave che affonda si rovescia dalla parte dove pendeva [scelta di gioco]
const DURA: Dictionary[StringName, float] = {&"di_lato": 130.0, &"di_prua": 110.0, &"esplosa": 32.0, &"sotto": 5.0}   ## s per sparire [scelta di gioco]


static func passo(b: Battaglia, n: Nave, dt: float) -> void:
	if not n.vivo:
		return
	if n.affonda:
		n.rotta_voluta = n.rotta
		n.nodi_ordinati = 0.0
		n.allagamento = minf(1.0, (b.passo_n - n.affonda_da) * Partita.DT / DURA[n.affonda_come])
		n.vivo = n.allagamento < 1.0
	elif b.passo_n % GUARDA == n.id % GUARDA:
		n.rotta_voluta = _rotta(b, n)
	var manca: float = _giro(n.rotta_voluta - n.rotta)
	n.timone += clampf(clampf(manca / 0.3, -1.0, 1.0) - n.timone, -dt / TIMONE_S, dt / TIMONE_S)
	# ferita va più piano; una virata stretta toglie velocità
	var v: float = n.nodi * NODO
	var voluta: float = n.nodi_ordinati * NODO * (0.55 + 0.45 * n.integrita) * (1.0 - FRENA_VIRANDO * absf(n.timone))
	v += clampf(voluta - v, (-0.5 if n.affonda else -0.2) * dt, 0.12 * dt)
	n.nodi = v / NODO
	n.rotta = _giro(n.rotta + n.timone * v / n.raggio_virata() * dt)
	n.vel = Vector3(Numeri.sen(n.rotta), 0.0, -Numeri.coseno(n.rotta)) * v
	n.pos.x += n.vel.x * dt
	n.pos.z += n.vel.z * dt
	n.sbanda = move_toward(n.sbanda, n.sbanda_voluta, ACQUA_CHE_ENTRA * dt)
	n.appruata = move_toward(n.appruata, n.appruata_voluta, ACQUA_CHE_ENTRA * dt)
	posa(n, b.secondi(), b.mare_mosso)


static func _giro(a: float) -> float:
	while a > Numeri.PIG:
		a -= Numeri.DUE_PI
	while a < -Numeri.PIG:
		a += Numeri.DUE_PI
	return a


static func _rotta(b: Battaglia, n: Nave) -> float:
	var entro: float = n.compito.get("schiva_m", 0.0)
	if entro <= 0.0:
		return n.rotta_ordinata
	var vicino: float = entro
	var da: Vector3 = Vector3(INF, 0.0, 0.0)
	for o: Ordigno in b.ordigni:                     # prima i siluri: sono già in acqua
		if o.in_acqua and o.squadra != n.squadra:
			var d: float = Compiti.piano(o.pos, n.pos)
			if d < vicino and (n.pos - o.pos).dot(o.vel) > 0.0:
				vicino = d
				da = o.pos
	if is_inf(da.x):
		for a: Aereo in b.aerei:
			if a.vivo and a.squadra != n.squadra and a.carico_rimasto > 0:
				var d: float = Compiti.piano(a.pos, n.pos)
				if d < vicino:
					vicino = d
					da = a.pos
	if is_inf(da.x):
		return n.rotta_ordinata
	var prua: float = Numeri.arcotan2(da.x - n.pos.x, -(da.z - n.pos.z))
	var poppa: float = _giro(prua + Numeri.PIG)
	return prua if absf(_giro(prua - n.rotta)) < absf(_giro(poppa - n.rotta)) else poppa


## sotto i 44 m non balla di più: con il conto dei cacciatorpediniere un idrovolante di 10 m, col mare mosso, si rovesciava (110 / 10,3, al quadrato)
const BALLA_MAX: float = 1.6


## rollio, beccheggio e sussulto: più la nave è corta, più balla. In virata si inclina verso l'esterno
static func posa(n: Nave, t: float, mosso: float) -> void:
	var piccola: float = minf(110.0 / n.lunga(), BALLA_MAX)
	var f: float = float(n.id % 17) * 0.7
	var rollio: float = (Numeri.sen(t * 0.52 + f) + 0.5 * Numeri.sen(t * 0.83 + f * 2.0)) * 0.018 * piccola * piccola * mosso
	var becco: float = (Numeri.sen(t * 0.71 + f * 1.7) + 0.4 * Numeri.sen(t * 0.44 + f)) * 0.0075 * piccola * mosso
	n.pos.y = Numeri.sen(t * 0.6 + f * 1.3) * (0.45 * minf(piccola, 1.0) if n.lunga() > 30.0 else 0.12) * mosso     # i piccoli seguono l'onda lunga: salgono e scendono poco rispetto al mare che si vede
	if n.classe == &"sommergibile":                  # immerso: le onde non lo muovono, e il periscopio va giù dritto
		rollio = 0.0
		becco = 0.0
		n.pos.y = 0.0
	rollio += n.timone * minf(n.nodi / 28.0, 1.0) * (0.11 if n.lunga() < 150.0 else 0.06)      # timone a dritta: si alza la fiancata di dritta
	# ferita ma a galla: l'acqua che ha dentro la tiene inclinata e più bassa
	rollio -= n.sbanda
	becco -= n.appruata
	n.pos.y -= absf(n.appruata) * n.lunga() * 0.2 + absf(n.sbanda) * n.larga() * 0.25
	if n.allagamento > 0.0:
		var k: float = n.allagamento
		n.pos.y -= k * k * (n.alta() + 0.12 * n.lunga())
		match n.affonda_come:
			&"di_lato":
				if absf(n.sbanda) > PENDE:       # pendeva già: si corica del tutto da quella parte, in un quarto del tempo
					rollio -= (signf(n.sbanda) * PI * 0.5 - n.sbanda) * minf(k * 4.0, 1.0)
				else:
					rollio += 1.25 * k
			&"di_prua": becco -= 0.42 * k
			&"sotto": pass
			_:
				rollio += 0.5 * k
				becco += 0.3 * k
	var y: float = -n.rotta * 0.5
	n.assetto = (Quaternion(0.0, Numeri.sen(y), 0.0, Numeri.coseno(y)) * Quaternion(Numeri.sen(becco * 0.5), 0.0, 0.0, Numeri.coseno(becco * 0.5))
			* Quaternion(0.0, 0.0, Numeri.sen(rollio * 0.5), Numeri.coseno(rollio * 0.5))).normalized()
