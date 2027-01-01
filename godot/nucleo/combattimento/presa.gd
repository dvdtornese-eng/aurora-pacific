class_name Presa
extends RefCounted
## Il cerchio del mirino: dice chi ha davanti chi gioca, per l'HUD, per la camera sul bersaglio e per lo sparo automatico.
## Aiuta i colpi «un minimo» (Davide, 24/12 12:52: l'aiuto torna, meno di com'era): escono dalle canne girati di una parte dell'errore verso
## il punto d'anticipo, mai oltre pochi gradi, e niente sul bordo del cerchio. Quanto, sta in dati/volo/tiro.json. Non muove mai l'aereo.

const PORTATA: float = 1265.0          ## m: oltre nessuno sta nel cerchio
const LARGO: float = 13.0              ## m: da vicino il cerchio non è mai più stretto dell'aereo che c'è dentro
const TRAVERSO: float = 0.15           ## rad: chi passa così di traverso che il suo anticipo è più in là non conta
const TIENE: float = 1.35              ## chi è già nel cerchio si perde solo un po' più in là: non salta da uno all'altro
## rad: mezza apertura del cerchio con mouse, tastiera e controller, per difficoltà; a dito il cerchio è più largo
const CONO: Dictionary[String, float] = {"facile": 0.075, "medio": 0.055, "difficile": 0.022}
const A_DITO: float = 1.7

## sparo automatico (Davide, 22/12): preme il grilletto, non sposta la mira
const SPARA_DA: float = 860.0          ## m (750 fino al 25/12, Davide: gittata un poco più lunga)
const SPARA_A_TERRA: float = 900.0     ## m: navi e bersagli a terra
const STRETTO: float = 0.045           ## rad: a terra il muso deve essere più preciso
const ALA: float = 6.0                 ## m: un aereo sulle ruote è largo almeno così
const RAFFICA: int = 16                ## passi: una volta cominciata, la raffica dura almeno così
const SFUMA: float = 0.4               ## parte del cerchio in cui l'aiuto è pieno; da lì al bordo si spegne piano, senza scatti

var chi: int = -1                      ## id dell'aereo nel cerchio, -1 = nessuno. Lo legge anche l'HUD: è il suo bersaglio
var distanza: float = 0.0
var bersaglio: Aereo = null
var aiuto: float = 0.0                 ## 0..1: pieno col nemico al centro del cerchio, niente sul bordo
var quota: float = 0.0                 ## che parte dell'errore si corregge (tiro.json «giocatore.aiuto»)
var piega: float = 0.0                 ## rad: più di così un colpo non gira mai
var _spara_fino: int = -1


## guarda chi c'è nel cerchio. Un nemico vale sia se il muso è su di lui, sia se è sul punto d'anticipo, sia in mezzo ai due
func guarda(io: Aereo, aerei: Array[Aereo], cono: float, w: Armi.Arma) -> void:
	var prima: int = chi
	chi = -1
	bersaglio = null
	aiuto = 0.0
	if w == null or not io.vivo or io.a_terra or cono <= 0.0:
		return
	var muso: Vector3 = io.avanti()
	var voto: float = 1.0
	for a: Aereo in aerei:
		if not a.vivo or a.a_terra or a.squadra == io.squadra or not a.pare_nemico(io):
			continue
		var r: Vector3 = a.pos - io.pos
		var d: float = r.length()
		if d > PORTATA or d < 1.0 or r.dot(muso) < 0.8 * d:
			continue
		var tiro: Vector3 = Armi.versore_di_tiro(io.pos, a.pos, a.vel, io.vel, w, true)
		var cerchio: float = maxf(cono, LARGO / d) * (TIENE if a.id == prima else 1.0)
		if (tiro - muso).length() > TRAVERSO + cerchio:
			continue                    # passa di traverso: nessun colpo ci arriverebbe
		var quanto: float = _fuori(muso, r / d, tiro) / cerchio
		if quanto < voto:
			voto = quanto
			chi = a.id
			bersaglio = a
			distanza = d
			aiuto = si_spegne(quanto)


## da dove puntava la canna (`v`) un poco verso il punto d'anticipo del nemico nel cerchio
func corretto(io: Aereo, bocca: Vector3, v: Vector3, w: Armi.Arma) -> Vector3:
	if bersaglio == null or aiuto <= 0.0:
		return v
	return gira(v, Armi.versore_di_tiro(bocca, bersaglio.pos, bersaglio.vel, io.vel, w, true), quota * aiuto, piega)


## quanto aiuto resta a `quanto` raggi dal centro del cerchio: tutto fino a SFUMA, poi si spegne piano fino al bordo (1)
static func si_spegne(quanto: float) -> float:
	var t: float = clampf((quanto - SFUMA) / (1.0 - SFUMA), 0.0, 1.0)
	return 1.0 - t * t * (3.0 - 2.0 * t)


## `v` girato verso `meta` di `parte` dell'angolo fra i due, mai più di `massimo` rad
static func gira(v: Vector3, meta: Vector3, parte: float, massimo: float) -> Vector3:
	var fuori: Vector3 = meta - v * meta.dot(v)
	var l: float = fuori.length()
	return v if l < 1e-6 else (v + fuori * (minf(l * parte, massimo) / l)).normalized()


## quanto il muso è lontano dalla strada fra l'aereo e il suo punto d'anticipo, rad
static func _fuori(muso: Vector3, lui: Vector3, tiro: Vector3) -> float:
	var s: Vector3 = tiro - lui
	var l: float = s.length_squared()
	var u: float = clampf((muso - lui).dot(s) / l, 0.0, 1.0) if l > 1e-9 else 0.0
	return (muso - lui - s * u).length()


## se lo sparo automatico deve premere il grilletto adesso: un nemico nel cerchio e a tiro, o il muso su una nave o un bersaglio a terra
func spara(b: Partita, a_terra: Array[Mezzo], senza_tasto: bool = false) -> bool:
	var io: Aereo = b.giocatore
	if not io.vivo or io.a_terra:
		_spara_fino = -1
		return false
	var si: bool = chi >= 0 and distanza < SPARA_DA
	if not si:
		var muso: Vector3 = io.avanti()
		for m: Mezzo in a_terra:
			if not m.vivo or m.squadra == io.squadra:
				continue
			var r: Vector3 = m.pos + Vector3(0.0, 4.0, 0.0) - io.pos
			var d: float = r.length()
			var largo: float = (m as Installazione).raggio * 0.6 if m is Installazione else (m as Nave).lunga() * 0.3
			if d < SPARA_A_TERRA and r.dot(muso) > 0.0 and (r - muso * r.dot(muso)).length() < maxf(largo, d * STRETTO * 0.5):
				si = true
				break
	if not si and senza_tasto:
		si = _il_resto(b, io, io.avanti())
	if si:
		_spara_fino = b.passo_n + RAFFICA
	return b.passo_n < _spara_fino


## dove il tasto FIRE non c'è niente deve restare fuori: gli aerei nemici sulle ruote, e una nave mirata a prua o a poppa
static func _il_resto(b: Partita, io: Aereo, muso: Vector3) -> bool:
	for a: Aereo in b.aerei:
		if a.vivo and a.a_terra and a.squadra != io.squadra:
			var r: Vector3 = a.pos - io.pos
			var d: float = r.length()
			if d < SPARA_A_TERRA and r.dot(muso) > 0.0 and (r - muso * r.dot(muso)).length() < maxf(ALA, d * STRETTO * 0.5):
				return true
	for n: Nave in b.navi:
		if n.vivo and n.squadra != io.squadra and n.nel_mirino(io.pos, io.pos + muso * SPARA_A_TERRA):
			return true
	return false
