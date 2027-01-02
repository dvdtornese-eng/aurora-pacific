class_name Navigazione
extends RefCounted
## Il compito «naviga» (FORMATO-MISSIONI.md, capitolo 7): una nave tiene rotta e nodi della missione; se un siluro o un aereo che
## porta siluri o bombe arriva sotto `schiva_m` vira più stretto che può per offrirgli la prua o la poppa, poi torna in rotta.
## Due navi non si attraversano: chi ha l'altra davanti, e la vede venirgli addosso, accosta dall'altra parte e rallenta; se non basta,
## scorre accanto all'altra senza entrarci. E non passano sopra le isole: con la terra davanti alla prua girano al largo.
## Qui sta anche la posa sull'onda lunga e come affonda.

const NODO: float = 0.5144              ## m/s
const GUARDA: int = 30                  ## ogni quanti passi si riguarda da che parte arriva il pericolo
const TIMONE_S: float = 7.0             ## secondi per portare il timone tutto da una parte
const FRENA_VIRANDO: float = 0.3        ## quanta velocità costa una virata stretta
const ACQUA_CHE_ENTRA: float = 0.0044   ## rad/s: un quarto di grado al secondo, quanto è svelta una nave ferita a inclinarsi [scelta di gioco]
const SCANSA_ENTRO: float = 1600.0      ## m: più lontano di così un'altra nave non preoccupa
const PREVEDE: Array[float] = [4.0, 10.0, 18.0, 28.0, 40.0]   ## s avanti in cui si guarda dove saranno le due
const FRANCO: float = 45.0              ## m d'acqua che si vogliono fra due scafi
const ACCOSTA: float = 0.8              ## rad
const SPAZIO: float = 5.0                ## m: se due scafi arrivano lo stesso più vicini di così, si allontanano di quanto manca
const SCIVOLA: float = 40.0              ## m/s al più: più di due navi che si vengono incontro, così lo spazio non si chiude
const LONTANE: float = 320.0             ## m fra i centri, per lato: oltre non si toccano nemmeno le più lunghe
const SCARTI_COSTA: Array[float] = [0.0, 0.4, 0.8, 1.2, 1.6, 2.2, 2.8]   ## rad dalla prua che ha, da provare per girare al largo di un'isola
const SONDA_COSTA: float = 40.0          ## m fra una misura e l'altra del terreno davanti
const DURA: Dictionary[StringName, float] = {&"di_lato": 130.0, &"di_prua": 110.0, &"esplosa": 32.0, &"sotto": 5.0}   ## s per sparire [scelta di gioco]


## `passi`: quanti ne sono passati dall'ultima volta. Uno, salvo per le navi lontane di una battaglia piena di navi (Battaglia)
static func passo(b: Battaglia, n: Nave, dt: float, passi: int = 1) -> void:
	if not n.vivo:
		return
	if n.affonda:
		n.rotta_voluta = n.rotta
		n.nodi_ordinati = 0.0
		var dura: float = AFFONDA_SOMMERGIBILE_S if Nave.PERISCOPIO_M.has(n.tipo) else DURA[n.affonda_come]
		n.allagamento = minf(1.0, (b.passo_n - n.affonda_da) * Partita.DT / dura)
		n.vivo = n.allagamento < 1.0
	elif posmod(b.passo_n - n.id, GUARDA) < passi:
		n.rotta_voluta = _rotta(b, n)
		_scansa(b, n)
		_costa(b, n)
	if not n.affonda:          # si immerge più in fretta di quanto riemerga
		n.quota_m = move_toward(n.quota_m, n.quota_voluta, (SCENDE_MS if n.quota_voluta > n.quota_m else SALE_MS) * dt)
	var manca: float = _giro(n.rotta_voluta - n.rotta)
	n.timone += clampf(clampf(manca / 0.3, -1.0, 1.0) - n.timone, -dt / TIMONE_S, dt / TIMONE_S)
	# ferita va più piano; una virata stretta toglie velocità
	var v: float = n.nodi * NODO
	var voluta: float = n.nodi_ordinati * NODO * (0.55 + 0.45 * n.integrita) * (1.0 - FRENA_VIRANDO * absf(n.timone))
	if n.scansa:
		voluta *= 0.35
	v += clampf(voluta - v, (-0.5 if n.affonda or n.scansa else -0.2) * dt, 0.12 * dt)
	n.nodi = v / NODO
	n.rotta = _giro(n.rotta + n.timone * v / n.raggio_virata() * dt)
	n.vel = Vector3(Numeri.sen(n.rotta), 0.0, -Numeri.coseno(n.rotta)) * v
	n.pos.x += n.vel.x * dt
	n.pos.z += n.vel.z * dt
	if n.nodi_ordinati > 0.0 or n.nodi > 0.2:          # chi è fermo all'ancora non lo sposta nessuno; chi affonda scorre ancora
		_stacca(b, n, dt)
	n.sbanda = move_toward(n.sbanda, n.sbanda_voluta, ACQUA_CHE_ENTRA * dt)
	n.appruata = move_toward(n.appruata, n.appruata_voluta, ACQUA_CHE_ENTRA * dt)
	posa(n, b.secondi(), b.mare_mosso)


## se con la rotta di adesso uno scafo davanti finirebbe addosso al suo, accosta. Di prua si accosta tutte e due a dritta; in croce
## cede chi ha l'altra a dritta e le passa di poppa (l'altra tira dritto, se non è ormai addosso); altrimenti si va dalla parte opposta
static func _scansa(b: Battaglia, n: Nave) -> void:
	n.scansa = false
	if n.nodi_ordinati <= 0.0 or n.immersa():          # un sommergibile immerso passa sotto
		return
	var prua: Vector3 = _prua(n.rotta)
	var destra: Vector3 = Vector3(-prua.z, 0.0, prua.x)
	for o: Nave in b.navi:
		if o == n or not o.vivo or o.immersa() or o.nome == n.urta or n.nome == o.urta or Compiti.piano(o.pos, n.pos) > SCANSA_ENTRO:
			continue
		var verso: Vector3 = o.pos - n.pos
		if prua.dot(verso) < -0.25 * n.lunga():          # è dietro: tocca a lei
			continue
		var prua_o: Vector3 = _prua(o.rotta)
		for t: float in PREVEDE:
			if distacco(n.pos + n.vel * t, prua, n.lunga(), n.larga(), o.pos + o.vel * t, prua_o, o.lunga(), o.larga()) >= FRANCO:
				continue
			var fila: float = prua.dot(prua_o)
			var segno: float = 1.0
			if o.nodi_ordinati <= 0.0 or o.affonda or fila > 0.7:
				segno = -1.0 if destra.dot(verso) > 0.0 else 1.0
			elif fila >= -0.7 and destra.dot(verso) < 0.0 and t > 10.0:
				break                                        # in croce, e la precedenza è sua
			n.rotta_voluta = _giro(n.rotta + segno * ACCOSTA)
			# fianco a fianco rallenta una sola: se rallentassero tutte e due resterebbero appaiate
			n.scansa = t <= 18.0 and fila >= -0.7 and (fila <= 0.7 or n.id > o.id or prua.dot(verso) > n.lunga())
			return


## la terra davanti alla prua: se sulla rotta voluta, di qui a un raggio di virata, c'è un'isola, tiene la prua che ha finché è libera, e
## quando non lo è più vira fino a trovarne una, sempre dalla parte dove già gira. Le navi della flotta lo sanno da sé (RotteMare); i piccoli
## sulla spiaggia ci devono andare
static func _costa(b: Battaglia, n: Nave) -> void:
	if n.nodi_ordinati <= 0.0 or n.classe == &"idrovolante" or b.mondo.mappa.is_empty() or b.schiera.flotta.stato(n.nome) != &"" \
			or not _terra_avanti(b, n, n.rotta_voluta):
		return
	var gira: float = n.timone if absf(n.timone) > 0.05 else _giro(n.rotta_voluta - n.rotta)
	var lato: float = -1.0 if gira < 0.0 else 1.0
	for verso: float in [lato, -lato]:
		for scarto: float in SCARTI_COSTA:
			var r: float = _giro(n.rotta + scarto * verso)
			if not _terra_avanti(b, n, r):
				n.rotta_voluta = r
				return


static func _terra_avanti(b: Battaglia, n: Nave, rotta: float) -> bool:
	var prua: Vector3 = _prua(rotta)
	var d: float = n.lunga() * 0.5
	var fino: float = d + n.raggio_virata() + n.nodi * NODO * TIMONE_S * 0.5
	while d <= fino:
		if b.mondo.quota_suolo(n.pos.x + prua.x * d, n.pos.z + prua.z * d) > 0.0:
			return true
		d += SONDA_COSTA
	return false


## rete di sicurezza, che non si buca: uno scafo che arriva a SPAZIO da un altro non va oltre da quella parte, gli scorre accanto.
## Con le misure che si vedono (Nave.sagoma e Nave.baglio)
static func _stacca(b: Battaglia, n: Nave, dt: float) -> void:
	if n.immersa():
		return
	var lunga: float = n.sagoma()
	for o: Nave in b.navi:
		if o == n or o.immersa() or absf(n.pos.x - o.pos.x) > LONTANE or absf(n.pos.z - o.pos.z) > LONTANE or not o.vivo or o.nome == n.urta or n.nome == o.urta:
			continue
		var lunga_o: float = o.sagoma()
		var larghe: float = (n.baglio() + o.baglio()) * 0.5
		var prua: Vector3 = _prua(n.rotta)
		var prua_o: Vector3 = _prua(o.rotta)
		var acqua: float = distacco(n.pos, prua, lunga, n.baglio(), o.pos, prua_o, lunga_o, o.baglio())
		if acqua >= SPAZIO:
			continue
		var via: Vector2 = _via(n.pos, prua, lunga, o.pos, prua_o, lunga_o, acqua + larghe < 0.01)
		var quanto: float = minf(SPAZIO - acqua, SCIVOLA * dt)
		n.pos.x += via.x * quanto
		n.pos.z += via.y * quanto


## da che parte allontanarsi: dal punto più vicino dell'altro scafo verso il proprio; se le chiglie si incrociano, di fianco all'altro
static func _via(a: Vector3, va: Vector3, lunga_a: float, c: Vector3, vc: Vector3, lunga_c: float, incrociati: bool) -> Vector2:
	var centro_a: Vector2 = Vector2(a.x, a.z)
	var centro_c: Vector2 = Vector2(c.x, c.z)
	var mezzo_a: Vector2 = Vector2(va.x, va.z) * lunga_a * 0.5
	var mezzo_c: Vector2 = Vector2(vc.x, vc.z) * lunga_c * 0.5
	var via: Vector2 = Vector2.ZERO
	var meglio: float = INF
	if not incrociati:
		for p: Vector2 in [centro_a - mezzo_a, centro_a + mezzo_a]:
			var d: Vector2 = p - _sul_segmento(p, centro_c - mezzo_c, centro_c + mezzo_c)
			if d.length_squared() < meglio:
				meglio = d.length_squared()
				via = d
		for q: Vector2 in [centro_c - mezzo_c, centro_c + mezzo_c]:
			var d: Vector2 = _sul_segmento(q, centro_a - mezzo_a, centro_a + mezzo_a) - q
			if d.length_squared() < meglio:
				meglio = d.length_squared()
				via = d
	if via.length_squared() < 0.01:
		var fianco: Vector2 = Vector2(-vc.z, vc.x)
		via = fianco if fianco.dot(centro_a - centro_c) >= 0.0 else -fianco
	return via.normalized()


static func _prua(rotta: float) -> Vector3:
	return Vector3(Numeri.sen(rotta), 0.0, -Numeri.coseno(rotta))


## l'acqua fra due scafi, in pianta: due segmenti lunghi quanto le navi, meno le mezze larghezze. Sotto zero si compenetrano
static func distacco(a: Vector3, va: Vector3, lunga_a: float, larga_a: float, c: Vector3, vc: Vector3, lunga_c: float, larga_c: float) -> float:
	var p1: Vector2 = Vector2(a.x, a.z) - Vector2(va.x, va.z) * lunga_a * 0.5
	var p2: Vector2 = Vector2(a.x, a.z) + Vector2(va.x, va.z) * lunga_a * 0.5
	var q1: Vector2 = Vector2(c.x, c.z) - Vector2(vc.x, vc.z) * lunga_c * 0.5
	var q2: Vector2 = Vector2(c.x, c.z) + Vector2(vc.x, vc.z) * lunga_c * 0.5
	var m: float = 0.0
	var lato1: float = (p2 - p1).cross(q1 - p1)
	var lato2: float = (p2 - p1).cross(q2 - p1)
	var lato3: float = (q2 - q1).cross(p1 - q1)
	var lato4: float = (q2 - q1).cross(p2 - q1)
	if not (lato1 * lato2 < 0.0 and lato3 * lato4 < 0.0):      # non si incrociano
		m = minf(minf(_dal_segmento(p1, q1, q2), _dal_segmento(p2, q1, q2)), minf(_dal_segmento(q1, p1, p2), _dal_segmento(q2, p1, p2)))
	return m - (larga_a + larga_c) * 0.5


static func _dal_segmento(p: Vector2, a: Vector2, c: Vector2) -> float:
	return p.distance_to(_sul_segmento(p, a, c))


static func _sul_segmento(p: Vector2, a: Vector2, c: Vector2) -> Vector2:
	var d: Vector2 = c - a
	var t: float = clampf((p - a).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
	return a + d * t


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
	var prima: float = prua if absf(_giro(prua - n.rotta)) < absf(_giro(poppa - n.rotta)) else poppa
	# non si scansa un siluro per finire sulle secche: se da nessuna delle due parti c'è acqua, la rotta libera più vicina a quella ordinata
	for r: float in [prima, _giro(prima + Numeri.PIG), n.rotta_ordinata] + LIBERA.map(func(s: float) -> float: return _giro(n.rotta_ordinata + s)):
		if _profondo(b, n, r):
			return r
	return n.rotta_ordinata


const SCENDE_MS: float = 0.9             ## m/s in immersione: quota periscopio in una ventina di secondi [scelta di gioco]
const SALE_MS: float = 0.6
const AFFONDA_SOMMERGIBILE_S: float = 30.0
const SECCA: float = -6.0                ## m di quota del fondo: da qui in su una nave grande tocca
const GUARDA_SECCA: float = 750.0        ## m d'acqua fonda che si vogliono davanti, finita la virata
const LIBERA: Array[float] = [0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]   ## rad
const PASSO_SECCA: float = 40.0          ## m fra un punto guardato e l'altro
const PASSI_SECCA: int = 60


## acqua fonda lungo tutta la strada per mettere la prua a `rotta`: prima l'arco della virata, poi dritto. Guardando solo dritto davanti,
## chi si girava con una secca di fianco ci passava sopra
static func _profondo(b: Battaglia, n: Nave, rotta: float) -> bool:
	if not b.mondo.ha_fondale():
		return true
	var p: Vector3 = n.pos
	var prua: float = n.rotta
	var timone: float = n.timone
	var passo_s: float = PASSO_SECCA / maxf(n.nodi * NODO, 2.0)
	var dritto: float = 0.0
	for k: int in PASSI_SECCA:
		var manca: float = _giro(rotta - prua)
		timone = move_toward(timone, clampf(manca / 0.3, -1.0, 1.0), passo_s / TIMONE_S)       # come in `passo`: il timone ci mette un po'
		prua += timone * PASSO_SECCA / n.raggio_virata()
		p += _prua(prua) * PASSO_SECCA
		if b.mondo.fondale(p.x, p.z) > SECCA:
			return false
		dritto = dritto + PASSO_SECCA if absf(manca) < 0.2 else 0.0
		if dritto >= GUARDA_SECCA:
			break
	return true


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
		if Nave.PERISCOPIO_M.has(n.tipo):           # prua in giù mentre scende, in su mentre risale; affondando va giù di poppa
			n.pos.y = -n.quota_m
			becco = -clampf((n.quota_voluta - n.quota_m) * 0.02, -0.12, 0.12) if not n.affonda else 0.35 * n.allagamento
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
				if absf(n.sbanda) > Nave.PENDE:       # pendeva già: si corica del tutto da quella parte, in un quarto del tempo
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
