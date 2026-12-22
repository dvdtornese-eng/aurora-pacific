class_name BollaSfondo
extends RefCounted
## La parte della battaglia che segue chi gioca, dal primo secondo e in ogni modo di gioco: contraerea nera tutt'attorno, pattuglie
## che gli passano accanto, caccia abbattuti davanti al muso, scoppi e raffiche sotto di lui. Era quello che rendeva mosso il gioco
## di prima (Davide, 22/12). Qui c'è solo «che cosa succede e dove», in coordinate vere, deciso dal tempo e da dov'è chi gioca in
## quel momento; lo disegna `sfondo.gd`. Non entra nella simulazione: nessun colpo, nessun danno, niente sul radar.

const OGNI_NUVOLA_TELEFONO: float = 0.17    ## secondi fra due scoppi di contraerea
const OGNI_NUVOLA: float = 0.12
const OGNI_VICINA: float = 2.6              ## uno scoppia vicino: scuote e si sente
const OGNI_GRUPPO: float = 2.2              ## una pattuglia che passa accanto
const OGNI_TERRA: float = 0.75              ## una bomba o una granata sotto
const OGNI_RAFFICA: float = 0.4             ## traccianti che salgono dal basso
const BASSO: float = 90.0                   ## sotto questa altezza (decollo, appontaggio) attorno non passa e non scoppia niente di vicino
const MAI_DAVANTI: float = 0.16             ## rad: il mirino resta pulito
const DURA_VOLO: float = 9.0


class Volo:
	extends RefCounted
	var chiave: String
	var squadra: int
	var da := Vector3.ZERO
	var vel := Vector3.ZERO
	var piega := Vector3.ZERO     ## accelerazione: la virata con cui si sfila
	var nato: float = 0.0
	var cade_a: float = INF

	func posto(t: float) -> Vector3:
		var e: float = maxf(t - nato, -0.5)
		var curva: float = maxf(e - 2.5, 0.0)
		return da + vel * e + piega * (0.5 * curva * curva)


var seme: int = 0
var telefono: bool = false
var voli: Array[Volo] = []
var _turni: Dictionary[String, int] = {}


func _init(seme_: int = 0, telefono_: bool = false) -> void:
	seme = seme_
	telefono = telefono_


func svuota() -> void:
	voli.clear()
	_turni.clear()


func _caso(turno: int, n: int) -> float:
	return (hash([seme, turno, n]) % 100000) / 100000.0


func _tocca(chi: String, turno: int) -> bool:
	if _turni.get(chi, -0x7fffffff) == turno:
		return false
	_turni[chi] = turno
	return true


## un punto davanti a chi vola: fra `da` e `a` metri, fino a `apertura` radianti di lato, mai dritto sul muso
func _davanti(qui: Vector3, avanti: Vector3, turno: int, n: int, da: float, a: float, apertura: float) -> Vector3:
	var k: float = _caso(turno, n) * 2.0 - 1.0
	var ang: float = signf(k if k != 0.0 else 1.0) * lerpf(MAI_DAVANTI, apertura, absf(k))
	return qui + avanti.rotated(Vector3.UP, ang) * lerpf(da, a, _caso(turno, n + 1))


## chi vola a `vel` in `qui`, al tempo `t`: aggiorna le pattuglie e torna quello che scoppia o parte adesso.
## `quota` è la quota del terreno (0 il mare). Ogni voce ha "tipo": nuvola, terra o raffica
func passo(t: float, qui: Vector3, vel: Vector3, quota: Callable) -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	var corsa := Vector3(vel.x, 0.0, vel.z)
	var avanti: Vector3 = corsa.normalized() if corsa.length() > 1.0 else Vector3.FORWARD
	var lato := Vector3(-avanti.z, 0.0, avanti.x)
	var sotto: float = float(quota.call(qui.x, qui.z))
	var basso: bool = qui.y - sotto < BASSO

	for i: int in range(voli.size() - 1, -1, -1):
		var v: Volo = voli[i]
		# chi sta cadendo resta finché non arriva giù: un aereo in fiamme che sparisce a mezz'aria si vede
		var finito: bool = t - v.nato > DURA_VOLO and (v.cade_a == INF or t - v.cade_a > 12.0)
		if finito or t < v.nato - 1.0 or v.posto(t).distance_to(qui) > 2600.0:
			voli.remove_at(i)

	var turno: int = floori(t / (OGNI_NUVOLA_TELEFONO if telefono else OGNI_NUVOLA))
	if _tocca("nuvola", turno):
		var p: Vector3 = _davanti(qui, avanti, turno, 1, 230.0, 850.0, 1.05)
		p.y = qui.y + lerpf(-110.0, 160.0, _caso(turno, 3))
		if p.y > float(quota.call(p.x, p.z)) + 60.0:
			fuori.append({"tipo": "nuvola", "pos": p, "raggio": lerpf(9.0, 16.0, _caso(turno, 4)), "vicina": false})

	turno = floori(t / OGNI_VICINA)
	if _tocca("vicina", turno) and not basso:
		var k: float = _caso(turno, 11)
		var p: Vector3 = qui + avanti.rotated(Vector3.UP, (1.0 if k > 0.5 else -1.0) * lerpf(0.5, 1.3, _caso(turno, 12))) * lerpf(120.0, 200.0, _caso(turno, 13))
		p.y = qui.y + lerpf(-30.0, 60.0, _caso(turno, 14))
		if p.y > float(quota.call(p.x, p.z)) + 30.0:
			fuori.append({"tipo": "nuvola", "pos": p, "raggio": lerpf(10.0, 14.0, _caso(turno, 15)), "vicina": true})

	turno = floori(t / OGNI_GRUPPO)
	if _tocca("gruppo", turno) and not basso:
		_gruppo(t, turno, qui, corsa, avanti, lato, sotto)

	turno = floori(t / OGNI_TERRA)
	if _tocca("terra", turno):
		var p: Vector3 = _davanti(qui, avanti, turno, 21, 380.0, 1300.0, 0.95)
		var h: float = quota.call(p.x, p.z)
		p.y = maxf(h, 0.0)
		fuori.append({"tipo": "terra", "pos": p, "mare": h <= 0.05, "grande": lerpf(2.0, 3.2, _caso(turno, 23))})

	turno = floori(t / OGNI_RAFFICA)
	if _tocca("raffica", turno):
		var da: Vector3 = _davanti(qui, avanti, turno % 3 + turno / 12 * 3, 31, 380.0, 1000.0, 1.0)
		da.y = maxf(float(quota.call(da.x, da.z)), 0.0) + 4.0
		var meta: Vector3 = _davanti(qui, avanti, turno, 33, 250.0, 600.0, 0.9)
		meta.y = qui.y + lerpf(-40.0, 140.0, _caso(turno, 35))
		if meta.y > da.y + 100.0:
			fuori.append({"tipo": "raffica", "pos": da, "meta": meta})
	return fuori


## una pattuglia: di fronte, in caccia (con abbattimento) o di traverso, a turno
func _gruppo(t: float, turno: int, qui: Vector3, corsa: Vector3, avanti: Vector3, lato: Vector3, sotto: float) -> void:
	var mano: float = 1.0 if _caso(turno, 41) > 0.5 else -1.0
	var alto: float = maxf(qui.y, sotto + 140.0)
	match [1, 0, 2, 1][posmod(turno, 4)]:
		0:       # ti vengono incontro e ti sfilano accanto
			for i: int in 3 if telefono else 4:
				var v := _nuovo("f%d.%d" % [turno, i], CopioneSfondo.GIAPPONE, t)
				v.da = qui + avanti * (850.0 + 60.0 * i) + lato * mano * (55.0 + 30.0 * i)
				v.da.y = alto + 15.0 + 22.0 * i
				v.vel = -avanti * 105.0
				v.piega = lato * mano * 14.0
		1:       # un nostro addosso a uno dei loro, che va giù in fiamme davanti a te
			var preda := _nuovo("c%d.p" % turno, CopioneSfondo.GIAPPONE, t)
			var cacciatore := _nuovo("c%d.c" % turno, CopioneSfondo.USA, t)
			var passo_: float = maxf(corsa.length() * 0.85, 75.0)
			preda.da = qui + avanti * 165.0 + lato * mano * 90.0 + Vector3.UP * lerpf(-10.0, 30.0, _caso(turno, 43))
			preda.da.y = maxf(preda.da.y, sotto + 90.0)
			preda.vel = avanti * passo_ - lato * mano * 22.0
			preda.piega = lato * mano * 12.0
			preda.cade_a = t + lerpf(1.6, 2.8, _caso(turno, 44))
			cacciatore.da = preda.da - preda.vel.normalized() * 65.0 + Vector3.UP * 7.0
			cacciatore.vel = preda.vel
			cacciatore.piega = Vector3.UP * 30.0 - lato * mano * 16.0
		_:       # tagliano la rotta davanti
			var squadra: int = CopioneSfondo.GIAPPONE if _caso(turno, 45) > 0.35 else CopioneSfondo.USA
			for i: int in 2 if telefono else 3:
				var v := _nuovo("t%d.%d" % [turno, i], squadra, t)
				v.da = qui + avanti * (260.0 + 40.0 * i) - lato * mano * (230.0 + 60.0 * i)
				v.da.y = alto + lerpf(-35.0, 30.0, _caso(turno, 46)) + 12.0 * i
				v.vel = lato * mano * 105.0 + corsa * 0.55


func _nuovo(chiave: String, squadra: int, t: float) -> Volo:
	var v := Volo.new()
	v.chiave = "b" + chiave
	v.squadra = squadra
	v.nato = t
	voli.append(v)
	return v
