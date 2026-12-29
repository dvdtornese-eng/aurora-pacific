class_name Rullaggio
extends ModelloVolo
## Un aereo con le ruote su un ponte di volo o su una pista: sta fermo trasportato dalla nave, corre, frena, prende il cavo, si stacca.
## È passoRulla di src/sim/volo.js con i numeri di src/sim/pista.js, dove quelli valgono per tutti gli aerei; velocità di stacco e spinta
## vengono invece dalla scheda del tipo (peso, stallo, motore). Lo stato è a 64 bit e in coordinate del ponte: così chi è fermo non
## scivola mai, qualunque cosa faccia la nave.
## Quando le ruote si staccano, `volo` torna a guidare; se l'aereo è ancora troppo lento resta qui, appeso in aria, e scende: o prende
## velocità prima del mare o ci finisce dentro.

const ATTRITO: float = 1.6             ## m/s²: le gomme (da qui a TIENI_GIU: PISTA di pista.js, stessi nomi)
const RESISTENZA: float = 0.035        ## m/s² per ogni m/s
const FRENO_AUTO: float = 1.6          ## senza motore né freno il pilota rallenta da solo
const FRENO: float = 9.0
const FRENO_DOLCE: float = 3.0         ## m/s²: chi atterra col secondo pilota non inchioda
const RIMBALZO_MAX: float = 0.6        ## m/s: toccando, chi gioca non torna su più di così (e non si ritrova in volo)
const CODA_GIU: float = 0.15           ## rad/s: il muso di chi ha toccato va al suo posto sulle tre ruote
const MOLLA: float = 150.0
const SMORZA: float = 3.4
const SMORZA_VEL: float = 0.4
const CORSA_GAMBA: float = 0.32
const PORTA_MAX: float = 1.6
const TIENI_GIU: float = 0.6
const ASSETTO_RAPIDO: float = 2.6
const STICK_ASSETTO: float = 0.12
const QUOTA_VOLO: float = 2.4          ## m sopra le ruote a riposo: oltre si vola
const VEL_MAX: float = 70.0
const VEL_FUORI: float = 20.0          ## m/s: oltre, chi esce di pista o prende un ostacolo è perduto (velSchianto)
const OLTRE_PISTA: Vector2 = Vector2(14.0, 25.0)   ## m d'erba oltre il lato e oltre i capi in cui si può ancora rullare
const CAT_CORSA: float = 22.0          ## m di corsa della catapulta idraulica di prua (H 2-1 delle portaerei di scorta: 73 piedi)
const CAT_VEL: float = 36.0            ## m/s rispetto alla nave alla fine della corsa: circa 70 nodi [DA VERIFICARE per un P-47]
const CAT_MOTORE: float = 1.2          ## s a tutto motore, poi l'ufficiale fa scattare
const GANCIO: float = 5.0              ## m dietro le ruote principali
const BOLTER_DOPO: float = 6.0         ## m oltre l'ultimo cavo: mancato
const FERMA_IN: float = 60.0           ## m: il gioco web dice 55, 60, 66 e 72 secondo il cavo; qui uno per tutti
const PRESA_MIN: float = 8.0           ## m/s
const GANCIO_ALTO: float = 0.5         ## m: chi rimbalza più in alto passa sopra i cavi [scelta di gioco]
const BORDO: float = 15.0              ## m dal bordo: senza motore il conto «ce la fa?» si fa solo da qui
const PRENDE_CADENDO: float = 4.0      ## m/s che col motore si guadagnano ancora scendendo oltre il bordo [DA VERIFICARE]

## m/s² di spinta per ogni kW per chilo: il gioco web dà 6,5 a tutti gli aerei, tarato sul P-51D (1215 kW, 4427 kg). Chi è più pesante o
## ha meno motore accelera meno, in proporzione
const SPINTA: float = 6.5 / (1215.0 / 4427.0)
## a quante volte lo stallo le ali reggono il peso nell'assetto di decollo. Il gioco web ha 42 m/s per tutti: qui vengono 40-42
const STACCO: float = 1.15
const PORTANZA_MAX: float = STACCO * STACCO   ## oltre c'è lo stallo
const RESISTENZA_IN_ARIA: float = 1.2  ## m/s² in più per un aereo lento, a muso alto e carrello fuori [DA VERIFICARE]

## per aereo: quanto stanno sotto le ruote (m, aerei-dati.js) e l'assetto in rad da fermo, in corsa a coda alta e al decollo (ASSETTO di
## pista.js). Chi ha il carrello nel modello ha i primi due misurati lì, e prova_aerei li controlla.
const TERRA: Dictionary[StringName, Array] = {
	&"sbd": [1.77, 0.206, 0.0, 0.12], &"tbf": [2.06, 0.194, 0.0, 0.12], &"f6f": [2.03, 0.144, 0.0, 0.11], &"f4f": [1.27, 0.127, 0.0, 0.11],
	&"f4u": [2.01, 0.234, 0.06, 0.17], &"tbd": [2.23, 0.26, 0.0, 0.12],
	&"a6m": [1.52, 0.197, 0.0, 0.11], &"p51": [1.82, 0.212, 0.0, 0.11], &"p47": [1.90, 0.216, 0.0, 0.12],
	&"p40": [2.18, 0.248, 0.0, 0.1], &"b25": [2.18, 0.002, 0.06, 0.08], &"pb4y": [2.48, 0.004, 0.06, 0.08], &"b29": [2.55, 0.0, 0.06, 0.08], &"b17": [2.65, 0.0, 0.06, 0.08], &"g3m": [2.58, 0.161, 0.0, 0.08], &"ki21": [2.74, 0.144, 0.0, 0.08], &"ki43": [1.79, 0.221, 0.0, 0.1],
	&"b26": [2.24, 0.002, 0.0, 0.08], &"b6n": [2.23, 0.115, 0.0, 0.1], &"d4y": [1.87, 0.192, 0.0, 0.1], &"b5n": [2.07, 0.248, 0.0, 0.1],
	&"p38": [2.04, 0.0, 0.0, 0.1],                      ## triciclo: fermo e in corsa sta dritto
	&"g4m": [2.59, 0.1, 0.0, 0.08],                     ## misurato sul modello del 22/12
	&"j2m": [1.92, 0.2, 0.0, 0.1],
	&"j7w": [2.27, 0.0, 0.0, 0.1],                      ## triciclo, come il P-38
	&"t28": [1.99, 0.0, 0.0, 0.1],                      ## triciclo
	&"c47": [3.2, 0.176, 0.0, 0.1],
	&"a5m": [1.8, 0.172, 0.0, 0.11], &"d3a": [1.83, 0.202, 0.0, 0.11],      ## ruote fisse
}
const TERRA_ALTRI: Array = [2.2, 0.1, 0.0, 0.08]   ## [DA VERIFICARE]
const SENZA_GANCIO: Array[StringName] = [&"p38", &"p40", &"p47", &"p51", &"b17", &"pb4y", &"b29", &"j2m", &"b25", &"b26", &"c47", &"g3m", &"g4m", &"ki21", &"ki43", &"pby", &"j7w", &"t28"]   ## aerei di terra

var ponte: Ponte = null
var volo: ModelloVolo = null           ## chi lo fa volare quando si stacca
var x: float = 0.0
var z: float = 0.0
var muso: float = 0.0                  ## rad rispetto alla prua (alla rotta, quando è in aria), + = a destra
var v: float = 0.0                     ## m/s rispetto al ponte
var sopra: float = 0.0                 ## m delle ruote sul ponte, + = staccate, - = gambe compresse
var sale: float = 0.0                  ## m/s
var assetto: float = 0.0               ## rad, muso su
var cavo: int = 0                      ## quello che lo tiene, dal primo da poppa; 0 = nessuno
var atterra: bool = false              ## è sceso dal cielo: il gancio cerca un cavo. Chi parte ha i cavi abbassati
var sceso: bool = false                ## è arrivato dal cielo, e resta vero: chi è stato messo qui (in fila, in cima) no
var successo: StringName = &""         ## che cosa è successo in questo passo: cavo, mancato, vola, urto, fuori. Lo legge Portaerei

var catapulta: float = 0.0             ## m di corsa che restano sulla catapulta; 0 = non c'è, o ha già lasciato
var _al_massimo: float = 0.0           ## s da quando chi è sulla catapulta ha dato tutto motore

var in_aria: bool = false              ## oltre il bordo, ma ancora troppo lento per volare
var px: float = 0.0
var py: float = 0.0
var pz: float = 0.0
var ax: float = 0.0                    ## velocità rispetto all'aria, sul piano
var az: float = 0.0

var _vento: Vector3 = Vector3.ZERO
var _frena: float = 0.0                ## m/s² del cavo
var _ruote: float = 0.0
var _riposo: float = 0.0
var _corsa: float = 0.0
var _stacca: float = 0.0
var _porta_a: float = 42.0             ## m/s a cui le ali reggono il peso
var _vola_da: float = 38.0             ## m/s: da qui guida di nuovo il modello di volo
var _motore: float = 6.5               ## m/s² a tutta manetta

# chi gioca, sceso dal cielo: atterra a tre punti. `assetto` (le ali, e quindi il freno) fa come sempre; il muso che si vede no
var _giocatore: bool = false
var _toccato: bool = false             ## il tocco è già stato letto
var _incidenza: float = 0.0            ## rad di muso in più che aveva in volo (VoloArcade)
var _muso_visto: float = -10.0         ## rad; -10 = si vede l'assetto vero


static func ruote(tipo: StringName) -> float:
	return TERRA.get(tipo, TERRA_ALTRI)[0]


## m di corsa a tutto motore prima di staccarsi, stimati senza muovere nessun aereo (nell'aria ferma e in piano): chi fa partire deve
## sapere se la pista davanti basta. Fuori pista di corsa si è perduti
static func corsa_di_stacco(tipo: StringName, spinta: float = 1.0) -> float:
	var s: SchedeVolo.Scheda = SchedeVolo.scheda(tipo)
	var porta_a: float = STACCO * s.stallo_v * sqrt(s.massa / s.massa_stallo)
	var motore: float = SPINTA * s.potenza_emergenza / 1000.0 / s.massa * spinta
	var va: float = 0.0
	var strada: float = 0.0
	while va < porta_a and strada < 3000.0:
		var q: float = va / porta_a
		va += maxf(0.2, motore - RESISTENZA * va - ATTRITO * (1.0 - q * q)) * 0.25
		strada += va * 0.25
	return strada * 1.1 + 65.0       # tarato sulle corse vere di tutti gli aerei: la coda che si alza e il distacco (prova_piste)


## a quanto va rispetto a ciò che ha sotto le ruote: su un ponte è fermo anche se la nave corre
static func velocita_a_terra(a: Aereo) -> float:
	var r: Rullaggio = a.modello as Rullaggio
	return r.v if r != null else a.vel.length()


## mette un aereo su un ponte: `volo_dopo` lo riprenderà quando si stacca
static func su(a: Aereo, p: Ponte, volo_dopo: ModelloVolo, px0: float, pz0: float, muso0: float = 0.0) -> Rullaggio:
	var r: Rullaggio = Rullaggio.new()
	r.ponte = p
	r.volo = volo_dopo
	r.x = px0
	r.z = pz0
	r.muso = muso0
	var t: Array = TERRA.get(a.tipo, TERRA_ALTRI)
	r._ruote = t[0]
	r._riposo = t[1]
	r._corsa = t[2]
	r._stacca = t[3]
	var s: SchedeVolo.Scheda = SchedeVolo.scheda(a.tipo)
	r._porta_a = STACCO * s.stallo_v * sqrt(s.massa / s.massa_stallo)    # la massa è quella a pieno carico
	r._vola_da = 1.02 * r._porta_a / STACCO                       # appena sopra lo stallo
	if volo_dopo is VoloLontano:
		r._vola_da = maxf(r._vola_da, VoloLontano.scheda(a.tipo)[5])   # più piano quel modello non sa andare
	r._motore = SPINTA * s.potenza_emergenza / 1000.0 / s.massa
	r.assetto = r._riposo
	r.sopra = -Numeri.G / MOLLA            # sotto il peso le gambe sono già scese
	r._giocatore = a.giocatore
	var arcade: VoloArcade = volo_dopo as VoloArcade
	r._incidenza = arcade.incidenza if arcade != null else 0.0
	a.modello = r
	r._scrivi(a, r.v)
	return r


func passo(a: Aereo, dt: float, mondo: MondoSim) -> void:
	successo = &""
	_vento = mondo.vento
	var c: ComandiVolo = a.comandi
	var gas: float = _gas(a)
	var destra: float = clampf(c.rollio + c.imbardata, -1.0, 1.0)
	if atterra and not _toccato:
		_toccato = true
		if _giocatore:                                # ciò che si vede resta, le ali tornano all'assetto della traiettoria
			_muso_visto = assetto
			assetto -= _incidenza
	if in_aria:
		_appeso(a, gas, destra, c.beccheggio, dt)
	else:
		_corre(a, gas, destra, c.beccheggio, c.freno and gas <= 0.0, dt)


## quanto motore si sta dando, 0..1: nell'arcade la manetta è il turbo, come nel gioco web; col volo fisico c'è la leva
func _gas(a: Aereo) -> float:
	var c: ComandiVolo = a.comandi
	return (1.0 if c.emergenza else (c.manetta if volo is VoloFisico and not c.freno else 0.0)) * a.menomazioni.spinta


## in corsa, il ponte che resta davanti basta ancora per staccarsi? A fine ponte ci vuole la velocità per volare (ciò che si ha nell'aria
## in più della corsa è nave e vento). Senza motore il conto si fa solo arrivati al bordo: prima si può ancora darlo
func ce_la_fa(a: Aereo) -> bool:
	var davanti: float = z - ponte.prua if Numeri.coseno(muso) >= 0.0 else ponte.poppa - z
	var gas: float = _gas(a)
	if gas <= 0.0 and davanti > BORDO:
		return true
	var spinta: float = maxf(0.0, _motore * gas - RESISTENZA * v - ATTRITO * 0.5)
	return sqrt(v * v + 2.0 * spinta * maxf(0.0, davanti)) + a.tas - v >= _vola_da - (PRENDE_CADENDO if gas > 0.0 else 0.0)


func _corre(a: Aereo, gas: float, destra: float, su_giu: float, frena: bool, dt: float) -> void:
	var posate: bool = sopra <= 0.02
	if v > 0.3 and catapulta <= 0.0:                             # da fermo non gira su sé stesso
		muso += destra * 0.8 * clampf(v / 10.0, 0.3, 1.0) / (1.0 + v / 40.0) * (1.0 if posate else 0.4) * dt
	var rotta: float = ponte.rotta + muso
	var fx: float = Numeri.sen(rotta)
	var fz: float = -Numeri.coseno(rotta)
	# le ali sentono la corsa, la nave e il vento insieme
	var porta_via: Vector3 = ponte.velocita(x, z)
	var aria: float = maxf(0.0, v + (porta_via.x - _vento.x) * fx + (porta_via.z - _vento.z) * fz)

	var porta: float = _portanza(aria, gas, su_giu, dt)
	var su_acc: float = Numeri.G * (porta - 1.0)
	if sopra < 0.0:
		su_acc -= MOLLA * sopra + (SMORZA + SMORZA_VEL * absf(sale)) * sale
	sale += su_acc * dt
	if _muso_visto > -10.0 and gas <= 0.0:
		sale = minf(sale, RIMBALZO_MAX)
	sopra += sale * dt
	if sopra < -CORSA_GAMBA:
		sopra = -CORSA_GAMBA
		sale = maxf(sale, 0.0)

	# gomme e freni contano quanto peso portano le ruote
	var peso: float = maxf(0.0, 1.0 - porta) if posate else 0.0
	var acc: float = -RESISTENZA * v - (ATTRITO * peso if v > 0.0 else 0.0) + _motore * gas
	if frena:
		acc -= FRENO * peso
	else:
		if gas <= 0.0 and v > 2.0 and v < 0.86 * _porta_a:
			acc -= FRENO_AUTO * peso
		if a.comandi.freno_dolce and gas <= 0.0:
			acc -= FRENO_DOLCE * peso
	if ponte.pendenza != 0.0 and v > 0.0:
		acc -= Numeri.G * ponte.pendenza * Numeri.coseno(muso)      # in salita ci si ferma prima, in discesa dopo
	if cavo > 0:
		acc = -_frena                       # il cavo decide tutto, anche col motore al massimo
	v = clampf(v + acc * dt, 0.0, VEL_MAX)
	if a.comandi.freni_tirati and v < 1.0:
		v = 0.0
	if _muso_visto > -10.0:
		_posa_la_coda(gas, dt)
	if catapulta > 0.0:
		_tira(gas, dt)
	if cavo > 0 and v < 1.0:
		v = 0.0
		cavo = 0
	var x0: float = x
	var z0: float = z
	x += Numeri.sen(muso) * v * dt
	z -= Numeri.coseno(muso) * v * dt
	if atterra:
		_cerca_cavo(a, z0 + GANCIO, z + GANCIO)
	if ponte.isola.has_point(Vector2(x, z)):
		urta(x0, z0)
	elif ponte.nave == null and not ponte.sopra(x, z, OLTRE_PISTA.y, OLTRE_PISTA.x):
		urta(x0, z0)
	elif sopra > QUOTA_VOLO or (ponte.nave != null and not ponte.sopra(x, z)):
		_lascia_il_ponte(fx, fz)
	_scrivi(a, aria)
	a.giri = 0.25 + 0.75 * gas


## toccato con le principali, il muso va dove sta sulle tre ruote (chi ha il ruotino di coda lo alza, il triciclo lo abbassa piano).
## Ridando motore torna quello vero, senza scatti
func _posa_la_coda(gas: float, dt: float) -> void:
	if gas > 0.0:
		_muso_visto = move_toward(_muso_visto, assetto, CODA_GIU * 2.0 * dt)
		if absf(_muso_visto - assetto) < 0.005:
			_muso_visto = -10.0
	else:
		_muso_visto = move_toward(_muso_visto, _riposo, CODA_GIU * dt)


## sulla catapulta: fermo finché il motore non è al massimo da CAT_MOTORE secondi, poi una spinta sola fino alla fine della corsa
func _tira(gas: float, dt: float) -> void:
	muso = 0.0
	if catapulta >= CAT_CORSA:
		v = 0.0
		_al_massimo = _al_massimo + dt if gas > 0.0 else 0.0
		if _al_massimo < CAT_MOTORE:
			return
	v = CAT_VEL * sqrt(maxf(0.002, 1.0 - catapulta / CAT_CORSA))      # spinta costante: circa tre volte il peso
	catapulta = maxf(0.0, catapulta - v * dt)


## contro l'isola, un altro aereo o fuori pista: piano ci si ferma lì, di corsa è finita
func urta(x0: float, z0: float) -> void:
	if v >= VEL_FUORI:
		successo = &"urto"
	x = x0
	z = z0
	v = 0.0


## quanta parte del peso reggono le ali, e intanto l'assetto segue ciò che il pilota vuole
func _portanza(aria: float, gas: float, su_giu: float, dt: float) -> float:
	var q: float = aria / _porta_a
	var k: float = clampf((q - 0.52) / 0.29, 0.0, 1.0)        # la coda si alza fra 22 e 34 m/s su 42
	var coda: float = k * k * (3.0 - 2.0 * k) * clampf(v / 10.0, 0.0, 1.0)   # da fermo, anche col vento forte, sta sul ruotino
	var vuole: float = lerpf(_riposo, _corsa, coda)
	var niente: float = minf(_corsa, _riposo) - 0.1           # l'assetto in cui le ali non portano
	if in_aria or (gas > 0.0 and (q >= 1.19 or (su_giu > 0.2 and q >= 0.9))):
		vuole = _stacca + (0.03 * maxf(0.0, su_giu) if not in_aria else STICK_ASSETTO * su_giu)
	elif gas > 0.0 or q < 0.81:
		vuole += su_giu * STICK_ASSETTO * coda
	if gas <= 0.0 and not in_aria and q * q > TIENI_GIU:
		vuole = minf(vuole, niente + TIENI_GIU / (q * q) * (_stacca - niente))   # dopo il tocco si resta giù
	var minimo: float = minf(_corsa, _stacca) - 0.03
	var massimo: float = maxf(_riposo, _stacca + 0.03)
	if not in_aria:
		vuole = clampf(vuole, minimo, massimo)
	assetto += (vuole - assetto) * minf(1.0, ASSETTO_RAPIDO * (3.0 if vuole < assetto and gas <= 0.0 else 1.0) * dt)
	return minf(PORTA_MAX, q * q * clampf((assetto - niente) / (_stacca - niente), 0.0, PORTANZA_MAX))


## il gancio passa da z0 a z1 (verso prua): il primo cavo che scavalca lo ferma in FERMA_IN metri
func _cerca_cavo(a: Aereo, z0: float, z1: float) -> void:
	if ponte.cavi.is_empty():
		atterra = false
		return
	var prende: bool = ponte.aperto() and v >= PRESA_MIN and sopra <= GANCIO_ALTO and a.carrello >= 1.0 and not a.tipo in SENZA_GANCIO
	for i: int in ponte.cavi.size():
		if prende and z0 > ponte.cavi[i] and z1 <= ponte.cavi[i]:
			cavo = i + 1
			_frena = v * v / (2.0 * FERMA_IN)
			atterra = false
			successo = &"cavo"
			return
	if z1 < ponte.cavi[ponte.cavi.size() - 1] - BOLTER_DOPO:
		atterra = false
		successo = &"mancato"


# ---- oltre il bordo ----

## da qui la nave non lo porta più: si tiene la velocità che aveva nell'aria
func _lascia_il_ponte(fx: float, fz: float) -> void:
	var p: Vector3 = ponte.punto(x, z, sopra + _ruote)
	var via: Vector3 = ponte.velocita(x, z)
	px = p.x
	py = p.y
	pz = p.z
	ax = fx * v + via.x - _vento.x
	az = fz * v + via.z - _vento.z
	sale += via.y
	muso += ponte.rotta
	cavo = 0
	atterra = false
	_muso_visto = -10.0
	in_aria = true


func _appeso(a: Aereo, gas: float, destra: float, su_giu: float, dt: float) -> void:
	muso += destra * 0.3 * dt
	var fx: float = Numeri.sen(muso)
	var fz: float = -Numeri.coseno(muso)
	var aria: float = maxf(0.0, ax * fx + az * fz)
	var porta: float = _portanza(aria, gas, su_giu, dt)
	sale += (Numeri.G * (porta - 1.0) - 0.05 * sale) * dt
	var acc: float = _motore * gas - RESISTENZA * aria - RESISTENZA_IN_ARIA * porta
	ax += fx * acc * dt
	az += fz * acc * dt
	px += (ax + _vento.x) * dt
	pz += (az + _vento.z) * dt
	py += sale * dt
	if aria >= _vola_da:
		successo = &"vola"
	_scrivi(a, aria)
	a.giri = 0.25 + 0.75 * gas


## le ruote sono staccate e l'aria regge: torna a guidare il modello di volo, con la traiettoria e il muso di adesso
func riprende_il_volo(a: Aereo) -> void:
	a.modello = volo
	a.a_terra = false
	a.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	var arcade: VoloArcade = volo as VoloArcade
	if arcade == null:
		return
	arcade.inizia(a)
	# inizia() fa andare l'aereo dove guarda il muso: qui il muso è alto e l'aereo va ancora quasi dritto
	var va: float = sqrt(ax * ax + sale * sale + az * az)
	arcade.vel = va
	arcade.dx = ax / va
	arcade.dy = sale / va
	arcade.dz = az / va


func _scrivi(a: Aereo, aria: float) -> void:
	a.a_terra = not in_aria
	if in_aria:
		a.vel = Vector3(ax + _vento.x, sale, az + _vento.z)
		a.pos = Vector3(px, py, pz)
		a.assetto = (Ponte.verso(muso) * _alza()).normalized()
	else:
		var rotta: float = ponte.rotta + muso
		a.vel = ponte.velocita(x, z) + Vector3(Numeri.sen(rotta) * v, sale, -Numeri.coseno(rotta) * v)
		if ponte.pendenza != 0.0:
			a.vel.y += ponte.pendenza * Numeri.coseno(muso) * v
		a.pos = ponte.punto(x, z, sopra + _ruote)
		a.assetto = (ponte.assetto() * Ponte.verso(muso) * _alza()).normalized()
	a.assetto_volo = a.assetto
	a.tas = aria
	a.omega = Vector3.ZERO
	a.carico = 1.0
	a.alfa = 0.0
	a.beta = 0.0
	a.stallo = 0.0
	a.bancata = Numeri.arcotan2(-(a.assetto * Vector3.RIGHT).y, (a.assetto * Vector3.UP).y)


func _alza() -> Quaternion:
	var su: float = maxf(assetto, _muso_visto) if _muso_visto > -10.0 else assetto
	return Quaternion(Numeri.sen(su * 0.5), 0.0, 0.0, Numeri.coseno(su * 0.5))
