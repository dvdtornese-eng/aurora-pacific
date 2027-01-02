class_name Inseguimento
extends RefCounted
## Il duello in coda. 23/12, Davide: «l'aereo avversario deve andare alla mia velocità, non deve rallentare troppo quando l'ho colpito e mi
## arriva addosso; e quando lo aggancio da dietro dammi la soddisfazione del dogfighting di inseguimento».
##  - il caccia che chi gioca ha davanti (o che ha appena colpito) va al passo suo: Aereo.passo_coda, che VoloLontano tiene anche col
##    motore colpito e in virata stretta;
##  - il suo pilota lo sa (PilotaIA.dietro) e invece di andarsene fa le figure da seguire (Manovre.DANZA);
##  - colpito, non torna indietro addosso a chi gioca: gli passa di lato (scansa);
##  - abbattuto davanti, il relitto scarta via (scarta);
##  - nella Battaglia aperta anche chi scorta, mitraglia o gira di pattuglia lascia l'ordine se chi gioca gli sta dietro (rompe);
##  - e lì il duello è ravvicinato (Davide, 29/12): alcuni caccia sono «suoi», tornano quando si allontanano, chi aspetta il turno gli gira
##    attorno, e nessuno di loro se ne va finché è in volo (_scegli_suoi, _stai_addosso).
## Vale solo col volo semplice: chi ha scelto il «Realistico» ha davanti la battaglia di prima.
## «Nella Battaglia aperta» vuol dire con Battaglia.duello_ravvicinato: lì è sempre acceso, una missione lo chiede con regole["duello_ravvicinato"].
## Il duello vivo, molto ravvicinato, è della Battaglia aperta, o di una missione con
## regole["duello_vivo"]: i suoi numeri stanno in dati/volo/duello.json, parte «inseguimento».

const ENTRA_M: float = 750.0        ## m: da qui il pilota si accorge di averlo dietro
const RESTA_M: float = 1100.0       ## m: fin qui l'inseguimento continua
const ENTRA_COS: float = 0.75       ## davanti al muso di chi gioca (41 gradi)
const RESTA_COS: float = 0.4        ## …poi si può girare di più prima di perderlo (66 gradi)
const STESSA_VIA: float = 0.1       ## coseno fra le due rotte: chi viene contro non si sta inseguendo
const TIENE_S: float = 2.0          ## s dopo averlo perso: si gira, si riaggancia, lui è ancora lì
const COLPITO_S: float = 10.0       ## s dopo l'ultimo colpo in cui tiene il passo comunque

## il passo di chi è inseguito, sulla crociera di chi gioca: scendendo lo segue un po', col TURBO lo si raggiunge
const PASSO_MIN: float = 0.93
const PASSO_MAX: float = 1.15
const VICINO_M: float = 170.0       ## più addosso di così, lui allunga: non lo si tampona
const LONTANO_M: float = 330.0      ## più indietro di così, lui aspetta
const VICINO_APERTA_M: float = 170.0   ## col duello ravvicinato della campagna; il duello vivo tiene i suoi in duello.json
const LONTANO_APERTA_M: float = 230.0
const ALLUNGA: float = 0.2          ## m/s per metro
const ASPETTA: float = 0.05
const ALLUNGA_MAX: float = 18.0
const ASPETTA_MAX: float = 12.0

const SCANSA_M: float = 700.0       ## m: inseguito o colpito e rivolto verso chi gioca, da qui si sposta
const URTO_M: float = 450.0         ## m: chiunque altro si sposta solo se, entro
const URTO_S: float = 3.0           ## s, gli passerebbe
const URTO_LARGO: float = 45.0      ## m più vicino di così
const TAMPONA_M: float = 160.0      ## m: chi sta per urtare chi gioca (o per essere urtato da dietro) si sposta
const TAMPONA_LARGO: float = 28.0
const RELITTO_M: float = 450.0
const RELITTO_LATO: float = 20.0    ## m/s con cui un abbattuto lascia la linea di volo di chi gioca
const RELITTO_GIU: float = 5.0

## chi ha un ordine da eseguire se ne accorge quando chi gioca punta proprio lui, non ogni volta che gli passa davanti
const PUNTATO_M: float = 600.0
const PUNTATO_COS: float = 0.94     ## 20 gradi attorno al muso di chi gioca
const PUNTATO_S: float = 0.6        ## s di fila col muso su di lui

## il duello ravvicinato della Battaglia aperta
const SUOI: int = 3                  ## caccia nemici che stanno con chi gioca: due lo attaccano (Battaglia._turni), il terzo aspetta
const CHIAMA_M: float = 7000.0       ## m: fin qui si va a prendere chi manca
const MOLLA_M: float = 9000.0        ## m: oltre, non è più dei suoi
const TORNA_M: float = 650.0         ## m: più lontano di così torna verso di lui
const GIRO_M: float = 180.0          ## m: il punto a cui mira chi aspetta il turno; girando largo finisce fra 500 e 650 (da 300, fra tante navi, finiva a 717)
## col duello vivo chi aspetta il turno fa la giostra: va avanti, si volta e gli viene incontro;
## in campagna gira lì attorno
const STACCHI: Array[int] = [5, 1, 3]   ## posti in Manovre.FIGURE: rottura, cabrata, botte
const RITORNO: float = 1.3           ## volte la crociera di chi gioca, tornando
const RITORNO_LONTANO: float = 1.8   ## e da oltre FUORI_VISTA_M, dove è un puntino
const FUORI_VISTA_M: float = 1300.0

var accesa: bool = true             ## spenta: la battaglia di prima (serve alle prove, per misurare la differenza)
var quanti: int = SUOI              ## una missione può volerne meno (regole «duello_suoi»)
var chiama_m: float = CHIAMA_M      ## e andare a prendere solo chi è già vicino (regole «duello_chiama_m»)
var _puntato: int = -1              ## il caccia nemico più vicino al muso di chi gioca, e da quanti passi
var _puntato_da: int = 0
var _sciolti: Dictionary[int, bool] = {}   ## chi ha lasciato il suo ordine perché inseguito: finito l'inseguimento, lo riprende
var suoi: Dictionary[int, bool] = {}       ## i caccia nemici del duello ravvicinato
var incontro: Dictionary[int, bool] = {}   ## chi di loro gli sta venendo incontro
## chi gioca inquadra un caccia o gli spara e parte il duello: id -> passo fin cui ci resta
var ingaggiati: Dictionary[int, int] = {}
var _inquadrato: int = -1          ## il caccia più vicino al muso di chi gioca, e da quanti passi
var _inquadrato_da: int = 0
var stacco_fino: Dictionary[int, int] = {}   ## chi nel duello sta facendo uno stacco secco, fino a che passo
var _sparato: Dictionary[int, int] = {}      ## sotto il fuoco: fino a che passo dura lo scarto in corso
var _stacchi: Dictionary[int, int] = {}      ## quanti ne ha fatti: si alternano


func _attivo(b: Battaglia) -> Aereo:
	var io: Aereo = b.giocatore
	return io if accesa and b.volo_fisico == null and io.vivo and not io.a_terra and not io.comandi.carrello else null


## prima che i piloti decidano: chi è inseguito, e a che passo va
func passo(b: Battaglia) -> void:
	var io: Aereo = _attivo(b)
	_punta(b, io)
	_scegli_suoi(b, io)
	_innesca(b, io)
	if b.duello_vivo and io != null:
		_rinnova_stacchi(b, io)
	var n: Dictionary = b.duello["inseguimento"]
	for a: Aereo in b.aerei:
		if a.pilota == null:
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		a.intento.segno = false        # la piroetta dura finché la comanda qualcuno (chi saluta lo riscrive subito dopo)
		a.passo_coda = 0.0
		a.agile = false
		p.addosso_m = n["addosso_m"] if b.duello_vivo else Manovre.DANZA_ADDOSSO
		p.figure_virata = n["figure_virata"] if b.duello_vivo else 1.0
		var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
		# chi gira di pattuglia o in cerchio, o la missione lo vuole, tiene la sua quota: le figure restano quasi in piano
		p.figure_basse = g != null and (g.figure_piane or g.compito.get("tipo", "") == "pattuglia")
		if io == null or not a.vivo or a.a_terra or a.ruolo != &"caccia" or a.squadra == io.squadra or not p.libero:
			p.dietro = null
			continue
		var r: Vector3 = a.pos - io.pos
		var d: float = r.length()
		var davanti: float = r.dot(io.avanti()) / maxf(d, 1.0)
		var gia: bool = p.dietro != null
		if d < (RESTA_M if gia else ENTRA_M) and davanti > (RESTA_COS if gia else ENTRA_COS) and a.avanti().dot(io.avanti()) > (-0.3 if gia else STESSA_VIA):
			if not gia:
				p.sveglia()
			p.dietro = io
			p.dietro_fino = p.tempo + TIENE_S
		elif p.tempo >= p.dietro_fino or d > RESTA_M:
			p.dietro = null
		var ingaggiato: bool = ingaggiati.has(a.id)
		if ingaggiato:                  # fa le figure come se lo avesse in coda, anche se gli arriva di muso
			p.dietro = io
			p.dietro_fino = p.tempo + TIENE_S
		p.figure_durata = float(b.duello["innesco"]["figure_durata"]) if ingaggiato else 1.0
		var colpito: bool = p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S
		var giostra: bool = b.duello_vivo and not ingaggiato and suoi.has(a.id) and _in_giostra(b, io, a, p, d)
		if ingaggiato and _fuori_dal_duello(b, io, a):      # lontano o finito alle spalle: torna davanti di corsa
			# mentre si volta va piano (gira stretto); voltato, di corsa, di più se deve risalire da dietro
			var n_in: Dictionary = b.duello["innesco"]
			var si_volta: bool = a.avanti().dot((_davanti_a(b, io, a) - a.pos).normalized()) < 0.5
			a.passo_coda = maxf(_crociera(io), io.tas) * float(n_in["voltando" if si_volta else "fretta_dietro" if davanti < 0.0 else "fretta"])
		elif (p.dietro != null and not giostra or colpito) and d < RESTA_M and davanti > 0.0:
			a.passo_coda = passo_per(b, d)
		elif giostra:
			# piano mentre viene incontro e mentre si volta (gira più stretto e resta lì), poi di corsa per passargli davanti
			var si_volta: bool = incontro.has(a.id) or a.avanti().dot(io.avanti()) < 0.3
			a.passo_coda = _crociera(io) * (0.9 if si_volta else float(n["passo_avanti"]))
		elif suoi.has(a.id) and d > TORNA_M:
			a.passo_coda = _crociera(io) * (RITORNO_LONTANO if d > FUORI_VISTA_M else RITORNO)
			if b.duello_vivo:      # se chi gioca corre (in picchiata, col TURBO) lo raggiungono lo stesso
				a.passo_coda = maxf(a.passo_coda, io.tas * float(n["ritorno"]))
		elif suoi.has(a.id) and p.vietato == io.id:
			a.passo_coda = clampf(io.tas * 1.1, _crociera(io) * 0.95, _crociera(io) * RITORNO)


## tocca a lui fare la giostra: aspetta il turno, non è lontano e chi gioca non lo sta prendendo di mira. Chi ha il muso di chi
## gioca addosso non scappa avanti: si fa inseguire come gli altri
func _in_giostra(b: Battaglia, io: Aereo, a: Aereo, p: PilotaIA, d: float) -> bool:
	if p.vietato != io.id or d >= TORNA_M + 300.0 or p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S:
		return false
	return incontro.has(a.id) or (a.pos - io.pos).dot(io.avanti()) < float(b.duello["inseguimento"]["mirato_cos"]) * d


## chi sono i suoi: restano finché volano; chi manca è il caccia nemico più vicino, che lascia il suo ordine. Mai chi ha ancora le ruote
## fuori: appena staccato dal ponte saliva subito verso chi gioca, e a 350 m le ruote non erano ancora dentro (29/12)
func _scegli_suoi(b: Battaglia, io: Aereo) -> void:
	if not b.duello_ravvicinato or io == null or b.passo_n % Compiti.GUARDA != 0:
		return
	var liberi: Array[Aereo] = []
	for a: Aereo in b.aerei:
		var suo: bool = suoi.has(a.id)
		var va: bool = a.pilota != null and a.vivo and not a.a_terra and not a.modello is Rullaggio and a.ruolo == &"caccia" \
				and a.squadra != io.squadra and not (a.danni as Danni).fuori_combattimento() and not _si_butta(b, a) \
				and (suo or a.secondi_carrello <= 0.0 or a.carrello < 0.05) \
				and a.pos.distance_squared_to(io.pos) < (MOLLA_M * MOLLA_M if suo else chiama_m * chiama_m)
		# nel duello vivo i nemici vanno più piano di chi gioca: chi gli resta alle spalle lascia il posto a uno che ha davanti
		if suo and b.duello_vivo and not ingaggiati.has(a.id) and DuelloVicino.rimasto_indietro(io, a, float(b.duello["inseguimento"]["lascia_m"])):
			va = false
		if suo and not va:
			suoi.erase(a.id)
		elif not suo and va:
			liberi.append(a)
	if suoi.size() < quanti:
		var voto: Callable = func(a: Aereo) -> float:
			var r: Vector3 = a.pos - io.pos
			return r.length() * (1.6 - r.normalized().dot(io.avanti())) if b.duello_vivo else r.length()      # meglio chi è davanti
		liberi.sort_custom(func(x: Aereo, y: Aereo) -> bool: return voto.call(x) < voto.call(y))
		for a: Aereo in liberi.slice(0, quanti - suoi.size()):
			suoi[a.id] = true


## solo col duello vivo: il caccia che chi gioca inquadra per un attimo, o a cui spara, o che colpisce, entra nel duello. Viene con i
## suoi (al posto del più lontano), stacca subito e fa le sue figure finché lo si guarda, e un poco oltre
func _innesca(b: Battaglia, io: Aereo) -> void:
	for id: int in ingaggiati.keys():
		if b.passo_n > ingaggiati[id]:
			ingaggiati.erase(id)
	if not b.duello_vivo or io == null:
		return
	var n: Dictionary = b.duello["innesco"]
	var spara: bool = io.comandi.fuoco
	var meglio: float = float(n["spara_cos"] if spara else n["guarda_cos"])
	var chi: Aereo = null
	var presi: Array[Aereo] = []
	for a: Aereo in b.aerei:
		if a.pilota == null or not a.vivo or a.a_terra or a.ruolo != &"caccia" or a.squadra == io.squadra or a.modello is Rullaggio or _si_butta(b, a):
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		if p.colpito_da == io.id and p.tempo - p.colpito_a < 0.1:
			presi.append(a)
		var r: Vector3 = a.pos - io.pos
		var d: float = r.length()
		if d > float(n["entro_m"]) or d < 1.0 or r.dot(io.avanti()) <= meglio * d:
			continue
		meglio = r.dot(io.avanti()) / d
		chi = a
	_inquadrato_da = _inquadrato_da + 1 if chi != null and chi.id == _inquadrato else 0
	_inquadrato = chi.id if chi != null else -1
	if chi != null and (spara or ingaggiati.has(chi.id) or _inquadrato_da * Battaglia.DT >= float(n["guarda_s"])):
		presi.append(chi)
	for a: Aereo in b.aerei:           # finché resta lì attorno il duello non si chiude, anche se per un attimo non lo si guarda
		if ingaggiati.has(a.id) and a.vivo and a.pos.distance_to(io.pos) < float(n["resta_m"]):
			ingaggiati[a.id] = b.passo_n + int(float(n["dura_s"]) / Battaglia.DT)
	for a: Aereo in presi:
		if not ingaggiati.has(a.id):
			_stacco(a.pilota as PilotaIA, a.id)
			_stacca(b, a.id)
		ingaggiati[a.id] = b.passo_n + int(float(n["dura_s"]) / Battaglia.DT)
		incontro.erase(a.id)
		if not suoi.has(a.id):
			_al_posto_del_piu_lontano(b, io)
			suoi[a.id] = true


## chi ha l'ordine di buttarsi su una nave («segui» una nave) va fino in fondo: il duello non lo porta via, si ferma solo abbattendolo
func _si_butta(b: Battaglia, a: Aereo) -> bool:
	var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
	return g != null and _ordine_di_buttarsi(b, g)


static func _ordine_di_buttarsi(b: Battaglia, g: GruppoMissione) -> bool:
	return g.compito.get("tipo", "") == "segui" and b.per_nave.has(StringName(g.compito["capo"]))


func _al_posto_del_piu_lontano(b: Battaglia, io: Aereo) -> void:
	if suoi.size() < quanti:
		return
	var via: Aereo = null
	for a: Aereo in b.aerei:
		if suoi.has(a.id) and not ingaggiati.has(a.id) and (via == null or a.pos.distance_squared_to(io.pos) > via.pos.distance_squared_to(io.pos)):
			via = a
	# chi sta combattendo non si manda via a metà duello: per un poco ce n'è uno in più
	if via != null and (suoi.size() > quanti or not b.vicino.duellanti.has(via.id)):
		suoi.erase(via.id)


## chi è nel duello ogni tanto cambia direzione di colpo, finché è a tiro d'occhio
func _rinnova_stacchi(b: Battaglia, io: Aereo) -> void:
	var n: Dictionary = b.duello["innesco"]
	for a: Aereo in b.aerei:
		if ingaggiati.has(a.id) and b.passo_n >= stacco_fino.get(a.id, 0) + int(float(n["ogni_s"]) / Battaglia.DT) \
				and _in_vista(b, io, a):        # solo quando lo si vede: mentre torna non perde tempo
			_stacca(b, a.id)


## chi gioca lo ha colpito, o gli sta sparando addosso: scarta subito, e finché il fuoco dura continua a cambiare
func _sotto_il_fuoco(b: Battaglia, io: Aereo, a: Aereo, p: PilotaIA) -> bool:
	var n: Dictionary = b.duello["sotto_tiro"]
	var fino: int = _sparato.get(a.id, -100000)
	if b.passo_n >= fino + int(float(n["pausa_s"]) / Battaglia.DT):
		var r: Vector3 = a.pos - io.pos
		var mirato: bool = io.comandi.fuoco and r.length() < float(n["entro_m"]) and r.dot(io.avanti()) > float(n["cos"]) * r.length()
		if mirato or p.colpito_da == io.id and p.tempo - p.colpito_a < 0.1:
			# il primo è la cabrata, che si vede subito (per virare di lato deve prima rollare); poi si alternano
			_stacchi[a.id] = _stacchi[a.id] + 1 if _sparato.has(a.id) else posmod(1 - a.id, 3)
			fino = b.passo_n + int(float(n["dura_s"]) / Battaglia.DT)
			_sparato[a.id] = fino
			stacco_fino[a.id] = maxi(stacco_fino.get(a.id, 0), fino)
	return b.passo_n < fino


## davanti e abbastanza vicino perché uno stacco si noti
func _in_vista(b: Battaglia, io: Aereo, a: Aereo) -> bool:
	var r: Vector3 = a.pos - io.pos
	return r.length() < float(b.duello["innesco"]["vieni_m"]) + 150.0 and r.dot(Vector3(io.vel.x, 0.0, io.vel.z)) > 0.0


func _stacca(b: Battaglia, id: int) -> void:
	stacco_fino[id] = b.passo_n + int(float(b.duello["innesco"]["stacco_s"]) / Battaglia.DT)
	_stacchi[id] = _stacchi.get(id, -1) + 1


## lo stacco sul comando del pilota: virata secca, cabrata o rovescio in giù, una volta di qua e una di là
func _scarto_secco(b: Battaglia, a: Aereo) -> void:
	var n: int = _stacchi[a.id]
	var muso: Vector3 = a.avanti()
	var destra: Vector3 = muso.cross(Vector3.UP).normalized() * (1.0 if ((n + a.id) / 3) % 2 == 0 else -1.0)
	var alto: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	# vicino alle nuvole non si sale più, si scarta di lato e giù: di cabrata in cabrata il duello finiva sopra le nuvole
	var alta: bool = a.pos.y > float(b.duello["sotto_tiro"]["cima_m"]) and alto > 350.0
	var dir: Vector3 = muso * 0.3 + destra * 0.95 + Vector3.UP * (-0.3 if alta else 0.25)
	match 2 if alta and (n + a.id) % 3 == 1 else (n + a.id) % 3:
		1:
			dir = muso * 0.45 + destra * 0.3 + Vector3.UP * 0.85
		2:
			dir = muso * 0.45 + destra * 0.75 + Vector3.UP * (-0.55 if alto > 350.0 else 0.4)
	a.intento.dir = dir.normalized()
	a.intento.virata_max = maxf(a.intento.virata_max, float(b.duello["innesco"]["stacco_vira"]))
	a.intento.bancata = NAN
	a.intento.segno = false


## il punto davanti a chi gioca dove torna chi nel duello è lontano o gli è finito alle spalle
func _davanti_a(b: Battaglia, io: Aereo, a: Aereo) -> Vector3:
	var n: Dictionary = b.duello["innesco"]
	var muso: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var lato: Vector3 = muso.cross(Vector3.UP) * (float(n["fianco_m"]) if (a.id & 1) == 0 else -float(n["fianco_m"]))
	return io.pos + muso * float(n["davanti_m"]) + lato


func _fuori_dal_duello(b: Battaglia, io: Aereo, a: Aereo) -> bool:
	var r: Vector3 = a.pos - io.pos
	var muso: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var n: Dictionary = b.duello["innesco"]
	# chi gli sta già davanti e va per la sua stessa strada è da inseguire: lo aspetta (passo_per) invece di voltarsi a cercarlo
	var si_fa_inseguire: bool = a.avanti().dot(muso) > 0.3
	return r.dot(muso) < 0.0 or r.length() > float(n["vieni_fuga_m" if si_fa_inseguire else "vieni_m"])


## lo stacco con cui comincia: una rottura, una cabrata o una botte, secondo chi è
func _stacco(p: PilotaIA, id: int) -> void:
	p.sveglia()
	p.figura = STACCHI[id % STACCHI.size()]
	if p.manovra == Manovre.Tipo.DANZA:
		p.fase = 0


## dopo che il pilota ha deciso: chi è lontano torna verso di lui (un po' avanti a dove va), chi aspetta il turno fa la giostra o gli gira attorno.
## Chi è inseguito, colpito da poco o sta attaccando da vicino fa di testa sua
func _stai_addosso(b: Battaglia, io: Aereo, a: Aereo, p: PilotaIA) -> void:
	var r: Vector3 = a.pos - io.pos
	var d: float = r.length()
	var meta: Vector3
	var vira: float = 1.4
	# nel duello vivo chi è colpito o malconcio non se la batte: appena non ha più chi gioca in coda resta lì a girare
	var se_ne_va: bool = b.duello_vivo and p.dietro == null and (p.obiettivo == PilotaIA.Obiettivo.DISIMPEGNO or p.obiettivo == PilotaIA.Obiettivo.RIENTRO)
	if ingaggiati.has(a.id):
		var n_in: Dictionary = b.duello["innesco"]
		var lungo: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		if r.dot(lungo) > 0.0 and d < float(n_in["inverti_m"]) and a.avanti().dot(lungo) < -0.2:
			# viene di muso: si rovescia davanti a lui e gli resta in vista, invece di passargli e sparire dietro
			var fuori: Vector3 = lungo.cross(Vector3.UP) * (0.7 if (a.id & 1) == 0 else -0.7)
			a.intento.dir = (lungo + fuori + Vector3.UP * clampf((io.pos.y - a.pos.y) / 250.0, -0.3, 0.6)).normalized()
			a.intento.virata_max = maxf(a.intento.virata_max, float(n_in["vira_ritorno"]))
			a.intento.bancata = NAN
			a.intento.segno = false
			a.passo_coda = io.tas * float(n_in["voltando"])
			return
		if not _fuori_dal_duello(b, io, a):
			if absf(a.pos.y - io.pos.y) > 90.0:      # vicino e davanti: fa le sue figure, ma alla sua altezza, se no non lo vede
				a.intento.dir.y = 0.45 * signf(io.pos.y - a.pos.y)
				a.intento.dir = a.intento.dir.normalized()
			return
		meta = _davanti_a(b, io, a)
		var voltato: bool = a.avanti().dot((meta - a.pos).normalized()) >= 0.5
		vira = float(n_in["vira" if voltato else "vira_ritorno"])
	elif b.duello_vivo and _in_giostra(b, io, a, p, d):
		var n: Dictionary = b.duello["inseguimento"]
		var muso: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		var lato: Vector3 = muso.cross(Vector3.UP) * (float(n["fianco_m"]) if (a.id & 1) == 0 else -float(n["fianco_m"]))
		var oltre: float = r.dot(muso)
		if oltre > float(n["incontro_m"]):
			incontro[a.id] = true
		elif oltre < 0.0:
			incontro.erase(a.id)
		meta = io.pos + lato if incontro.has(a.id) else io.pos + muso * (float(n["incontro_m"]) + 150.0) + lato * 2.0
	elif p.dietro != null or p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S and not se_ne_va:
		return
	elif d > TORNA_M:
		meta = io.pos + io.vel * clampf(d / 300.0, 0.0, 5.0)
	elif p.vietato == io.id or se_ne_va:
		var piano: Vector3 = Vector3(r.x, 0.0, r.z).normalized() if Vector3(r.x, 0.0, r.z).length_squared() > 1.0 else io.destra()
		var gira: float = 1.0 if (a.id & 1) == 0 else -1.0
		meta = io.pos + (piano * 0.8 + Vector3(-piano.z, 0.0, piano.x) * 0.6 * gira) * GIRO_M + io.vel
	else:
		return
	# sotto le nuvole come chi viene a cercarlo (Infinita); se lui sale parecchio, lo seguono da sotto
	var tetto: float = maxf(b.infinita.dati.get("quota_massima_m", INF) if b.infinita != null else INF, io.pos.y - 300.0)
	if ingaggiati.has(a.id):
		tetto = INF                              # nel duello sale fin dove sta lui
	meta.y = maxf(minf(io.pos.y + 60.0 * float(a.id % 3 - 1), tetto), b.mondo.quota_suolo(meta.x, meta.z) + 120.0)
	a.intento.dir = (meta - a.pos).normalized()
	a.intento.virata_max = maxf(a.intento.virata_max, vira)
	a.intento.bancata = NAN
	a.intento.segno = false


static func _crociera(io: Aereo) -> float:
	var volo: VoloArcade = io.modello as VoloArcade
	return volo.crociera() if volo != null else VoloArcade.VEL_CROCIERA


## il caccia nemico che chi gioca sta puntando da dietro. Solo col duello ravvicinato: senza, la scorta stretta è scritta nella missione
func _punta(b: Battaglia, io: Aereo) -> void:
	var chi: int = -1
	var meglio: float = PUNTATO_COS
	if io != null and b.duello_ravvicinato:
		for a: Aereo in b.aerei:
			if not a.vivo or a.a_terra or a.ruolo != &"caccia" or a.squadra == io.squadra or a.pilota == null:
				continue
			var r: Vector3 = a.pos - io.pos
			var d: float = r.length()
			if d > PUNTATO_M or a.avanti().dot(io.avanti()) < STESSA_VIA:
				continue
			var davanti: float = r.dot(io.avanti()) / maxf(d, 1.0)
			if davanti > meglio:
				meglio = davanti
				chi = a.id
	_puntato_da = _puntato_da + 1 if chi == _puntato else 0
	_puntato = chi


## dopo l'ordine del gruppo e prima che i piloti decidano: chi è puntato da dietro, o appena colpito, pensa a sé finché è inseguito
func rompe(b: Battaglia, g: GruppoMissione) -> void:
	var io: Aereo = b.giocatore
	if not b.duello_ravvicinato or g.squadra == io.squadra or _ordine_di_buttarsi(b, g):
		return
	for i: int in g.sq.membri.size():
		var a: Aereo = g.sq.membri[i]
		if a.ruolo != &"caccia" or a.a_terra or a.modello is Rullaggio:
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		var puntato: bool = a.id == _puntato and _puntato_da * Battaglia.DT >= PUNTATO_S or suoi.has(a.id)
		if g.compito.get("tipo", "") == "atterra" and not suoi.has(a.id):
			continue
		var colpito: bool = p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S and (a.pos - io.pos).length_squared() < RESTA_M * RESTA_M
		if _attivo(b) != null and (puntato or colpito or _sciolti.has(a.id) and p.dietro != null):
			if g.sq.libero[i] == 0:
				g.libera(i, 1, io.id)
				_sciolti[a.id] = true
			if _sciolti.has(a.id) and g.compito.get("tipo", "") == "mitraglia":
				g.fase[a.id] = Compiti.Fase.FUORI      # non sta più scendendo a mitragliare: il terreno torna a contare
		elif _sciolti.has(a.id):
			_sciolti.erase(a.id)
			g.libera(i, 0)


## m/s che deve fare chi sta d metri davanti a chi gioca: col duello ravvicinato lo si tiene più vicino, col duello vivo ancora di più
static func passo_per(b: Battaglia, d: float) -> float:
	var io: Aereo = b.giocatore
	var stretto: bool = b.duello_ravvicinato
	var crociera: float = _crociera(io)
	var v: float = clampf(io.tas, crociera * PASSO_MIN, crociera * PASSO_MAX)
	var vicino: float = VICINO_APERTA_M if stretto else VICINO_M
	var lontano: float = LONTANO_APERTA_M if stretto else LONTANO_M
	var aspetta: float = ASPETTA * 2.0 if stretto else ASPETTA
	var aspetta_max: float = ASPETTA_MAX * 2.0 if stretto else ASPETTA_MAX
	if b.duello_vivo:
		var n: Dictionary = b.duello["inseguimento"]
		vicino = n["vicino_m"]
		lontano = n["lontano_m"]
		aspetta = n["aspetta"]
		aspetta_max = n["aspetta_max"]
	if d < vicino:
		v += minf((vicino - d) * ALLUNGA, ALLUNGA_MAX)
	elif d > lontano:
		v -= minf((d - lontano) * aspetta, aspetta_max)
	return v


## dopo che i piloti hanno deciso: nessuno arriva addosso a chi gioca. Chi è inseguito o è appena stato colpito da lui, e si ritrova
## col muso su di lui, gli passa di lato con largo anticipo; gli altri solo se stanno per urtarlo
func scansa(b: Battaglia) -> void:
	var io: Aereo = _attivo(b)
	if io == null:
		return
	for a: Aereo in b.aerei:
		if a.pilota == null or not a.vivo or a.a_terra or a.squadra == io.squadra or a.modello is Rullaggio:
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		var sotto: bool = b.duello_vivo and _sotto_il_fuoco(b, io, a, p)
		if a.ruolo != &"caccia" or not p.libero:     # bombardieri e chi ha un compito: scartano lo stesso, poi riprendono
			if sotto:
				_scarto_secco(b, a)
			continue
		if suoi.has(a.id):
			_stai_addosso(b, io, a, p)
		if sotto or ingaggiati.has(a.id) and b.passo_n < stacco_fino.get(a.id, 0):
			_scarto_secco(b, a)
		var r: Vector3 = a.pos - io.pos
		var d: float = r.length()
		if d > SCANSA_M or d < 1.0:
			continue
		var w: Vector3 = a.vel - io.vel
		var t: float = -r.dot(w) / maxf(w.length_squared(), 1.0)
		var passa: float = (r + w * clampf(t, 0.0, URTO_S)).length()
		if d < TAMPONA_M and passa < TAMPONA_LARGO:        # sta per esserci un urto, davanti o dietro: si toglie, qualunque cosa stia facendo
			a.intento.dir = (a.intento.dir * 0.8 + _di_lato(io, a) * 0.8).normalized()
			a.intento.virata_max = maxf(a.intento.virata_max, 1.6)
			continue
		if r.dot(io.avanti()) < 0.5 * d:
			continue
		if a.avanti().dot(r) > -0.5 * d:                   # da qui in poi solo chi gli viene contro
			continue
		var suo: bool = p.dietro != null or p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S
		if not suo and (d > URTO_M or t < 0.0 or t > URTO_S or passa > URTO_LARGO):
			continue
		var lato: Vector3 = _di_lato(io, a)
		var stretto: float = 1.0 - clampf((d - 150.0) / (SCANSA_M - 150.0), 0.0, 1.0)
		a.intento.dir = (a.intento.dir * 0.5 + lato * (0.7 + stretto) + a.avanti() * 0.3).normalized()
		a.intento.virata_max = maxf(a.intento.virata_max, 1.6)
		a.intento.bancata = NAN
		a.intento.segno = false
	if b.duello_vivo:
		_tetto_velocita(b, io)


## i nemici vicini vanno alla crociera di chi gioca e virano come il suo aereo, mai di più, anche quando lui usa TURBO o FRENO. È un tetto: non fa
## mai correre nessuno
func _tetto_velocita(b: Battaglia, io: Aereo) -> void:
	var n: Dictionary = b.duello["velocita"]
	var vira: float = (io.modello as VoloArcade)._virata if io.modello is VoloArcade else VoloArcade.VIRATA
	for a: Aereo in b.aerei:
		if a.pilota == null or not a.vivo or a.a_terra or a.squadra == io.squadra or a.modello is Rullaggio:
			continue
		# chi la missione mette in coda deve poter arrivare; arrivato vale il tetto di tutti
		var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
		var in_coda: bool = g != null and g.compito.get("stile", "") == "coda"
		if a.pos.distance_to(io.pos) > float(n["entro_coda_m" if in_coda else "entro_m"]):
			continue
		var tetto: float = maxf(_crociera(io), float(VoloLontano.scheda(a.tipo)[5]) + float(n["margine_minima_ms"]))
		a.agile = true
		a.intento.virata_max = minf(a.intento.virata_max, vira / float(VoloLontano.scheda(a.tipo)[0]))
		if a.passo_coda > tetto or a.passo_coda <= 0.0 and a.tas > tetto:
			a.passo_coda = tetto


## un caccia abbattuto davanti a chi gioca lascia la sua linea di volo invece di restargli sul muso
func scarta(b: Battaglia, a: Aereo) -> void:
	var io: Aereo = _attivo(b)
	if io == null or a == io or a.squadra == io.squadra:
		return
	var r: Vector3 = a.pos - io.pos
	var d: float = r.length()
	if d > RELITTO_M or r.dot(io.avanti()) < 0.6 * d:
		return
	a.vel += _di_lato(io, a) * RELITTO_LATO + Vector3(0.0, -RELITTO_GIU, 0.0)


## versore, perpendicolare al volo di chi gioca, dalla parte dove a si trova già
static func _di_lato(io: Aereo, a: Aereo) -> Vector3:
	var avanti: Vector3 = io.avanti()
	var r: Vector3 = a.pos - io.pos
	var l: Vector3 = r - avanti * r.dot(avanti)
	l.y *= 0.4                       # di lato più che sopra o sotto: si vede e non manda in acqua
	if l.length_squared() < 4.0:
		l = io.destra() * (1.0 if (a.id & 1) == 0 else -1.0)
		l.y = 0.0
	return l.normalized()
