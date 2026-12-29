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
const VICINO_APERTA_M: float = 170.0   ## nella Battaglia aperta lo si insegue fra 120 e 250 m (Davide, 29/12)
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
## nella Battaglia aperta chi aspetta il turno fa la giostra: va avanti, si volta e gli viene incontro (Davide, 29/12: «nemici che ti vengono
## incontro»); in campagna gira lì attorno
const INCONTRO_M: float = 500.0      ## m davanti a lui: da qui si volta
const FIANCO_M: float = 90.0         ## m: gli passa di lato
const PASSO_AVANTI: float = 1.6      ## volte la crociera di chi gioca, per sorpassarlo
const MIRATO_COS: float = 0.975      ## 13 gradi attorno al muso di chi gioca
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


func _attivo(b: Battaglia) -> Aereo:
	var io: Aereo = b.giocatore
	return io if accesa and b.volo_fisico == null and io.vivo and not io.a_terra and not io.comandi.carrello else null


## prima che i piloti decidano: chi è inseguito, e a che passo va
func passo(b: Battaglia) -> void:
	var io: Aereo = _attivo(b)
	_punta(b, io)
	_scegli_suoi(b, io)
	for a: Aereo in b.aerei:
		if a.pilota == null:
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		a.intento.segno = false        # la piroetta dura finché la comanda qualcuno (chi saluta lo riscrive subito dopo)
		a.passo_coda = 0.0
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
		var colpito: bool = p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S
		var giostra: bool = b.infinita != null and suoi.has(a.id) and _in_giostra(io, a, p, d)
		if (p.dietro != null and not giostra or colpito) and d < RESTA_M and davanti > 0.0:
			a.passo_coda = passo_per(io, d, b.duello_ravvicinato)
		elif giostra:
			a.passo_coda = _crociera(io) * (0.9 if incontro.has(a.id) else PASSO_AVANTI)
		elif suoi.has(a.id) and d > TORNA_M:
			a.passo_coda = _crociera(io) * (RITORNO_LONTANO if d > FUORI_VISTA_M else RITORNO)
		elif suoi.has(a.id) and p.vietato == io.id:
			a.passo_coda = clampf(io.tas * 1.1, _crociera(io) * 0.95, _crociera(io) * RITORNO)


## tocca a lui fare la giostra: aspetta il turno, non è lontano e chi gioca non lo sta prendendo di mira. Chi ha il muso di chi
## gioca addosso non scappa avanti: si fa inseguire come gli altri
func _in_giostra(io: Aereo, a: Aereo, p: PilotaIA, d: float) -> bool:
	if p.vietato != io.id or d >= TORNA_M + 300.0 or p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S:
		return false
	return incontro.has(a.id) or (a.pos - io.pos).dot(io.avanti()) < MIRATO_COS * d


## chi sono i suoi: restano finché volano; chi manca è il caccia nemico più vicino, che lascia il suo ordine. Mai chi ha ancora le ruote
## fuori: appena staccato dal ponte saliva subito verso chi gioca, e a 350 m le ruote non erano ancora dentro (29/12)
func _scegli_suoi(b: Battaglia, io: Aereo) -> void:
	if not b.duello_ravvicinato or io == null or b.passo_n % Compiti.GUARDA != 0:
		return
	var liberi: Array[Aereo] = []
	for a: Aereo in b.aerei:
		var suo: bool = suoi.has(a.id)
		var va: bool = a.pilota != null and a.vivo and not a.a_terra and not a.modello is Rullaggio and a.ruolo == &"caccia" \
				and a.squadra != io.squadra and not (a.danni as Danni).fuori_combattimento() \
				and (suo or a.secondi_carrello <= 0.0 or a.carrello < 0.05) \
				and a.pos.distance_squared_to(io.pos) < (MOLLA_M * MOLLA_M if suo else chiama_m * chiama_m)
		if suo and not va:
			suoi.erase(a.id)
		elif not suo and va:
			liberi.append(a)
	if suoi.size() < quanti:
		liberi.sort_custom(func(x: Aereo, y: Aereo) -> bool: return x.pos.distance_squared_to(io.pos) < y.pos.distance_squared_to(io.pos))
		for a: Aereo in liberi.slice(0, quanti - suoi.size()):
			suoi[a.id] = true


## dopo che il pilota ha deciso: chi è lontano torna verso di lui (un po' avanti a dove va), chi aspetta il turno fa la giostra o gli gira attorno.
## Chi è inseguito, colpito da poco o sta attaccando da vicino fa di testa sua
func _stai_addosso(b: Battaglia, io: Aereo, a: Aereo, p: PilotaIA) -> void:
	var r: Vector3 = a.pos - io.pos
	var d: float = r.length()
	var meta: Vector3
	if b.infinita != null and _in_giostra(io, a, p, d):
		var muso: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		var lato: Vector3 = muso.cross(Vector3.UP) * (FIANCO_M if (a.id & 1) == 0 else -FIANCO_M)
		var oltre: float = r.dot(muso)
		if oltre > INCONTRO_M:
			incontro[a.id] = true
		elif oltre < 0.0:
			incontro.erase(a.id)
		meta = io.pos + lato if incontro.has(a.id) else io.pos + muso * (INCONTRO_M + 150.0) + lato * 2.0
	elif p.dietro != null or p.colpito_da == io.id and p.tempo - p.colpito_a < COLPITO_S:
		return
	elif d > TORNA_M:
		meta = io.pos + io.vel * clampf(d / 300.0, 0.0, 5.0)
	elif p.vietato == io.id:
		var piano: Vector3 = Vector3(r.x, 0.0, r.z).normalized() if Vector3(r.x, 0.0, r.z).length_squared() > 1.0 else io.destra()
		var gira: float = 1.0 if (a.id & 1) == 0 else -1.0
		meta = io.pos + (piano * 0.8 + Vector3(-piano.z, 0.0, piano.x) * 0.6 * gira) * GIRO_M + io.vel
	else:
		return
	# sotto le nuvole come chi viene a cercarlo (Infinita); se lui sale parecchio, lo seguono da sotto
	var tetto: float = maxf(b.infinita.dati.get("quota_massima_m", INF) if b.infinita != null else INF, io.pos.y - 300.0)
	meta.y = maxf(minf(io.pos.y + 60.0 * float(a.id % 3 - 1), tetto), b.mondo.quota_suolo(meta.x, meta.z) + 120.0)
	a.intento.dir = (meta - a.pos).normalized()
	a.intento.virata_max = maxf(a.intento.virata_max, 1.4)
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
	if not b.duello_ravvicinato or g.squadra == io.squadra:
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


## m/s che deve fare chi sta d metri davanti a chi gioca; `stretto`: nella Battaglia aperta, dove lo si tiene più vicino
static func passo_per(io: Aereo, d: float, stretto: bool = false) -> float:
	var crociera: float = _crociera(io)
	var v: float = clampf(io.tas, crociera * PASSO_MIN, crociera * PASSO_MAX)
	var vicino: float = VICINO_APERTA_M if stretto else VICINO_M
	var lontano: float = LONTANO_APERTA_M if stretto else LONTANO_M
	if d < vicino:
		v += minf((vicino - d) * ALLUNGA, ALLUNGA_MAX)
	elif d > lontano:
		v -= minf((d - lontano) * (ASPETTA * 2.0 if stretto else ASPETTA), ASPETTA_MAX * (2.0 if stretto else 1.0))
	return v


## dopo che i piloti hanno deciso: nessuno arriva addosso a chi gioca. Chi è inseguito o è appena stato colpito da lui, e si ritrova
## col muso su di lui, gli passa di lato con largo anticipo; gli altri solo se stanno per urtarlo
func scansa(b: Battaglia) -> void:
	var io: Aereo = _attivo(b)
	if io == null:
		return
	for a: Aereo in b.aerei:
		if a.pilota == null or not a.vivo or a.a_terra or a.ruolo != &"caccia" or a.squadra == io.squadra:
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		if not p.libero:
			continue
		if suoi.has(a.id):
			_stai_addosso(b, io, a, p)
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
