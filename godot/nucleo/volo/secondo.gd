class_name Secondo
extends RefCounted
## Il secondo pilota di chi gioca a dito (ComandiVolo.automatico): carrello, flap, freno, decollo, avvicinamento, atterraggio e ripartenza li
## fa lui; a chi gioca restano la barra e il fuoco. Muove gli stessi comandi di una mano, nessun trucco: vicino alla pista rallenta, mette giù
## le ruote e porta l'aereo sul sentiero; una spinta decisa sulla barra se lo riprende. Se però è la missione a volere quell'atterraggio la
## barra corregge e basta: chi segue la freccia con la barra piena non deve toglierselo da solo (op4-m3), e per rinunciare c'è TURBO. Il muso fuori dall'acqua lo tiene
## solo quando è lui a portare l'aereo: chi ha la barra in mano, se sbaglia, si schianta (Davide, 23/12). Guida nel volo arcade; col volo fisico pensa a carrello, flap e corsa.

enum Fase { VOLO, GIRO, FINALE, A_TERRA, CORSA, SALITA, LANCIO }

const LASCIATA: float = 0.25           ## barra: sotto, chi gioca sta lasciando fare
const DECISA: float = 0.75             ## barra: tenuta per TOGLIE secondi, si riprende l'aereo
const TOGLIE: float = 0.6
const LASCIA_PER: float = 8.0          ## s senza riprovare, dopo che se l'è ripreso
const AIUTO: float = 0.35              ## quanto conta la barra mentre l'aereo scende da solo
const AIUTO_DA: float = 1200.0         ## m dal bordo: da qui la barra conta sempre meno,
const AIUTO_FINO: float = 400.0        ## e da qui niente: se no si arriva storti e si riattacca

## regola «comandi_facili»: il freno tenuto vicino a un ponte o a una pista amica è la richiesta di atterrare (a dito non c'è il carrello)
const CHIEDE_S: float = 0.6            ## s di freno tenuto: un tocco breve resta un freno
const CHIAMA_DA: float = 2800.0        ## m dal centro della pista
const CHIAMA_ALTO: float = 500.0       ## m sopra il piano
const CHIAMA_VERSO: float = 0.5        ## coseno fra la rotta e la pista: 60 gradi
const CHIAMA_SOPRA: float = 400.0      ## m: così vicino non serve guardarla

## dove comincia a pensare alla pista
const GIRO_DA: float = 3500.0          ## m: la missione lo aspetta lì, e lui lascia la barra
const NEMICI_A: float = 2500.0         ## m: con un nemico più vicino di così si combatte
const DAVANTI: float = 1700.0          ## m a poppa: di qui comincia la discesa
const ALLA_DISCESA: float = 900.0      ## m: più vicino di così è tardi per mettersi in fila, si rifà il giro
const QUOTA_GIRO: float = 110.0
const GIRO_LARGO: float = 450.0        ## m di fianco, rifacendo il giro
const IN_ASSE: float = 30.0            ## m: più in asse di così il lato del giro lo dicono le colline
const PASSO: float = 75.0              ## m/s nel giro e all'inizio della discesa: più piano non si arriva mai
const FRENA_DA: float = 700.0          ## m dal bordo: di qui in giù tutto il freno
const RIATTACCA_DA: float = 160.0      ## m dal bordo: da qui a 110 chi è fuori posto riattacca (e più vicino non si riprende la discesa)
const PUNTA_CASA: float = 0.85          ## coseno: in riserva, quanto basta puntare verso casa perché ce lo porti
const VEDE_A: float = 2200.0           ## m: chi arriva già in fila verso una pista amica
const DRITTO: float = 0.86             ## coseno fra la rotta e l'asse
const FUORI_POSTO: Vector3 = Vector3(9.0, -5.0, 9.0)   ## m di lato, sotto e sopra: a 150 m dal bordo, chi è più fuori riattacca

## il siluro: va mollato bassi e non troppo svelti (Ordigno.SILURI), e col pollice a quella quota non ci si sta (op4-m4: 230 secondi col
## mirino acceso senza sganciare mai). Alla quota ci pensa lui; a chi gioca restano destra, sinistra e lo sgancio
const LANCIO_DA: float = 3600.0        ## m dalla nave, volando già bassi; più uno sta in alto e prima comincia
const LANCIO_PRIMA: float = 3.2        ## m in più per ogni metro di quota
const LANCIO_MAX: float = 8000.0
const LANCIO_VERSO: float = 0.8        ## coseno fra il muso e la nave, per cominciare
const LANCIO_RESTA: float = 0.35       ## e per restarci: il siluro è lento, davanti a una nave svelta si mira anche 40 gradi più in là
const LANCIO_VIA: float = 260.0        ## m: più vicino di così si passa sopra
const QUOTA_LANCIO: float = 32.0       ## m: il Mk 13 si rompe sopra i 49
const PASSO_LANCIO: float = 82.0       ## m/s: il Mk 13 si rompe sopra i 92

## il carrello di chi atterra a mano: ci mette 10-15 s a uscire, va messo giù per tempo
const CARRELLO_DA: float = 1500.0      ## m prima del bordo della pista o del ponte
const CARRELLO_SOTTO: float = 130.0    ## m sopra il piano
const CARRELLO_LATO: float = 120.0     ## m di lato
const ALLINEA_CARRELLO: float = 0.8    ## coseno fra la rotta e l'asse
const SCENDE: float = -1.0             ## m/s: scendendo almeno così si sta venendo giù
const PASSO_TOCCA: float = 45.0        ## m/s: a dito non c'è la manetta, per posarsi rallenta da sé
const IN_CACCIA_A: float = 900.0       ## m: con un nemico così vicino davanti al muso si sta combattendo, non atterrando

## le piste fra le colline
const SOPRA_LE_COLLINE: float = 3.0    ## m: il sentiero di discesa passa almeno tanto sopra il terreno
const COLLINE_FINO: float = 2100.0     ## m dal bordo: fin dove si guarda

## sulle ruote
const PRIMA_DI_PARTIRE: float = 13.0   ## s, chi comincia sul ponte: il tempo di sentire la radio e la bandierina (op2-m1); tirando la barra parte prima
const SOSTA: float = 5.0               ## s dopo un atterraggio, se la missione non chiede di restare
const CORSA_MIN: float = 520.0         ## m di pista davanti: con meno si torna indietro
const CORSA_IN_PIU: float = 50.0       ## m oltre quelli che servono a staccarsi (i pesanti ne vogliono più di mille)
const PASSO_D_UOMO: float = 7.0        ## m/s, per girarsi
const ALLINEATO: float = 0.3           ## rad: su una pista si dà motore anche mentre si torna in mezzeria (la correzione arriva a 0,25)

const RUOTE_SU: float = 9.0            ## m dal suolo
const SALITA_FINO: float = 70.0        ## m
const SALITA_MAX: float = 8.0          ## s
const SALE: float = 0.13               ## seno della salita
const SU_DI_GIRI: float = 1.2          ## s a tutto motore coi freni tirati, prima della corsa (sulla catapulta ci pensa lei)
const FLAP_DECOLLO: float = 0.5
const ACCELERA_DOPO: float = 5.0       ## m/s²: staccato o riattaccato non si schizza via, se il TURBO non lo tiene chi gioca
const RUOTE_ENTRO: float = 6.0         ## s: le ruote rientrano dopo RUOTE_SU metri di salita, al più tardi adesso

## la richiamata: negli ultimi metri la discesa rallenta. m/s di discesa voluti al tocco, e quanti in più per ogni metro di quota
const TOCCO_PISTA: float = 1.0
const TOCCO_PONTE: float = 2.0         ## sul ponte si arriva più decisi: a galleggiare si saltano i cavi
const TOCCO_ALTO: float = 0.6         ## su pista, breve: a galleggiare si finisce lunghi
const TOCCO_ALTO_PONTE: float = 0.22
const TOCCO_DA: float = 60.0           ## m dal bordo: da qui
const TOCCO_PRIMA: float = 35.0        ## m: su pista si mira tanto più indietro, quanto la richiamata fa galleggiare
const TOCCO_FORZA: float = 4.0         ## quanto più svelta risponde la barra in richiamata
## chi viene giù a mano: solo sopra una pista o un ponte, con le ruote fuori
const MANO_DA: float = 10.0            ## m sopra il piano
const MANO_PRIMA: float = 40.0         ## m prima del bordo, per chi sta per toccare oltre: sul ponte, passata la poppa è già tardi
const MANO_TOCCO: float = 2.0          ## m/s
const MANO_ALTO: float = 0.3           ## in più per ogni metro di quota
const MANO_ALTO_PONTE: float = 0.9     ## sul ponte breve: a galleggiare si saltano i cavi
const MANO_FORZA: float = 8.0          ## barra per ogni unità di seno di troppo
const A_PICCO: float = 8.0             ## m/s: chi scende così non sta atterrando, e non lo corregge nessuno

## il rotolamento dopo il tocco
const FRENA_SOTTO: float = 25.0        ## m/s: sopra rotola, sotto un colpo di freno leggero
const FRENATA_CI_STA: float = 5.0      ## m/s²: se la pista davanti non basta nemmeno così, tutto il freno

## il muso fuori dall'acqua
const RICHIAMA: float = 0.85           ## rad/s: quanto gira in su un aereo col muso tirato, con prudenza
const PENSA: float = 0.2               ## s

var fase: Fase = Fase.VOLO
var pista: Ponte = null                ## dove sta andando, o dove sta
var verso: float = 1.0                 ## −1 = la pista si prende dall'altro capo
var chiesto: bool = false              ## l'atterraggio l'ha chiesto chi gioca col freno: i nemici lontani non lo annullano
var _freno_s: float = 0.0              ## s di freno tenuto
var _freno_speso: bool = false         ## si è ripreso l'aereo col freno ancora giù: vale di nuovo dopo averlo lasciato
var passo: float = 0.0                 ## m/s che vuole tenere avvicinandosi, 0 = lascia fare al motore (Battaglia lo dà a VoloArcade.accanto)
var _posando: bool = false             ## chi gioca sta venendo giù a mano su una pista
var _corsia: float = 0.0               ## x che tiene nella corsa
var _da: float = 0.0                   ## s, da quando è in questa fase
var _forte: float = 0.0                ## s di barra decisa
var _niente_fino: float = 0.0
var _aspetta: Dictionary = {}          ## ciò che la missione aspetta adesso (MotoreMissione.aspetta)
var _amiche: Dictionary[StringName, bool] = {}
var _intorno: Dictionary[StringName, Vector2i] = {}
var _libere: Dictionary[StringName, int] = {}   ## per pista, da quali capi non ci sono colline: 1 = da poppa, 2 = da prua
var _decolla: float = -1.0             ## il senso in cui ha scelto di decollare da una pista (0 prua, PIG poppa), -1 = da scegliere
var _indietro: bool = false            ## sta tornando in cima alla pista per avere la corsa
var _basso: float = INF                ## in salita: la quota più bassa toccata, per le ruote
var _mira_fino: float = 0.0            ## s: lo sparo automatico sta lavorando


## riscrive i comandi del giocatore `m`, già copiati da ciò che ha fatto la mano `c`
func guida(b: Battaglia, io: Aereo, c: ComandiVolo, m: ComandiVolo) -> void:
	var t: float = b.secondi()
	if b.passo_n % 15 == 0 or _aspetta.is_empty():
		_aspetta = b.storia.aspetta(b)
	passo = 0.0
	_freno_s = _freno_s + Partita.DT if b.comandi_facili and c.freno else 0.0
	_freno_speso = _freno_speso and c.freno
	m.flap = 0.0
	m.freno = c.freno and fase == Fase.VOLO
	m.carrello = false
	var r: Rullaggio = io.modello as Rullaggio
	if r != null:
		_a_terra(b, io, r, c, m, t)
		return
	var volo: VoloArcade = io.modello as VoloArcade
	if volo != null:
		if c.fuoco_automatico and b.presa.chi >= 0 and b.presa.distanza < Presa.SPARA_DA:
			_mira_fino = t + 1.0
		volo.muso_in_linea = t < _mira_fino
	if fase == Fase.A_TERRA or fase == Fase.CORSA:
		_passa(Fase.SALITA, t)
	if fase == Fase.SALITA:
		_sale(b, io, c, m, t)
		return
	var arcade: bool = io.modello is VoloArcade
	_barra(c, t)
	match fase:
		Fase.VOLO:
			_cerca(b, io, c, t, arcade)
			if fase == Fase.VOLO and arcade and t >= _niente_fino and _nave_davanti(b, io, LANCIO_VERSO) != null:
				_passa(Fase.LANCIO, t)
			var manca: float = _a_mano(b, io, c) if arcade and fase == Fase.VOLO else INF
			_posando = manca < INF
			m.carrello = _aspetta["ruote"] or _posando
			if _posando:
				passo = clampf(PASSO * (manca + 300.0) / CARRELLO_DA, PASSO_TOCCA, PASSO)
				m.freno = m.freno or manca < FRENA_DA
				_richiama_a_mano(b, io, c, m)
			if not arcade and pista != null:               # col volo fisico la mano resta sua: solo ruote e flap
				m.carrello = true
				m.flap = 0.6
		Fase.GIRO:
			_in_giro(b, io, c, m, t)
		Fase.FINALE:
			_scende(b, io, c, m, t)
		Fase.LANCIO:
			_lancia(b, io, c, m, t)


func _passa(f: Fase, t: float) -> void:
	fase = f
	_da = t
	_basso = INF
	_forte = 0.0
	_decolla = -1.0
	_indietro = false
	chiesto = chiesto and f != Fase.VOLO and f != Fase.A_TERRA


## appontato e rimesso in cima al ponte (Portaerei.in_cima): sul ponte si ricomincia da capo, con la sua attesa
func dalla_cima(t: float) -> void:
	_passa(Fase.A_TERRA, t)


## una spinta decisa, o il TURBO: si riprende l'aereo e per un po' nessuno ci riprova. Non se è la missione a volerlo giù lì: la
## freccia chiama verso la pista, chi gioca la segue col TURBO, e girava sopra il campo per cinque minuti (op4-m4, 22/12)
func _barra(c: ComandiVolo, t: float) -> void:
	if fase != Fase.GIRO and fase != Fase.FINALE:
		return
	_forte = _forte + Partita.DT if maxf(absf(c.rollio), absf(c.beccheggio)) > DECISA else maxf(0.0, _forte - Partita.DT)
	# chi ha chiesto di atterrare e tiene ancora il freno può girare forte senza perdere l'aiuto
	if (_forte > TOGLIE and not (chiesto and c.freno) or c.emergenza) and not _voluta(pista):
		_niente_fino = t + LASCIA_PER
		_freno_speso = c.freno
		_passa(Fase.VOLO, t)


## la missione aspetta proprio che scenda qui
func _voluta(p: Ponte) -> bool:
	return p != null and p.nome == _aspetta.get("a_terra", &"")


static func _ferma(c: ComandiVolo) -> bool:
	return absf(c.rollio) < LASCIATA and absf(c.beccheggio) < LASCIATA


# ---- verso la pista ----

func _cerca(b: Battaglia, io: Aereo, c: ComandiVolo, t: float, arcade: bool) -> void:
	pista = null
	if arcade and _freno_s >= CHIEDE_S and not _freno_speso and b.passo_n % 6 == 0 and _chiamata(b, io, c, t):
		return
	var vuole: StringName = _aspetta["a_terra"]
	# chi torna a casa col TURBO tenuto non deve passarci sopra: se la missione vuole che scenda, il TURBO non conta più
	if t < _niente_fino or c.fuoco or (c.emergenza and vuole == &"") or b.passo_n % 6 != 0 and arcade:
		return
	var piano: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var assetata: Ponte = b.benzina.casa(b) if b.benzina.in_riserva() else null
	for p: Ponte in b.ponti:
		if not (p.nome == vuole or (amica(b, p) and not c.emergenza)) or (p.nave != null and (not p.nave.vivo or not p.aperto() or io.tipo in Rullaggio.SENZA_GANCIO)):
			continue
		var lontano: float = Compiti.piano(io.pos, p.punto(0.0, 0.0))
		# in riserva basta puntare verso casa a mani ferme, da qualunque distanza: al resto pensa lui
		var verso_casa: bool = p == assetata and _ferma(c) and piano.dot(Vector3(p.punto(0.0, 0.0).x - io.pos.x, 0.0, p.punto(0.0, 0.0).z - io.pos.z).normalized()) > PUNTA_CASA
		if (lontano > GIRO_DA and not verso_casa) or (p.nome != vuole and not verso_casa and lontano > VEDE_A + p.poppa) or _nemici_vicini(b, io):
			continue
		# di sua iniziativa non ci porta chi poi non avrebbe la pista per ripartire
		var a_terra: bool = arcade and p.nave == null
		if a_terra and p.nome != vuole and Rullaggio.corsa_di_stacco(io.tipo) > p.poppa - p.prua - 40.0:
			continue
		for v: float in [1.0, -1.0]:
			if v < 0.0 and p.nave != null or a_terra and not _da_qui(b, p, v):
				continue
			var s: Vector3 = _sentiero(p, v, io.pos)
			if piano.dot(_asse(p, v)) > DRITTO and s.z > RIATTACCA_DA and s.z < VEDE_A and absf(s.x) < 60.0 + s.z * 0.3 and s.y > -60.0 and s.y < 80.0 + s.z * 0.15:
				_prende(p, v, Fase.FINALE if s.z > 350.0 or absf(s.x) < 15.0 else Fase.GIRO, t, arcade)
				return
		if p.nome == vuole or verso_casa:
			var v: float = 1.0 if p.nave != null else _capo(p, io)
			if a_terra and not _da_qui(b, p, v):
				v = -v if _da_qui(b, p, -v) else 0.0       # fra le colline da tutte e due le parti: l'aereo resta a chi gioca
			if v != 0.0:
				_prende(p, v, Fase.GIRO, t, arcade)
				return


func _prende(p: Ponte, v: float, f: Fase, t: float, arcade: bool) -> void:
	pista = p
	verso = v
	if arcade:
		_passa(f, t)


## il freno tenuto basso, davanti a casa e senza nessuno nel mirino: lo porta giù il secondo pilota, con le ruote fuori
func _chiamata(b: Battaglia, io: Aereo, c: ComandiVolo, t: float) -> bool:
	if c.fuoco or c.emergenza or t < _mira_fino or _in_caccia(b, io):
		return false
	var piano: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var meglio: Ponte = null
	var senso: float = 1.0
	var vicino: float = CHIAMA_DA
	for p: Ponte in b.ponti:
		if not amica(b, p) or (p.nave != null and (not p.nave.vivo or not p.aperto() or io.tipo in Rullaggio.SENZA_GANCIO)):
			continue
		var la: Vector3 = p.punto(0.0, 0.0) - io.pos
		var lontano: float = Vector2(la.x, la.z).length()
		if lontano >= vicino or -la.y > CHIAMA_ALTO or (lontano > CHIAMA_SOPRA and piano.dot(Vector3(la.x, 0.0, la.z) / lontano) < CHIAMA_VERSO):
			continue
		var v: float = 1.0
		if p.nave == null:
			if Rullaggio.corsa_di_stacco(io.tipo) > p.poppa - p.prua - 40.0:      # di là non si ripartirebbe
				continue
			v = _capo(p, io)
			if not _da_qui(b, p, v):
				v = -v if _da_qui(b, p, -v) else 0.0
		if v != 0.0:
			meglio = p
			senso = v
			vicino = lontano
	if meglio == null:
		return false
	chiesto = true
	_prende(meglio, senso, Fase.GIRO, t, true)
	return true


## il capo della pista da cui si fa meno strada
static func _capo(p: Ponte, io: Aereo) -> float:
	return 1.0 if p.dentro(io.pos).z >= 0.0 else -1.0


## una pista si può prendere da quel capo: in pendenza solo salendo, e senza colline sul sentiero
func _da_qui(b: Battaglia, p: Ponte, v: float) -> bool:
	return (p.pendenza == 0.0 or p.pendenza * v > 0.0) and libera(b, p, v)


## da quel capo ci si arriva, e verso quel capo si risale, senza colline di mezzo (v = 1 il capo di poppa, -1 quello di prua)
func libera(b: Battaglia, p: Ponte, v: float) -> bool:
	if p.nave != null:
		return true
	if not _libere.has(p.nome):
		_libere[p.nome] = int(_sgombro(b, p, 1.0)) + 2 * int(_sgombro(b, p, -1.0))
	return _libere[p.nome] & (1 if v > 0.0 else 2) != 0


static func _sgombro(b: Battaglia, p: Ponte, v: float) -> bool:
	var asse: Vector3 = _asse(p, v)
	var tocco: float = p.punto(0.0, p.contatto * v).y
	var z: float = 40.0
	while z <= COLLINE_FINO:
		var qui: Vector3 = p.punto(0.0, 0.0) - asse * (z + p.poppa)
		if tocco + Ponte.PENDENZA * (z + p.poppa - p.contatto) - b.mondo.quota_suolo(qui.x, qui.z) < SOPRA_LE_COLLINE:
			return false
		z += 40.0
	return true


## un nemico poco più avanti: lo sta inseguendo, anche se è basso e in fila con la sua nave
static func _in_caccia(b: Battaglia, io: Aereo) -> bool:
	var muso: Vector3 = io.avanti()
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != io.squadra:
			var d: Vector3 = a.pos - io.pos
			var lungo: float = d.length()
			if lungo < IN_CACCIA_A and d.dot(muso) > 0.8 * lungo:
				return true
	return false


## basso, in fila e in discesa davanti a un ponte o a una pista dove si può scendere: quanti metri mancano al bordo (negativo sopra),
## INF se non sta atterrando. Allora le ruote escono e l'aereo rallenta, così ci si posa anche a mano (a dito non c'è il carrello)
func _a_mano(b: Battaglia, io: Aereo, c: ComandiVolo) -> float:
	if c.fuoco or c.emergenza or io.vel.y > (2.0 if _posando else SCENDE) or (not _posando and _in_caccia(b, io)):
		return INF
	var piano: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var meglio: float = INF
	var di_lato: float = INF                  # fra più navi vicine quella con cui si è più in fila
	for p: Ponte in b.ponti:
		if not _ci_si_posa(b, io, p):
			continue
		var q: Vector3 = p.dentro(io.pos)
		var lungo: float = piano.dot(_asse(p, 1.0))
		if q.y < -5.0 or q.y > CARRELLO_SOTTO or absf(q.x) > CARRELLO_LATO or absf(lungo) < ALLINEA_CARRELLO or (p.nave != null and lungo < 0.0):
			continue
		var manca: float = q.z - p.poppa if lungo > 0.0 else p.prua - q.z
		if manca < CARRELLO_DA and manca > p.prua - p.poppa - 50.0 and absf(q.x) < di_lato:
			di_lato = absf(q.x)
			meglio = manca
	return meglio


## un ponte o una pista dove chi viene giù a mano si può posare
func _ci_si_posa(b: Battaglia, io: Aereo, p: Ponte) -> bool:
	if p.nave != null:
		return p.nave.vivo and p.aperto() and p.nave.squadra == b.giocatore.squadra and not io.tipo in Rullaggio.SENZA_GANCIO
	return not _nemica(b, p)


## a quanto sale il piano sotto chi ci sta arrivando: la nave che balla, o la pendenza di una pista
static func _sale_il_piano(p: Ponte, io: Aereo, q: Vector3) -> float:
	return p.velocita(q.x, q.z).y + p.pendenza * io.vel.dot(_asse(p, 1.0))


## la richiamata di chi viene giù a mano: solo sopra il ponte o la pista e con le ruote fuori, negli ultimi metri il muso si alza quanto
## basta. Chi va a picco, o spinge la barra apposta, va dove sta andando; fuori da lì non c'è nessuna protezione
func _richiama_a_mano(b: Battaglia, io: Aereo, c: ComandiVolo, m: ComandiVolo) -> void:
	if io.carrello < 1.0 or c.beccheggio < -DECISA:
		return
	for p: Ponte in b.ponti:            # con più portaerei vicine conta quella sotto le ruote, non la prima dell'elenco
		var q: Vector3 = p.dentro(io.pos)
		var alto: float = q.y - Rullaggio.ruote(io.tipo)
		var largo: Vector2 = Portaerei.MARGINE_PISTA if p.nave == null else Vector2.ZERO
		if alto > MANO_DA or alto < -0.5 or not p.sopra(q.x, q.z, MANO_PRIMA, largo.x) or not _ci_si_posa(b, io, p):
			continue
		var giu: float = _sale_il_piano(p, io, q) - io.vel.y
		var troppo: float = giu - MANO_TOCCO - maxf(alto, 0.0) * (MANO_ALTO_PONTE if p.nave != null else MANO_ALTO)
		if giu >= A_PICCO or troppo <= 0.0:
			continue
		# dove si toccherebbe andando avanti così: chi arriva corto, in acqua o sull'erba, non riceve niente
		var la: Vector3 = q + p.assetto().inverse() * (io.vel - p.velocita(q.x, q.z)) * (maxf(alto, 0.0) / giu)
		if p.sopra(q.x, q.z, largo.y, largo.x) or p.sopra(la.x, la.z, largo.y, largo.x):
			m.beccheggio = maxf(m.beccheggio, clampf(MANO_FORZA * troppo / maxf(io.tas, 20.0), 0.0, 1.0))
			return


## una pista con accanto qualcosa del nemico
func _nemica(b: Battaglia, p: Ponte) -> bool:
	return _chi_c_e(b, p).y > 0


## quante cose, a terra lì vicino, della sua parte (x) e del nemico (y)
func _chi_c_e(b: Battaglia, p: Ponte) -> Vector2i:
	if not _intorno.has(p.nome):
		var nostre: int = 0
		var loro: int = 0
		var cose: Array[Mezzo] = []
		cose.append_array(b.installazioni.values())
		cose.append_array(b.batterie)
		for x: Mezzo in cose:
			if Compiti.piano(x.pos, p.punto(0.0, 0.0)) < 2500.0:
				nostre += int(x.squadra == b.giocatore.squadra)
				loro += int(x.squadra != b.giocatore.squadra)
		_intorno[p.nome] = Vector2i(nostre, loro)
	return _intorno[p.nome]


## una portaerei della sua parte; una pista è amica se lì vicino ci sono solo cose della sua parte
func amica(b: Battaglia, p: Ponte) -> bool:
	if p.nave != null:
		return p.nave.squadra == b.giocatore.squadra
	if not _amiche.has(p.nome):
		var c: Vector2i = _chi_c_e(b, p)
		_amiche[p.nome] = c.x > 0 and c.y == 0
	return _amiche[p.nome]


static func _nemici_vicini(b: Battaglia, io: Aereo) -> bool:
	for a: Aereo in b.aerei:
		if a.vivo and a.squadra != io.squadra and (a.pos - io.pos).length_squared() < NEMICI_A * NEMICI_A:
			return true
	return false


static func _asse(p: Ponte, v: float) -> Vector3:
	return Vector3(Numeri.sen(p.rotta), 0.0, -Numeri.coseno(p.rotta)) * v


## come Ponte.sentiero, anche dall'altro capo di una pista: x a destra, y sopra la discesa, z che manca al bordo
static func _sentiero(p: Ponte, v: float, dove: Vector3) -> Vector3:
	if v > 0.0:
		return p.sentiero(dove)
	var f: Vector3 = _asse(p, v)
	var d: Vector3 = dove - p.punto(0.0, 0.0)
	var dietro: float = -d.dot(f)
	var tocco: float = p.punto(0.0, -p.contatto).y - p.punto(0.0, 0.0).y    # in pendenza il punto di contatto non è alto come il centro
	return Vector3(d.dot(Vector3(-f.z, 0.0, f.x)), d.y - tocco - Ponte.PENDENZA * (dietro - p.contatto), dietro - p.poppa)


## il giro: dietro la pista, poi in fila. Finché chi gioca muove la barra comanda lui
func _in_giro(b: Battaglia, io: Aereo, c: ComandiVolo, m: ComandiVolo, t: float) -> void:
	if not _vale(b, io, t):
		return
	var s: Vector3 = _sentiero(pista, verso, io.pos)
	var asse: Vector3 = _asse(pista, verso)
	var in_fila: float = Vector3(io.vel.x, 0.0, io.vel.z).normalized().dot(asse)
	if s.z > ALLA_DISCESA and s.z < VEDE_A + 400.0 and in_fila > 0.5 and absf(s.x) < 60.0 + s.z * 0.35:
		_passa(Fase.FINALE, t)
		_scende(b, io, c, m, t)
		return
	m.carrello = true
	passo = PASSO
	m.emergenza = false
	if not _ferma(c) and not _voluta(pista):
		return
	var lato: Vector3 = Vector3(-asse.z, 0.0, asse.x)
	var meta: Vector3 = pista.punto(0.0, 0.0) - asse * (pista.poppa + DAVANTI)
	if s.z < ALLA_DISCESA:                                 # prima di fianco alla nave, a sinistra: non sopra il ponte
		var sinistra: bool = s.x < 0.0 or pista.nave != null
		# riattaccando si è in asse, e il lato lo decideva il segno di uno zero. Tornando sull'asse si sborda dalla parte opposta al giro:
		# si gira quindi dalla parte della collina più alta
		if pista.nave == null and absf(s.x) < IN_ASSE:
			sinistra = _ingombro(b, pista, asse, -lato) >= _ingombro(b, pista, asse, lato)
		meta -= lato * (GIRO_LARGO if sinistra else -GIRO_LARGO)
	var quota: float = maxf(QUOTA_GIRO + pista.quota, _terreno(b, io) + 90.0)
	_punta(io, m, meta, quota)
	m.rollio = clampf(m.rollio + c.rollio * AIUTO, -1.0, 1.0)


## di quanto le colline di fianco all'ultimo tratto salgono verso il sentiero di discesa, da un lato
static func _ingombro(b: Battaglia, p: Ponte, asse: Vector3, lato: Vector3) -> float:
	var peggio: float = -INF
	var soglia: Vector3 = p.punto(0.0, 0.0) - asse * p.poppa
	for i: int in 7:
		for k: int in 3:
			var z: float = 900.0 + 200.0 * i
			var qui: Vector3 = soglia - asse * z + lato * (150.0 + 100.0 * k)
			peggio = maxf(peggio, b.mondo.quota_suolo(qui.x, qui.z) - Ponte.PENDENZA * z)
	return peggio


func _vale(b: Battaglia, io: Aereo, t: float) -> bool:
	if pista != null and (pista.nave == null or (pista.nave.vivo and pista.aperto())) and Compiti.piano(io.pos, pista.punto(0.0, 0.0)) < GIRO_DA + 1500.0 \
			and not (fase == Fase.GIRO and not chiesto and _nemici_vicini(b, io)):
		return true
	_passa(Fase.VOLO, t)
	return false


## verso un punto, a una quota; chi l'ha alle spalle vira in piano
static func _punta(io: Aereo, m: ComandiVolo, meta: Vector3, quota: float) -> void:
	var ora: float = Numeri.arcotan2(io.vel.x, -io.vel.z)
	var la: float = Numeri.arcotan2(meta.x - io.pos.x, -(meta.z - io.pos.z))
	m.rollio = clampf(1.6 * Navigazione._giro(la - ora), -0.7, 0.7)
	m.beccheggio = clampf(2.0 * (clampf((quota - io.pos.y) * 0.004, -0.2, 0.22) - io.vel.y / maxf(io.tas, 1.0)), -0.8, 0.8)


## giù per i 3,5 gradi, piano, ruote e flap fuori, fino al tocco
func _scende(b: Battaglia, io: Aereo, c: ComandiVolo, m: ComandiVolo, t: float) -> void:
	if not _vale(b, io, t):
		return
	var s: Vector3 = _sentiero(pista, verso, io.pos - Vector3(0.0, Rullaggio.ruote(io.tipo), 0.0))
	if s.z < RIATTACCA_DA and s.z > 110.0 and (absf(s.x) > FUORI_POSTO.x or s.y < FUORI_POSTO.y or s.y > FUORI_POSTO.z) or s.z < -pista.poppa * 1.2:
		_passa(Fase.SALITA, t)                             # non è venuta: motore, e si rifà il giro
		return
	m.freno = s.z < FRENA_DA
	passo = clampf(PASSO * (s.z - 200.0) / 1000.0, 1.0, PASSO)
	m.emergenza = false
	m.carrello = true
	m.flap = 1.0
	m.fuoco = false
	var storto: float = Navigazione._giro(Numeri.arcotan2(io.vel.x, -io.vel.z) - Numeri.arcotan2(_asse(pista, verso).x, -_asse(pista, verso).z))
	var voluto: float = Numeri.arcotan2(-s.x, clampf(absf(s.x) * 2.0, 90.0, 600.0))
	var aiuto: float = AIUTO * clampf((s.z - AIUTO_FINO) / (AIUTO_DA - AIUTO_FINO), 0.0, 1.0)
	m.rollio = clampf(clampf(1.5 * Navigazione._giro(voluto - storto), -0.6, 0.6) + c.rollio * aiuto, -1.0, 1.0)
	# vicino si guarda dove sarà il ponte, che col mare sale e scende
	var chiude: float = maxf(io.tas - pista.velocita(0.0, 0.0).length(), 10.0)
	var tocco: float = (s.z + pista.poppa - pista.contatto) / chiude
	var alto: float = s.y
	if tocco < 10.0 and pista.nave != null:
		alto -= pista.punto(pista.corsia, pista.contatto).y - pista.quota + pista.velocita(pista.corsia, pista.contatto).y * clampf(tocco, 0.0, 2.5)
	if pista.nave == null:                                 # solo verso la fine: lontano, fra le colline, il sentiero resta quello
		alto += Ponte.PENDENZA * TOCCO_PRIMA * clampf((ALLA_DISCESA - s.z) / 300.0, 0.0, 1.0)
	var giu: float = -Ponte.PENDENZA * chiude - (alto * 0.35 if tocco > 0.0 else 0.0)
	var forza: float = 1.0
	if s.z < TOCCO_DA:                                     # la richiamata
		var q: Vector3 = pista.dentro(io.pos)
		var ponte: bool = pista.nave != null
		var lento: float = _sale_il_piano(pista, io, q) - (TOCCO_PONTE if ponte else TOCCO_PISTA) \
				- maxf(q.y - Rullaggio.ruote(io.tipo), 0.0) * (TOCCO_ALTO_PONTE if ponte else TOCCO_ALTO)
		if giu < lento:
			giu = lento
			forza = TOCCO_FORZA
	m.beccheggio = clampf((clampf(giu / io.tas, -0.14, 0.06) - io.vel.y / io.tas) * forza + c.beccheggio * aiuto * 0.4, -1.0, 1.0)


# ---- il siluro ----

## sta tenendo l'aereo basso apposta: nessuno gli dica di tirare su
func basso_apposta() -> bool:
	return fase == Fase.FINALE or fase == Fase.LANCIO


## la nave nemica verso cui si va col siluro appeso, null se non è ora
static func _nave_davanti(b: Battaglia, io: Aereo, verso_min: float) -> Nave:
	if not Ordigno.SILURI.has(io.appeso) or io.carico_rimasto <= 0:
		return null
	var muso: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var da: float = minf(LANCIO_DA + LANCIO_PRIMA * maxf(io.pos.y - 100.0, 0.0), LANCIO_MAX)
	var meglio: Nave = null
	for n: Nave in b.navi:
		if not n.vivo or not n.pare_nemico(io):
			continue
		var d: float = Compiti.piano(n.pos, io.pos)
		if d > LANCIO_VIA and d < da and Vector3(n.pos.x - io.pos.x, 0.0, n.pos.z - io.pos.z).dot(muso) > verso_min * d:
			da = d
			meglio = n
	return meglio


## giù fino alla quota di lancio e lì fermo. Dopo il lancio, o se la nave è sotto, si sale; tirando a fondo o col TURBO si rinuncia
func _lancia(b: Battaglia, io: Aereo, c: ComandiVolo, m: ComandiVolo, t: float) -> void:
	_forte = _forte + Partita.DT if c.beccheggio > DECISA else maxf(0.0, _forte - Partita.DT)
	if _forte > TOGLIE or c.emergenza:
		_niente_fino = t + LASCIA_PER
		_passa(Fase.VOLO, t)
		return
	if _nave_davanti(b, io, LANCIO_RESTA) == null:
		_passa(Fase.SALITA if io.pos.y < SALITA_FINO else Fase.VOLO, t)
		return
	var quota: float = _terreno(b, io) + QUOTA_LANCIO
	passo = PASSO_LANCIO
	m.freno = false
	m.beccheggio = clampf(2.0 * (clampf((quota - io.pos.y) * 0.004, -0.3, 0.2) - io.vel.y / maxf(io.tas, 1.0)), -0.8, 0.8)


# ---- sulle ruote ----

func _a_terra(b: Battaglia, io: Aereo, r: Rullaggio, c: ComandiVolo, m: ComandiVolo, t: float) -> void:
	m.carrello = true
	m.fuoco = false
	m.emergenza = false
	pista = r.ponte
	if fase != Fase.A_TERRA and fase != Fase.CORSA:
		_passa(Fase.A_TERRA, t)
	if fase == Fase.A_TERRA:
		# nessun cavo l'ha preso: motore, e si riprova
		if r.ponte.nave != null and r.successo == &"mancato":
			_corsia = r.ponte.corsia
			_passa(Fase.CORSA, t)
		elif r.v > 0.5:
			_da = t
		# non si inchioda: rotola, sotto FRENA_SOTTO un colpo leggero. Il tasto del freno fa come sempre; e su una pista corta, se rotolando
		# non resterebbe davanti quella che serve a ripartire, tutto il freno
		var davanti: float = r.z - r.ponte.prua if _capo_di(r) == 0.0 else r.ponte.poppa - r.z
		m.freno = c.freno or (r.ponte.nave == null and r.v > 0.5 and davanti - _serve(io, r.ponte) < r.v * r.v / (2.0 * FRENATA_CI_STA))
		m.freno_dolce = r.v < FRENA_SOTTO
		m.beccheggio = 0.0
		_corsia = r.ponte.corsia
		m.rollio = _in_corsia(r, _capo_di(r))
		var vuole: bool = c.emergenza or c.beccheggio > 0.5
		if _aspetta["resta"] or b.storia.esito != &"" or not Portaerei._davanti_libero(b, r):
			vuole = false
		elif not b.benzina.in_servizio() and t - _da > (PRIMA_DI_PARTIRE if b.passo_n < 60 * 60 and not _atterrato(b) else SOSTA):
			vuole = true
		if not vuole or r.v > 0.5:
			return
		_corsia = r.x if r.ponte.nave != null and absf(r.x - r.ponte.corsia) < 8.0 else r.ponte.corsia   # chi parte di lato resta di lato: c'è l'isola
		_passa(Fase.CORSA, t)
	if r.in_aria:                                          # oltre il bordo, non ancora in volo
		m.emergenza = true
		m.freno = false
		m.beccheggio = maxf(c.beccheggio, 0.5)
		m.flap = FLAP_DECOLLO
		return
	# la corsa: verso il capo con la pista che serve e senza colline
	m.freno = false
	m.flap = FLAP_DECOLLO
	var capo: float = 0.0 if r.ponte.nave != null else _capo_di(r)
	if r.ponte.nave == null and r.v < PASSO_D_UOMO * 1.5:
		var senso: float = _senso(b, io, r, capo)
		if senso != capo or _indietro:                     # ci si gira, o si rulla piano fino in cima
			m.emergenza = r.v < PASSO_D_UOMO
			m.beccheggio = 0.0
			m.rollio = _in_corsia(r, capo) if senso == capo else _gira(r, capo)
			return
	var fuori: float = absf(Navigazione._giro(capo - r.muso))
	var dritto: bool = fuori < (0.12 if r.ponte.nave != null else ALLINEATO)    # aspettando il muso dritto si strisciava 150 m al passo
	m.emergenza = r.v < PASSO_D_UOMO or dritto
	m.rollio = _in_corsia(r, capo)
	m.beccheggio = 0.5 if dritto else 0.0
	if dritto and r.v < 0.5 and r.catapulta <= 0.0 and t - _da < SU_DI_GIRI:       # su di giri coi freni tirati
		m.emergenza = true
		m.freni_tirati = true
		m.beccheggio = 0.0


## m di pista davanti che ci vogliono per ripartire (i pesanti la vogliono tutta)
static func _serve(io: Aereo, p: Ponte) -> float:
	return minf(maxf(minf(CORSA_MIN, p.poppa * 0.9), Rullaggio.corsa_di_stacco(io.tipo, io.menomazioni.spinta) + CORSA_IN_PIU), p.poppa - p.prua - 5.0)


## in che senso rullare adesso su una pista a terra (0 = verso prua, PIG = verso poppa). Si decolla in discesa, se no dalla parte
## senza colline, se no da quella con più pista; e se davanti non ce n'è abbastanza prima si va dall'altra parte (_indietro). Si sceglie
## una volta sola: a ripensarci a ogni passo si girava in tondo in mezzo alla pista
func _senso(b: Battaglia, io: Aereo, r: Rullaggio, capo: float) -> float:
	var p: Ponte = r.ponte
	var lunga: float = p.poppa - p.prua
	var serve: float = _serve(io, p)
	var verso_prua: float = r.z - p.prua                   # pista davanti andando di là
	var scelto: bool = _decolla >= 0.0
	if not scelto:
		var a_prua: bool = libera(b, p, -1.0)
		if p.pendenza != 0.0:
			_decolla = 0.0 if p.pendenza < 0.0 else Numeri.PIG
		elif a_prua != libera(b, p, 1.0):
			_decolla = 0.0 if a_prua else Numeri.PIG
		else:
			var ora: float = verso_prua if capo == 0.0 else lunga - verso_prua
			_decolla = capo if ora >= serve or ora >= lunga - ora else Numeri.PIG - capo
	var davanti: float = verso_prua if _decolla == 0.0 else lunga - verso_prua
	if not scelto:
		_indietro = davanti < serve - 30.0
	elif davanti >= serve:
		_indietro = false
	return Numeri.PIG - _decolla if _indietro else _decolla


func _atterrato(b: Battaglia) -> bool:
	return b.storia.successi.any(func(s: Dictionary) -> bool: return s["tipo"] == "TOCCO" and s["chi"] == &"giocatore")


## verso quale capo guarda chi è a terra: 0 = prua, PIG = poppa (il muso, rullando, conta anche i giri interi)
static func _capo_di(r: Rullaggio) -> float:
	return 0.0 if absf(Navigazione._giro(r.muso)) < Numeri.PIG * 0.5 else Numeri.PIG


## tutto il pedale da una parte per voltarsi. Cominciata una parte non si cambia: a cambiarla secondo il lato della mezzeria, chi stava
## proprio in mezzo andava dritto a zig zag fino in fondo alla pista e lì restava
static func _gira(r: Rullaggio, capo: float) -> float:
	var storto: float = Navigazione._giro(r.muso - capo)
	if absf(storto) > 0.05:
		return signf(storto)
	return 1.0 if r.x * (1.0 if capo == 0.0 else -1.0) <= 1.0 else -1.0


func _in_corsia(r: Rullaggio, capo: float) -> float:
	var di_lato: float = (r.x - _corsia) * (1.0 if capo == 0.0 else -1.0)
	return clampf(2.5 * Navigazione._giro(capo + clampf(-di_lato * 0.02, -0.25, 0.25) - r.muso), -1.0, 1.0)


## staccato, o riattaccato: motore, ruote su appena c'è aria sotto, e su dritto finché chi gioca non prende la barra
func _sale(b: Battaglia, io: Aereo, c: ComandiVolo, m: ComandiVolo, t: float) -> void:
	var alto: float = io.pos.y - _terreno(b, io)
	_basso = minf(_basso, io.pos.y)
	m.emergenza = true
	m.freno = false
	m.flap = FLAP_DECOLLO
	m.carrello = io.pos.y - _basso < RUOTE_SU and t - _da < RUOTE_ENTRO and io.carrello > 0.5
	if io.modello is VoloArcade:
		if not c.emergenza:
			(io.modello as VoloArcade).accelera_max = ACCELERA_DOPO
		var su: float = clampf(3.0 * (SALE - io.vel.y / maxf(io.tas, 1.0)), -0.6, 0.6)
		m.beccheggio = su if _ferma(c) else maxf(m.beccheggio, su)      # così bassi, una barra ancora in avanti finirebbe in mare
	if alto > SALITA_FINO or t - _da > SALITA_MAX or c.beccheggio < -DECISA:
		if chiesto and pista != null and c.beccheggio >= -DECISA:      # non è venuta: si rifà il giro da solo
			_passa(Fase.GIRO, t)
			return
		if pista != null and _aspetta["a_terra"] != pista.nome:
			_niente_fino = t + LASCIA_PER * 2.0            # è appena partito: la sua nave non lo riprende subito
		_passa(Fase.VOLO, t)


# ---- il muso fuori dall'acqua ----

## il terreno più alto fra qui e dove sarà fra due secondi e mezzo
static func _terreno(b: Battaglia, io: Aereo) -> float:
	var alto: float = 0.0
	for s: float in [0.0, 0.6, 1.2, 1.8, 2.5]:
		alto = maxf(alto, b.mondo.quota_suolo(io.pos.x + io.vel.x * s, io.pos.z + io.vel.z * s))
	return alto


## Davide, 23/12: niente che impedisca di schiantarsi. Chi ha la barra in mano va dove vuole, e se sbaglia si schianta: l'HUD lo avvisa e basta.
## Resta un appoggio per quando è il secondo pilota a portare l'aereo (giro di pista e lancio del siluro): lì il terreno non se lo va a cercare.
const PAVIMENTO: float = 4.0            ## m sul suolo o sul mare: più giù non ci porta
const PAVIMENTO_ALA: float = 5.0        ## m in più in piena virata: l'ala bassa non deve entrare in acqua
const FUORI_ASSE: float = 40.0          ## m di lato dalla pista: da qui in là, in finale, si guarda il terreno
const MORBIDO: float = 1.4              ## 1/s: di quanti m/s si può scendere per ogni metro che resta (a 10 m dal pavimento, 14 m/s)
const GUARDA: Array[float] = [0.3, 0.6, 1.0, 1.5, 2.2]   ## s davanti: colline e scogliere
const MANO: float = 3.5                 ## quanta barra per ogni unità di seno della traiettoria che manca
const PICCHIATA: float = 0.25           ## seno: più ripidi di così si è in picchiata, e la richiamata si fa per tempo e a tutta barra
const MARGINE_TUFFO: float = 5.0        ## m in più per una picchiata: il muso ha il suo peso e risponde un attimo dopo

## `lui`: l'aereo lo sta portando qualcun altro (il copilota, con chi gioca a una torretta)
func tieni_su(b: Battaglia, io: Aereo, m: ComandiVolo, lui: bool = false) -> void:
	# anche in finale, finché si rientra di lato: il sentiero di discesa è libero solo sull'asse, accanto può esserci una collina
	var di_lato: bool = fase == Fase.FINALE and pista != null and pista.nave == null and absf(pista.dentro(io.pos).x) > FUORI_ASSE
	if not io.modello is VoloArcade or io.a_terra or (not lui and not di_lato and fase != Fase.GIRO and fase != Fase.LANCIO):
		return
	var tas: float = maxf(io.tas, 20.0)
	var qui: float = b.mondo.quota_suolo(io.pos.x, io.pos.z)
	var basso: float = qui + PAVIMENTO + PAVIMENTO_ALA * absf((io.modello as VoloArcade).rol)
	var deve: float = -MORBIDO * (io.pos.y - basso)            # la velocità verticale più bassa che si può avere, m/s
	for s: float in GUARDA:
		var la: float = b.mondo.quota_suolo(io.pos.x + io.vel.x * s, io.pos.z + io.vel.z * s)
		if la > qui + 1.0:
			deve = maxf(deve, (la + PAVIMENTO - io.pos.y) / s)
	var barra: float = clampf(MANO * (deve - io.vel.y) / tas, -1.0, 1.0)
	# in picchiata la dolcezza non basta: si calcola quanta quota serve a uscirne e si tira quando è ora
	var giu: float = clampf(-io.vel.y / tas, 0.0, 1.0)
	if giu > PICCHIATA:
		var serve: float = tas / RICHIAMA * (1.0 - sqrt(1.0 - giu * giu)) + tas * giu * PENSA
		if io.pos.y - maxf(qui, b.mondo.quota_suolo(io.pos.x + io.vel.x * 0.6, io.pos.z + io.vel.z * 0.6)) - serve < PAVIMENTO + MARGINE_TUFFO:
			barra = 1.0
	var volo: Quaternion = io.assetto_volo if io.assetto_volo.length_squared() > 0.5 else io.assetto
	if (volo * Vector3.UP).y <= -0.1:                          # a rovescio, tirare vuol dire andare giù
		if barra > 0.0:
			m.beccheggio = minf(m.beccheggio, -barra)
		return
	m.beccheggio = maxf(m.beccheggio, barra)
