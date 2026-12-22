class_name Situazione
extends RefCounted
## Quello che un pilota percepisce, calcolato una volta per decisione. Si può condividere fra tutti i piloti: viene riscritta
## a ogni percepisci(); la memoria dei contatti sta nel pilota. Chi la usa imposta `aerei` e `mondo` una volta.
## Angoli in radianti. Si vede solo ciò che il pilota ha notato (campo visivo, sole, basso, coda, tempo di reazione).

const DIMENTICA: float = 6.0      ## s senza rivederlo e il contatto si perde
const MINACCIA_DIST: float = 650.0

var aerei: Array[Aereo] = []
var mondo: MondoSim = null

var bersaglio: Aereo = null       ## il nemico scelto da attaccare
var distanza: float = 0.0
var ata: float = 0.0              ## angolo fra il mio muso e il bersaglio
var aspetto: float = 0.0          ## angolo dalla sua coda: 0 = gli sto dietro, PIG = di fronte
var chiusura: float = 0.0         ## m/s, positiva = ci si avvicina
var d_energia: float = 0.0        ## m di energia specifica: mia meno sua
var sole_alle_spalle: bool = false

var minaccia: Aereo = null        ## chi mi sta in coda col muso su di me
var minaccia_dist: float = 0.0
var minaccia_chiusura: float = 0.0
var aiuto: Aereo = null           ## chi sta in coda al mio compagno
var compagno: Aereo = null
var capo: Aereo = null
var amico_vicino: Aereo = null

var nemici_noti: int = 0
var amici_vicini: int = 0
var quota_libera: float = 0.0     ## m sul suolo
var salute: float = 1.0           ## 0..1
var munizioni: float = 1.0


static func salute_di(m: Menomazioni) -> float:
	var s: float = minf(minf(m.spinta, m.rollio), minf(m.beccheggio, m.pilota))
	s = minf(s, minf(m.portanza_sx, m.portanza_dx))
	return clampf(minf(s, 2.0 - m.resistenza), 0.0, 1.0)


static func angolo(a: Vector3, b: Vector3) -> float:
	return Numeri.arcotan2(a.cross(b).length(), a.dot(b))


func percepisci(a: Aereo, p: PilotaIA) -> void:
	var prof: ProfiliIA = p.profilo
	var t: float = p.tempo
	bersaglio = null
	minaccia = null
	aiuto = null
	compagno = null
	capo = null
	amico_vicino = null
	nemici_noti = 0
	amici_vicini = 0
	quota_libera = a.pos.y - mondo.quota_suolo(a.pos.x, a.pos.z)
	salute = salute_di(a.menomazioni)
	munizioni = p.munizioni
	var avanti: Vector3 = a.avanti()
	for o: Aereo in aerei:
		if o.vivo and o.squadra == a.squadra and o != a:
			if o.id == p.compagno:
				compagno = o
			if o.id == p.capo:
				capo = o
	var meglio: float = INF
	var peggio: float = INF
	var vicino: float = 1500.0 * 1500.0
	var aiuto_d: float = 700.0 * 700.0
	for o: Aereo in aerei:
		if o == a or not o.vivo:
			continue
		var d: Vector3 = o.pos - a.pos
		var d2: float = d.length_squared()
		if o.squadra == a.squadra:
			if d2 < 1500.0 * 1500.0:
				amici_vicini += 1
				if d2 < vicino:
					vicino = d2
					amico_vicino = o
			continue
		var dist: float = sqrt(d2) + 0.001
		var u: Vector3 = d / dist
		if not p.nota_contatto(o.id, u, dist, avanti, mondo.sole, t):
			continue
		nemici_noti += 1
		# minaccia: dietro o di fianco a me, vicino, col muso su di me
		var suo_muso: float = -o.avanti().dot(u)
		if dist < MINACCIA_DIST and avanti.dot(u) < 0.25 and suo_muso > 0.85:
			var punti: float = dist * (2.0 - suo_muso)
			if punti < peggio:
				peggio = punti
				minaccia = o
				minaccia_dist = dist
				minaccia_chiusura = -(o.vel - a.vel).dot(u)
		if compagno != null:
			var e: Vector3 = compagno.pos - o.pos
			var e2: float = e.length_squared()
			if e2 < aiuto_d and o.avanti().dot(e) > 0.85 * sqrt(e2) and compagno.avanti().dot(e) > 0.0:
				aiuto_d = e2
				aiuto = o
		if o.riservato and a.agente:
			continue      # è della missione: l'agente si difende da lui ma non va a cercarlo
		if o.id == p.vietato:
			continue      # troppi gli stanno già addosso (regola della missione): si difende da lui ma non lo sceglie
		var voto: float = dist * (1.6 - 0.6 * avanti.dot(u))
		# chi scappa più veloce di me non si insegue all'infinito: ce n'è sempre un altro che non sta guardando
		var si_avvicina: float = -(o.vel - a.vel).dot(u)
		if dist > 700.0 and suo_muso < 0.0 and si_avvicina < 4.0:
			voto *= 1.7
		elif suo_muso < 0.3 and o.pilota != null and o.intento.bersaglio != a.id and dist < 1500.0:
			voto *= 0.8
		if o.id == p.bersaglio_assegnato:
			voto *= 0.15
		elif o.id == p.bersaglio_corrente:
			voto *= 0.65
		if voto < meglio:
			meglio = voto
			bersaglio = o
	if bersaglio == null:
		return
	var db: Vector3 = bersaglio.pos - a.pos
	distanza = db.length() + 0.001
	var ub: Vector3 = db / distanza
	ata = angolo(avanti, ub)
	aspetto = angolo(bersaglio.avanti(), ub)
	chiusura = -(bersaglio.vel - a.vel).dot(ub)
	d_energia = a.energia() - bersaglio.energia()
	sole_alle_spalle = mondo.sole.dot(-ub) > 0.9
