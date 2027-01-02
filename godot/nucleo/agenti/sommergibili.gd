class_name Sommergibili
extends RefCounted
## I sommergibili della Battaglia aperta. Navigano emersi; con un aereo nemico addosso o una nave grande in vista scendono a quota
## periscopio, si portano a tiro, lanciano tre siluri, vanno a fondo e scappano; poi riemergono. I cacciatorpediniere nemici li
## cercano (Flotta) e da sopra lasciano le cariche di profondità. Stanno in `Battaglia.navi` (classe «sommergibile»): posa,
## danni, affondamento, vista ed effetti sono quelli delle navi. I numeri qui sono scelte di gioco.

const OGNI: int = 20                    ## passi fra un pensiero e l'altro
const VEDE_M: float = 7000.0            ## fin qui cerca navi nemiche
const LANCIA_M: float = 1800.0
const AEREO_M: float = 2000.0           ## un aereo nemico più vicino di così: immersione
const AEREO_QUOTA_M: float = 1500.0     ## e più basso di così
const CACCIA_M: float = 3000.0          ## un cacciatorpediniere nemico entro questa distanza va a cercarlo
const SENTITO_M: float = 900.0          ## un periscopio più vicino di così a un cacciatorpediniere lo vedono
const SOPRA_M: float = 320.0            ## da qui il cacciatorpediniere lascia le cariche
const RICARICA_S: float = 150.0
const FUGA_S: float = 90.0
const CARICHE_OGNI_S: float = 18.0
const CARICA_SCENDE_S: float = 5.0
const CARICA_RAGGIO_M: float = 70.0
const CARICA_DANNO: float = 0.3         ## in bombe: ne regge sei
const BOMBA_VICINO_M: float = 28.0      ## una bomba in acqua così vicina a uno a quota periscopio lo prende
const CROCIERA_NODI: float = 18.0
const BORDO_M: float = 1500.0           ## m dal bordo dell'area di gioco: oltre non va
const LARGO_M: float = 850.0            ## con una nave più vicina di così va sotto e non riemerge: immergendosi non arriva a 700 m da emerso
const AVVICINA_NODI: float = 11.0
const FUGA_NODI: float = 7.0
const VENTAGLIO: Array[float] = [-0.05, 0.0, 0.05]
const SCARTI: Array[float] = [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8, 2.8]
const PREGIO: Dictionary[StringName, float] = {&"portaerei": 3000.0, &"corazzata": 1500.0, &"incrociatore": 800.0}   ## quanti metri «vale» in più


class Battello:
	extends RefCounted
	var nave: StringName = &""
	var voce: StringName = &""
	var stato: StringName = &"crociera"   ## crociera, immerge, avvicina, fuga, emerge
	var dal: float = 0.0
	var siluri_a: float = 0.0
	var meta: Vector3 = Vector3.INF
	var cacciatore: StringName = &""      ## il cacciatorpediniere nemico che lo sta cercando
	var cariche_a: float = 0.0
	var sentito_a: float = 0.0
	var morto_a: float = -1.0
	var nato: bool = false


class Carica:
	extends RefCounted
	var quando: float = 0.0
	var pos: Vector3 = Vector3.ZERO
	var da: int = -1                      ## il cacciatorpediniere
	var chi: int = -1                     ## il sommergibile che cercava


var voci: Dictionary[StringName, Dictionary] = {}
var battelli: Array[Battello] = []
var cariche: Array[Carica] = []
var acque: RotteMare = null
var caso: Caso = Caso.new(1)


func aggiungi(b: Battaglia, voce: Dictionary) -> void:
	if acque == null:
		acque = RotteMare.di(b.mondo, b._centro, b._raggio)
		caso = Caso.new((b.seme * 197 + 23) & Numeri.M32)
	var id: StringName = StringName(voce["id"])
	voci[id] = voce
	var p: Battello = Battello.new()
	p.nave = StringName((voce["navi"] as Array)[0])
	p.voce = id
	p.siluri_a = 30.0 + caso.tra(0.0, 40.0)
	battelli.append(p)


func stato(nave: StringName) -> StringName:
	for p: Battello in battelli:
		if p.nave == nave:
			return p.stato
	return &""


static func periscopio(n: Nave) -> float:
	return Nave.PERISCOPIO_M.get(n.tipo, 15.0)


func passo(b: Battaglia) -> void:
	var t: float = b.secondi()
	var i: int = cariche.size() - 1
	while i >= 0:
		if t >= cariche[i].quando:
			_scoppia(b, cariche[i])
			cariche.remove_at(i)
		i -= 1
	for k: int in battelli.size():
		if (b.passo_n + k * 5) % OGNI == 0:
			_pensa(b, battelli[k], t)


func _pensa(b: Battaglia, p: Battello, t: float) -> void:
	var n: Nave = b.per_nave.get(p.nave)
	if n == null:
		return
	if not n.vivo:
		_rinasce(b, p, t)
		return
	if n.affonda:
		return
	var v: Dictionary = voci[p.voce]
	if not p.nato:
		p.nato = true
		if v.get("immerso", false):
			n.quota_m = periscopio(n)
			n.quota_voluta = n.quota_m
			p.stato = &"avvicina"
	n.visto_come = &"niente" if n.quota_m > periscopio(n) + 3.0 else &""     # a fondo non lo segna nessuno
	var aereo: float = _aereo_vicino(b, n)
	var preda: Nave = _preda(b, n)
	var caccia: float = _nemica_da_caccia(b, n)
	match p.stato:
		&"crociera":
			n.quota_voluta = 0.0
			if aereo < AEREO_M:
				_cambia(p, &"immerge", t)
			elif preda != null:
				_cambia(p, &"avvicina", t)
		&"immerge":
			n.quota_voluta = periscopio(n)
			if t - p.dal > 35.0 and aereo > AEREO_M * 1.3:
				_cambia(p, &"avvicina", t)
		&"avvicina":
			n.quota_voluta = periscopio(n)
			if caccia < 450.0:
				_cambia(p, &"fuga", t)
			elif preda == null and aereo > AEREO_M and t - p.dal > 25.0:
				_cambia(p, &"emerge", t)
			elif preda != null and t >= p.siluri_a and n.quota_m > periscopio(n) - 2.0 and Compiti.piano(preda.pos, n.pos) < LANCIA_M and _lancia(b, n, preda):
				p.siluri_a = t + RICARICA_S * caso.tra(0.8, 1.2)
				_cambia(p, &"fuga", t)
				_segnala(b, p, n, t)                 # il lancio si sente
		&"fuga":
			n.quota_voluta = Nave.PROFONDO_M
			if t - p.dal > FUGA_S and caccia > 1500.0:
				_cambia(p, &"emerge", t)
		&"emerge":
			n.quota_voluta = 0.0 if _vicina(b, n) == null else periscopio(n)
			if aereo < AEREO_M:
				_cambia(p, &"immerge", t)
			elif n.quota_m < 0.5:
				_cambia(p, &"crociera", t)
	if n.immersa() and n.quota_m < periscopio(n) + 3.0 and caccia < SENTITO_M:
		_segnala(b, p, n, t)
	_rotta(b, p, n, v, preda)
	_cercato(b, p, n, t)


func _cambia(p: Battello, nuovo: StringName, t: float) -> void:
	if p.stato != nuovo:
		p.stato = nuovo
		p.dal = t
		p.meta = Vector3.INF


static func _a_galla(x: Nave) -> bool:
	return x != null and x.vivo and not x.affonda


func _preda(b: Battaglia, n: Nave) -> Nave:
	var r: Nave = null
	var meglio: float = INF
	for x: Nave in b.navi:
		if x.squadra == n.squadra or not _a_galla(x) or x.classe == &"sommergibile":
			continue
		var d: float = Compiti.piano(x.pos, n.pos)
		if d < VEDE_M and d - PREGIO.get(x.classe, 0.0) < meglio:
			meglio = d - PREGIO.get(x.classe, 0.0)
			r = x
	return r


func _aereo_vicino(b: Battaglia, n: Nave) -> float:
	var r: float = INF
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != n.squadra and a.pos.y < AEREO_QUOTA_M:
			r = minf(r, Compiti.piano(a.pos, n.pos))
	return r


## quanto è vicino il cacciatorpediniere nemico più vicino
func _nemica_da_caccia(b: Battaglia, n: Nave) -> float:
	var r: float = INF
	for x: Nave in b.navi:
		if x.squadra != n.squadra and x.classe == &"cacciatorpediniere" and _a_galla(x):
			r = minf(r, Compiti.piano(x.pos, n.pos))
	return r


func _rotta(b: Battaglia, p: Battello, n: Nave, v: Dictionary, preda: Nave) -> void:
	var nodi: float = CROCIERA_NODI
	var dove: Vector3 = Vector3.INF
	match p.stato:
		&"avvicina", &"immerge":
			nodi = AVVICINA_NODI
			if preda != null:
				var d: float = Compiti.piano(preda.pos, n.pos)
				dove = preda.pos + preda.vel * (d / 25.0)
				if d < LANCIA_M * 0.5:
					nodi = 5.0                       # a tiro: si aspetta piano
		&"fuga":
			nodi = FUGA_NODI
			if p.meta == Vector3.INF:
				var via: Vector3 = n.pos - (preda.pos if preda != null else b._centro)
				p.meta = n.pos + Vector3(via.x, 0.0, via.z).normalized() * 3000.0
			dove = p.meta
	var addosso: Nave = null if n.immersa() else _vicina(b, n)
	if addosso != null:                          # da emerso si tiene largo dalle altre navi
		nodi = CROCIERA_NODI
		dove = n.pos + (n.pos - addosso.pos).normalized() * 1000.0
	if dove == Vector3.INF:
		var centro: Array = v.get("punto", [n.pos.x, n.pos.z])
		if p.meta == Vector3.INF or Compiti.piano(n.pos, p.meta) < 300.0:
			p.meta = _dentro(b, Vector3(float(centro[0]) + caso.tra(-1800.0, 1800.0), 0.0, float(centro[1]) + caso.tra(-1800.0, 1800.0)))
		dove = p.meta
	dove = _dentro(b, dove)
	var rotta: float = Numeri.arcotan2(dove.x - n.pos.x, -(dove.z - n.pos.z))
	for s: float in SCARTI:
		var r: float = rotta + s
		if acque.libera(n.pos, n.pos + Navigazione._prua(r) * 600.0) and Navigazione._profondo(b, n, r):
			n.rotta_ordinata = Navigazione._giro(r)
			n.nodi_ordinati = nodi if s == 0.0 else maxf(nodi, Flotta.GIRO_NODI)      # piano una nave quasi non gira e scivola sulle secche
			return
	n.nodi_ordinati = 0.0                          # acqua bassa da ogni parte: si ferma


## il punto, o il più vicino che sta dentro l'area di gioco
func _dentro(b: Battaglia, p: Vector3) -> Vector3:
	var via: Vector3 = Vector3(p.x - b._centro.x, 0.0, p.z - b._centro.z)
	var limite: float = b._raggio - BORDO_M
	return p if via.length() <= limite else Vector3(b._centro.x, 0.0, b._centro.z) + via.normalized() * limite


## la nave a galla più vicina entro LARGO_M, o niente
func _vicina(b: Battaglia, n: Nave) -> Nave:
	var r: Nave = null
	var meglio: float = LARGO_M
	for x: Nave in b.navi:
		if x != n and _a_galla(x) and not x.immersa() and Compiti.piano(x.pos, n.pos) < meglio:
			meglio = Compiti.piano(x.pos, n.pos)
			r = x
	return r


## tre siluri a ventaglio dove la preda sarà. Falso se è troppo lontana o in mezzo c'è una dei nostri
func _lancia(b: Battaglia, n: Nave, c: Nave) -> bool:
	var tipo: StringName = Flotta.SILURO[1 if n.squadra == Mezzo.USA else 0]     # gli stessi delle navi [scelta di gioco]
	var v: float = Ordigno.SILURI[tipo][0]
	var dove: Vector3 = c.pos
	for i: int in 3:
		dove = c.pos + c.vel * (Compiti.piano(dove, n.pos) / v)
	var lontano: float = Compiti.piano(dove, n.pos)
	if lontano > float(Ordigno.SILURI[tipo][1]) * 0.97 or not acque.libera(n.pos, dove):
		return false
	var dir: Vector3 = Vector3(dove.x - n.pos.x, 0.0, dove.z - n.pos.z).normalized()
	for x: Nave in b.navi:
		if x != n and x.squadra == n.squadra and _a_galla(x) and not x.immersa():
			var d: Vector3 = x.pos - n.pos
			var avanti: float = d.dot(dir)
			if avanti > 0.0 and avanti < lontano and absf(d.dot(dir.cross(Vector3.UP))) < 0.12 * avanti + x.lunga() * 0.6:
				return false
	for a: float in VENTAGLIO:
		b.siluro_di_bordo(n, c, tipo, dir * Numeri.coseno(a) + dir.cross(Vector3.UP) * Numeri.sen(a))
	return true


# ---- la caccia ----

## dove lo credono: il suono non dice il punto esatto
func _stima(n: Nave) -> Vector3:
	return Vector3(n.pos.x + caso.tra(-60.0, 60.0), 0.0, n.pos.z + caso.tra(-60.0, 60.0))


func _segnala(b: Battaglia, p: Battello, n: Nave, t: float) -> void:
	if p.cacciatore != &"":
		return
	var scelto: Nave = null
	for x: Nave in b.navi:
		if x.squadra != n.squadra and x.classe == &"cacciatorpediniere" and _a_galla(x) and Compiti.piano(x.pos, n.pos) < CACCIA_M \
				and (scelto == null or Compiti.piano(x.pos, n.pos) < Compiti.piano(scelto.pos, n.pos)):
			scelto = x
	if scelto != null and b.schiera.flotta.caccia(scelto.nome, _stima(n), t):
		p.cacciatore = scelto.nome
		p.cariche_a = t
		p.sentito_a = t


func _cercato(b: Battaglia, p: Battello, n: Nave, t: float) -> void:
	if p.cacciatore == &"":
		return
	var d: Nave = b.per_nave.get(p.cacciatore)
	if not _a_galla(d) or b.schiera.flotta.stato(p.cacciatore) != &"caccia" or not n.immersa():
		p.cacciatore = &""
		return
	if t - p.sentito_a > 6.0:
		p.sentito_a = t
		b.schiera.flotta.punta(p.cacciatore, _stima(n))
	if t < p.cariche_a or Compiti.piano(d.pos, n.pos) > SOPRA_M:
		return
	p.cariche_a = t + CARICHE_OGNI_S
	var centro: Vector3 = _stima(n)            # le lanciano tutto attorno a dove lo sentono
	for k: int in 5:
		var c: Carica = Carica.new()
		var giro: float = k * TAU / 5.0 + caso.tra(-0.3, 0.3)
		c.quando = t + CARICA_SCENDE_S + k * 0.5
		c.pos = centro + Vector3(Numeri.coseno(giro), 0.0, Numeri.sen(giro)) * (14.0 + k * 10.0)
		c.da = d.id
		c.chi = n.id
		cariche.append(c)


func _scoppia(b: Battaglia, c: Carica) -> void:
	var e: Evento = b.evento(Evento.Tipo.SCOPPIO_BOMBA, c.pos, c.chi, c.da)
	e.nome = &"profondita"
	e.forza = 1.0
	for p: Battello in battelli:
		var n: Nave = b.per_nave.get(p.nave)
		if _a_galla(n) and n.id == c.chi and n.immersa() and Compiti.piano(n.pos, c.pos) < CARICA_RAGGIO_M:
			_colpito(b, n, CARICA_DANNO, c.da)


## una bomba o un razzo finiti in mare vicino a uno che sta a quota periscopio
func bomba_in_acqua(b: Battaglia, o: Ordigno) -> void:
	for p: Battello in battelli:
		var n: Nave = b.per_nave.get(p.nave)
		if _a_galla(n) and n.squadra != o.squadra and n.immersa() and n.quota_m < periscopio(n) + 4.0 and Compiti.piano(n.pos, o.pos) < BOMBA_VICINO_M * o.potenza:
			_colpito(b, n, 1.0, o.padrone)


func _colpito(b: Battaglia, n: Nave, quante: float, chi: int) -> void:
	var giu: bool = n.colpita(quante, b.passo_n)
	b.evento(Evento.Tipo.NAVE_COLPITA, Vector3(n.pos.x, 0.0, n.pos.z), n.id, chi).forza = n.integrita
	if giu:
		b.evento(Evento.Tipo.NAVE_AFFONDA, n.pos, n.id, chi).nome = n.affonda_come


# ---- tornare ----

func _rinasce(b: Battaglia, p: Battello, t: float) -> void:
	if p.morto_a < 0.0:
		p.morto_a = t
		p.cacciatore = &""
		return
	var v: Dictionary = voci[p.voce]
	var ogni: float = v.get("rinasce_s", 0.0)
	if ogni <= 0.0 or t - p.morto_a < ogni:
		return
	var centro: Array = v.get("punto", [0.0, 0.0])
	var q: Vector3 = _dentro(b, Vector3(float(centro[0]) + caso.tra(-3000.0, 3000.0), 0.0, float(centro[1]) + caso.tra(-3000.0, 3000.0)))
	if not acque.acqua(q) or not Riserve.fuori_vista(b, q) or b.navi.any(func(x: Nave) -> bool: return x.vivo and Compiti.piano(x.pos, q) < 600.0):
		return
	Riserve.nave(b, p.nave, q, rad_to_deg(Numeri.arcotan2(float(centro[0]) - q.x, -(float(centro[1]) - q.z))))
	var n: Nave = b.per_nave[p.nave]
	n.quota_m = Nave.PROFONDO_M
	n.quota_voluta = periscopio(n)
	n.visto_come = &"niente"
	p.morto_a = -1.0
	p.siluri_a = t + 40.0
	p.nato = true
	_cambia(p, &"avvicina", t)
