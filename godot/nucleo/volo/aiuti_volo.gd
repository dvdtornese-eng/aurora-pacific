class_name AiutiVolo
extends RefCounted
## Il livello che sta fra lo stick e le superfici. Legge a.comandi e scrive nel modello le RICHIESTE alle superfici:
## alettone (-1..1), incidenza voluta (rad) e derapata voluta (rad). La fisica non sa quali aiuti ci sono.
##
## Con assistenza = 0 lo stick è la superficie (alettoni diretti, equilibratore attorno al centraggio di crociera).
## Con assistenza = 1 lo stick chiede velocità di rollio e fattore di carico; a stick fermo la traiettoria resta dov'è.
## Ogni voce va da 0 a 1 ed è indipendente dalle altre.

var assistenza: float = 0.0          ## stick = richiesta (1) o superficie (0)
var anti_stallo: float = 0.0         ## non fa superare l'incidenza critica
var coordinazione: float = 0.0       ## pedale automatico: derapata verso 0
var livella: float = 0.0             ## ali piatte a stick laterale fermo
var limite_g: float = 0.0            ## non fa superare il carico massimo
var compensa_picchiata: float = 0.0  ## toglie durezza e abbassamento del muso in picchiata
var assist_virata: float = 0.0       ## stick laterale = inclina e tira (un pollice solo)
var cuscino: float = 0.0             ## a stick fermo e a pelo di terra o d'acqua l'aereo smette di scendere da solo (non col carrello giù)
var smorzamento: float = 0.15        ## smorzamento minimo sempre presente

## moltiplicatori dichiarati del profilo (1 = l'aereo vero)
var molt_portanza: float = 1.0
var molt_potenza: float = 1.0
var molt_indotta: float = 1.0       ## resistenza della virata
var molt_rollio: float = 1.0
var molt_risposta: float = 1.0       ## prontezza del beccheggio
var g_max: float = 7.5               ## carico massimo con limite_g

const BANCATA_ASSISTITA: float = 1.466  ## rad (84°) a stick laterale pieno
const G_NEGATIVI: float = 2.5
const ALTEZZA_CUSCINO: float = 40.0     ## m sul suolo dove il cuscino comincia; è pieno a metà


## vicino all'agilità di oggi: tutto a 1, ala e motore generosi (dichiarati qui, non nascosti nella fisica)
static func arcade() -> AiutiVolo:
	var p: AiutiVolo = AiutiVolo.new()
	p.assistenza = 1.0
	p.anti_stallo = 1.0
	p.coordinazione = 1.0
	p.livella = 1.0
	p.limite_g = 1.0
	p.compensa_picchiata = 1.0
	p.assist_virata = 1.0
	p.cuscino = 1.0
	p.smorzamento = 1.0
	p.molt_portanza = 3.0
	p.molt_potenza = 1.3
	p.molt_indotta = 0.3
	p.molt_rollio = 2.2
	p.molt_risposta = 2.2
	p.g_max = 11.0
	return p


static func realistica() -> AiutiVolo:
	return AiutiVolo.new()


## valori scelti dal giocatore: le chiavi sono i nomi delle voci, quelle mancanti restano come in REALISTICA
static func personalizzata(valori: Dictionary) -> AiutiVolo:
	var p: AiutiVolo = AiutiVolo.new()
	for chiave: String in ["assistenza", "anti_stallo", "coordinazione", "livella", "limite_g", "compensa_picchiata", "assist_virata", "cuscino", "smorzamento"]:
		if valori.has(chiave):
			var v: float = valori[chiave]
			p.set(chiave, clampf(v, 0.0, 1.0))
	return p


## il profilo con cui volano gli aerei del computer: richieste pulite, fisica vera, nessun regalo
static func pilota_ia() -> AiutiVolo:
	var p: AiutiVolo = AiutiVolo.new()
	p.assistenza = 1.0
	p.anti_stallo = 1.0
	p.coordinazione = 1.0
	p.limite_g = 1.0
	p.compensa_picchiata = 1.0
	p.smorzamento = 1.0
	p.g_max = 8.0
	return p


func applica(m: VoloFisico, a: Aereo) -> void:
	var c: ComandiVolo = a.comandi
	var s: SchedeVolo.Scheda = m.scheda
	var vivo: float = 1.0 if a.menomazioni.pilota > 0.0 else 0.0
	var sx: float = clampf(c.rollio, -1.0, 1.0) * vivo
	var sy: float = clampf(c.beccheggio, -1.0, 1.0) * vivo
	var sz: float = clampf(c.imbardata, -1.0, 1.0) * vivo
	var guida: float = assistenza * vivo
	var mira: float = assist_virata * vivo

	# ---- beccheggio: il carico che tiene la traiettoria, il massimo e il minimo ----
	var ly: float = m.portanza_y       # quanto la portanza punta in alto
	var cg: float = m.cos_gamma
	var n0: float = cg * clampf(ly * 4.0, -1.6, 4.0 * ly)
	if ly > 0.5:
		n0 = cg / ly
	elif ly < -0.5:
		n0 = maxf(cg / ly, -1.5)
	var n_aero: float = m.carico_aerodinamico
	var n_su: float = minf(g_max, maxf(n_aero * 1.2, 1.3))
	var n_giu: float = -minf(G_NEGATIVI, maxf(n_aero * 0.7, 0.5))
	m.n_centro = n0
	m.n_su = n_su
	m.n_giu = n_giu
	var n: float = n0 + sy * (n_su - n0) if sy >= 0.0 else n0 - sy * (n_giu - n0)
	if cuscino > 0.0 and a.carrello < 0.5 and a.vel.y < 0.0 and m.altezza < ALTEZZA_CUSCINO and ly > 0.0:
		var vicino: float = clampf((ALTEZZA_CUSCINO - m.altezza) / (ALTEZZA_CUSCINO * 0.5), 0.0, 1.0)
		n += minf(-a.vel.y * 0.35, 1.5) * vicino * clampf(1.0 - absf(sy) * 4.0, 0.0, 1.0) * cuscino * vivo

	# ---- virata assistita: lo stick laterale sceglie la bancata, e si tira quanto serve ----
	var bancata_voluta: float = 0.0
	var virando: float = absf(sx) * mira
	if mira > 0.0:
		var n_g: float = minf(n_su, maxf(n_aero * 0.92, 1.05))
		var limite: float = Numeri.arcotan2(sqrt(n_g * n_g - 1.0), 1.0) if n_g > 1.0 else 0.0
		bancata_voluta = sx * minf(BANCATA_ASSISTITA, limite)
		if virando > 0.02:
			# in virata il carico è quello che tiene la quota con quella bancata, anche oltre i 60°
			var in_piano: float = cg / maxf(ly, 1.0 / maxf(n_g, 1.05)) if ly > 0.0 else n0
			var quota: float = -a.vel.y / maxf(m.velocita, 30.0) * 4.0
			var tieni: float = clampf(virando * 10.0, 0.0, 1.0) * clampf(1.0 - absf(sy) * 2.0, 0.0, 1.0) * mira
			n = clampf(lerpf(n, in_piano + quota, tieni), n_giu, n_su)
	var n_tetto: float = lerpf(14.0, g_max, limite_g)
	n = clampf(n, -lerpf(6.0, G_NEGATIVI, limite_g), n_tetto)
	var alfa_richiesta: float = m.alfa_per_carico(n)

	# stick diretto: centraggio di crociera, fondo corsa oltre lo stallo
	var centro: float = m.alfa_centraggio
	var alfa_diretta: float = centro + sy * (m.alfa_fondo_su - centro) if sy >= 0.0 else centro - sy * (m.alfa_fondo_giu - centro)
	var alfa_voluta: float = lerpf(alfa_diretta, alfa_richiesta, guida)

	if anti_stallo > 0.0:
		var su: float = lerpf(1.2, m.alfa_critica - 0.012, anti_stallo)
		var giu: float = lerpf(-1.2, m.alfa_critica_neg + 0.012, anti_stallo)
		alfa_voluta = clampf(alfa_voluta, giu, su)
		# salendo senza più velocità: si smette di tirare e il muso cade in avanti prima che il flusso si stacchi
		var v_min: float = m.velocita_stallo * 1.5
		var lento: float = clampf((v_min - m.velocita) / (v_min * 0.35), 0.0, 1.0) * clampf((a.vel.y / maxf(m.velocita, 1.0) - 0.25) * 4.0, 0.0, 1.0)
		alfa_voluta = lerpf(alfa_voluta, minf(alfa_voluta, 0.0), lento * anti_stallo)
	m.sup_alfa = alfa_voluta

	# ---- rollio ----
	var p_max: float = m.rollio_massimo
	var alettone: float = sx
	if guida > 0.0 and p_max > 0.01:
		var p_voluta: float = sx * p_max
		if mira > 0.0:
			var p_bancata: float = clampf((bancata_voluta - a.bancata) * m.guadagno_bancata, -p_max, p_max)
			# in verticale la bancata non vuol dire niente: resta il comando di velocità di rollio
			var piano: float = clampf((0.93 - absf(m.muso_y)) * 8.0, 0.0, 1.0)
			if livella <= 0.0 and virando < 0.02:
				p_bancata = 0.0
			p_voluta = lerpf(p_voluta, p_bancata, mira * piano)
		elif livella > 0.0:
			var fermo: float = clampf(1.0 - absf(sx) * 8.0, 0.0, 1.0) * clampf(1.0 - absf(sy) * 2.0, 0.0, 1.0)
			var piano2: float = clampf((0.9 - absf(m.muso_y)) * 6.0, 0.0, 1.0)
			p_voluta += clampf(-a.bancata * 2.2, -1.6, 1.6) * livella * fermo * piano2
		# l'aiuto compensa tre quarti dell'ala che manca: il resto si sente e va tenuto a mano
		var comando: float = p_voluta / p_max - 0.75 * m.rollio_spurio / p_max
		alettone = lerpf(sx, comando, guida)
	m.sup_rollio = clampf(alettone, -1.0, 1.0)

	# ---- timone: pedale destro = muso a destra = derapata negativa ----
	m.sup_beta = -sz * s.beta_max
	m.sup_coordina = coordinazione
