class_name Proiettori
extends RefCounted
## I proiettori delle navi e delle batterie: di notte, AD ATTACCO INIZIATO, frugano il cielo, trovano chi attacca e lo tengono. Uno solo per
## gruppo (isola o squadra navale) e tenue: Davide, 24/12, «in una guerra vera le accendono solo ad attacco iniziato, pochissime, delicate».
## Non cambiano niente nella simulazione, che non sa se è buio: chi spara e quanto è preciso lo decide lei [scelta di gioco].
##   evento(e, viste)            ciò che dice a un gruppo che l'attacco è cominciato
##   fotogramma(viste, occhio)   poi `fasci`: dove, verso, forza (0..1), chi illumina (-1 = nessuno)

const A_TIRO: float = 6500.0            ## m: più vicino di così si accendono, oltre SPEGNE si spengono
const SPEGNE: float = 8000.0
const LUNGO: float = 6000.0             ## m di fascio che si vedono
const GIRO: float = 0.24                ## rad/s: due uomini che lo girano a mano
const PRESO: float = 0.022              ## rad: dentro il fascio
const CLASSI: Array[StringName] = [&"portaerei", &"corazzata", &"incrociatore", &"cacciatorpediniere"]
const ATTACCO_VICINO: float = 2500.0    ## m: uno scoppio, un siluro o un colpo a segno entro qui: quel gruppo è sotto attacco
const ADDOSSO: float = 1800.0           ## m: un nemico così vicino ha già cominciato
const CORSA: float = 2.5                ## s per correre alla lampada
const QUIETE: float = 25.0              ## s senza nemici entro SPEGNE: allarme finito, per riaccendere serve un altro attacco
const GRUPPO: float = 4000.0            ## m: navi e batterie così vicine stanno insieme e accendono una lampada sola
const CHIARO: float = 0.28              ## forza del fascio: a 0,95 abbagliava
const LARGO: float = 1.8                ## m di raggio del fascio alla lampada

class Fascio:
	var pos: Vector3
	var verso: Vector3 = Vector3.UP
	var forza: float = 0.0
	var preda: int = -1                  ## chi sta cercando
	var preso: bool = false
	var da: float = 0.0                  ## da quando lo cerca
	var seme: float = 0.0
	var visto: bool = false

var massimo: int = 4
var fasci: Dictionary[int, Fascio] = {}
var _allarme: Dictionary[int, Vector2] = {}   ## id di chi ha una lampada → (da quando è sotto attacco, ultimo nemico visto)
var _ora: float = -1.0


func svuota() -> void:
	fasci.clear()
	_allarme.clear()
	_ora = -1.0


## un ordigno sganciato o scoppiato, un colpo a segno, un incendio o un'esplosione: chi sta lì attorno sa di essere attaccato. L'avvicinarsi
## no: né l'allarme radar né la contraerea che apre il fuoco da lontano accendono le luci
func evento(e: Evento, viste: Dictionary[int, VistaMezzo]) -> void:
	match e.tipo:
		Evento.Tipo.SGANCIO, Evento.Tipo.SCOPPIO_BOMBA, Evento.Tipo.SILURO_A_SEGNO, Evento.Tipo.NAVE_COLPITA, Evento.Tipo.COLPO_NAVE, Evento.Tipo.COLPO_TERRA:
			pass
		Evento.Tipo.INCENDIO, Evento.Tipo.ESPLOSIONE:
			if e.forza <= 0.0 or (viste.has(e.chi) and viste[e.chi].mezzo is Aereo):   # un aereo che brucia non è un attacco a chi sta sotto
				return
		_:
			return
	for chi: int in viste:
		var m: Mezzo = viste[chi].mezzo
		if not _allarme.has(chi) and _ha_un_proiettore(m) and m.pos.distance_to(e.pos) < ATTACCO_VICINO:
			_allarme[chi] = Vector2(Mondo.tempo, Mondo.tempo)


func fotogramma(viste: Dictionary[int, VistaMezzo], occhio: Vector3) -> void:
	var dt: float = clampf(Mondo.tempo - _ora, 0.0, 0.1) if _ora >= 0.0 else 0.0
	_ora = Mondo.tempo
	var aerei: Array[Mezzo] = []
	var fonti: Array[int] = []
	for chi: int in viste:
		var m: Mezzo = viste[chi].mezzo
		if m is Aereo and m.vivo:
			aerei.append(m)
		elif _ha_un_proiettore(m):
			fonti.append(chi)
	for chi: int in fonti:
		_senti(chi, viste[chi].mezzo, aerei)
	var accesi: Array[int] = _capi(viste, fonti)
	accesi.sort_custom(func(a: int, b: int) -> bool: return viste[a].mezzo.pos.distance_squared_to(occhio) < viste[b].mezzo.pos.distance_squared_to(occhio))
	for f: Fascio in fasci.values():
		f.visto = false
	for i: int in mini(accesi.size(), massimo):
		_punta(accesi[i], viste[accesi[i]].mezzo, aerei, dt)
	for chi: int in fasci.keys():
		if not fasci[chi].visto:
			fasci[chi].forza -= dt * 1.5         # affondata, distrutta o troppo lontana da chi guarda
			fasci[chi].preso = false
			if fasci[chi].forza <= 0.0:
				fasci.erase(chi)


## l'allarme di chi ha una lampada: nasce se un nemico gli è addosso, dura finché ce n'è uno in zona
func _senti(chi: int, m: Mezzo, aerei: Array[Mezzo]) -> void:
	var vicino: float = INF
	for a: Mezzo in aerei:
		if a.squadra != m.squadra:
			vicino = minf(vicino, a.pos.distance_to(m.pos))
	if vicino < ADDOSSO and not _allarme.has(chi):
		_allarme[chi] = Vector2(Mondo.tempo, Mondo.tempo)
	if _allarme.has(chi):
		if vicino < SPEGNE:
			_allarme[chi] = Vector2(_allarme[chi].x, Mondo.tempo)
		elif Mondo.tempo - _allarme[chi].y > QUIETE:
			_allarme.erase(chi)


## chi accende: uno per gruppo, il mezzo più grosso (sempre lui, anche se chi guarda si sposta), e solo se qualcuno del gruppo è sotto attacco
func _capi(viste: Dictionary[int, VistaMezzo], fonti: Array[int]) -> Array[int]:
	var ordinate: Array[int] = fonti.duplicate()
	ordinate.sort_custom(func(a: int, b: int) -> bool:
		var pa: int = _peso(viste[a].mezzo)
		var pb: int = _peso(viste[b].mezzo)
		return a < b if pa == pb else pa < pb)
	var capi: Array[int] = []
	for chi: int in ordinate:
		var m: Mezzo = viste[chi].mezzo
		if not capi.any(func(c: int) -> bool: return _insieme(viste[c].mezzo, m)):
			capi.append(chi)
	var accesi: Array[int] = []
	for capo: int in capi:
		if fonti.any(func(x: int) -> bool: return _allarme.has(x) and Mondo.tempo - _allarme[x].x >= CORSA and _insieme(viste[capo].mezzo, viste[x].mezzo)):
			accesi.append(capo)
	return accesi


static func _insieme(a: Mezzo, b: Mezzo) -> bool:
	return a.squadra == b.squadra and a.pos.distance_to(b.pos) < GRUPPO


## prima le navi grandi, poi le batterie a terra, per ultimi i cacciatorpediniere
static func _peso(m: Mezzo) -> int:
	if not m is Nave:
		return 3
	var i: int = CLASSI.find((m as Nave).classe)
	return 4 if i == 3 else i


static func _ha_un_proiettore(m: Mezzo) -> bool:
	if not m.vivo:
		return false
	if m is Nave:
		return not (m as Nave).affonda and (m as Nave).classe in CLASSI
	return m is Batteria and (m as Batteria).a_bordo == null and not Batteria.MITRAGLIERE.has((m as Batteria).arma)


func _punta(chi: int, m: Mezzo, aerei: Array[Mezzo], dt: float) -> void:
	var base: Vector3 = m.pos + Vector3.UP * (((m as Nave).ponte() + 9.0) if m is Nave else 3.0)
	var f: Fascio = fasci.get(chi)
	var preda: Mezzo = null
	var fino_a: float = A_TIRO if f == null else SPEGNE
	var d_preda: float = INF
	for a: Mezzo in aerei:
		if a.squadra != m.squadra:
			var vero: float = a.pos.distance_to(base)
			var d: float = vero * (0.8 if f != null and f.preda == a.id else 1.0)    # chi ha in mano se lo tiene
			if vero < fino_a and d < d_preda and a.pos.y > base.y + 8.0:
				d_preda = d
				preda = a
	if f == null:
		if preda == null:
			return
		f = Fascio.new()
		f.seme = fposmod(chi * 0.6180340, 1.0)
		f.verso = Vector3(cos(f.seme * TAU), 1.1, sin(f.seme * TAU)).normalized()
		fasci[chi] = f
	f.visto = true
	f.pos = base
	f.preso = false
	f.forza = move_toward(f.forza, 1.0 if preda != null else 0.0, dt * 1.2)
	if preda == null:
		return
	if f.preda != preda.id:
		f.preda = preda.id
		f.da = Mondo.tempo
	var giusto: Vector3 = (preda.pos - base).normalized()
	# prima fruga largo, poi stringe; e chi gira la manovella non è mai perfetto
	var errore: float = 0.17 * exp(-(Mondo.tempo - f.da) / 4.5) + 0.010
	var t: float = Mondo.tempo + f.seme * 50.0
	var lato: Vector3 = giusto.cross(Vector3.UP)
	lato = lato.normalized() if lato.length_squared() > 1e-4 else Vector3.RIGHT
	giusto = (giusto + lato * errore * sin(t * 0.83) + lato.cross(giusto) * errore * sin(t * 1.27 + 1.0)).normalized()
	var manca: float = f.verso.angle_to(giusto)
	if manca > 1e-4:
		f.verso = f.verso.slerp(giusto, minf(1.0, GIRO * dt / manca)).normalized()
	f.verso.y = maxf(f.verso.y, 0.01)
	f.preso = f.verso.angle_to(preda.pos - base) < PRESO
