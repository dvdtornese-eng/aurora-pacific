class_name Presa
extends RefCounted
## La presa del mirino: chi tiene il nemico nel cerchio lo colpisce. Senza, chi guida col pollice spara trecento colpi e ne mette a segno
## due (22/12, misurato con prove/nucleo/pollice.gd): il muso trema di un grado e mezzo, l'anticipo va indovinato, e a 300 metri sono dieci metri.
## Non muove l'aereo: piega i colpi del giocatore, che dalle canne vanno verso dove il nemico sarà. Più il nemico è al centro del cerchio,
## più il fuoco è stretto. Vale per il volo arcade; nel «Realistico» si mira da soli, tranne chi gioca a dito.

const PORTATA: float = 1100.0          ## m: oltre non aggancia nessuno (Davide, 23/12: si spara e si colpisce da lontano)
const LARGO: float = 13.0              ## m: da vicino il cerchio non è mai più stretto dell'aereo che c'è dentro
## Davide, 23/12: «l'aiuto al tiro un po' meno forte» (si vedeva: i colpi piegavano). PIEGA da 0.17 a 0.15: con 120 duelli col
## pollice finto gli abbattuti con lo sparo automatico scendono da 198 a 186. A 0.135 la «Partita coi pollici» (sorpassi) saltava.
const PIEGA: float = 0.15              ## rad: più di così un colpo non esce storto dalle canne
const CENTRO: float = 0.45             ## fin qui (parte del cerchio) il fuoco è stretto
const SPARGE: float = 0.011            ## rad in più di dispersione al bordo del cerchio
const TIENE: float = 1.35              ## chi è già agganciato si perde solo un po' più in là: il cerchio non salta da uno all'altro
## rad: mezza apertura del cerchio con mouse, tastiera e controller, per difficoltà; a dito il cerchio è più largo
const CONO: Dictionary[String, float] = {"facile": 0.075, "medio": 0.055, "difficile": 0.022}
const A_DITO: float = 1.7

## sparo automatico
const SPARA_DA: float = 900.0          ## m
const SPARA_A_TERRA: float = 900.0     ## m: navi e bersagli a terra
const STRETTO: float = 0.045           ## rad: a terra il muso deve essere più preciso
const RAFFICA: int = 16                ## passi: una volta cominciata, la raffica dura almeno così

var acceso: bool = true
var chi: int = -1                      ## id dell'aereo nella presa, -1 = nessuno. Lo legge anche l'HUD: il cerchio si accende
var distanza: float = 0.0
var sparge: float = 0.0                ## dispersione in più, rad
var bersaglio: Aereo = null
var _spara_fino: int = -1


## guarda chi c'è nel cerchio. Un nemico vale sia se il muso è su di lui, sia se è sul punto d'anticipo, sia in mezzo ai due
func guarda(io: Aereo, aerei: Array[Aereo], cono: float, w: Armi.Arma) -> void:
	var prima: int = chi
	chi = -1
	bersaglio = null
	sparge = 0.0
	if not acceso or w == null or not io.vivo or io.a_terra or cono <= 0.0:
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
		if (tiro - muso).length() > PIEGA + cerchio:
			continue                    # passa di traverso: nessun colpo ci arriverebbe
		var quanto: float = _fuori(muso, r / d, tiro) / cerchio
		if quanto < voto:
			voto = quanto
			chi = a.id
			bersaglio = a
			distanza = d
			sparge = SPARGE * clampf((quanto - CENTRO) / (1.0 - CENTRO), 0.0, 1.0)


## quanto il muso è lontano dalla strada fra l'aereo e il suo punto d'anticipo, rad
static func _fuori(muso: Vector3, lui: Vector3, tiro: Vector3) -> float:
	var s: Vector3 = tiro - lui
	var l: float = s.length_squared()
	var u: float = clampf((muso - lui).dot(s) / l, 0.0, 1.0) if l > 1e-9 else 0.0
	return (muso - lui - s * u).length()


## la direzione di un colpo che esce da `bocca`: verso dove il nemico sarà, senza piegarsi più di PIEGA
func versore(io: Aereo, bocca: Vector3, w: Armi.Arma) -> Vector3:
	var v: Vector3 = Armi.versore_di_tiro(bocca, bersaglio.pos, bersaglio.vel, io.vel, w, true)
	var muso: Vector3 = io.avanti()
	var fuori: Vector3 = v - muso * v.dot(muso)
	var l: float = fuori.length()
	return v if l <= PIEGA else (muso + fuori * (PIEGA / l)).normalized()


## se lo sparo automatico deve sparare adesso: un nemico nella presa e a tiro, o il muso su una nave o un bersaglio a terra
func spara(b: Partita, a_terra: Array[Mezzo]) -> bool:
	var io: Aereo = b.giocatore
	if not io.vivo or io.a_terra:
		_spara_fino = -1
		return false
	var si: bool = chi >= 0 and distanza < SPARA_DA and sparge < SPARGE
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
	if si:
		_spara_fino = b.passo_n + RAFFICA
	return b.passo_n < _spara_fino
