extends "res://interfaccia/hud/pezzo.gd"
## Il mirino di caduta: dove finirebbe adesso l'ordigno appeso, con gli stessi conti della simulazione. Niente parole.
## - Bomba: un cerchietto sul punto in cui cadrebbe, e una riga sottile che scende dall'aereo fin lì (Davide, 23/12). Se il punto è
##   fuori vista sta sul bordo, dalla sua parte.
## - Bomba ritardata, bassi sull'acqua: un puntino a ogni rimbalzo, e il cerchietto sulla nave che prende o dove va a fondo.
## - Bombe col paracadutino: il cerchietto dove cade la prima, un puntino per ognuna delle altre della fila.
## - Siluro: la linea che correrebbe in acqua, e una porta larga quanto la nave dove la nave sarà quando il siluro arriva: la
##   linea va messa dentro la porta. Se la nave sa schivare si accende solo da vicino (CERTO), e solo per le navi
##   a cui la missione destina il siluro.
## Crema = cade qui e non prende niente; pieno e del colore dei nemici = mollando adesso va a segno; una croce = il siluro si
## romperebbe toccando l'acqua (troppo alto o troppo veloce) o arriverebbe prima di essere innescato.
## Si vede solo con qualcosa appeso e un nemico sul mare o a terra entro PORTATA.

const Segni := preload("res://interfaccia/hud/segni.gd")
const PORTATA: float = 6000.0
const QUOTA_MINIMA: float = 15.0       ## m: sotto non c'è una caduta da mostrare
const PEZZI: int = 6                   ## in quanti tratti si guarda l'ultimo pezzo di caduta, dall'alto della nave al mare
const PEZZI_RASO: int = 32             ## e in quanti un salto sull'acqua, che è lungo e basso
const RAGGIO: float = 9.0
const PORTA_MINIMA: float = 16.0       ## punti fra i due pali
const PALO: float = 18.0
const TRATTI_RIGA: int = 18           ## pezzi della riga che scende fino al punto
const CONO_SILURO: float = 1.0         ## rad: una nave veloce di traverso chiede fino a 45 gradi di anticipo
const PASSO_CURVA: float = 0.5         ## s fra due punti della virata prevista di una nave
const CODA: float = 25.0               ## s di virata guardati oltre il punto d'incontro: chi prende la poppa o la prua ci arriva prima o dopo
const CERTO: float = 850.0             ## m di corsa: da più lontano una nave che schiva fa in tempo a girare, e il segno pieno sarebbe una bugia
const SCURO: Color = Color(0.02, 0.04, 0.05)


## che cosa succederebbe mollando adesso
class Previsione extends RefCounted:
	var siluro: bool = false
	var punto: Vector3 = Vector3.ZERO      ## dove tocca (il siluro: dove entra in acqua)
	var da: Vector3 = Vector3.INF          ## la bomba liscia: da dove parte e con che velocità in su, per la riga che scende
	var vy: float = 0.0
	var preso: Mezzo = null                ## chi colpisce, null = nessuno
	var buono: bool = true                 ## il siluro regge l'urto con l'acqua e fa in tempo a innescarsi
	var fine: Vector3 = Vector3.ZERO       ## fin dove si disegna la corsa
	var incontro: Vector3 = Vector3.INF    ## dove sarà la nave quando il siluro ci arriva
	var mezza_nave: Vector3 = Vector3.ZERO ## dal suo centro alla prua, sul mare
	var tocchi: PackedVector3Array = []    ## bomba ritardata: dove rimbalza prima di arrivare; bombe frenate: dove cadono le altre


var segni: Segni = null                ## per sapere che cosa è coperto dagli strumenti
var ora: Previsione = null             ## null = niente da mostrare
var a_segno: bool = false
var trattieni: bool = false            ## la missione non ha ancora dato l'ordine: niente mirino (Obiettivi.trattieni)
var _p: Vector2 = Vector2.ZERO         ## punti
var _fine: Vector2 = Vector2.ZERO
var _porta: PackedVector2Array = []    ## i piedi dei due pali, vuota = non si vede
var _tocchi: PackedVector2Array = []   ## i rimbalzi che si vedono
var _strada: PackedVector2Array = []   ## i punti della riga che scende dall'aereo, a coppie
var _bordo: bool = false
var _angolo: float = 0.0


# ---------------------------------------------------------------- i conti

## `scelte`: gli id delle navi segnate dalla missione. Finché ce n'è una a galla il siluro mira solo a quelle; se no alla più vicina alla linea
static func prevedi(p: Partita, scelte: PackedInt32Array = []) -> Previsione:
	var io: Aereo = p.giocatore
	if io == null or not io.vivo or io.a_terra or io.carico_rimasto <= 0 or io.appeso == &"" or p.finita:
		return null
	if io.pos.y - p.mondo.quota_suolo(io.pos.x, io.pos.z) < QUOTA_MINIMA or not _ce_un_bersaglio(p, io):
		return null
	var da: Vector3 = io.pos - io.sopra() * 1.6     # come si stacca in Battaglia
	if Ordigno.RAZZI.has(io.appeso):
		return null                       # vanno dove guarda il muso: basta il mirino
	return _siluro(p, io, da, scelte) if Ordigno.SILURI.has(io.appeso) else _bomba(p, io, da)


static func _ce_un_bersaglio(p: Partita, io: Aereo) -> bool:
	for lista: Array in [p.navi, p.altri]:
		for m: Mezzo in lista:
			if (m is Nave or m is Installazione) and m.vivo and m.pare_nemico(io) and Vector2(m.pos.x - io.pos.x, m.pos.z - io.pos.z).length() < PORTATA:
				return true
	return false


static func _dove(da: Vector3, v: Vector3, t: float) -> Vector3:
	return da + v * t + Vector3(0.0, -0.5 * Numeri.G * t * t, 0.0)


static func _bomba(p: Partita, io: Aereo, da: Vector3) -> Previsione:
	var r: Previsione = Previsione.new()
	var v: Vector3 = p.velocita_di_sgancio()
	if io.frenate:
		return _fila(p, io, da, v, r)
	if io.ritardate:
		var archi: Array[Array] = Ordigno.archi(da, v)
		if archi.size() > 2 and p.mondo.quota_suolo((archi[1][1] as Vector3).x, (archi[1][1] as Vector3).z) <= 0.3:
			return _rimbalzi(p, io, archi, r)
	r.da = da
	r.vy = v.y
	# il terreno non è piano: qualche giro per trovare la quota del punto in cui si arriva
	var t: float = Ordigno.tempo_di_caduta(da.y, v.y)
	r.punto = _dove(da, v, t)
	for giro: int in 4:
		var suolo: float = p.mondo.quota_suolo(r.punto.x, r.punto.z)
		t = Ordigno.tempo_di_caduta(da.y - suolo, v.y)
		r.punto = _dove(da, v, t)
	for n: Nave in p.navi:
		if n.vivo and n.pare_nemico(io) and n.allagamento <= 0.8 and _prende(n, da, v) and not _spacciata(p, io, n):
			r.preso = n
			r.punto = _dove(da, v, Ordigno.tempo_di_caduta(da.y - n.pos.y - n.ponte(), v.y))
			return r
	for m: Mezzo in p.altri:
		if m is Installazione and m.vivo and m.pare_nemico(io) and Vector2(m.pos.x - r.punto.x, m.pos.z - r.punto.z).length() <= (m as Installazione).raggio:
			r.preso = m
			return r
	return r


## vero se le bombe già in aria bastano ad affondarla: un'altra sarebbe buttata, e il mirino non deve invitare a mollarla
static func _spacciata(p: Partita, io: Aereo, n: Nave) -> bool:
	if n.resiste <= 0:
		return false
	var in_aria: int = 0
	for m: Mezzo in p.altri:
		var o: Ordigno = m as Ordigno
		if o != null and o.vivo and o.padrone == io.id and not (o.siluro() or o.razzo() or o.ritardata or o.frenata) and _prende(n, o.pos, o.vel):
			in_aria += 1
	return n.bombe + in_aria >= n.resiste


## una fila di bombe col paracadutino, tirando dritto: basta che una vada a segno
static func _fila(p: Partita, io: Aereo, da: Vector3, v: Vector3, r: Previsione) -> Previsione:
	var suolo: float = p.mondo.quota_suolo(da.x, da.z)
	for i: int in mini(Ordigno.A_FILA, io.carico_rimasto):
		var qui: Vector3 = da + v * (i * Ordigno.OGNI * Partita.DT)
		var li: Vector3 = Ordigno.dove_frenata(qui, v, p.deriva_di_sgancio(qui, v), suolo)
		suolo = p.mondo.quota_suolo(li.x, li.z)
		li.y = suolo
		if i == 0:
			r.punto = li
		else:
			r.tocchi.append(li)
		for m: Mezzo in p.altri:
			if r.preso == null and m is Installazione and m.vivo and m.pare_nemico(io) \
					and Vector2(m.pos.x - li.x, m.pos.z - li.z).length() <= minf((m as Installazione).raggio, Ordigno.SCHEGGE):
				r.preso = m
	return r


## la bomba che salta sull'acqua: un puntino a ogni tocco, il cerchietto dove trova una nave o dove va a fondo
static func _rimbalzi(p: Partita, io: Aereo, archi: Array[Array], r: Previsione) -> Previsione:
	r.punto = archi[-1][1]
	for i: int in archi.size() - 1:
		for n: Nave in p.navi:
			if n.vivo and n.pare_nemico(io) and n.allagamento <= 0.8 and _prende(n, archi[i][1], archi[i][2], archi[i][0], PEZZI_RASO):
				r.preso = n
				r.punto = n.pos + n.vel * float(archi[i + 1][0])
				r.punto.y = n.ponte() * 0.5
				return r
		if i + 2 < archi.size():
			r.tocchi.append(archi[i + 1][1])
	return r


## se la bomba passa per la nave, che intanto va avanti: gli stessi due controlli della simulazione, visti dalla nave.
## `dopo` = i secondi già passati quando comincia questa caduta
static func _prende(n: Nave, da: Vector3, v: Vector3, dopo: float = 0.0, pezzi: int = PEZZI) -> bool:
	var t0: float = Ordigno.tempo_di_caduta(da.y - n.pos.y - n.alta(), v.y) if da.y > n.pos.y + n.alta() else 0.0
	var t1: float = Ordigno.tempo_di_caduta(da.y - n.pos.y, v.y)
	var a: Vector3 = _dove(da, v, t0) - n.vel * (t0 + dopo)
	for i: int in range(1, pezzi + 1):
		var t: float = lerpf(t0, t1, float(i) / pezzi)
		var b: Vector3 = _dove(da, v, t) - n.vel * (t + dopo)
		var dove: float = n.taglia(a, b)
		if dove >= 0.0 and n.sulla_pianta(n.dentro(a.lerp(b, dove)), 1.0):
			return true
		a = b
	return false


## le navi a cui la missione destina il siluro (`col_carico` nei segni di un obiettivo), anche se non è ancora il loro momento; vuoto = tutte
static func _da_silurare(p: Partita) -> PackedInt32Array:
	var v: PackedInt32Array = []
	if p is Battaglia:
		var b: Battaglia = p
		for o: Dictionary in b.storia.dati.get("obiettivi", []):
			if o.get("segna") is Array:
				for voce: Variant in o["segna"]:
					if not voce is Dictionary or not voce.get("col_carico", false):
						continue
					if not b.per_nave.has(StringName(voce["cosa"])):
						return []                # «*nave»: va bene una qualunque (op3-m2)
					v.append(b.per_nave[StringName(voce["cosa"])].id)
	return v


static func _siluro(p: Partita, io: Aereo, da: Vector3, scelte: PackedInt32Array) -> Previsione:
	# la missione dice a chi va il siluro: finché il segno è altrove (prima si gira dietro la poppa, op10-m3) il mirino non invita a
	# sganciare, e davanti alla scorta non si accende mai
	var sue: PackedInt32Array = _da_silurare(p)
	if not sue.is_empty() and not Array(sue).any(func(id: int) -> bool: return scelte.has(id)):
		return null
	var r: Previsione = Previsione.new()
	r.siluro = true
	var dati: Array = Ordigno.SILURI[io.appeso]
	var v: Vector3 = p.velocita_di_sgancio()
	var t: float = Ordigno.tempo_di_caduta(da.y, v.y)
	r.punto = _dove(da, v, t)
	r.punto.y = 0.0
	var piano: Vector3 = Vector3(v.x, 0.0, v.z)
	r.buono = Numeri.G * t - v.y <= float(dati[2]) and piano.length() <= float(dati[3]) and p.mondo.quota_suolo(r.punto.x, r.punto.z) <= 0.3
	var h: Vector3 = piano.normalized()
	var corre: float = dati[0]
	var portata: float = dati[1]
	# la nave più vicina alla linea è quella a cui si sta mirando. Se la missione ne ha segnata una, il mirino parla solo di lei: in op7-g1,
	# con l'incrociatore ancora lontano, si accendeva sul cacciatorpediniere di scorta e l'unico siluro partiva per la nave sbagliata
	var meglio: float = CONO_SILURO
	var mira: Nave = null
	var vira: PackedVector3Array = []
	var prua: float = 0.0
	var segnata: bool = p.navi.any(func(n: Nave) -> bool: return scelte.has(n.id) and _da_affondare(n, io))
	for n: Nave in p.navi:
		if not _da_affondare(n, io) or (segnata and not scelte.has(n.id)):
			continue
		var li: Vector3 = n.pos + n.vel * t
		li.y = 0.0
		var tempo: float = _incontro(li - r.punto, n.vel, corre)
		if tempo < 0.0 or tempo * corre > portata:
			continue
		var la: Vector3 = li + n.vel * tempo
		var curva: PackedVector3Array = _curva(n, t + tempo + CODA)
		if not curva.is_empty():
			tempo = _incontro_in_curva(curva, r.punto, t, corre)
			if tempo < 0.0:
				continue
			la = _nella_curva(curva, t + tempo)
		var fuori: float = h.angle_to(la - r.punto)
		if fuori < meglio:
			meglio = fuori
			mira = n
			r.incontro = Vector3(la.x, 0.0, la.z)
			vira = curva
			prua = n.rotta if curva.is_empty() else la.y
	if mira == null:
		r.fine = r.punto + h * minf(portata, 1500.0)
		return r
	var lungo: float = r.punto.distance_to(r.incontro)
	r.fine = r.punto + h * lungo
	r.mezza_nave = Vector3(sin(prua), 0.0, -cos(prua)) * mira.lunga() * 0.5
	r.buono = r.buono and lungo - mira.larga() * 0.5 > Ordigno.ARMA
	var gira: bool = float(mira.compito.get("schiva_m", 0.0)) > 0.0
	if r.buono and (lungo <= CERTO or not gira) and (sue.is_empty() or sue.has(mira.id)) and (
			_arriva(mira, r.punto, h * corre, t, portata / corre) if vira.is_empty() else _arriva_in_curva(mira, vira, r.punto, h * corre, t, portata / corre)):
		r.preso = mira
	return r


static func _da_affondare(n: Nave, io: Aereo) -> bool:
	return n.vivo and n.pare_nemico(io) and n.allagamento <= 0.4


## secondi perché chi corre a `corre` m/s raggiunga una nave che ora sta a `d` e va a `va`; -1 se non ce la fa
static func _incontro(d: Vector3, va: Vector3, corre: float) -> float:
	var a: float = corre * corre - va.x * va.x - va.z * va.z
	var b: float = d.x * va.x + d.z * va.z
	var c: float = d.x * d.x + d.z * d.z
	if a <= 0.01:
		return -1.0
	return (b + sqrt(b * b + a * c)) / a


## dove sarà, secondo per secondo, una nave che adesso sta virando: x e z sono il posto, y la rotta. Vuota se va dritta. È la virata di
## Navigazione, senza la velocità persa: un siluro corre anche quaranta secondi, e intanto una corazzata gira di trenta gradi
static func _curva(n: Nave, quanto: float) -> PackedVector3Array:
	var strada: PackedVector3Array = []
	if absf(n.timone) < 0.05 or n.affonda:
		return strada
	var v: float = Vector2(n.vel.x, n.vel.z).length()
	var ora_e: Vector3 = Vector3(n.pos.x, n.rotta, n.pos.z)
	var timone: float = n.timone
	strada.append(ora_e)
	for i: int in ceili(quanto / PASSO_CURVA) + 1:
		var manca: float = wrapf(n.rotta_voluta - ora_e.y, -PI, PI)
		timone += clampf(clampf(manca / 0.3, -1.0, 1.0) - timone, -PASSO_CURVA / Navigazione.TIMONE_S, PASSO_CURVA / Navigazione.TIMONE_S)
		ora_e.y += timone * v / n.raggio_virata() * PASSO_CURVA
		ora_e += Vector3(sin(ora_e.y), 0.0, -cos(ora_e.y)) * v * PASSO_CURVA
		strada.append(ora_e)
	return strada


static func _nella_curva(strada: PackedVector3Array, quando: float) -> Vector3:
	var i: int = clampi(floori(quando / PASSO_CURVA), 0, strada.size() - 2)
	return strada[i].lerp(strada[i + 1], clampf(quando / PASSO_CURVA - i, 0.0, 1.0))


## secondi di corsa perché il siluro, che entra in acqua in `da` fra `dopo` secondi, raggiunga una nave che vira; -1 se non ce la fa
static func _incontro_in_curva(strada: PackedVector3Array, da: Vector3, dopo: float, corre: float) -> float:
	var manca_prima: float = INF
	for i: int in strada.size():
		var s: float = i * PASSO_CURVA - dopo
		if s < 0.0:
			continue
		var manca: float = Vector2(strada[i].x - da.x, strada[i].z - da.z).length() - corre * s
		if manca <= 0.0:
			return s if manca_prima == INF else s - PASSO_CURVA * manca / (manca - manca_prima)
		manca_prima = manca
	return -1.0


## come `_arriva`, per una nave che vira: la corsa vista da lei non è più dritta, e la si guarda un pezzetto alla volta
static func _arriva_in_curva(n: Nave, strada: PackedVector3Array, da: Vector3, va: Vector3, dopo: float, massimo: float) -> bool:
	var s: float = 0.0
	while s < massimo and s + dopo < (strada.size() - 1) * PASSO_CURVA:
		var lei: Vector3 = _nella_curva(strada, dopo + s)
		var q: Vector3 = (da + va * s - Vector3(lei.x, 0.0, lei.z)).rotated(Vector3.UP, lei.y)
		if absf(q.x) <= n.larga() * 0.2 and n.sulla_pianta(q):
			return true
		s += 0.2 if q.length() < n.lunga() else 1.0
	return false


## se la corsa passa sotto la nave: vista dalla nave è una linea dritta, basta guardarla dove attraversa la chiglia, i bordi e le punte
static func _arriva(n: Nave, da: Vector3, va: Vector3, dopo: float, massimo: float) -> bool:
	var gira: Quaternion = n.assetto.inverse()
	var q: Vector3 = gira * (da - n.pos - n.vel * dopo)
	var w: Vector3 = gira * (va - n.vel)
	var l: float = n.lunga() * 0.5 - 1.0
	var s: float = n.larga() * 0.2
	var tempi: PackedFloat32Array = []
	if absf(w.x) > 0.01:
		for x: float in [-s, 0.0, s]:
			tempi.append((x - q.x) / w.x)
	if absf(w.z) > 0.01:
		for z: float in [-l, 0.0, l]:
			tempi.append((z - q.z) / w.z)
	for t: float in tempi:
		if t > 0.0 and t < massimo and n.sulla_pianta(q + w * t):
			return true
	return false


# ---------------------------------------------------------------- sullo schermo

func azzera() -> void:
	ora = null
	a_segno = false
	queue_redraw()


func aggiorna(p: Partita, camera: Camera3D, dentro: Rect2) -> void:
	var prima: bool = ora != null
	ora = prevedi(p, segni.obiettivi if segni != null else PackedInt32Array()) if p != null and camera != null and not trattieni else null
	a_segno = ora != null and ora.preso != null
	if ora == null:
		if prima:
			queue_redraw()
		return
	_porta.clear()
	_tocchi.clear()
	_strada.clear()
	_bordo = false
	if ora.siluro:
		_linea(camera)
	else:
		_metti(camera, dentro)
		_riga(camera, dentro)
	queue_redraw()


func _metti(camera: Camera3D, dentro: Rect2) -> void:
	for x: Vector3 in ora.tocchi:
		var q: Vector3 = Mondo.in_scena(x)
		if not camera.is_position_behind(q) and dentro.has_point(camera.unproject_position(q) / k):
			_tocchi.append(camera.unproject_position(q) / k)
	var c: Vector3 = Mondo.in_scena(ora.punto)
	if not camera.is_position_behind(c):
		_p = camera.unproject_position(c) / k
		if dentro.grow(-RAGGIO).has_point(_p) and not segni.coperto(Rect2(_p, Vector2.ZERO).grow(RAGGIO)):
			return
	_bordo = true
	_angolo = Segni._verso(camera.global_transform.affine_inverse(), c)
	_p = segni._sul_bordo(_angolo, dentro)


## la strada della bomba fino al punto, a tratti: solo la parte che si vede, senza toccare il cerchio
func _riga(camera: Camera3D, dentro: Rect2) -> void:
	if not ora.da.is_finite():
		return
	var t: float = Ordigno.tempo_di_caduta(ora.da.y - ora.punto.y, ora.vy)
	var prima: Vector2 = Vector2.INF
	for i: int in range(1, TRATTI_RIGA):
		var s: float = float(i) / TRATTI_RIGA
		var q: Vector3 = ora.da.lerp(ora.punto, s)
		q.y = ora.da.y + ora.vy * t * s - 0.5 * Numeri.G * t * t * s * s
		var w: Vector3 = Mondo.in_scena(q)
		var qui: Vector2 = Vector2.INF if camera.is_position_behind(w) else camera.unproject_position(w) / k
		if qui.is_finite() and prima.is_finite() and dentro.has_point(qui) and dentro.has_point(prima) and qui.distance_to(_p) > RAGGIO + 2.0:
			_strada.append(prima)
			_strada.append(prima.lerp(qui, 0.6))
		prima = qui


func _linea(camera: Camera3D) -> void:
	var a: Vector3 = Mondo.in_scena(ora.punto)
	var b: Vector3 = Mondo.in_scena(ora.fine)
	# la parte dietro la camera non si può proiettare: si parte da dove comincia a vedersi
	var occhio: Transform3D = camera.global_transform.affine_inverse()
	var za: float = -(occhio * a).z
	var zb: float = -(occhio * b).z
	var vicino: float = camera.near + 5.0
	if zb <= vicino:
		ora = null
		a_segno = false
		return
	if za < vicino:
		a = a.lerp(b, (vicino - za) / (zb - za))
	_p = camera.unproject_position(a) / k
	_fine = camera.unproject_position(b) / k
	if ora.incontro.is_finite():
		var pali: Array[Vector3] = [Mondo.in_scena(ora.incontro - ora.mezza_nave), Mondo.in_scena(ora.incontro + ora.mezza_nave)]
		if camera.is_position_behind(pali[0]) or camera.is_position_behind(pali[1]):
			return
		_porta = PackedVector2Array([camera.unproject_position(pali[0]) / k, camera.unproject_position(pali[1]) / k])
		if _porta[0].x > _porta[1].x:
			_porta.reverse()
		# lontana, o vista di prua: resta larga abbastanza da vederla
		var manca: float = PORTA_MINIMA - (_porta[1].x - _porta[0].x)
		if manca > 0.0:
			_porta[0].x -= manca / 2.0
			_porta[1].x += manca / 2.0


func _figura(che: StringName) -> TelaHud.Figura:
	return figura("caduta|" + che, Rect2(-14, -14, 28, 28), func(p: Control) -> void: _disegna_figura(p, che))


static func _disegna_figura(p: Control, che: StringName) -> void:
	match che:
		&"croce":
			for giro: Array in [[Color(SCURO, 0.8), 5.0], [Color.WHITE, 2.4]]:
				for v: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
					p.call(&"spezzata", PackedVector2Array([v * -7.0, v * 7.0]), giro[0], giro[1])
		&"punta":
			p.call(&"poli", PackedVector2Array([Vector2(12, 0), Vector2(5, -5), Vector2(5, 5)]), Color.WHITE, Color(SCURO, 0.8), 1.0)


func cataloga() -> void:
	for che: StringName in [&"croce", &"punta"]:
		_figura(che)
	for r: Array in [[RAGGIO, 3.8], [RAGGIO, 2.0]]:
		anello_figura(r[0], r[1])
	for r: float in [3.4, 2.2, RAGGIO - 2.0]:
		tondo_figura(r)
	for spesso: float in [2.0, 3.8]:
		tela.linea(spesso, false)
		tela.linea(spesso, true)


func _draw() -> void:
	if ora == null:
		return
	var col: Color = TemaUI.nemico() if a_segno else CREMA
	if ora.siluro:
		tratto(_p, _fine, Color(SCURO, 0.6), 3.8)
		tratto(_p, _fine, Color(col, 0.95 if a_segno else 0.75), 2.0)
		for i: int in _porta.size():
			var dentro: Vector2 = Vector2(4.0 if i == 0 else -4.0, 0.0)
			var su: Vector2 = _porta[i] - Vector2(0.0, PALO)
			for giro: Array in [[Color(SCURO, 0.7), 3.8], [TemaUI.nemico(), 2.0]]:
				tratto(_porta[i], su, giro[0], giro[1])
				tratto(su, su + dentro, giro[0], giro[1])
		if ora.buono:
			tondo_pieno(_fine, 3.4, Color(SCURO, 0.7))
			tondo_pieno(_fine, 2.2, col)
		else:
			timbro(_figura(&"croce"), _fine, CREMA)
		return
	for i: int in range(0, _strada.size(), 2):
		tratto(_strada[i], _strada[i + 1], Color(SCURO, 0.45), 2.6)
		tratto(_strada[i], _strada[i + 1], Color(col, 0.75), 1.1)
	for x: Vector2 in _tocchi:
		tondo_pieno(x, 3.4, Color(SCURO, 0.7))
		tondo_pieno(x, 2.2, col)
	cerchio_vuoto(_p, RAGGIO, Color(SCURO, 0.7), 3.8)
	cerchio_vuoto(_p, RAGGIO, col, 2.0)
	if a_segno:
		tondo_pieno(_p, RAGGIO - 2.0, col)
	else:
		tondo_pieno(_p, 3.4, Color(SCURO, 0.7))
		tondo_pieno(_p, 2.2, col)
	if _bordo:
		girato(_figura(&"punta"), _p + Vector2.from_angle(_angolo) * 8.0, _angolo, col)
