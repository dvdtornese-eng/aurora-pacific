class_name PilotaIA
extends RefCounted
## Il cervello di un pilota. decidi() va chiamato a ogni passo: ogni 0,2-0,4 s (sfasato per id) guarda (Situazione) e sceglie
## un obiettivo per utilità, con isteresi; a ogni passo porta avanti la manovra in corso (Manovre) e scrive a.intento.
##
## Per chi coordina (formazioni, squadriglia):
##  - ordine: &"" (libero di fare), &"formazione", &"attacca", &"rientra", &"disimpegna";
##  - con ordine &"formazione" e libero == false decidi() guarda ma NON scrive l'intento (ritorna false): lo scrive chi coordina.
##    `chiede_sgancio` diventa vero se è minacciato o ha un guasto serio: è il coordinatore che decide se lasciarlo libero;
##  - capo, compagno, bersaglio_assegnato: id, -1 nessuno.
## Per armi e battaglia: munizioni (0..1, le scrive chi spara), colpito(), sgancio (vero per un solo passo), ha_carico.

enum Obiettivo { PATTUGLIA, ATTACCA, ENERGIA, DISIMPEGNO, DIFESA, AIUTO, RIENTRO, RICONGIUNGI, MISSIONE }
const N_OBIETTIVI: int = 9
## come attaccare, se la missione lo dice: LIBERO = decide lui; PASSATA = scende, spara, risale; DUELLO = combatte girando;
## CODA = resta dietro a uno solo finché non cade, e si accorge tardi di chi arriva
enum Stile { LIBERO, PASSATA, DUELLO, CODA }
const STILI: Dictionary[String, int] = {"passata": Stile.PASSATA, "duello": Stile.DUELLO, "coda": Stile.CODA}
const FISSATO: float = 0.55      ## CODA: quota dell'allarme che gli resta per chi ha alle spalle
const PORTATA_PASSAGGIO: float = 420.0
const ANTICIPA: float = 0.5     ## quanto del moto del punto di mira si mette in conto prima (1 faceva sparare sempre troppo avanti)
const CORREGGI: float = 0.7     ## 1/s: quanto in fretta corregge lo scarto che resta
const PORTATA_FIANCO: float = 520.0
const MIRA_SU_CHI_VA_DRITTO: float = 0.5   ## chi vola diritto è un bersaglio facile per tutti: quota dell'errore che resta
const LASCIA_IL_TAGLIO: float = 350.0     ## m
const VEL_COLPO: float = 800.0    ## m/s, per l'anticipo di chi non ha armi in caccia; e il metro con cui si misura l'errore di mira

var profilo: ProfiliIA
var caso: Caso

# campi per il coordinamento
var ordine: StringName = &""
var capo: int = -1
var chi_guida: Aereo = null       ## il capo, dovunque sia: serve a ritrovarlo
var compagno: int = -1
var bersaglio_assegnato: int = -1
var vietato: int = -1             ## id di un aereo che questo pilota non può scegliere come bersaglio
var libero: bool = true
var stile: int = Stile.LIBERO
var inseguibile: bool = false      ## chi gioca col volo semplice deve poterlo inseguire: davanti a lui serpeggia (Manovre.DANZA)
var centro: Aereo = null           ## chi gioca, se la battaglia deve stargli attorno (Mischia); null = ognuno per conto suo
var taglio_dopo: float = 0.0       ## s: prima di allora non tocca a lui tagliargli la strada
var dietro: Aereo = null           ## chi gioca, mentre lo sta inseguendo (Inseguimento): lo sa anche se non l'ha visto
var dietro_fino: float = 0.0       ## s: se lo perde di muso, fin qui l'inseguimento vale ancora
var colpito_da: int = -1           ## chi lo ha colpito per ultimo
var colpito_a: float = -100.0      ## e quando (s del pilota)
var schiva_fino: float = -1.0      ## fin qui si scansa chi va per il suo compito (Compiti._schiva) o si difende chi rientra
var figura: int = -1               ## a che punto è delle figure di chi è inseguito (Manovre.DANZA)
var quota_figure: float = NAN      ## m: la quota a cui sono cominciate; le figure restano in quella fascia
var figure_basse: bool = false    ## chi va per la sua rotta o gira in cerchio fa le figure quasi in piano (Inseguimento)
var addosso_m: float = 0.0        ## m: con chi gioca più vicino di così la finestra delle figure si chiude (Inseguimento)
var figure_virata: float = 1.0   ## quanto sono strette le virate delle figure (Inseguimento)
var figure_durata: float = 1.0   ## quanto dura ognuna: meno di 1, una dopo l'altra più in fretta (Inseguimento)
var chiede_sgancio: bool = false

# missione (aerei da attacco, siluranti, bombardieri) e casa
var ha_carico: bool = false
var bersaglio_a_terra: Vector3 = Vector3.ZERO
var bersaglio_vel: Vector3 = Vector3.ZERO   ## se il bersaglio è una nave
var sgancio: bool = false
var casa: Vector3 = Vector3(0.0, 800.0, 6000.0)
var munizioni: float = 1.0

# stato
var tempo: float = 0.0
var obiettivo: int = Obiettivo.PATTUGLIA
var obiettivo_da: float = 0.0
var manovra: int = Manovre.Tipo.NESSUNA
var fase: int = 0
var manovra_da: float = 0.0
var fase_da: float = 0.0
var lato: float = 1.0
var rotta: Vector3 = Vector3.FORWARD      ## rotta orizzontale all'inizio della manovra
var motivo_fine: StringName = &""
var tempo_e: int = 0                     ## colpisco e scappo: 0 mi preparo, 1 attacco, 2 esco
var tempo_e_da: float = 0.0
var bersaglio_corrente: int = -1
var minaccia_corrente: int = -1
var bers: Aereo = null                    ## bersaglio della manovra (riferimento, non copia)
var minac: Aereo = null
var rifugio: Aereo = null

# fuoco
var _err_x: float = 0.0
var _err_y: float = 0.0
var _err_x1: float = 0.0
var _err_y1: float = 0.0
var _err_cambio: float = 0.0
var _raffica_fino: float = 0.0
var _pausa_fino: float = 0.0
var paura: float = 0.0
var _mira_prima: Vector3 = Vector3.ZERO
var _tasso: Vector3 = Vector3.ZERO
var _muso: Vector3 = Vector3.FORWARD
var _corretto: Vector3 = Vector3.ZERO

var _prossima: float = 0.0
var _visto: PackedFloat64Array = PackedFloat64Array()   ## per id: quando lo ha notato (-1 mai)
var _ultimo: PackedFloat64Array = PackedFloat64Array()  ## per id: l'ultima volta che lo ha visto
var contro_virata: bool = false           ## combatto di energia contro chi vira meglio di me
var _util: PackedFloat64Array = PackedFloat64Array()


func _init(a: Aereo = null, esperienza: int = 1, seme: int = 1) -> void:
	if a == null:             # una Copia: i campi arrivano dopo
		return
	caso = Caso.new((seme * 7919 + a.id * 104729 + 1) & Numeri.M32)
	profilo = ProfiliIA.crea(a.tipo, esperienza, caso)
	_prossima = float(posmod(a.id * 7, 16)) / 60.0
	lato = 1.0 if caso.numero() < 0.5 else -1.0
	_util.resize(N_OBIETTIVI)


func _cresci(id: int) -> void:
	var n0: int = _visto.size()
	if id < n0:
		return
	_visto.resize(id + 16)
	_ultimo.resize(id + 16)
	for i: int in range(n0, id + 16):
		_visto[i] = -1.0


## vero se il pilota sa del contatto (e ha avuto il tempo di reagire). Campo visivo, basso, sole e coda contano
func nota_contatto(id: int, u: Vector3, dist: float, avanti: Vector3, sole: Vector3, t: float) -> bool:
	_cresci(id)
	var assegnato: bool = id == bersaglio_assegnato
	if dist > profilo.vista and not assegnato:
		if _visto[id] >= 0.0 and t - _ultimo[id] > Situazione.DIMENTICA:
			_visto[id] = -1.0
		return false
	if _visto[id] >= 0.0 and t - _ultimo[id] > Situazione.DIMENTICA:
		_visto[id] = -1.0
	var davanti: bool = avanti.dot(u) > profilo.cos_campo
	var p: float = profilo.p_vista if davanti else profilo.p_coda
	if u.y < -0.35:
		p *= 0.45
	if sole.y > 0.0 and u.dot(sole) > 0.96:
		p *= 0.12
	if dist < 150.0:
		p = maxf(p, 0.6)
	if assegnato:
		p = 1.0
	if _visto[id] < 0.0:
		if caso.numero() >= p:
			return false
		_visto[id] = t
		_ultimo[id] = t
	elif davanti or caso.numero() < p * 2.0:
		_ultimo[id] = t
	return t - _visto[id] >= (0.0 if assegnato else profilo.t_reazione)


## chiamato dai danni quando arriva un colpo: ci si accorge subito di chi ha sparato
func colpito(da_id: int) -> void:
	paura = minf(1.0, paura + 0.35)
	if da_id >= 0:
		colpito_da = da_id
		colpito_a = tempo
		_cresci(da_id)
		_visto[da_id] = maxf(tempo - 10.0, 0.0)      # sotto zero vorrebbe dire «mai visto»
		_ultimo[da_id] = tempo


## qualcuno gli si è messo dietro: non aspetta il prossimo sguardo
func sveglia() -> void:
	_prossima = minf(_prossima, tempo + profilo.t_reazione * 0.5)


func decidi(a: Aereo, sit: Situazione, dt: float) -> bool:
	tempo += dt
	sgancio = false
	paura = maxf(0.0, paura - 0.12 * dt)
	var formato: bool = ordine == &"formazione" and not libero
	if tempo >= _prossima:
		_prossima = tempo + profilo.t_decisione * caso.tra(0.85, 1.15)
		sit.percepisci(a, self)
		bers = sit.bersaglio
		bersaglio_corrente = bers.id if bers != null else -1
		minac = dietro if dietro != null else sit.minaccia
		minaccia_corrente = minac.id if minac != null else -1
		rifugio = sit.amico_vicino
		chi_guida = sit.capo
		var altro: Aereo = minac if minac != null else bers
		contro_virata = stile <= Stile.PASSATA and profilo.dottrina == ProfiliIA.Dottrina.ENERGIA and profilo.esperienza > 0 and altro != null and ProfiliIA.dottrina_di(altro.tipo) == ProfiliIA.Dottrina.VIRATA
		if minac != null:
			paura = minf(1.0, paura + 0.04)
		chiede_sgancio = minac != null or sit.salute < 0.6 or sit.munizioni < 0.05     # anche da fuori: se no rientra subito
		# chi sta tagliando la strada finisce il passaggio, a meno che non gli stiano addosso
		if not formato and (manovra != Manovre.Tipo.TAGLIO or dietro != null or minac != null and sit.minaccia_dist < LASCIA_IL_TAGLIO or sit.salute < 0.5):
			_scegli_obiettivo(a, sit)
			Manovre.scegli(self, a, sit)
	if formato:
		manovra = Manovre.Tipo.NESSUNA
		return false
	var it: Intento = a.intento
	_muso = a.avanti()
	it.fuoco = false
	it.ali_livellate = false
	it.bancata = NAN
	it.segno = false
	it.virata_max = 1.0
	it.vel = VoloLontano.vel_crociera(a.tipo)
	it.quota_minima = 90.0
	it.freni_picchiata = false
	it.bersaglio = -1
	if bers != null and not bers.vivo:
		bers = null
		bersaglio_corrente = -1
		_prossima = minf(_prossima, tempo + profilo.t_reazione * 0.5)
	if minac != null and not minac.vivo:
		minac = null
		minaccia_corrente = -1
	Manovre.passo(self, a, sit.mondo, dt)
	Manovre.resta(self, a)
	_fuoco(a, dt)
	_salva_la_velocita(a)
	_salva_dal_suolo(a, sit.mondo)
	return true


func _scegli_obiettivo(a: Aereo, s: Situazione) -> void:
	var u: PackedFloat64Array = _util
	u.fill(-1.0)
	var pr: ProfiliIA = profilo
	var armato: bool = s.munizioni > 0.05
	var bombardiere: bool = pr.dottrina == ProfiliIA.Dottrina.ORIZZONTALE
	u[Obiettivo.PATTUGLIA] = 0.1
	if s.capo != null and (s.capo.pos - a.pos).length_squared() > 500.0 * 500.0:
		u[Obiettivo.RICONGIUNGI] = 0.3 + 0.2 * pr.disciplina
	if ha_carico and pr.dottrina >= ProfiliIA.Dottrina.ATTACCO:
		u[Obiettivo.MISSIONE] = 0.85 + 0.15 * pr.disciplina
	if s.minaccia != null and not bombardiere:
		u[Obiettivo.DIFESA] = 0.55 + 1.0 * (1.0 - s.minaccia_dist / Situazione.MINACCIA_DIST)
		if u[Obiettivo.MISSIONE] > 0.0 and s.minaccia_dist > 350.0:
			u[Obiettivo.DIFESA] *= 0.7
		if stile == Stile.CODA and paura < 0.5:
			u[Obiettivo.DIFESA] *= FISSATO      # finché non lo colpiscono pensa solo alla sua preda
	var soglia: float = 0.5 + 0.3 * pr.prudenza
	if s.salute < soglia:
		u[Obiettivo.DISIMPEGNO] = 0.9 + (soglia - s.salute)
	if s.salute < 0.35 or (not armato and not ha_carico and pr.dottrina <= ProfiliIA.Dottrina.VIRATA) or ordine == &"rientra":
		u[Obiettivo.RIENTRO] = 1.1 + (0.3 if s.salute < 0.2 else 0.0)
	if ordine == &"disimpegna":
		u[Obiettivo.DISIMPEGNO] = 1.5
	var caccia: bool = pr.dottrina <= ProfiliIA.Dottrina.VIRATA
	# con chi gioca in coda un caccia non torna a casa e non se ne va: gli fa fare il giro. Chi ha un ordine lo segue, e chi è fissato
	# sulla sua preda finché non lo colpiscono non se ne accorge
	if dietro != null and caccia and not ha_carico and ordine != &"rientra" and ordine != &"disimpegna" and (stile != Stile.CODA or paura >= 0.5):
		u[Obiettivo.DIFESA] = 2.0
	if s.bersaglio != null and armato and (caccia or (not ha_carico and s.distanza < 500.0 and s.ata < 0.6)):
		var att: float = 0.5 + 0.35 * pr.aggressivita
		att += clampf(s.d_energia / 2000.0, -0.15, 0.15)
		if ordine == &"attacca" or s.bersaglio.id == bersaglio_assegnato:
			att += 0.35
		u[Obiettivo.ATTACCA] = att
		var deficit: float = -s.d_energia if stile <= Stile.PASSATA else 0.0     # chi duella o sta in coda non va a riprendere quota
		if pr.dottrina == ProfiliIA.Dottrina.ENERGIA and pr.esperienza > 0 and s.distanza > 800.0 and deficit > 120.0:
			u[Obiettivo.ENERGIA] = 0.5 + 0.25 * pr.prudenza + clampf(deficit / 700.0, 0.0, 0.35)
		elif deficit > 500.0 and s.distanza > 700.0:
			u[Obiettivo.ENERGIA] = 0.45 + 0.3 * pr.prudenza
		if s.quota_libera < 350.0 and s.distanza > 600.0:
			u[Obiettivo.ENERGIA] = maxf(u[Obiettivo.ENERGIA], 0.8)
	if s.aiuto != null and armato and caccia and s.minaccia == null:
		u[Obiettivo.AIUTO] = 0.6 + 0.35 * pr.disciplina
	if u[obiettivo] > 0.0:
		u[obiettivo] += 0.18
	var meglio: int = 0
	for i: int in N_OBIETTIVI:
		if u[i] > u[meglio]:
			meglio = i
	var urgente: bool = meglio == Obiettivo.DIFESA or meglio == Obiettivo.RIENTRO
	if meglio != obiettivo and (urgente or tempo - obiettivo_da > 1.5 or u[obiettivo] < 0.0):
		obiettivo = meglio
		obiettivo_da = tempo
		Manovre.chiudi(self, &"cambio di obiettivo")
	if obiettivo == Obiettivo.AIUTO and s.aiuto != null:
		bers = s.aiuto
		bersaglio_corrente = bers.id


## soluzione di tiro: dove puntare perché i colpi arrivino (anticipo sulla velocità relativa e caduta), più l'errore suo
func mira(a: Aereo, o: Aereo, con_errore: bool) -> Vector3:
	var d: Vector3 = o.pos - a.pos
	var vr: Vector3 = o.vel - a.vel
	var t: float = _volo_del_colpo(a, d.length())
	t = _volo_del_colpo(a, (d + vr * t).length())
	var p: Vector3 = d + vr * t
	p.y += 0.5 * Numeri.G * t * t
	var u: Vector3 = p.normalized()
	if con_errore:
		u = (u + a.destra() * _err_x + a.sopra() * _err_y).normalized()
	return u


static func _volo_del_colpo(a: Aereo, d: float) -> float:
	var dn: Danni = a.danni as Danni
	var t: float = dn.armamento.tempo_di_volo(d, MondoSim.densita_relativa(a.pos.y)) if dn != null and dn.armamento != null else 0.0
	return t if t > 0.0 else d / VEL_COLPO


## il muso segue il punto con ritardo: chi sa volare punta un po' oltre, di quanto il punto si sta spostando
func insegui(voluta: Vector3, dt: float) -> Vector3:
	if _mira_prima != Vector3.ZERO:
		var tasso: Vector3 = (voluta - _mira_prima) / dt
		if tasso.length_squared() < 1.5:
			_tasso += (tasso - _tasso) * 0.15
	_mira_prima = voluta
	# e quello che ancora manca lo si corregge guardando dove punta il muso davvero: chi è bravo lo azzera
	var manca: Vector3 = voluta - _muso
	if manca.length_squared() < 0.04:
		_corretto = (_corretto + manca * (CORREGGI * dt)).limit_length(0.12)
	else:
		_corretto *= 0.97
	return (voluta + (_tasso * (ANTICIPA / VoloLontano.MIRA_K) + _corretto) * profilo.compenso).normalized()


func _fuoco(a: Aereo, dt: float) -> void:
	# errore che si muove piano: ogni mezzo secondo o poco più un nuovo punto, e ci si va con continuità
	if tempo >= _err_cambio:
		_err_cambio = tempo + caso.tra(0.5, 1.1)
		var amp: float = profilo.errore_mira * (1.0 + 0.18 * maxf(0.0, absf(a.carico) - 1.5)) * (1.0 + 1.2 * paura)
		if bers != null:
			amp *= lerpf(MIRA_SU_CHI_VA_DRITTO, 1.0, clampf(absf(bers.carico - 1.0) * 0.8, 0.0, 1.0))
			# più il colpo ci mette ad arrivare, più è difficile indovinare dove sarà il bersaglio: i cannoni lenti dello Zero sbagliano di più
			var lontano: float = maxf((bers.pos - a.pos).length(), 60.0)
			amp *= maxf(1.0, _volo_del_colpo(a, lontano) * VEL_COLPO / lontano)
		_err_x1 = caso.tra(-amp, amp)
		_err_y1 = caso.tra(-amp, amp)
	var k: float = minf(1.0, 3.0 * dt)
	_err_x += (_err_x1 - _err_x) * k
	_err_y += (_err_y1 - _err_y) * k
	if manovra == Manovre.Tipo.NESSUNA or not Manovre.SPARA[manovra] or munizioni <= 0.0:
		# i mitraglieri dei bombardieri tirano su chi li minaccia senza muovere l'aereo
		if profilo.dottrina == ProfiliIA.Dottrina.ORIZZONTALE and minac != null and (minac.pos - a.pos).length_squared() < 600.0 * 600.0:
			a.intento.bersaglio = minac.id
			a.intento.fuoco = true
		return
	var o: Aereo = bers
	if o == null:
		return
	a.intento.bersaglio = o.id
	var d2: float = (o.pos - a.pos).length_squared()
	# nel passaggio la finestra dura poco: le .50 si aprono da lontano (senza, l'asso, che spara solo da vicino, ci perdeva)
	var portata: float = maxf(profilo.portata, PORTATA_PASSAGGIO) if manovra >= Manovre.Tipo.PASSAGGI else profilo.portata
	if manovra == Manovre.Tipo.FIANCO:
		portata = PORTATA_FIANCO         # un bombardiere è grosso e il passaggio dura tre secondi
	if d2 > portata * portata:
		return
	var cono: float = 0.012 + 12.0 / maxf(sqrt(d2), 60.0) + (0.03 if profilo.esperienza == 0 else 0.0)
	if a.avanti().dot(mira(a, o, true)) < 1.0 - cono * cono * 0.5:
		return
	if tempo < _pausa_fino:
		return
	if tempo >= _raffica_fino + 0.15:
		_raffica_fino = tempo + profilo.t_raffica
	if tempo >= _raffica_fino:
		_pausa_fino = tempo + profilo.t_pausa
		return
	a.intento.fuoco = true


## inseguendo qualcuno più in alto non ci si appende all'elica: lento, si sale solo quanto regge il motore
func _salva_la_velocita(a: Aereo) -> void:
	var d: Vector3 = a.intento.dir
	if d.y <= 0.0:
		return
	var x: float = a.tas / float(VoloLontano.scheda(a.tipo)[5])
	var regge: float = VoloLontano.SALITA_IA * VoloLontano.salita(a.tipo, a.pos.y) / maxf(a.tas, 30.0)
	var massimo: float = lerpf(-0.05, regge, clampf((x - 1.15) / 0.35, 0.0, 1.0)) + maxf(0.0, x - 1.5) * 0.9
	var piano: float = sqrt(d.x * d.x + d.z * d.z)
	if d.y <= massimo or piano < 0.05:
		return
	var lungo: float = sqrt(1.0 - massimo * massimo)
	a.intento.dir = Vector3(d.x / piano * lungo, massimo, d.z / piano * lungo)


## ultima parola: se il terreno si avvicina si richiama, qualunque cosa si stesse facendo
func _salva_dal_suolo(a: Aereo, mondo: MondoSim) -> void:
	var v: Vector3 = a.vel
	var suolo: float = maxf(mondo.quota_suolo(a.pos.x, a.pos.z), mondo.quota_suolo(a.pos.x + v.x * 2.5, a.pos.z + v.z * 2.5))
	suolo = maxf(suolo, mondo.monte_davanti(a.pos.x, a.pos.z, v.x, v.z))
	var libero_m: float = a.pos.y - suolo
	var margine: float = 110.0 + maxf(0.0, -v.y) * 4.0
	if manovra >= Manovre.Tipo.ANTICIPO and manovra <= Manovre.Tipo.RIENTRO or manovra >= Manovre.Tipo.PASSAGGI:
		# combattendo vicino all'acqua non si molla il nemico: si toglie solo la parte dell'ordine che porta troppo in basso
		var fondo: float = 70.0 + 30.0 * profilo.prudenza
		var piu_giu: float = -clampf((libero_m - fondo) / maxf(v.length() * 3.5, 200.0), -0.12, 1.0)
		var d: Vector3 = a.intento.dir
		if d.y < piu_giu:
			var piano_l: float = sqrt(d.x * d.x + d.z * d.z)
			var lungo: float = sqrt(1.0 - piu_giu * piu_giu)
			if piano_l > 0.05:
				a.intento.dir = Vector3(d.x / piano_l * lungo, piu_giu, d.z / piano_l * lungo)
		margine = 60.0 + maxf(0.0, -v.y) * 3.0
	if manovra == Manovre.Tipo.SILURO:
		margine = 15.0 + maxf(0.0, -v.y) * 4.0
	elif manovra == Manovre.Tipo.PICCHIATA_BOMBA:
		margine = 120.0 + maxf(0.0, -v.y) * 3.0
	if libero_m >= margine:
		return
	var h: Vector3 = Vector3(v.x, 0.0, v.z)
	h = h.normalized() if h.length_squared() > 1.0 else rotta
	a.intento.dir = Vector3(h.x, clampf((margine - libero_m) / 60.0, 0.1, 1.2), h.z).normalized()
	a.intento.virata_max = 2.0
	a.intento.ali_livellate = false
	a.intento.bancata = NAN
	a.intento.vel = VoloLontano.vel_massima(a.tipo)
	a.intento.nota = &"richiamo: terra vicina"
	if manovra != Manovre.Tipo.NESSUNA and manovra != Manovre.Tipo.SILURO and manovra != Manovre.Tipo.PICCHIATA_BOMBA:
		Manovre.chiudi(self, &"terra vicina")
