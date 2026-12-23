class_name VoloFisico
extends ModelloVolo
## Volo a forze e momenti. Un oggetto per aereo: tiene lo stato del flusso sulle due ali e le richieste alle superfici.
## Forze: portanza (ala sinistra e destra separate), resistenza, fianco, spinta dell'elica, peso.
## Momenti: rollio dalle due ali e dagli alettoni, beccheggio e imbardata come richiami smorzati verso l'incidenza e la
## derapata volute. Integrazione semi-implicita, due sottopassi per passo. Nessun oggetto creato per passo.

const RHO0: float = 1.225
const SOTTOPASSI: int = 2
const BRACCIO_ALA: float = 0.23     ## centro di spinta di mezza ala, in aperture alari

var scheda: SchedeVolo.Scheda
var aiuti: AiutiVolo

## flusso
var stallo_sx: float = 0.0
var stallo_dx: float = 0.0
## grandezze del sottopasso, lette da aiuti e autopilota
var velocita: float = 0.0           ## rispetto all'aria, m/s
var pressione: float = 0.0          ## dinamica, Pa
var cos_gamma: float = 1.0
var portanza_y: float = 1.0
var muso_y: float = 0.0
var alfa_critica: float = 0.3
var alfa_critica_neg: float = -0.25
var alfa_centraggio: float = 0.05
var alfa_fondo_su: float = 0.35
var alfa_fondo_giu: float = -0.2
var carico_aerodinamico: float = 1.0  ## g al limite dello stallo
var velocita_stallo: float = 40.0     ## rispetto all'aria, a questa quota, con questa ala, m/s
var rollio_massimo: float = 1.0       ## rad/s con alettoni a fondo, ora
var guadagno_bancata: float = 3.2     ## quanto in fretta la virata assistita va alla bancata voluta
var rollio_spurio: float = 0.0        ## rad/s verso destra che l'aereo farebbe da solo (ala colpita)
var spinta: float = 0.0               ## N
var spinta_piena: float = 0.0         ## N, a tutta potenza d'emergenza
var altezza: float = 1000.0           ## m sopra il suolo
var n_centro: float = 1.0
var n_su: float = 6.0
var n_giu: float = -2.0
## richieste alle superfici (le scrive AiutiVolo)
var sup_rollio: float = 0.0
var sup_alfa: float = 0.05
var sup_beta: float = 0.0
var sup_coordina: float = 0.0

var _cl_max: float = 1.5
var _cl_0: float = 0.0               ## portanza aggiunta dai flap
var _peso: float = 1.0
var _partito: bool = false


func _init(s: SchedeVolo.Scheda = null, a: AiutiVolo = null) -> void:
	scheda = s if s != null else SchedeVolo.scheda(&"f4u")
	aiuti = a if a != null else AiutiVolo.realistica()


func passo(a: Aereo, dt: float, mondo: MondoSim) -> void:
	var h: float = dt / float(SOTTOPASSI)
	if not _partito:
		_partito = true
		_assesta(a, mondo)
	for i: int in SOTTOPASSI:
		_sottopasso(a, h, mondo)
	var man: float = 0.0 if a.comandi.freno else clampf(a.comandi.manetta, 0.0, 1.0)
	a.giri = 0.25 + 0.65 * man * minf(1.0, a.menomazioni.spinta) + (0.1 if a.comandi.emergenza else 0.0)


## l'aereo è stato spostato da fuori (un salto di tempo della missione): il prossimo passo lo rimette in assetto
func riparte() -> void:
	_partito = false
	stallo_sx = 0.0
	stallo_dx = 0.0


## chi mette in volo l'aereo dà muso e velocità nella stessa direzione: qui il muso sale di quanto serve all'ala per reggere il
## peso. Senza, il primo mezzo secondo è una piccola caduta, che a pelo d'acqua finisce male.
func _assesta(a: Aereo, mondo: MondoSim) -> void:
	altezza = a.pos.y - mondo.quota_suolo(a.pos.x, a.pos.z)
	var aria: Vector3 = a.vel - mondo.vento
	var v: float = aria.length()
	var sopra: Vector3 = a.assetto * Vector3.UP
	if v < 25.0 or sopra.y < 0.2 or absf(aria.dot(sopra)) > 0.01 * v:
		return
	pressione = 0.5 * RHO0 * MondoSim.densita_relativa(a.pos.y) * v * v
	_peso = scheda.massa * Numeri.G
	var critica: float = scheda.cl_max / scheda.cla + scheda.alfa0
	var alfa: float = clampf(alfa_per_carico(sopra.y), 0.0, critica - 0.02)
	a.assetto = (a.assetto * Quaternion(alfa * 0.5, 0.0, 0.0, 1.0)).normalized()


## incidenza che serve per tirare n g alla velocità di adesso
func alfa_per_carico(n: float) -> float:
	var sost: float = maxf(pressione * scheda.superficie * aiuti.molt_portanza, 1.0)
	return clampf((n * _peso / sost - _cl_0) / scheda.cla + scheda.alfa0, -0.6, 0.6)


## il carico che si può tenere senza perdere velocità né quota, a tutta potenza
func carico_sostenibile() -> float:
	var qs: float = maxf(pressione * scheda.superficie, 1.0)
	var cl2: float = (spinta_piena / qs - scheda.cd0) / (scheda.k_indotta * aiuti.molt_indotta)
	if cl2 <= 0.0:
		return 0.5
	return minf(sqrt(cl2) * qs / _peso, carico_aerodinamico)


func _cl(alfa: float, st: float) -> float:
	var s: SchedeVolo.Scheda = scheda
	var attaccato: float = clampf((alfa - s.alfa0) * s.cla + _cl_0, -0.75 * _cl_max, _cl_max)
	if st <= 0.0:
		return attaccato
	var segno: float = 1.0 if alfa >= s.alfa0 else -1.0
	var fine: float = clampf((1.62 - absf(alfa)) / 0.8, 0.0, 1.0)
	return lerpf(attaccato, segno * 0.68 * _cl_max * fine, st)


## lo stallo entra in fretta e se ne va con calma, e solo quando l'incidenza è tornata un po' sotto la critica
func _flusso(st: float, alfa: float, spostamento: float, h: float) -> float:
	var margine: float = 0.045 if st > 0.4 else 0.0
	var oltre: float = maxf(alfa - (alfa_critica - spostamento - margine), (alfa_critica_neg + margine) - alfa)
	# con l'anti stallo pieno il flusso non si stacca mai (resta il tetto del CL massimo: nessuna portanza regalata)
	var meta: float = clampf(oltre / 0.05, 0.0, 1.0) * (1.0 - aiuti.anti_stallo)
	var tau: float = 0.12 if meta > st else 0.45
	return st + (meta - st) * minf(1.0, h / tau)


func _sottopasso(a: Aereo, h: float, mondo: MondoSim) -> void:
	var s: SchedeVolo.Scheda = scheda
	var men: Menomazioni = a.menomazioni
	var c: ComandiVolo = a.comandi
	var avanti: Vector3 = a.assetto * Vector3.FORWARD
	var sopra: Vector3 = a.assetto * Vector3.UP
	var destra: Vector3 = a.assetto * Vector3.RIGHT
	var aria: Vector3 = a.vel - mondo.vento
	var v: float = maxf(aria.length(), 1.0)
	var vv: Vector3 = aria / v if aria.length() > 0.5 else avanti
	var u: float = aria.dot(avanti)
	var w: float = -aria.dot(sopra)
	var lat: float = aria.dot(destra)
	var alfa: float = Numeri.arcotan2(w, u)
	var beta: float = Numeri.arcotan2(lat, sqrt(u * u + w * w))

	var sigma: float = MondoSim.densita_relativa(a.pos.y)
	var q: float = 0.5 * RHO0 * sigma * v * v
	var v_ind: float = v * sqrt(sigma)
	var mach: float = v / (340.3 * sqrt(1.0 - 2.25577e-5 * clampf(a.pos.y, 0.0, 11000.0)))
	velocita = v
	pressione = q

	# ---- ala, limiti e superfici disponibili ----
	var flap: float = clampf(c.flap, 0.0, 1.0)
	_cl_0 = 0.45 * flap
	_cl_max = s.cl_max + s.delta_cl_flap * flap
	_peso = s.massa * Numeri.G
	alfa_critica = (_cl_max - _cl_0) / s.cla + s.alfa0
	alfa_critica_neg = (-0.75 * _cl_max - _cl_0) / s.cla + s.alfa0
	var sost: float = q * s.superficie * aiuti.molt_portanza
	carico_aerodinamico = sost * _cl_max / _peso
	velocita_stallo = v / sqrt(maxf(carico_aerodinamico, 0.01))
	var duro: float = maxf(0.0, v_ind / s.v_duro - 1.0) * (1.0 - 0.6 * aiuti.compensa_picchiata)
	var forza: float = 9.5 / (1.0 + 6.0 * duro * duro)   # g che il braccio del pilota riesce a chiedere
	var a_su: float = minf(alfa_critica + 0.085, (forza * _peso / maxf(sost, 1.0) - _cl_0) / s.cla + s.alfa0)
	alfa_centraggio = clampf((_peso / (s.q_crociera * s.superficie * aiuti.molt_portanza) - _cl_0) / s.cla + s.alfa0, -0.05, alfa_critica - 0.05)
	alfa_fondo_su = maxf(a_su, alfa_centraggio + 0.02)
	alfa_fondo_giu = maxf(alfa_critica_neg - 0.05, (-0.4 * forza * _peso / maxf(sost, 1.0) - _cl_0) / s.cla + s.alfa0)
	cos_gamma = sqrt(maxf(0.0, 1.0 - vv.y * vv.y))
	muso_y = avanti.y
	var su_portanza: Vector3 = destra.cross(vv)
	var lung: float = su_portanza.length()
	su_portanza = su_portanza / lung if lung > 0.05 else sopra
	portanza_y = su_portanza.y
	a.bancata = Numeri.arcotan2(-destra.y, sopra.y)

	# ---- rollio: velocità massima del tipo a questa velocità indicata, e smorzamento delle ali ----
	var y_ala: float = s.apertura * BRACCIO_ALA
	var smorz: float = q * s.superficie * s.cla * y_ala * y_ala / (v * s.inerzia_rollio)
	smorz = maxf(smorz, 0.8) * lerpf(1.0, 1.5, aiuti.assistenza) * aiuti.molt_risposta
	guadagno_bancata = 3.2 * aiuti.molt_risposta
	rollio_massimo = s.rollio_massimo(v_ind * 3.6) * aiuti.molt_rollio

	# ---- le due ali: ognuna vede l'incidenza sua (rollio e derapata) e stalla per conto suo ----
	var giro_ala: float = a.omega.z * y_ala / maxf(v, 15.0)
	var alfa_sx: float = alfa + giro_ala
	var alfa_dx: float = alfa - giro_ala
	stallo_sx = _flusso(stallo_sx, alfa_sx, 0.12 * beta, h)
	stallo_dx = _flusso(stallo_dx, alfa_dx, -0.12 * beta, h)
	var stallo: float = maxf(stallo_sx, stallo_dx)
	var cl_sx: float = _cl(alfa_sx, stallo_sx)
	var cl_dx: float = _cl(alfa_dx, stallo_dx)
	var l_sx: float = 0.5 * sost * cl_sx * men.portanza_sx
	var l_dx: float = 0.5 * sost * cl_dx * men.portanza_dx
	var portanza: float = l_sx + l_dx

	# ---- resistenza ----
	var cl: float = 0.5 * (cl_sx + cl_dx)
	var cd: float = s.cd0 * men.resistenza + s.k_indotta * aiuti.molt_indotta * cl * cl + s.cd_flap * flap
	cd += s.cd_carrello * a.carrello
	if c.freni_picchiata and s.cd_freni_picchiata > 0.0:
		cd += s.cd_freni_picchiata
	elif c.freno:
		cd += s.cd_freno
	var oltre_mach: float = maxf(0.0, mach - s.mach_critico)
	cd += 6.0 * oltre_mach * oltre_mach + 0.08 * oltre_mach
	if stallo > 0.0:
		var sa: float = Numeri.sen(alfa)
		cd += stallo * (0.02 + 0.9 * sa * sa)
	cd += 0.5 * beta * beta
	var resistenza: float = q * s.superficie * cd

	# ---- motore ed elica ----
	var manetta: float = 0.0 if c.freno else clampf(c.manetta, 0.0, 1.0)
	var potenza: float = s.potenza_utile(a.pos.y, sigma) * aiuti.molt_potenza
	spinta_piena = minf(potenza * s.rendimento(v) / v, s.spinta_statica * aiuti.molt_potenza) * men.spinta
	if not c.emergenza:
		potenza *= s.quota_militare
	spinta = minf(potenza * s.rendimento(v) / v, s.spinta_statica * aiuti.molt_potenza) * manetta * men.spinta

	aiuti.applica(self, a)

	# ---- forze ----
	var forza_tot: Vector3 = su_portanza * portanza - vv * resistenza + avanti * spinta - destra * (q * s.superficie * 0.9 * beta)
	var acc: Vector3 = forza_tot / s.massa
	a.carico = acc.dot(sopra) / Numeri.G
	acc.y -= Numeri.G

	# ---- momenti ----
	var om: Vector3 = a.omega
	# rollio: smorzamento e asimmetrie vengono dalla differenza di portanza delle ali, gli alettoni si aggiungono
	var ali: float = (l_dx - l_sx) * y_ala / s.inerzia_rollio
	var sano: float = (men.portanza_sx + men.portanza_dx) * 0.5
	var smorz_ali: float = smorz * sano
	# la parte che smorza è già in «ali» quando il flusso è attaccato; il resto (tenuta a bassa velocità, aiuti) si aggiunge
	var base: float = q * s.superficie * s.cla * y_ala * y_ala / (v * s.inerzia_rollio) * sano * aiuti.molt_portanza
	var extra: float = maxf(0.0, smorz_ali - base) * (1.0 - 0.7 * stallo)
	var efficacia: float = men.rollio * (1.0 - 0.65 * stallo)
	var p_max_qui: float = rollio_massimo
	var alettoni: float = sup_rollio * p_max_qui * maxf(smorz, base) * efficacia
	var diedro: float = 0.9 * beta * clampf(q / 4000.0, 0.0, 1.0)
	om.z += h * (ali - alettoni + diedro)
	# lo smorzamento aggiunto è implicito: non può diventare instabile
	om.z /= 1.0 + h * extra
	if base > smorz_ali:
		om.z *= 1.0 + h * minf(base - smorz_ali, 3.0) * 0.5 * (1.0 - stallo)
	var statico_sx: float = 0.5 * sost * _cl(alfa, stallo_sx) * men.portanza_sx
	var statico_dx: float = 0.5 * sost * _cl(alfa, stallo_dx) * men.portanza_dx
	rollio_spurio = -(statico_dx - statico_sx) * y_ala / s.inerzia_rollio / maxf(maxf(smorz, base), 0.5)

	# beccheggio: richiamo smorzato dell'incidenza verso quella voluta; q_via è quanto sta già curvando la traiettoria
	var ritmo: float = clampf(v_ind / s.v_crociera, 0.25, 1.35)
	var wn: float = maxf(1.4, s.wn_beccheggio * ritmo * aiuti.molt_risposta)
	var zeta: float = lerpf(0.5, 0.9, maxf(aiuti.smorzamento, aiuti.assistenza))
	var q_via: float = acc.dot(su_portanza) / maxf(v, 25.0)
	var alfa_voluta: float = sup_alfa - 1.4 * oltre_mach * (1.0 - aiuti.compensa_picchiata)
	var errore: float = clampf(alfa_voluta - alfa, -0.5, 0.5)
	var comando_q: float = wn * wn * errore * men.beccheggio - 0.9 * stallo * (1.0 - aiuti.anti_stallo)
	var sm_q: float = 2.0 * zeta * wn
	om.x = (om.x + h * (comando_q + sm_q * q_via)) / (1.0 + h * sm_q)

	# imbardata: la coda rimette il muso nel vento; la coppia dell'elica lo tira a sinistra a bassa velocità
	var wy: float = maxf(0.7, s.wn_imbardata * ritmo)
	var sm_r: float = 2.0 * lerpf(0.35, 1.0, maxf(sup_coordina, aiuti.smorzamento * 0.6)) * wy
	var lento: float = s.v_crociera / maxf(v_ind, 35.0)
	var coppia: float = s.coppia * manetta * men.spinta * lento * lento * (1.0 - sup_coordina)
	var r_via: float = -acc.dot(destra) / maxf(v, 25.0)
	var comando_r: float = -wy * wy * clampf(beta - sup_beta * men.imbardata, -0.6, 0.6) + coppia
	om.y = (om.y + h * (comando_r + sm_r * r_via)) / (1.0 + h * sm_r)

	om.x = clampf(om.x, -4.0, 4.0)
	om.y = clampf(om.y, -3.0, 3.0)
	om.z = clampf(om.z, -6.0, 6.0)
	a.omega = om

	# ---- integrazione: prima le velocità, poi assetto e posizione con quelle nuove ----
	a.vel += acc * h
	var vel_q: float = a.vel.length_squared()
	if vel_q > 122500.0:
		a.vel *= 350.0 / sqrt(vel_q)
	var giro: Quaternion = a.assetto * Quaternion(om.x, om.y, om.z, 0.0)
	a.assetto = (a.assetto + giro * (0.5 * h)).normalized()
	a.pos += a.vel * h
	var suolo: float = mondo.quota_suolo(a.pos.x, a.pos.z)
	altezza = a.pos.y - suolo
	# più in fretta di così, a ruote dentro o in acqua è uno schianto, e lo decide Danni
	a.a_terra = altezza <= 0.0 and a.vel.y > -5.0 and a.comandi.carrello and suolo > 0.3
	if altezza <= 0.0:
		# niente carrello né urti qui: l'aereo non passa sotto il suolo, al resto pensa chi fa gli atterraggi
		a.pos.y = suolo
		a.vel.y = maxf(a.vel.y, 0.0)

	a.tas = v
	a.alfa = alfa
	a.beta = beta
	a.stallo = stallo
