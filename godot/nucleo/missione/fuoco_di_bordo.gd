class_name FuocoDiBordo
extends RefCounted
## Davide, 23/12: «quando mi avvicino alle navi avversarie deve esserci tanta contraerea che mi spara», con colpi dritti e da molto
## lontano. Oltre ai pezzi della missione (Batteria: sono loro che decidono la partita), le navi nemiche con un pezzo acceso e le
## mitragliere di terra sparano addosso a chi gioca, più fitto quanto più è vicino. Sono colpi che si vedono e si sentono: partono dalle
## armi vere, qualcuno lo prende (scintille, lamiera, scossa) e attorno scoppiano i pezzi grossi, ma non fanno danno e non toccano
## nient'altro. Così la missione resta com'era e il telefono non simula centinaia di proiettili. Il caso è suo.

const LEGGERE_M: float = 3600.0        ## m: da qui aprono mitragliere e cannoncini
const PESANTI_M: float = 5500.0        ## m: da qui i pezzi grossi delle navi
const VICINO_M: float = 700.0          ## m: più vicino di così il fuoco è al massimo
const NAVI_INSIEME: int = 3            ## sparano le più vicine
const TERRA_INSIEME: int = 6
const AL_SECONDO: float = 90.0         ## colpi in più al secondo al massimo [scelta di gioco]
const RAFFICA_COLPI: int = 6
const CADENZA: float = 0.09            ## s fra due colpi della raffica
const PAUSA_VICINO: float = 0.55       ## s fra due raffiche di una postazione, da vicino
const PAUSA_LONTANO: float = 3.0       ## s, al limite della portata
const SCOPPI_VICINO: float = 1.0       ## s fra due scoppi dei pezzi grossi di una nave, da vicino
const SCOPPI_LONTANO: float = 2.6
const ADDOSSO: float = 0.12            ## quota di scoppi proprio accanto: lo schermo trema forte
const A_SEGNO: float = 0.02            ## quota di colpi che lo prendono, da vicino
const GUARDA: int = 15                 ## passi fra due scelte di chi spara
const POSTI: Dictionary[StringName, int] = {&"portaerei": 8, &"corazzata": 8, &"incrociatore": 6, &"cacciatorpediniere": 4, &"trasporto": 3,
	&"petroliera": 2}
const GROSSI: Array[StringName] = [&"portaerei", &"corazzata", &"incrociatore", &"cacciatorpediniere"]
const ARMA: Dictionary[int, StringName] = {Mezzo.GIAPPONE: &"tipo99_2", Mezzo.USA: &"m2_50"}

var spento: bool = false                                          ## missioni con «fuoco_di_bordo»: false
var sparati: int = 0
var scoppiati: int = 0
var presi: int = 0
var caso: Caso = Caso.new()
var spara: PackedInt32Array = PackedInt32Array()                ## indici in Battaglia.navi di chi spara adesso
var a_terra: PackedInt32Array = PackedInt32Array()              ## indici in Battaglia.batterie delle mitragliere di terra a tiro
var batteria: Dictionary[int, int] = {}                         ## nave → id del suo primo pezzo acceso: è lui «chi ha sparato»
var attesa: Dictionary[int, PackedFloat32Array] = {}            ## chi (nave o batteria) → per postazione, s al prossimo colpo
var restano: Dictionary[int, PackedInt32Array] = {}             ## chi → per postazione, colpi ancora nella raffica
var grossi: Dictionary[int, float] = {}                         ## nave → s al prossimo scoppio
var credito: float = 0.0
## in viaggio: quando arriva e dove scoppia (pezzi grossi); quando arriva, chi l'ha sparato e in che direzione (colpi a segno)
var _quando: PackedFloat64Array = PackedFloat64Array()
var _dove: PackedVector3Array = PackedVector3Array()
var _colpo_quando: PackedFloat64Array = PackedFloat64Array()
var _colpo_da: PackedInt32Array = PackedInt32Array()
var _colpo_verso: PackedVector3Array = PackedVector3Array()


func prepara(seme: int) -> void:
	caso = Caso.new(seme * 7919 + 17)


func passo(dt: float, b: Battaglia) -> void:
	if spento or b.giocatore == null:
		return
	var t: float = b.secondi()
	var io: Aereo = b.giocatore
	_arrivi(b, io, t)
	if not io.vivo:
		return
	if posmod(b.passo_n, GUARDA) == 0:
		_scegli(b, io)
	credito = minf(credito + AL_SECONDO * dt, 4.0)
	for k: int in spara:
		if k < b.navi.size():
			_nave(dt, b, b.navi[k], io, t)
	for k: int in a_terra:
		if k < b.batterie.size() and b.batterie[k].accesa and b.batterie[k].vivo:
			_terra(dt, b, b.batterie[k], io, t)


## ciò che era in viaggio arriva
func _arrivi(b: Battaglia, io: Aereo, t: float) -> void:
	var i: int = 0
	while i < _quando.size():
		if t >= _quando[i]:
			b.evento(Evento.Tipo.SCOPPIO_FLAK, _dove[i]).forza = Batteria.RAGGIO_SCOPPIO
			_quando.remove_at(i)
			_dove.remove_at(i)
		else:
			i += 1
	i = 0
	while i < _colpo_quando.size():
		if t >= _colpo_quando[i]:
			if io.vivo:
				var lato: Vector3 = Vector3(caso.tra(-4.0, 4.0), caso.tra(-0.4, 0.4), caso.tra(-2.0, 2.0))
				var e: Evento = b.evento(Evento.Tipo.COLPO_AEREO, io.pos + io.assetto * lato, io.id, _colpo_da[i])
				e.nome = &"fusoliera"
				e.verso = _colpo_verso[i]
				e.vel = io.vel
				e.forza = 0.15
				presi += 1
			_colpo_quando.remove_at(i)
			_colpo_da.remove_at(i)
			_colpo_verso.remove_at(i)
		else:
			i += 1


## chi è a tiro, i più vicini prima: navi nemiche a galla con un pezzo acceso, e mitragliere di terra
func _scegli(b: Battaglia, io: Aereo) -> void:
	batteria.clear()
	var terra: Array[Vector2] = []           # (distanza, indice)
	for k: int in b.batterie.size():
		var x: Batteria = b.batterie[k]
		if not x.accesa or not x.vivo:
			continue
		if x.a_bordo != null:
			if not batteria.has(x.a_bordo.id):
				batteria[x.a_bordo.id] = x.id
		elif x.squadra != io.squadra and Batteria.MITRAGLIERE.has(x.arma) and x.pos.distance_to(io.pos) < LEGGERE_M:
			terra.append(Vector2(x.pos.distance_to(io.pos), float(k)))
	var vicine: Array[Vector2] = []
	for k: int in b.navi.size():
		var n: Nave = b.navi[k]
		if n.squadra == io.squadra or not n.vivo or n.affonda or not batteria.has(n.id):
			continue
		var d: float = n.pos.distance_to(io.pos)
		if d < PESANTI_M:
			vicine.append(Vector2(d, float(k)))
	terra.sort()
	vicine.sort()
	a_terra.clear()
	for j: int in mini(terra.size(), TERRA_INSIEME):
		a_terra.append(int(terra[j].y))
	spara.clear()
	for j: int in mini(vicine.size(), NAVI_INSIEME):
		spara.append(int(vicine[j].y))


## 0 da vicino, 1 al limite della portata delle mitragliere
static func _lontano(d: float) -> float:
	return clampf((d - VICINO_M) / (LEGGERE_M - VICINO_M), 0.0, 1.0)


func _nave(dt: float, b: Battaglia, n: Nave, io: Aereo, t: float) -> void:
	if not batteria.has(n.id) or n.affonda:
		return
	var d: float = n.pos.distance_to(io.pos)
	if n.classe in GROSSI:
		var manca: float = grossi.get(n.id, 0.3) - dt
		if manca <= 0.0:
			var quanto: float = clampf((d - VICINO_M) / (PESANTI_M - VICINO_M), 0.0, 1.0)
			manca = lerpf(SCOPPI_VICINO, SCOPPI_LONTANO, quanto) * caso.tra(0.75, 1.3)
			_grosso(b, n, io, t)
		grossi[n.id] = manca
	if d <= LEGGERE_M:
		_postazioni(dt, b, n.id, batteria[n.id], n.squadra, POSTI.get(n.classe, 2), n, Vector3.ZERO, io, d, t)


func _terra(dt: float, b: Battaglia, x: Batteria, io: Aereo, t: float) -> void:
	var d: float = x.pos.distance_to(io.pos)
	if d <= LEGGERE_M and io.pos.y > x.pos.y:
		_postazioni(dt, b, x.id, x.id, x.squadra, 1, null, x.pos + Vector3(0.0, 1.6, 0.0), io, d, t)


## le raffiche delle postazioni di `chi`: `n` è la nave (null per un pezzo a terra, che sta in `qui`)
func _postazioni(dt: float, b: Battaglia, chi: int, da: int, squadra: int, posti: int, n: Nave, qui: Vector3, io: Aereo, d: float,
		t: float) -> void:
	if not attesa.has(chi):
		var a0: PackedFloat32Array = PackedFloat32Array()
		var r0: PackedInt32Array = PackedInt32Array()
		r0.resize(posti)
		for p: int in posti:
			a0.append(caso.tra(0.0, 0.8))
		attesa[chi] = a0
		restano[chi] = r0
	var a: PackedFloat32Array = attesa[chi]
	var r: PackedInt32Array = restano[chi]
	var lontano: float = _lontano(d)
	# da lontano sparano solo alcune postazioni
	var attivi: int = maxi(1, int(ceil(float(posti) * lerpf(1.0, 0.35, lontano))))
	for p: int in attivi:
		a[p] -= dt
		if a[p] > 0.0:
			continue
		if r[p] <= 0:
			r[p] = RAFFICA_COLPI
		if credito >= 1.0:
			credito -= 1.0
			_colpo(b, postazione(n, p, posti) if n != null else qui, da, squadra, io, lontano, t)
		r[p] -= 1
		a[p] = CADENZA if r[p] > 0 else lerpf(PAUSA_VICINO, PAUSA_LONTANO, lontano) * caso.tra(0.7, 1.3)
	attesa[chi] = a
	restano[chi] = r


## la postazione `p` di `posti`: lungo i bordi del ponte, a dritta e a sinistra
static func postazione(n: Nave, p: int, posti: int) -> Vector3:
	var lungo: float = lerpf(-0.38, 0.38, (float(p) + 0.5) / float(posti)) * n.lunga()
	var lato: float = n.larga() * (0.45 if p % 2 == 0 else -0.45)
	return n.pos + n.assetto * Vector3(lato, n.ponte() + 1.5, lungo)


## verso dove tirare un colpo dritto perché incontri chi vola a velocità costante
static func mira_tesa(bocca: Vector3, dove: Vector3, va: Vector3, velocita: float) -> Vector3:
	var punto: Vector3 = dove
	for giro: int in 3:
		punto = dove + va * ((punto - bocca).length() / velocita)
	return (punto - bocca).normalized()


func _colpo(b: Battaglia, bocca: Vector3, da: int, squadra: int, io: Aereo, lontano: float, t: float) -> void:
	var w: Armi.Arma = b.armi.arma(ARMA.get(squadra, &"tipo99_2"))
	var dritto: Vector3 = mira_tesa(bocca, io.pos, io.vel, w.velocita)
	var v: Vector3 = Armi.disperdi(dritto, 0.035, caso)
	sparati += 1
	var e: Evento = b.evento(Evento.Tipo.SPARO, bocca, da)
	e.nome = w.chiave
	e.verso = v
	e.forza = 1.0
	if caso.numero() < A_SEGNO * (1.0 - lontano):
		_colpo_quando.append(t + (io.pos - bocca).length() / w.velocita)
		_colpo_da.append(da)
		_colpo_verso.append(dritto)


## un colpo dei pezzi grossi: scoppia attorno a dove chi gioca sarà
func _grosso(b: Battaglia, n: Nave, io: Aereo, t: float) -> void:
	var bocca: Vector3 = postazione(n, int(caso.tra(0.0, 1.99)), 3)
	var volo: float = (io.pos - bocca).length() / Batteria.VEL_GRANATA
	var punto: Vector3 = io.pos + io.vel * volo
	var lontano: float = caso.tra(12.0, 30.0) if caso.numero() < ADDOSSO else caso.tra(40.0, 140.0)
	var via: Vector3 = Vector3(caso.tra(-1.0, 1.0), caso.tra(-0.6, 0.6), caso.tra(-1.0, 1.0))
	via = via.normalized() if via.length_squared() > 0.01 else Vector3.UP
	scoppiati += 1
	_quando.append(t + volo)
	_dove.append(punto + via * lontano)
	var e: Evento = b.evento(Evento.Tipo.SPARO, bocca, batteria[n.id])
	e.nome = &"cannone_navale_127"
	e.verso = (punto - bocca).normalized()
	e.forza = 0.0
