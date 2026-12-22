class_name Squadriglia
extends RefCounted
## Una squadriglia: capo, sezioni (quattro), coppie (due); formazione, ordini, stati, passaggio del comando.
## Ordine di un passo: aggiorna() (o Coordinatore.aggiorna) → PilotaIA.decidi per chi è libero → anticollisione().
## passo() fa aggiorna() e anticollisione() insieme. Il giocatore non riceve mai intenti.

enum Stato { CROCIERA, AVVICINAMENTO, ATTACCO, SCIOLTA, RICONGIUNGIMENTO, RIENTRO }
## stesso ordine di ORDINE in gregari.js
enum Ordine { COVER, ATTACK, FORM_UP, MY_TARGET, BREAK, GO_HOME }

const NOMI_ORDINE: Array[String] = ["COVER", "ATTACK", "FORM UP", "MY TARGET", "BREAK", "GO HOME"]
const CERCA: float = 3500.0       ## ATTACK e MY TARGET: entro quanto si guarda
const COPRE: float = 900.0        ## COVER: si attaccano i nemici entro questa distanza dal capo
const CODA: float = 1300.0        ## chi ha il capo in coda entro questa distanza ha la precedenza
const VICINO_BREAK: float = 900.0
const ROLLIO_CAPO: float = 0.45   ## rad/s: con che rapidità il capo da solo cambia bancata
const RESPIRO: float = 1.2        ## m/s²: quanto il capo lascia accelerare o frenare il gregario più fuori
const SOTTO_CHI_GIOCA: float = 120.0   ## m
const GUARDA: int = 30            ## ogni quanti passi si riguardano i bersagli

var membri: Array[Aereo] = []                  ## in ordine di grado: l'indice è il posto in formazione
var tenute: Array[Formazione.Tenuta] = []
var libero: PackedByteArray = PackedByteArray()      ## 1 = fuori formazione, decide PilotaIA
var comandato: PackedByteArray = PackedByteArray()   ## 1 = l'intento lo scrive il Coordinatore
var bersaglio: PackedInt32Array = PackedInt32Array()
var capo: Aereo = null
var formazione: Formazione = null
var nome_formazione: StringName = &"finger_four"
var apertura: float = 12.0
var stato: Stato = Stato.CROCIERA
var ordine: Ordine = Ordine.COVER
var del_giocatore: bool = false
var iniziali: int = 0

var meta: Vector3 = Vector3.ZERO
var ha_meta: bool = false
var discesa: float = 0.12           ## quanto ripido scende al massimo il capo (seno dell'angolo)
var base: Vector3 = Vector3.ZERO
var vel_crociera: float = 90.0
var quota_massima: float = INF   ## m sul mare sopra cui chi combatte non si arrampica (la battaglia infinita resta sotto le nuvole); insegue più su solo chi gioca
var quota_minima: float = 30.0    ## m sul suolo sotto cui nessuno della squadriglia scende
var mondo: MondoSim = null        ## chi crea la squadriglia lo dà se sotto c'è terra: senza, sotto è tutto mare
var vel_min: float = 55.0
var vel_max: float = 145.0
var bancata_virata: float = 30.0 * Numeri.GRADI
var serra: float = 1.0            ## 1 = distanze normali, 0,7 = i bombardieri serrano
var eventi: Array[StringName] = []   ## rari: radio, grafica, prove. Chi li legge li svuota

var passi: int = 0
var tempo: float = 0.0
var virata: float = 0.0           ## rad/s del capo, + = a destra
var specchio: float = 1.0         ## -1 dopo un cambio di lato

var _caso: Caso = Caso.new(1)
var _esperienza: float = 0.5
var _rotta: Vector3 = Vector3.FORWARD
var _bancata_dichiarata: float = 0.0
var _virata_somma: float = 0.0
var _dritto: float = 0.0
var _incrociato: bool = false
var _thach: float = -1.0          ## secondi dall'inizio della tessitura, < 0 = no
var _thach_pos: Vector3 = Vector3.ZERO
var _thach_avanzo: float = 0.7  ## quanto avanza la tessitura: poco se c'è qualcuno in coda (virate quasi di 90°)
var _thach_dir: Vector3 = Vector3.FORWARD
var _guida_rientro: Aereo = null


func _init(seme: int = 1, esperienza: float = 0.5) -> void:
	_caso = Caso.new(seme)
	_esperienza = esperienza


func aggiungi(a: Aereo) -> void:
	membri.append(a)
	var t: Formazione.Tenuta = Formazione.Tenuta.new()
	t.semina(_caso, _esperienza)
	tenute.append(t)
	libero.append(0)
	comandato.append(0)
	bersaglio.append(-1)
	iniziali += 1
	if a.giocatore:
		del_giocatore = true
	if capo == null or a.giocatore:
		if a.giocatore and capo != null:
			# il giocatore è sempre il capo
			var i: int = membri.size() - 1
			membri.remove_at(i)
			membri.insert(0, a)
		capo = a
		_rotta = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
		apertura = Formazione.apertura_di(a.tipo)


## sceglie la formazione (vedi Formazione.crea); con subito=true i posti sono già quelli, senza spostamento dolce
func disponi(nome: StringName, subito: bool = false) -> void:
	nome_formazione = nome
	formazione = Formazione.crea(nome, membri.size(), apertura)
	specchio = 1.0
	if subito:
		for i: int in membri.size():
			tenute[i].metti(formazione.avanti[i], formazione.destra[i], formazione.su[i])


## mette tutti (meno il capo) esattamente al loro posto: per la partenza
func schiera() -> void:
	var f: Vector3 = Vector3(capo.vel.x, 0.0, capo.vel.z).normalized()
	var r: Vector3 = f.cross(Vector3.UP)
	for i: int in range(1, membri.size()):
		var p: Vector3 = capo.pos + r * tenute[i].destra + f * tenute[i].avanti + Vector3(0.0, tenute[i].su, 0.0)
		membri[i].metti(p, capo.vel, capo.vel.length())


func indice(a: Aereo) -> int:
	return membri.find(a)


## il compagno di coppia (0-1, 2-3, ...), null se non c'è
func compagno(i: int) -> Aereo:
	var j: int = i ^ 1
	return membri[j] if j < membri.size() else null


func sezione(i: int) -> int:
	return i / 4


## un ordine, come il pulsante di gregari.js. `punto` è la base (GO HOME) e `chi` l'id del bersaglio indicato
func ordina(o: Ordine, tutti: Array[Aereo], chi: int = -1) -> void:
	ordine = o
	_thach = -1.0
	ha_meta = ha_meta and not del_giocatore
	eventi.append(&"ordine")
	for i: int in membri.size():
		libero[i] = 0
		comandato[i] = 0
		bersaglio[i] = -1
	match o:
		Ordine.FORM_UP, Ordine.COVER:
			stato = Stato.RICONGIUNGIMENTO
		Ordine.GO_HOME:
			stato = Stato.RIENTRO
		Ordine.BREAK:
			stato = Stato.SCIOLTA
			for i: int in membri.size():
				libero[i] = 1 if not membri[i].giocatore else 0
		_:
			stato = Stato.ATTACCO
	if o == Ordine.ATTACK or o == Ordine.MY_TARGET:
		if chi < 0 and o == Ordine.MY_TARGET:
			chi = _davanti_al_capo(tutti)
		_scegli_bersagli(tutti, chi)


## tutti al punto indicato: il capo (se è del computer) ci gira sopra, gli altri lo intercettano
func ricongiungi(punto: Vector3) -> void:
	meta = punto
	ha_meta = true
	stato = Stato.RICONGIUNGIMENTO
	ordine = Ordine.FORM_UP if del_giocatore else Ordine.COVER
	_thach = -1.0
	for i: int in membri.size():
		libero[i] = 0
		comandato[i] = 0
		bersaglio[i] = -1
	eventi.append(&"ricongiungersi")


## rompere la formazione: ognuno per sé
func sciogli() -> void:
	stato = Stato.SCIOLTA
	_thach = -1.0
	for i: int in membri.size():
		libero[i] = 1 if not membri[i].giocatore else 0
	eventi.append(&"sciolta")


## Thach weave: due sezioni (o due aerei) si incrociano di continuo lungo la rotta, passando ognuna sulla coda dell'altra
func tessi(rotta: Vector3) -> void:
	if membri.size() < 2 or _thach >= 0.0:
		return
	_thach = 0.0
	_thach_avanzo = 0.7
	_thach_dir = Vector3(rotta.x, 0.0, rotta.z).normalized()
	_thach_pos = capo.pos
	stato = Stato.CROCIERA
	for i: int in membri.size():
		libero[i] = 0
		comandato[i] = 0
	eventi.append(&"thach")


func tesse() -> bool:
	return _thach >= 0.0


func smetti_di_tessere() -> void:
	_thach = -1.0


func errore_medio() -> float:
	var s: float = 0.0
	var n: int = 0
	for i: int in membri.size():
		if membri[i] != capo and membri[i].vivo:
			s += tenute[i].errore
			n += 1
	return s / n if n else 0.0


func passo(dt: float, tutti: Array[Aereo]) -> void:
	aggiorna(dt, tutti)
	anticollisione(tutti)


func anticollisione(tutti: Array[Aereo]) -> void:
	for a: Aereo in membri:
		if a.vivo and not a.giocatore:
			Formazione.evita(a, tutti, apertura)
			_suolo(a)
			if quota_massima < INF:
				_tetto(a, tutti)


## duelli bassi: vicino a `quota_massima` il muso non sale più, sopra scende piano. Se chi gioca è andato più in alto il limite sta sotto di lui, così lo
## si insegue e lo si riporta giù
func _tetto(a: Aereo, tutti: Array[Aereo]) -> void:
	var tetto: float = quota_massima
	for o: Aereo in tutti:
		if o.giocatore and o.vivo:
			tetto = maxf(tetto, o.pos.y - SOTTO_CHI_GIOCA)
			break
	var sale: float = clampf((tetto - a.pos.y - a.vel.y * 2.5) / 250.0, -0.3, 1.0)
	if a.intento.dir.y > sale:
		a.intento.dir.y = sale
		a.intento.dir = a.intento.dir.normalized()


func _suolo(a: Aereo) -> void:
	# mai dentro il mare o una collina: sotto quota_minima il muso va almeno in piano (i siluranti a 30 m restano livellati)
	var minimo: float = quota_minima
	if mondo != null:
		minimo += maxf(mondo.quota_suolo(a.pos.x, a.pos.z), mondo.quota_suolo(a.pos.x + a.vel.x * 5.0, a.pos.z + a.vel.z * 5.0))
	var q: float = a.pos.y + a.vel.y * 5.0
	if q < minimo and a.intento.dir.y < 0.2:
		a.intento.dir.y = clampf((minimo - q) / 60.0, 0.02, 0.35)
		a.intento.bancata = NAN
		a.intento.dir = a.intento.dir.normalized()


func aggiorna(dt: float, tutti: Array[Aereo]) -> void:
	passi += 1
	tempo += dt
	_togli_caduti()
	if capo == null:
		return
	if formazione == null or formazione.avanti.size() != membri.size():
		disponi(nome_formazione, true)
	for a: Aereo in membri:
		a.intento.quota_minima = minf(quota_minima, 90.0)
		a.intento.freni_picchiata = false
	_virata_del_capo(dt)
	if (ordine != Ordine.COVER or del_giocatore) and passi % GUARDA == int(capo.id) % GUARDA:
		_riguarda(tutti)
	if stato == Stato.RICONGIUNGIMENTO and passi % GUARDA == 0 and _tutti_a_posto(80.0):
		stato = Stato.CROCIERA
		eventi.append(&"ricongiunti")
	if _thach >= 0.0:
		_passo_thach(dt, tutti)
		_istruisci_piloti()
		return
	if not capo.giocatore and libero[0] == 0 and comandato[0] == 0:
		_comanda_capo(dt)
	_guida_rientro = null
	for i: int in membri.size():
		var a: Aereo = membri[i]
		if a == capo or a.giocatore:
			continue
		if libero[i]:
			_libero(i, tutti)
		elif comandato[i] == 0:
			if ordine == Ordine.GO_HOME and del_giocatore:
				_rientro_senza_capo(i, dt)
			else:
				_in_formazione(i, dt)
	if capo != null and not capo.giocatore and libero[0]:
		_libero(0, tutti)
	_istruisci_piloti()


## i campi che PilotaIA legge (ordine, capo, compagno, bersaglio_assegnato, libero). Scritti con set(): chi non ha un
## pilota, o ha un altro cervello, non ne risente. PilotaIA.decidi va chiamata dopo aggiorna() (anche dopo il Coordinatore,
## che richiama _istruisci_piloti) e prima di anticollisione().
func _istruisci_piloti() -> void:
	for i: int in membri.size():
		var a: Aereo = membri[i]
		if a.pilota == null:
			continue
		var c: Aereo = compagno(i)
		var sciolto: bool = libero[i] == 1
		# chi è minacciato o guasto chiede di uscire: si concede, tranne con FORM UP e GO HOME
		if not sciolto and comandato[i] == 0 and ordine != Ordine.FORM_UP and ordine != Ordine.GO_HOME and a.pilota.get(&"chiede_sgancio") == true:
			sciolto = true
		a.pilota.set(&"libero", sciolto)
		a.pilota.set(&"ordine", (&"attacca" if bersaglio[i] >= 0 else &"") if sciolto else &"formazione")
		a.pilota.set(&"capo", capo.id if capo != a else -1)
		a.pilota.set(&"compagno", c.id if c != null else -1)
		a.pilota.set(&"bersaglio_assegnato", bersaglio[i] if sciolto else -1)


## sceglie la meta del capo e passa allo stato di avvicinamento (con una formazione da combattimento, se indicata)
func avvicina(punto: Vector3, nome: StringName = &"") -> void:
	meta = punto
	ha_meta = true
	stato = Stato.AVVICINAMENTO
	if nome != &"" and nome != nome_formazione:
		disponi(nome)


func _togli_caduti() -> void:
	var caduto_capo: bool = false
	var cambiato: bool = false
	var i: int = membri.size() - 1
	while i >= 0:
		if not membri[i].vivo:
			caduto_capo = caduto_capo or membri[i] == capo
			membri.remove_at(i)
			tenute.remove_at(i)
			libero.remove_at(i)
			comandato.remove_at(i)
			bersaglio.remove_at(i)
			cambiato = true
		i -= 1
	if not cambiato:
		return
	if caduto_capo:
		if membri.is_empty():
			capo = null
			return
		# il comando passa al capo della seconda coppia, se c'è (era il capo sezione), se no al primo rimasto
		var n: int = 0
		for k: int in membri.size():
			if membri[k].giocatore:
				n = k
				break
			if membri.size() >= 3 and k == 1:
				n = k
		_promuovi(n)
		eventi.append(&"nuovo_capo")
	if formazione != null:
		formazione = Formazione.crea(nome_formazione, membri.size(), apertura)
		# si riparte da dove ci si trova: il posto si sposta poi dolcemente verso quello nuovo
		var f: Vector3 = Vector3(capo.vel.x, 0.0, capo.vel.z).normalized()
		var r: Vector3 = f.cross(Vector3.UP)
		for k: int in membri.size():
			var d: Vector3 = membri[k].pos - capo.pos
			if membri[k] != capo and d.length() < 400.0:
				tenute[k].metti(d.dot(f), d.dot(r), d.y)
		eventi.append(&"ricomposta")


func _promuovi(k: int) -> void:
	var a: Aereo = membri[k]
	var t: Formazione.Tenuta = tenute[k]
	var l: int = libero[k]
	var b: int = bersaglio[k]
	var c: int = comandato[k]
	membri.remove_at(k)
	tenute.remove_at(k)
	libero.remove_at(k)
	bersaglio.remove_at(k)
	comandato.remove_at(k)
	membri.insert(0, a)
	tenute.insert(0, t)
	libero.insert(0, l)
	bersaglio.insert(0, b)
	comandato.insert(0, c)
	t.metti(0.0, 0.0, 0.0)
	capo = a
	if a.vel.length_squared() > 1.0:
		_rotta = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
	virata = 0.0


func _virata_del_capo(dt: float) -> void:
	var h: Vector3 = Vector3(capo.vel.x, 0.0, capo.vel.z)
	if h.length_squared() < 1.0:
		return
	h = h.normalized()
	var ora: float = (_rotta.x * h.z - _rotta.z * h.x) / dt
	virata += (clampf(ora, -0.6, 0.6) - virata) * 0.2
	_rotta = h
	# cambio di lato: dopo 75° di virata nella stessa direzione, una volta per virata
	if absf(virata) > 0.035:
		_virata_somma += virata * dt
		_dritto = 0.0
	else:
		_dritto += dt
		if _dritto > 3.0:
			_virata_somma = 0.0
			_incrociato = false
	if not _incrociato and absf(_virata_somma) > 1.3 and formazione.incrocio and not del_giocatore:
		_incrociato = true
		specchio = -specchio
		for i: int in range(1, tenute.size()):
			tenute[i].attesa = 2.5
		eventi.append(&"cambio_lato")


func _comanda_capo(dt: float) -> void:
	var it: Intento = capo.intento
	var r: Vector3 = _rotta.cross(Vector3.UP)
	var voluta: float = 0.0
	# da buon capo entra ed esce di virata tanto più piano quanto più è larga la formazione: chi è fuori deve cambiare
	# velocità di (g/v)·lato·bancata, e il motore e la frenata sono quelli che sono
	var largo: float = 1.0
	if formazione != null:
		for i: int in formazione.destra.size():
			largo = maxf(largo, absf(formazione.destra[i]) * serra)
	var passo_v: float = maxf(capo.vel.length(), 40.0)
	var rollio: float = minf(ROLLIO_CAPO, RESPIRO * passo_v / (Numeri.G * largo))
	var salita: float = 0.0
	var v: float = vel_crociera
	var dove: Vector3 = base if stato == Stato.RIENTRO else meta
	if ha_meta or stato == Stato.RIENTRO:
		var d: Vector3 = dove - capo.pos
		var lontano: float = Vector3(d.x, 0.0, d.z).length()
		salita = clampf(d.y / 600.0, -discesa, 0.12)
		if lontano > 600.0:
			var err: float = Numeri.arcotan2(d.dot(r), d.dot(_rotta))
			voluta = clampf(err * 1.8, -bancata_virata, bancata_virata)
			# chi rolla piano comincia a uscire prima: nel tempo di rimettersi in piano la rotta gira ancora
			var tetto: float = sqrt(2.0 * rollio * absf(err) * passo_v / Numeri.G)
			voluta = clampf(voluta, -tetto, tetto)
		else:
			voluta = bancata_virata * 0.8      # sul punto: ci gira sopra
	# il capo dichiara la bancata, con calma: i gregari la copiano nello stesso momento
	_bancata_dichiarata += clampf(voluta - _bancata_dichiarata, -rollio * dt, rollio * dt)
	var b: float = _bancata_dichiarata
	# si vira di sola inclinazione: il muso chiesto è dove lo porta, in questo passo, la bancata che ha davvero. Con una
	# direzione più di lato la pedaliera lo farebbe girare di scatto (0,3 rad/s in entrata e in uscita), più di quanto un
	# gregario possa seguire; con la rotta di adesso lo terrebbe dritto
	var w: float = Numeri.G * Numeri.sen(capo.bancata) / Numeri.coseno(capo.bancata) / passo_v
	it.dir = (_rotta + r * (w * dt) + Vector3(0.0, salita, 0.0)).normalized()
	# col muso lontano dalla salita voluta (dopo una schivata) prima ci si rimette: a bancata imposta il muso non si corregge
	var piatto: bool = absf(b) <= 0.02 or absf(capo.vel.y / passo_v - salita) > 0.2
	it.bancata = NAN if piatto else b
	it.ali_livellate = absf(b) <= 0.02
	it.virata_max = 1.0
	it.fuoco = false
	it.bersaglio = -1
	it.nota = &"capo"
	# aspetta chi è rimasto indietro
	if stato == Stato.RICONGIUNGIMENTO:
		v -= 8.0
	it.vel = v


func _in_formazione(i: int, dt: float) -> void:
	var a: Aereo = membri[i]
	var t: Formazione.Tenuta = tenute[i]
	var lato: float = specchio
	var av: float = formazione.avanti[i] * serra
	var de: float = formazione.destra[i] * serra * lato
	var alto: float = formazione.su[i] * serra
	# nel cambio di lato ognuno scende a una quota sua finché non è passato
	if _incrociato and absf(de - t.destra) > apertura:
		alto -= 1.6 * apertura * i
		av -= 0.6 * apertura * i
	t.verso(av, de, alto, dt)
	var it: Intento = a.intento
	it.fuoco = false
	it.bersaglio = -1
	# lontani dal proprio posto (non dal capo: le colonne sono lunghe) si va d'intercetto
	var f: Vector3 = Vector3(capo.vel.x, 0.0, capo.vel.z).normalized()
	var dove: Vector3 = capo.pos + f * t.avanti + f.cross(Vector3.UP) * t.destra + Vector3(0.0, t.su, 0.0)
	if (dove - a.pos).length_squared() > 350.0 * 350.0:
		_intercetta(a, capo.pos, capo.vel, t)
		return
	var rif: float = capo.bancata
	if not capo.giocatore and not is_nan(capo.intento.bancata):
		rif = capo.intento.bancata
	Formazione.guida(a, capo.pos, capo.vel, virata, t, rif, tempo, vel_min, vel_max, formazione.livellata)
	it.nota = &"formazione"


## ricongiungimento da lontano: si punta dove il posto SARÀ, con la velocità di chiusura che cala avvicinandosi
func _intercetta(a: Aereo, rp: Vector3, rv: Vector3, t: Formazione.Tenuta) -> void:
	var f: Vector3 = Vector3(rv.x, 0.0, rv.z).normalized()
	var r: Vector3 = f.cross(Vector3.UP)
	var posto: Vector3 = rp + r * t.destra + f * t.avanti + Vector3(0.0, t.su, 0.0)
	var d: Vector3 = posto - a.pos
	var lontano: float = d.length()
	t.errore = lontano
	d.y -= clampf((lontano - 300.0) * 0.05, 0.0, 30.0)     # si arriva da un po' sotto
	var va: float = clampf(rv.length() + clampf(lontano * 0.12, 8.0, 60.0), vel_min, vel_max)
	var qa: float = rv.length_squared() - va * va
	var qb: float = 2.0 * d.dot(rv)
	var qc: float = d.length_squared()
	var tc: float = 0.0
	if absf(qa) > 1.0:
		var disc: float = qb * qb - 4.0 * qa * qc
		if disc > 0.0:
			tc = clampf((-qb - sqrt(disc)) / (2.0 * qa), 0.0, 40.0)
	a.intento.dir = (d + rv * tc).normalized()
	a.intento.vel = va
	a.intento.virata_max = 1.4
	a.intento.bancata = NAN
	a.intento.ali_livellate = false
	a.intento.nota = &"ricongiungimento"


## GO HOME con il giocatore capo: il primo gregario guida verso la base, gli altri gli si mettono accanto
func _rientro_senza_capo(i: int, dt: float) -> void:
	var a: Aereo = membri[i]
	a.intento.fuoco = false
	a.intento.bersaglio = -1
	if _guida_rientro == null:
		_guida_rientro = a
		var d: Vector3 = base - a.pos
		var lontano: float = Vector3(d.x, 0.0, d.z).length()
		if lontano < 700.0:
			d = Vector3(-d.z, d.y, d.x) + d * 0.2      # sopra la base si gira in tondo
		d.y = clampf(d.y, -lontano * 0.12 - 40.0, lontano * 0.12 + 40.0)
		a.intento.dir = d.normalized()
		a.intento.vel = vel_crociera
		a.intento.bancata = NAN
		a.intento.nota = &"rientro"
		return
	var g: Aereo = _guida_rientro
	var t: Formazione.Tenuta = tenute[i]
	t.verso(-3.0 * apertura * (i - 1), 4.0 * apertura * (1.0 if i % 2 == 0 else -1.0), 0.0, dt)
	if (g.pos - a.pos).length_squared() > 350.0 * 350.0:
		_intercetta(a, g.pos, g.vel, t)
	else:
		Formazione.guida(a, g.pos, g.vel, 0.0, t, g.bancata, tempo, vel_min, vel_max, false)
	a.intento.nota = &"rientro"


func _passo_thach(dt: float, tutti: Array[Aereo]) -> void:
	_thach += dt
	# chi tesse avanza più piano di quanto vola; con un inseguitore le virate si fanno quasi ad angolo retto, così il
	# compagno se lo ritrova davanti al muso
	var minacciati: bool = false
	for a: Aereo in membri:
		for o: Aereo in tutti:
			if o.vivo and o.squadra != a.squadra and in_coda(o, a, 700.0):
				minacciati = true
	_thach_avanzo += clampf((0.3 if minacciati else 0.7) - _thach_avanzo, -0.08 * dt, 0.08 * dt)
	var v: float = vel_crociera * _thach_avanzo
	_thach_pos += _thach_dir * v * dt
	var meta_t: float = 22.0                       # periodo, s
	var om: float = Numeri.DUE_PI / meta_t
	var mezzo: float = 250.0                      # fonti: distanti un «diametro tattico» (2 raggi di virata)                       # metà della distanza fra le due sezioni, m
	var coda: float = 70.0                         # di quanto passa dietro chi incrocia
	var k: float = clampf(_thach / 8.0, 0.0, 1.0)
	var coppie: bool = membri.size() >= 4
	for i: int in membri.size():
		var a: Aereo = membri[i]
		if a.giocatore:
			# il giocatore fa da riferimento: la tessitura segue lui
			_thach_pos = a.pos
			continue
		var s: int = (i / 2) % 2 if coppie else i % 2
		var gregario: int = i % 2 if coppie else i / 2
		var segno: float = 1.0 if s == 0 else -1.0
		var tm: float = _thach - 1.0 * gregario
		var c: float = Numeri.coseno(om * tm)
		var sn: float = Numeri.sen(om * tm)
		var t: Formazione.Tenuta = tenute[i]
		var de: float = segno * mezzo * c * k
		var av: float = -segno * coda * sn * k - 45.0 * gregario
		var alto: float = -30.0 * s + 8.0 * gregario
		t.v_destra = -segno * mezzo * om * sn * k
		t.v_avanti = -segno * coda * om * c * k
		t.destra = de
		t.avanti = av
		t.su = alto
		t.v_su = 0.0
		var rv: Vector3 = _thach_dir * v
		Formazione.guida(a, _thach_pos, rv, 0.0, t, 0.0, tempo, vel_min, vel_max, false)
		a.intento.virata_max = 1.6
		a.intento.fuoco = false
		a.intento.bersaglio = -1
		a.intento.nota = &"thach"
		# la ragione della tessitura: chi incrocia spara a chi sta in coda al compagno, se gli passa davanti al muso
		for o: Aereo in tutti:
			if not o.vivo or o.squadra == a.squadra:
				continue
			var d: Vector3 = o.pos - a.pos
			var l: float = d.length()
			if l > 550.0 or l < 1.0 or a.avanti().dot(d) < 0.94 * l:
				continue
			a.intento.bersaglio = o.id
			var mira: Vector3 = (a.pilota as PilotaIA).mira(a, o, true) if a.pilota is PilotaIA else d / l
			a.intento.dir = mira
			a.intento.fuoco = a.avanti().dot(mira) > 0.9985
			break


# ---- bersagli ----

static func per_id(tutti: Array[Aereo], id: int) -> Aereo:
	for o: Aereo in tutti:
		if o.id == id:
			return o
	return null


func _davanti_al_capo(tutti: Array[Aereo]) -> int:
	var meglio: int = -1
	var dm: float = 0.9
	var f: Vector3 = capo.avanti()
	for o: Aereo in tutti:
		if not o.vivo or o.squadra == capo.squadra:
			continue
		var d: Vector3 = o.pos - capo.pos
		var l: float = d.length()
		if l > CERCA or l < 1.0:
			continue
		var al: float = f.dot(d) / l
		if al > dm:
			dm = al
			meglio = o.id
	return meglio


## o è in coda al capo: vicino, dietro di lui, col muso su di lui
static func in_coda(o: Aereo, preda: Aereo, portata: float) -> bool:
	var d: Vector3 = preda.pos - o.pos
	var l: float = d.length()
	if l > portata or l < 1.0:
		return false
	return o.avanti().dot(d) / l > 0.9 and preda.avanti().dot(d) > 0.0


# uno per ciascun gregario; con un bersaglio indicato vanno tutti lì, se no non tutti sullo stesso
func _scegli_bersagli(tutti: Array[Aereo], indicato: int) -> void:
	for i: int in membri.size():
		var a: Aereo = membri[i]
		if a.giocatore:
			continue
		var id: int = indicato if indicato >= 0 and per_id(tutti, indicato) != null and per_id(tutti, indicato).vivo else -1
		if id < 0:
			var dm: float = CERCA
			for o: Aereo in tutti:
				if not o.vivo or o.squadra == a.squadra:
					continue
				var d: float = (o.pos - a.pos).length()
				if d >= dm:
					continue
				for k: int in membri.size():
					if k != i and bersaglio[k] == o.id:
						d += 700.0
				if d < dm:
					dm = d
					id = o.id
		bersaglio[i] = id
		libero[i] = 1 if id >= 0 else 0


func _riguarda(tutti: Array[Aereo]) -> void:
	match ordine:
		Ordine.ATTACK, Ordine.MY_TARGET:
			var serve: bool = false
			var indicato: int = -1
			for i: int in membri.size():
				if membri[i].giocatore:
					continue
				var b: Aereo = per_id(tutti, bersaglio[i]) if bersaglio[i] >= 0 else null
				if b != null and b.vivo:
					if ordine == Ordine.MY_TARGET:
						indicato = b.id
				else:
					bersaglio[i] = -1
					libero[i] = 0
					serve = true
			if serve:
				_scegli_bersagli(tutti, indicato)
		Ordine.BREAK:
			for i: int in membri.size():
				var a: Aereo = membri[i]
				if a.giocatore:
					continue
				var dm: float = VICINO_BREAK
				bersaglio[i] = -1
				for o: Aereo in tutti:
					if o.vivo and o.squadra != a.squadra and (o.pos - a.pos).length() < dm:
						dm = (o.pos - a.pos).length()
						bersaglio[i] = o.id
		Ordine.COVER:
			# coprono il capo: chi l'ha in coda ha la precedenza, poi il più vicino a lui
			var meglio: Aereo = null
			var dm: float = CODA
			for o: Aereo in tutti:
				if not o.vivo or o.squadra == capo.squadra:
					continue
				var d: float = (o.pos - capo.pos).length()
				if in_coda(o, capo, CODA):
					d *= 0.1
				elif d > COPRE:
					continue
				if d < dm:
					dm = d
					meglio = o
			for i: int in membri.size():
				if membri[i] == capo:
					continue
				var prima: int = libero[i]
				libero[i] = 1 if meglio != null else 0
				bersaglio[i] = meglio.id if meglio != null else -1
				if prima == 0 and meglio != null and i == 1:
					eventi.append(&"copertura_coda" if in_coda(meglio, capo, CODA) else &"avvistato")


func _tutti_a_posto(entro: float) -> bool:
	for i: int in membri.size():
		if membri[i] != capo and libero[i] == 0 and tenute[i].errore > entro:
			return false
	return true


# chi è libero: un inseguimento semplice, che PilotaIA (se c'è) sostituisce; senza bersaglio ci si allarga
func _libero(i: int, tutti: Array[Aereo]) -> void:
	var a: Aereo = membri[i]
	var b: Aereo = per_id(tutti, bersaglio[i]) if bersaglio[i] >= 0 else null
	if b != null and b.vivo:
		insegui(a, b, vel_min, vel_max)
		return
	var r: Vector3 = _rotta.cross(Vector3.UP)
	var lato: float = 1.0 if i % 2 == 0 else -1.0
	a.intento.dir = (_rotta + r * lato * clampf(1.0 - (a.pos - capo.pos).length() / 500.0, 0.0, 1.0)
			+ Vector3(0.0, 0.05 * lato, 0.0)).normalized()
	a.intento.vel = vel_crociera
	a.intento.bancata = NAN
	a.intento.ali_livellate = false
	a.intento.fuoco = false
	a.intento.bersaglio = -1
	a.intento.nota = &"sciolta"


## inseguimento con anticipo; da vicinissimo si passa sopra invece di speronare
static func insegui(a: Aereo, b: Aereo, v_min: float, v_max: float) -> void:
	var d: Vector3 = b.pos - a.pos
	var l: float = maxf(d.length(), 1.0)
	var mira: Vector3 = d + b.vel * minf(l / 750.0, 3.0)
	if l < 90.0 and a.avanti().dot(d) > 0.4 * l:
		mira.y += 55.0
	a.intento.dir = mira.normalized()
	a.intento.vel = clampf(b.vel.length() + clampf((l - 220.0) * 0.12, -15.0, 40.0), v_min, v_max)
	a.intento.virata_max = 1.3
	a.intento.bancata = NAN
	a.intento.ali_livellate = false
	a.intento.bersaglio = b.id
	a.intento.fuoco = l < 520.0 and a.avanti().dot(d) / l > 0.985
	a.intento.nota = &"attacco"
