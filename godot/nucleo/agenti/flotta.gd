class_name Flotta
extends RefCounted
## Chi comanda le navi (voci «agenti» con `cosa: nave`, docs/godot/agenti/AGENTI.md). Ogni nave ha il suo comandante: vede le nemiche,
## sceglie contro chi andare, si mette alla distanza dei suoi cannoni e gli mostra il fianco, si ritira se è ferita, ripara e torna.
## I cacciatorpediniere vanno a lanciare i siluri; la portaerei sta alla larga; i mercantili seguono la rotta e scappano. Affondata, una
## nave nuova ne prende il nome lontano dagli occhi. La missione dice solo le acque di ognuna, come va a finire lo decide la partita.

const OGNI: int = 30                    ## passi fra un ordine e l'altro della stessa nave
const VEDE: float = 9500.0              ## m
const FERITA: float = 0.45              ## integrità sotto cui ci si ritira
const RIPARA_S: float = 45.0            ## s fermi alla base per rimettersi a posto [scelta di gioco]
const PENSA_S: float = 12.0             ## s prima di cambiare preda: chi cambia sempre idea non combina niente
const FUORI_ACQUE: float = 2500.0       ## m oltre le sue acque: più in là non si insegue nessuno
const ARRIVATA: float = 450.0           ## m
const ALLARME: float = 4200.0           ## m: una portaerei con una nemica più vicina di così corre dalla parte opposta delle sue acque
const PAURA: float = 2600.0             ## m: e un mercantile
const LANCIA_A: float = 2300.0          ## m: da qui partono i siluri
const LANCIA_DA: float = 6500.0         ## m: più lontano di così non ci si va
const RICARICA_S: float = 120.0         ## s fra un lancio e l'altro
const VENTAGLIO: Array[float] = [-0.06, 0.0, 0.06]   ## rad
const SILURO: Array[StringName] = [&"siluro_91", &"siluro_mk13"]   ## gli stessi degli aerei [scelta di gioco: quelli di bordo erano più lunghi]
const MARGINE: float = 800.0            ## m d'acqua libera che si vogliono davanti alla prua
const CACCIA_S: float = 200.0         ## s di caccia a un sommergibile: da 3 km un cacciatorpediniere ci mette tanto
const SCARTI: Array[float] = [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.3, -2.3, 3.1]
## per classe: a che distanza vuole combattere, s fra una salva e l'altra, m di errore, quante salve su cento vanno a segno da lì
const TIRA: Dictionary[StringName, Array] = {
	&"corazzata": [5200.0, 12.0, 240.0, 0.06], &"incrociatore": [4400.0, 9.0, 220.0, 0.04], &"cacciatorpediniere": [3400.0, 7.0, 180.0, 0.02],
}
## (30/12) anche le portaerei tirano sulle navi nemiche, coi cannoni lungo i ponti: a che distanza arrivano, s fra un colpo e l'altro, m di
## errore. È fuoco che si vede: non colpisce, non le fa manovrare e non conta fra le navi da guerra (TIRA)
const TIRA_PORTAEREI: Array[float] = [16000.0, 1.6, 220.0]
## nodi in crociera e in battaglia. Chi non è in tabella tiene i nodi della missione
const NODI: Dictionary[StringName, Array] = {
	&"corazzata": [15.0, 24.0], &"incrociatore": [16.0, 29.0], &"cacciatorpediniere": [17.0, 32.0], &"portaerei": [15.0, 27.0],
}
## compito «schiera»: due flotte una di fronte all'altra in poco mare. Ogni nave gira attorno al suo posto, tutte insieme e con la stessa prua
const GIRO_DRITTO: float = 1200.0       ## m di ognuno dei due lati lunghi del giro
const GIRO_CURVA: float = 270.0         ## m di raggio in fondo
const GIRO_NODI: float = 14.0
const GUARDA_AVANTI: float = 330.0      ## m lungo il giro: verso dove si mette la prua
const DRITTA: float = 0.35              ## rad fra la prua e la rotta ordinata: sotto, la nave va dritta
const FILA_ENTRO: float = 250.0         ## m dal suo posto: la portaerei schierata che lancia tira dritto fin qui, poi rientra in formazione
const DISTANZIA_S: float = 20.0         ## s avanti in cui si guarda se due navi si avvicinano troppo
const DISTANZIA_VIRA: float = 3.0       ## quanto pesa stare larghi rispetto alla rotta voluta
const DISTANZIA_NODI: float = 12.0      ## nodi in più o in meno per lasciare spazio a chi è dietro o davanti
const POSTI: Array = [[0, 0], [650, -520], [350, 600], [-600, -480], [-650, 560], [-1200, 0]]   ## m dalla guida: avanti, a destra

class Plancia:
	extends RefCounted
	var nave: StringName = &""
	var voce: StringName = &""
	var posto: int = 0                  ## 0 = la guida della sua squadra
	var stato: StringName = &"pattuglia"   ## pattuglia, scorta, schiera, ingaggia, silura, rientra, ripiega, ripara, scappa, rotta, arriva, sbarca, torna
	var dal: float = 0.0                ## s: da quando è in questo stato
	var nemica: StringName = &""
	var pensa_a: float = 0.0
	var meta: Vector3 = Vector3.INF
	var lato: float = 1.0               ## da che parte tiene la nemica
	var tappa: int = 0
	var siluri_a: float = 0.0           ## s: quando ne ha di nuovo
	var via: PackedVector3Array = []
	var via_per: Vector3 = Vector3.INF
	var morta_a: float = -1.0

var voci: Dictionary[StringName, Dictionary] = {}
var plance: Array[Plancia] = []
var acque: RotteMare = null
var caso: Caso = Caso.new(1)
var _di: Dictionary[StringName, Plancia] = {}


func aggiungi(b: Battaglia, voce: Dictionary) -> void:
	if acque == null:
		acque = RotteMare.di(b.mondo, b._centro, b._raggio)
		caso = Caso.new((b.seme * 173 + 11) & Numeri.M32)
	var id: StringName = StringName(voce["id"])
	voci[id] = voce
	for k: String in ["punto", "base", "largo"]:            # un nome della missione diventa le sue coordinate
		if voce.get(k) is String:
			var q: Vector3 = b.schiera.punto(b, voce[k])
			voce[k] = [q.x, q.z]
	var i: int = 0
	for nome: String in voce["navi"]:
		var p: Plancia = Plancia.new()
		p.nave = StringName(nome)
		p.voce = id
		p.posto = i
		p.tappa = int(voce.get("da", 0))
		p.siluri_a = 20.0 + caso.tra(0.0, 40.0)
		p.stato = _di_partenza(voce, i)
		plance.append(p)
		_di[p.nave] = p
		i += 1


func stato(nave: StringName) -> StringName:
	return _di[nave].stato if _di.has(nave) else &""


## a cercare un sommergibile (Sommergibili): falso se ha altro da fare
func caccia(nave: StringName, dove: Vector3, t: float) -> bool:
	var p: Plancia = _di.get(nave)
	if p == null or p.stato not in [&"pattuglia", &"scorta", &"schiera", &"ingaggia"]:
		return false
	_cambia(p, &"caccia", t)
	p.meta = dove
	return true


## dove il cacciatore lo sente adesso
func punta(nave: StringName, dove: Vector3) -> void:
	var p: Plancia = _di.get(nave)
	if p != null and p.stato == &"caccia":
		p.meta = dove


func vive(b: Battaglia, id: StringName) -> int:
	return plance.filter(func(p: Plancia) -> bool: return p.voce == id and _a_galla(b.per_nave[p.nave])).size()


func passo(b: Battaglia) -> void:
	for i: int in plance.size():
		if (b.passo_n + i * 7) % OGNI == 0:
			_comanda(b, plance[i])


static func _di_partenza(v: Dictionary, posto: int) -> StringName:
	if v["compito"] == "schiera":
		return &"schiera"
	if posto > 0:
		return &"scorta"
	return {"rotta": &"rotta", "sbarca": &"arriva"}.get(v["compito"], &"pattuglia")


static func _a_galla(n: Nave) -> bool:
	return n != null and n.vivo and not n.affonda


static func _p(v: Array) -> Vector3:
	return Vector3(v[0], 0.0, v[1])


func _comanda(b: Battaglia, p: Plancia) -> void:
	var n: Nave = b.per_nave[p.nave]
	var v: Dictionary = voci[p.voce]
	var t: float = b.secondi()
	if not n.vivo:
		_rinasce(b, p, v, t)
		return
	if n.affonda:
		return
	_scegli(b, p, n, t)
	_decidi(b, p, n, v, t)
	_esegui(b, p, n, v, t)
	_distanzia(b, n, v)
	_fuoco(b, p, n, t)


func _cambia(p: Plancia, nuovo: StringName, t: float) -> void:
	if p.stato != nuovo:
		p.stato = nuovo
		p.dal = t
		p.meta = Vector3.INF


# ---- vedere e scegliere ----

## la nemica: la più vicina, meglio se già ferita, meglio se un'altra dei nostri le sta già tirando. Chi ne ha una se la tiene un po'
func _scegli(b: Battaglia, p: Plancia, n: Nave, t: float) -> void:
	var ora: Nave = b.per_nave.get(p.nemica)
	if _a_galla(ora) and not ora.immersa() and Compiti.piano(ora.pos, n.pos) < VEDE * 1.2 and t < p.pensa_a:
		return
	p.pensa_a = t + PENSA_S
	p.nemica = &""
	var meglio: float = VEDE
	for x: Nave in b.navi:
		if x.squadra == n.squadra or not _a_galla(x) or x.immersa():
			continue
		var voto: float = Compiti.piano(x.pos, n.pos) - 1500.0 * (1.0 - x.integrita)
		if x.classe == &"trasporto" or x.classe == &"petroliera":
			voto += 1200.0
		for y: Nave in b.navi:
			if y != n and y.squadra == n.squadra and y.tira_a == x.id and TIRA.has(y.classe):
				voto -= 400.0
		if voto < meglio:
			meglio = voto
			p.nemica = x.nome


## la nave da guerra nemica più vicina, m
func _minaccia(b: Battaglia, n: Nave) -> Nave:
	var r: Nave = null
	for x: Nave in b.navi:
		if x.squadra != n.squadra and _a_galla(x) and TIRA.has(x.classe) and (r == null or Compiti.piano(x.pos, n.pos) < Compiti.piano(r.pos, n.pos)):
			r = x
	return r


func _guida(b: Battaglia, p: Plancia) -> Nave:
	return b.per_nave[StringName(voci[p.voce]["navi"][0])]


func _decidi(b: Battaglia, p: Plancia, n: Nave, v: Dictionary, t: float) -> void:
	var guerra: bool = TIRA.has(n.classe)
	var base: Vector3 = _p(v.get("base", [n.pos.x, n.pos.z]))
	var contro: Nave = b.per_nave.get(p.nemica)
	match p.stato:
		&"caccia":
			if t - p.dal > CACCIA_S:
				_cambia(p, _di_partenza(v, p.posto), t)
			return
		&"ripiega":
			if Compiti.piano(n.pos, base) < ARRIVATA:
				_cambia(p, &"ripara", t)
			return
		&"ripara":
			if t - p.dal > RIPARA_S:
				b.ripara(n.nome)
				_cambia(p, _di_partenza(v, p.posto), t)
			return
		&"silura":
			if contro == null or not _a_galla(contro) or Compiti.piano(contro.pos, n.pos) > LANCIA_DA * 1.3 or t - p.dal > 240.0:
				_cambia(p, &"rientra", t)
			return
		&"rientra":
			if t - p.dal > 45.0:
				_cambia(p, _di_partenza(v, p.posto), t)
			return
	if (guerra or n.classe == &"portaerei") and v.has("base") and n.resiste > 0 and n.integrita < FERITA:
		_cambia(p, &"ripiega", t)
		return
	if v["compito"] in ["sbarca", "schiera"]:  # chi porta le truppe non scappa: la spiaggia prima di tutto. E chi è schierato tiene il suo posto
		return
	if not guerra:
		var m: Nave = _minaccia(b, n)
		var quanto: float = ALLARME if n.classe == &"portaerei" else PAURA
		if m != null and Compiti.piano(m.pos, n.pos) < quanto * (1.3 if p.stato == &"scappa" else 1.0):
			_cambia(p, &"scappa", t)
		elif p.stato == &"scappa":
			_cambia(p, _di_partenza(v, p.posto), t)
		return
	var guida: Nave = _guida(b, p)
	var sola: bool = p.posto == 0 or not _a_galla(guida)
	if contro == null:
		_cambia(p, &"pattuglia" if sola else &"scorta", t)
		return
	var lontano: float = Compiti.piano(contro.pos, n.pos)
	var attorno: Vector3 = b._centro if not v.has("punto") else _p(v["punto"])
	var in_zona: bool = Compiti.piano(contro.pos, attorno) < float(v.get("caccia_entro_m", INF))     # in poco mare non si va a silurare fra le secche degli altri
	if n.classe == &"cacciatorpediniere" and in_zona and t >= p.siluri_a and lontano < LANCIA_DA and (sola or Compiti.piano(guida.pos, contro.pos) < LANCIA_DA * 1.2):
		_cambia(p, &"silura", t)
		return
	# una scorta si stacca solo se la nemica minaccia la sua guida, e solo se la guida non sa difendersi
	var qui: bool = Compiti.piano(contro.pos, attorno) < float(v.get("raggio_m", 2000.0)) + FUORI_ACQUE
	if (sola and v["compito"] == "caccia" and qui) or (not sola and not TIRA.has(guida.classe) and Compiti.piano(guida.pos, contro.pos) < ALLARME * 1.2):
		_cambia(p, &"ingaggia", t)
	else:
		_cambia(p, _di_partenza(v, 0) if sola else &"scorta", t)


# ---- andare ----

## il ponte che lancia fila dritto solo se davanti resta nella zona: con le ondate di continuo l'Akagi usciva dalla mappa (29/12)
static func puo_filare(b: Battaglia, n: Nave) -> bool:
	return not b.regole["navi_nella_zona"] or Compiti.piano(n.pos + Navigazione._prua(n.rotta) * MARGINE, b._centro) < b._raggio - MARGINE


func _esegui(b: Battaglia, p: Plancia, n: Nave, v: Dictionary, t: float) -> void:
	var nodi: Array = NODI.get(n.classe, [v.get("nodi", 12.0), float(v.get("nodi", 12.0)) + 3.0])
	var svelti: float = nodi[1]
	n.nodi_ordinati = nodi[0]
	var fila: bool = p.stato != &"schiera" or Compiti.piano(n.pos, posto_schierata(v, p.posto, t * GIRO_NODI * Navigazione.NODO)) < FILA_ENTRO
	if fila and n.classe == &"portaerei" and puo_filare(b, n) and Ondate.decolla_da(b, p.nave) and acque.libera(n.pos, n.pos + Navigazione._prua(n.rotta) * MARGINE):
		n.nodi_ordinati = svelti               # chi sta correndo sul ponte ha bisogno di una nave dritta e veloce
		n.rotta_ordinata = n.rotta
		return
	match p.stato:
		&"scorta":
			_accanto(b, p, n, v)
			return
		&"schiera":
			_al_posto(b, p, n, v, t)
		&"ripara":
			n.nodi_ordinati = 3.0
			_verso(b, p, n, n.pos + Navigazione._prua(n.rotta) * 900.0)
		&"ripiega":
			n.nodi_ordinati = svelti
			_verso(b, p, n, _p(v["base"]))
		&"scappa" when n.classe == &"portaerei":
			n.nodi_ordinati = svelti
			_gira_nelle_acque(b, p, n, v, t)
		&"scappa":
			n.nodi_ordinati = svelti
			var m: Nave = _minaccia(b, n)
			var via: Vector3 = (n.pos - m.pos).normalized() if m != null else Navigazione._prua(n.rotta)
			_verso(b, p, n, n.pos + via * 2000.0)
		&"caccia":
			n.nodi_ordinati = svelti
			_verso(b, p, n, p.meta)
		&"ingaggia":
			n.nodi_ordinati = svelti
			_di_fianco(b, p, n, b.per_nave[p.nemica])
		&"silura":
			n.nodi_ordinati = svelti
			var c: Nave = b.per_nave[p.nemica]
			var lontano: float = Compiti.piano(c.pos, n.pos)
			_verso(b, p, n, c.pos + c.vel * (lontano / 17.0))
			if lontano < LANCIA_A and _lancia(b, n, c):
				p.siluri_a = t + RICARICA_S * caso.tra(0.8, 1.3)
				_cambia(p, &"rientra", t)
		&"rientra":
			n.nodi_ordinati = svelti
			var c: Nave = b.per_nave.get(p.nemica)
			var guida: Nave = _guida(b, p)
			_verso(b, p, n, guida.pos if p.posto > 0 and _a_galla(guida) else (n.pos + (n.pos - c.pos).normalized() * 2000.0 if c != null else _p(v.get("punto", [b._centro.x, b._centro.z]))))
		&"rotta", &"arriva", &"sbarca", &"torna":
			n.nodi_ordinati = v.get("nodi", 12.0)
			_rotta(b, p, n, v, t)
		_:
			_gira_nelle_acque(b, p, n, v, t)


func _gira_nelle_acque(b: Battaglia, p: Plancia, n: Nave, v: Dictionary, t: float) -> void:
	if p.meta == Vector3.INF or Compiti.piano(n.pos, p.meta) < ARRIVATA or t - p.dal > 200.0:
		p.meta = _nelle_acque(b, n, v)
		p.dal = t
	_verso(b, p, n, p.meta)


## un posto a caso nelle sue acque. La portaerei prende quello più lontano dalle navi nemiche
func _nelle_acque(b: Battaglia, n: Nave, v: Dictionary) -> Vector3:
	var centro: Vector3 = _p(v["punto"])
	var raggio: float = v.get("raggio_m", 2000.0)
	var meglio: Vector3 = centro
	var voto: float = -INF
	for k: int in 8:
		var p: Vector3 = centro + Vector3(caso.tra(-1.0, 1.0), 0.0, caso.tra(-1.0, 1.0)) * raggio
		if not acque.acqua(p):
			continue
		var x: float = minf(Compiti.piano(p, n.pos), 2500.0)
		if n.classe == &"portaerei":
			var m: Nave = _minaccia(b, n)
			x += Compiti.piano(p, m.pos) if m != null else 0.0
		if x > voto:
			voto = x
			meglio = p
	return meglio


## alla distanza buona per i suoi cannoni e col fianco alla nemica, così sparano tutte le torri
func _di_fianco(b: Battaglia, p: Plancia, n: Nave, c: Nave) -> void:
	var via: Vector3 = Vector3(c.pos.x - n.pos.x, 0.0, c.pos.z - n.pos.z)
	var lontano: float = via.length()
	via /= maxf(lontano, 1.0)
	var bene: float = TIRA[n.classe][0]
	# 0 = dritto addosso, 1 = di fianco, 2 = via. Fra i due estremi si accosta un poco
	var quanto: float = clampf(1.0 + (bene - lontano) / 1500.0, 0.25, 1.7)
	var prua: Vector3 = Navigazione._prua(n.rotta)
	if p.meta == Vector3.INF:                 # appena ingaggiata: dalla parte dove già si va
		p.lato = 1.0 if via.cross(Vector3.UP).dot(prua) >= 0.0 else -1.0
		p.meta = n.pos
	for giro: int in 2:
		var ang: float = quanto * PI * 0.5 * p.lato
		var dir: Vector3 = via * Numeri.coseno(ang) + via.cross(Vector3.UP) * Numeri.sen(ang)
		var centro: Vector3 = _p(voci[p.voce].get("punto", [n.pos.x, n.pos.z]))
		var poi: Vector3 = n.pos + dir * 1600.0
		var fuori: bool = Compiti.piano(poi, centro) > float(voci[p.voce].get("raggio_m", 2000.0)) + FUORI_ACQUE and Compiti.piano(poi, centro) > Compiti.piano(n.pos, centro)
		if (acque.libera(n.pos, poi) and not fuori) or giro == 1:
			_verso(b, p, n, poi)
			return
		p.lato = -p.lato


## chi scorta tiene il posto accanto alla sua guida; se lì c'è terra le va dietro
func _accanto(b: Battaglia, p: Plancia, n: Nave, v: Dictionary) -> void:
	var capo: Nave = _guida(b, p)
	var s: Array = (v.get("posti", POSTI) as Array)[p.posto]
	var f: Vector3 = Navigazione._prua(capo.rotta)
	var posto: Vector3 = capo.pos + f * float(s[0]) + f.cross(Vector3.UP) * float(s[1])
	if not acque.acqua(posto):
		posto = capo.pos - f * (400.0 + 350.0 * p.posto)
	p.tappa = _di[capo.nome].tappa
	if capo.nodi_ordinati <= 0.0:
		# la guida è ferma a sbarcare: si va al posto (non oltre: davanti c'è la riva) a velocità che lascia virare e lì ci si ferma.
		# A 4 nodi, con la prua dall'altra parte, la Kuroshio scivolava per tre minuti fin sulla secca (30/12)
		n.nodi_ordinati = GIRO_NODI if Compiti.piano(posto, n.pos) > ARRIVATA else 0.0
		_verso(b, p, n, posto)
		return
	var svelta: float = capo.nodi_ordinati + 9.0
	n.nodi_ordinati = clampf(capo.nodi_ordinati + (posto - n.pos).dot(f) * 0.02, 4.0 if _dritta(n) else minf(GIRO_NODI, svelta), svelta)
	_verso(b, p, n, posto + f * 900.0)


## con «distanza_m» nella voce la nave si tiene larga da tutte le altre: vira e cambia passo prima di averne una più vicina di così
func _distanzia(b: Battaglia, n: Nave, v: Dictionary) -> void:
	var larga: float = v.get("distanza_m", 0.0)
	if larga <= 0.0 or n.nodi_ordinati <= 0.0:
		return
	var spinta: Vector3 = Vector3.ZERO
	for o: Nave in b.navi:
		if o == n or not _a_galla(o) or o.immersa():
			continue
		var via: Vector3 = n.pos - o.pos
		via.y = 0.0
		var poi: Vector3 = via + (n.vel - o.vel) * DISTANZIA_S
		poi.y = 0.0
		if poi.length() < via.length():
			via = poi
		var lontano: float = via.length()
		if lontano < larga and lontano > 1.0:
			spinta += via / lontano * (1.0 - lontano / larga)
	if spinta == Vector3.ZERO:
		return
	var dir: Vector3 = Navigazione._prua(n.rotta_ordinata) + spinta * DISTANZIA_VIRA
	var rotta: float = Numeri.arcotan2(dir.x, -dir.z)
	if dir.length() > 0.1 and acque.libera(n.pos, n.pos + Navigazione._prua(rotta) * MARGINE):
		n.rotta_ordinata = rotta
	n.nodi_ordinati = clampf(n.nodi_ordinati + spinta.dot(Navigazione._prua(n.rotta)) * DISTANZIA_NODI, 5.0 if _dritta(n) else GIRO_NODI, (NODI.get(n.classe, [0.0, 20.0]) as Array)[1])


## il posto di una nave schierata si sposta su un giro lungo e stretto, lo stesso per tutte alla stessa ora: la flotta va avanti e indietro senza
## disfarsi e senza uscire dal suo mare. Chi torna da lontano ci arriva a tutta forza
func _al_posto(b: Battaglia, p: Plancia, n: Nave, v: Dictionary, t: float) -> void:
	var qui: Vector3 = posto_schierata(v, p.posto, t * GIRO_NODI * Navigazione.NODO)
	var f: Vector3 = Navigazione._prua(n.rotta)
	if Compiti.piano(n.pos, qui) > GIRO_DRITTO:
		n.nodi_ordinati = NODI.get(n.classe, [0.0, GIRO_NODI])[1]
		_verso(b, p, n, qui)
		return
	# troppo avanti rallenta; ma chi ha perso il posto e se lo trova alle spalle non si ferma: da fermi non si vira (la Hornet, 29/12)
	_verso(b, p, n, posto_schierata(v, p.posto, t * GIRO_NODI * Navigazione.NODO + GUARDA_AVANTI))
	var piano: float = 5.0 if Compiti.piano(n.pos, qui) < GIRO_CURVA and _dritta(n) else GIRO_NODI
	n.nodi_ordinati = clampf(GIRO_NODI + (qui - n.pos).dot(f) * 0.03, piano, GIRO_NODI + 10.0)


## ha già la prua dove deve andare: solo allora può rallentare. Metà velocità vuol dire metà virata: chi rallentava in curva usciva dal giro
func _dritta(n: Nave) -> bool:
	return absf(Navigazione._giro(n.rotta_ordinata - n.rotta)) < DRITTA


## dove sta la nave numero `posto` dopo `strada` metri di giro
static func posto_schierata(v: Dictionary, posto: int, strada: float) -> Vector3:
	var curva: float = PI * GIRO_CURVA
	var s: float = fposmod(strada + GIRO_DRITTO * 0.5, 2.0 * (GIRO_DRITTO + curva))
	var indietro: bool = s >= GIRO_DRITTO + curva
	if indietro:
		s -= GIRO_DRITTO + curva
	var g: Vector2 = Vector2(s - GIRO_DRITTO * 0.5, GIRO_CURVA)          # avanti, a destra
	if s > GIRO_DRITTO:
		var a: float = (s - GIRO_DRITTO) / GIRO_CURVA
		g = Vector2(GIRO_DRITTO * 0.5 + GIRO_CURVA * Numeri.sen(a), GIRO_CURVA * Numeri.coseno(a))
	if indietro:
		g = -g
	var m: Array = v["posti"][posto]
	var f: Vector3 = Navigazione._prua(deg_to_rad(v["rotta"]))
	return _p(v["punto"]) + f * (float(m[0]) + g.x) + f.cross(Vector3.UP) * (float(m[1]) + g.y)


## i mercantili: il giro della missione, oppure avanti e indietro fra la base e la spiaggia dove si sbarca
func _rotta(b: Battaglia, p: Plancia, n: Nave, v: Dictionary, t: float) -> void:
	match p.stato:
		&"rotta":
			var g: Array = v["giro"]
			if Compiti.piano(n.pos, _p(g[p.tappa % g.size()])) < ARRIVATA:
				p.tappa = (p.tappa + 1) % g.size()
			_verso(b, p, n, _p(g[p.tappa % g.size()]))
		&"arriva":
			_verso(b, p, n, _p(v["largo"]))
			if Compiti.piano(n.pos, _p(v["largo"])) < 220.0:
				_cambia(p, &"sbarca", t)
		&"sbarca":
			n.nodi_ordinati = 0.0
			if b.schiera.sbarchi.finito(p.nave, t - p.dal):
				_cambia(p, &"torna", t)
		&"torna":
			_verso(b, p, n, _p(v["base"]))
			if Compiti.piano(n.pos, _p(v["base"])) < ARRIVATA:
				_cambia(p, &"arriva", t)


## la rotta per `dove`: dritta se si può, attorno alle isole se no; e mai con la terra davanti alla prua
func _verso(_b: Battaglia, p: Plancia, n: Nave, dove: Vector3) -> void:
	var prossimo: Vector3 = dove
	if not acque.libera(n.pos, dove):
		if p.via.is_empty() or p.via_per.distance_to(dove) > 600.0 or not acque.libera(n.pos, p.via[0]):
			p.via = acque.via(n.pos, dove)
			p.via_per = dove
		while p.via.size() > 1 and acque.libera(n.pos, p.via[1]):
			p.via.remove_at(0)
		if not p.via.is_empty():
			prossimo = p.via[0]
	else:
		p.via.clear()
	var rotta: float = Numeri.arcotan2(prossimo.x - n.pos.x, -(prossimo.z - n.pos.z))
	for s: float in SCARTI:
		if acque.libera(n.pos, n.pos + Navigazione._prua(rotta + s) * minf(MARGINE, Compiti.piano(n.pos, prossimo) + 1.0 if s == 0.0 else MARGINE)):
			n.rotta_ordinata = Navigazione._giro(rotta + s)
			return
	n.rotta_ordinata = Navigazione._giro(rotta)


# ---- combattere ----

func _fuoco(b: Battaglia, p: Plancia, n: Nave, t: float) -> void:
	if n.classe == &"portaerei":
		var piu_vicina: Nave = null
		for x: Nave in b.navi:
			if x.squadra != n.squadra and _a_galla(x) and not x.immersa() and Compiti.piano(x.pos, n.pos) < (Compiti.piano(piu_vicina.pos, n.pos) if piu_vicina != null else TIRA_PORTAEREI[0]):
				piu_vicina = x
		if (piu_vicina.id if piu_vicina != null else -1) != n.tira_a:
			Cannoni.ordina(n, piu_vicina, TIRA_PORTAEREI[1], TIRA_PORTAEREI[2], t, caso)
		return
	if not TIRA.has(n.classe):
		return
	var contro: Nave = b.per_nave.get(p.nemica)
	if contro != null and (not _a_galla(contro) or contro.immersa() or Compiti.piano(contro.pos, n.pos) > VEDE):
		contro = null
	n.tira_danno = float(TIRA[n.classe][3]) * float(voci[p.voce].get("mira", 1.0))
	n.tira_bene = TIRA[n.classe][0]
	if (contro.id if contro != null else -1) != n.tira_a:
		Cannoni.ordina(n, contro, TIRA[n.classe][1], TIRA[n.classe][2], t, caso)


## tre siluri a ventaglio dove la nemica sarà. Falso se in mezzo c'è una dei nostri: si aspetta
func _lancia(b: Battaglia, n: Nave, c: Nave) -> bool:
	var tipo: StringName = SILURO[1 if n.squadra == Mezzo.USA else 0]
	var v: float = Ordigno.SILURI[tipo][0]
	var dove: Vector3 = c.pos
	for i: int in 3:
		dove = c.pos + c.vel * (Compiti.piano(dove, n.pos) / v)
	if Compiti.piano(dove, n.pos) > float(Ordigno.SILURI[tipo][1]) * 0.97 or not acque.libera(n.pos, dove):
		return false
	var dir: Vector3 = Vector3(dove.x - n.pos.x, 0.0, dove.z - n.pos.z).normalized()
	for x: Nave in b.navi:
		if x != n and x.squadra == n.squadra and _a_galla(x) and not x.immersa():
			var d: Vector3 = x.pos - n.pos
			var avanti: float = d.dot(dir)
			if avanti > 0.0 and avanti < Compiti.piano(dove, n.pos) and absf(d.dot(dir.cross(Vector3.UP))) < 0.12 * avanti + x.lunga() * 0.6:
				return false
	for a: float in VENTAGLIO:
		b.siluro_di_bordo(n, c, tipo, dir * Numeri.coseno(a) + dir.cross(Vector3.UP) * Numeri.sen(a))
	return true


# ---- tornare ----

func _rinasce(b: Battaglia, p: Plancia, v: Dictionary, t: float) -> void:
	if p.morta_a < 0.0:
		p.morta_a = t
		return
	var ogni: float = v.get("rinasce_s", 0.0)
	if ogni <= 0.0 or t - p.morta_a < ogni:
		return
	var dove: Array = v.get("rinascono", v.get("giro", []))
	var primo: int = int(caso.numero() * dove.size())
	for k: int in dove.size():
		var i: int = (primo + k) % dove.size()
		var q: Vector3 = _p(dove[i])
		if not Riserve.fuori_vista(b, q) or b.navi.any(func(x: Nave) -> bool: return x.vivo and Compiti.piano(x.pos, q) < 600.0):
			continue
		var poi: Vector3 = _p(dove[(i + 1) % dove.size()]) if v.has("giro") else _p(v.get("largo", v.get("punto", [0, 0])))
		Riserve.nave(b, p.nave, q, rad_to_deg(Numeri.arcotan2(poi.x - q.x, -(poi.z - q.z))))
		p.morta_a = -1.0
		p.nemica = &""
		p.via.clear()
		p.tappa = (i + 1) % dove.size() if v.has("giro") else 0
		p.siluri_a = t + 30.0
		_cambia(p, _di_partenza(v, p.posto), t)
		return
