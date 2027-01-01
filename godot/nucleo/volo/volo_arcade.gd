class_name VoloArcade
extends ModelloVolo
## Il volo di oggi (src/sim/volo.js, solo il volo in aria), copiato bit per bit. Lo prova prove/prova_volo_arcade.gd.
##
## Un oggetto per aereo: lo stato vero sta qui, in float a 64 bit (Vector3 e Quaternion sono a 32 bit e non bastano
## per restare identici). Alla fine di ogni passo lo stato viene copiato nell'Aereo, che grafica e IA leggono soltanto:
## se si sposta l'aereo da fuori (ricomparsa, inizio) bisogna chiamare inizia() o inizia_in_rotta().
##
## L'ordine delle operazioni è quello del JavaScript: non «semplificare» le formule, cambierebbe l'ultimo bit.
## Restano fuori: rullaggio, carrello, portaerei, cavi, scuola, temporale, nemici e colpi.

const PASSO: float = 1.0 / 60.0

const FUOCO: int = 1
const TURBO: int = 2
const FRENO: int = 4
const MANOVRA: int = 32

# MANOVRE di volo.js
const RICARICA: int = 150
const INVULNERABILE: int = 36
const DURATA_TONNEAU: int = 66
const DURATA_IMMELMANN: int = 140
const DURATA_SCARTO: int = 48

# REGOLE e REGOLE.diretto di volo.js
const VEL_CROCIERA: float = 82.0
const VEL_TURBO: float = 128.0
const VEL_FRENO: float = 52.0
const VEL_MIN: float = 24.0
const VEL_MAX: float = 160.0
const SPINTA: float = 0.25
const AVVIO: float = 6.0
const RILASCIO: float = 6.5
const BANCATA: float = 9.0
const BANCATA_RILASCIO: float = 6.0
const ADERENZA: float = 14.0
const GRAVITA: float = 0.55
const ATTRITO: float = 2.2
const AGILITA: float = 0.5
const AGILE_MIN: float = 0.62
const AGILE_MAX: float = 1.25
const RATE_BECCHEGGIO: float = 1.3
const VIRATA: float = 1.2
const TETTO: float = 2600.0
const ALT_RUOTE: float = 1.5     ## PISTA.altRuote: sotto questa quota sul suolo, a carrello su, è un urto

# AREA e ARENA di mondo.js
const AREA_CX: float = 0.0
const AREA_CZ: float = -500.0
const AREA_MURO: float = 9800.0
const ARENA_CX: float = -2000.0
const ARENA_CZ: float = -700.0
const ARENA_RAGGIO: float = 2200.0
const ARENA_RIENTRO: float = 550.0
const BORDO_DA: float = 500.0       ## m prima del muro dell'area da cui l'aereo comincia a virare
const BORDO_PIENO: float = 200.0    ## in quanti metri la virata diventa piena
const ARENA_MURO: float = 900.0
const ARENA_TETTO: float = 1800.0

# CARBURANTE di volo.js: passi di crociera con il pieno = 10 minuti × 60 × 60
const CARB_PASSI: float = 36000.0
const CARB_TURBO: float = 1.8
const CARB_FRENO: float = 0.7
const CARB_RISERVA: float = 0.25
const CARB_SECCO_VEL: float = 0.62
const PICCHIATA_PULITA: float = 190.0  ## m/s: dove finisce la picchiata di un picchiatore senza freni [DA VERIFICARE]
const FRENI_IN_PIANO: float = 0.78     ## freni aperti in volo livellato: quanto resta della velocità voluta [DA VERIFICARE]
## la salita che costa: lo slancio porta su in fretta per qualche centinaio di metri, poi si sale quanto permette il motore
const SLANCIO: float = 700.0           ## m guadagnati oltre la salita vera prima di aver speso tutto [scelta di gioco]
const SLANCIO_LIBERO: float = 0.4      ## fin qui il volo è quello di oggi: looping, Immelmann e strappi non cambiano
const SLANCIO_RIPRESA: float = 50.0    ## s in piano per riaverlo tutto; scendendo torna prima
const SALITA_EMERGENZA: float = 1.25   ## in più della salita vera, con l'emergenza
const VEL_SALITA: float = 0.75         ## della crociera: sotto, senza più slancio, il muso cede
const CEDE: float = 0.9                ## rad/s
const SENZA_MOTORE: float = 4.0    ## m/s di quota persi planando col motore fermo [scelta di gioco: oggi il motore non si guasta]

## per aereo: fattori vel, beccheggio, virata (sim/aerei-dati.js, numeri di gioco); chi non c'è vola come il P-51D
const AEREI: Dictionary = {
	"p51": [1.0, 1.0, 1.0], "f4u": [1.0, 1.04, 1.06], "p38": [1.05, 0.95, 0.92], "p47": [1.03, 0.92, 0.9],
	"jfight": [0.95, 1.08, 1.12], "a6m": [0.9, 1.15, 1.2], "sbd": [0.84, 0.92, 0.85], "tbf": [0.86, 0.8, 0.78],
	"f4f": [0.88, 1.03, 1.05], "f6f": [1.0, 1.0, 1.0], "b25": [0.85, 0.72, 0.7], "c47": [0.80, 0.62, 0.62], "g4m": [0.84, 0.74, 0.7],
	"p40": [0.93, 1.02, 1.0], "a5m": [0.8, 1.2, 1.28], "tbd": [0.72, 0.8, 0.76], "b26": [0.92, 0.7, 0.68],
	"p47d": [1.03, 0.92, 0.9], "a6m46": [0.9, 1.15, 1.2], "rustwing": [0.88, 1.05, 1.08],
	"g3m": [0.87, 0.72, 0.68], "ki43": [0.92, 1.16, 1.21], "j7w": [1.06, 0.92, 0.9], "t28": [0.9, 1.05, 1.05],
}

## RILIEVI di rilievi.js: x, z, raggio del muro invisibile (nello stesso ordine)
const RILIEVI: PackedFloat64Array = [
	5200.0, 6300.0, 2250.0,
	3300.0, -8200.0, 2650.0,
	-11500.0, 1500.0, 3300.0,
	-8000.0, 6500.0, 2700.0,
	-2500.0, -11800.0, 3650.0,
	-4200.0, 4800.0, 950.0,
]

# ---- stato (nomi di volo.js) ----
var passo_n: int = 0
var px: float = 0.0
var py: float = 0.0
var pz: float = 0.0
# q = assetto da disegnare (con l'inclinazione in virata), qv = assetto del volo; ordine w, x, y, z
var qw: float = 1.0
var qx: float = 0.0
var qy: float = 0.0
var qz: float = 0.0
var vw: float = 1.0
var vx: float = 0.0
var vy: float = 0.0
var vz: float = 0.0
var dx: float = 0.0
var dy: float = 0.0
var dz: float = -1.0
var motore: float = 1.0                    ## messa a punto del motore di chi gioca (Dotazione): 1 = di serie
var vel: float = VEL_CROCIERA
var wr: float = 0.0
var wp: float = 0.0
var wy: float = 0.0
var rol: float = 0.0
var rol_auto: int = 0
var tieni: int = 0
## a dito: con poca leva l'aereo torna sempre dritto, anche da ali verticali o rovesciate. Nel gioco web oltre gli 80° le ali restavano
## dov'erano finché la leva non era lasciata del tutto: op7-g2, 22/12, tre minuti con l'orizzonte in verticale dietro a un nemico
var raddrizza: bool = false
var _storto: int = 0                     ## passi di fila con le ali oltre gli 80° e poca leva
const STORTO_DA: int = 45                ## 0,75 s: un tonneau o una gran volta passano di lì e non vanno disturbati
var manovra: int = 0             ## 0 nessuna, 1 tonneau, 2 Immelmann, 3 scarto
var manovra_da: int = 0
var manovra_lato: int = 1
var manovra_prossima: int = 1
var manovra_pronta: int = 0
var manovra_tasto: int = 0
var manovre: int = 0
var invulnerabile_fino: int = 0
var rientro: float = 0.0         ## 0..1, quanto comanda il rientro nell'arena
var avviso_confine: bool = false
var carb: float = -1.0           ## 1 = pieno, −1 = senza conto
var secco: bool = false

# ---- condizioni del volo ----
var arena: bool = false          ## true = dentro l'arena del Dogfight
var muri: bool = true            ## i confini della mappa del gioco web (muro, rilievi, tetto). La Battaglia li toglie e mette i suoi
var raggio_area: float = 0.0     ## m, senza muri: oltre non si va; prima di arrivarci l'aereo vira e scorre lungo il bordo (0 = nessun limite)
var centro_x: float = 0.0
var centro_z: float = 0.0
var tetto: float = TETTO         ## m, senza muri
var picchiata_freni: float = 0.0 ## m/s a cui si ferma la picchiata coi freni aperti (dati: picchiata_freni_ms); 0 = l'aereo non ne ha
var freni_aperti: bool = false   ## ComandiVolo.freni_picchiata
var salita_vera: float = 0.0     ## m/s al livello del mare (dati: salita_iniziale_ms); 0 = si sale senza fine, come nel gioco web
var tangenza: float = 10000.0    ## m: lassù la salita finisce
var speso: float = 0.0           ## slancio consumato, 0..1
var vento_x: float = 0.0         ## dove soffia, m/s (passo() lo prende dal mondo)
var vento_z: float = 0.0
var manovra_chiesta: bool = false  ## il pulsante delle manovre (ComandiVolo non lo ha): vale la pressione

# ---- eventi dell'ultimo passo ----
var manovra_iniziata: bool = false ## per chi deve far perdere la mira ai nemici
var urto: bool = false             ## ha toccato suolo o mare (solo con passo(); lo schianto lo decide chi chiama)

# regole di questo aereo (regoleDi)
var _croc: float = VEL_CROCIERA
var _turbo: float = VEL_TURBO
var _freno: float = VEL_FRENO
var _vmax: float = VEL_MAX
var _beccheggio: float = RATE_BECCHEGGIO
var _virata: float = VIRATA

# risposta: di serie sono i numeri del gioco web; con le acrobazie l'aereo ha più massa (dati/volo/acrobazie.json)
var acrobazie: Acrobazie = null
var gravita: float = GRAVITA
var _avvio: float = AVVIO
var _rilascio: float = RILASCIO
var _aderenza: float = ADERENZA
var _bancata: float = BANCATA
var _stretta: float = 0.0

var _ala_sx: float = 0.0         ## 0 = intatta, 1 = fuori uso (s.ala[0])
var _ala_dx: float = 0.0
var _pronto: bool = false
var _spinta: float = 1.0         ## 1 = motore sano: allora ogni numero è quello del gioco web
var _voluta: float = VEL_CROCIERA
## m/s: quanto bisogna correre per restare dietro a chi si ha davanti (lo dice Battaglia); 0 = nessuno. Senza BOOST né freno il
## motore ci pensa da sé, come farebbe la mano sulla manetta: con un pollice solo non si può tenere BOOST e sparare insieme
var accanto: float = 0.0
var serrato: float = 0.0                 ## 0..1: quanto gli si è addosso. Allora si può andare piano come col freno, anche salendo
var tetto_turbo: float = INF             ## m/s: con TURBO, vicino a chi si insegue, non oltre questa
const ACCANTO_MIN: float = 0.8           ## della crociera: più piano di così si diventa un bersaglio
const ACCANTO_MAX: float = 0.97          ## di BOOST: premerlo deve ancora servire
## l'atterraggio di chi gioca: piano e col carrello fuori il muso sta più su della traiettoria (l'incidenza). Sta solo in `a.assetto`, che si
## vede e tocca terra: la traiettoria e la camera (assetto_volo) non la sentono, e passo_grezzo non la conosce
const INCIDENZA: float = 0.16          ## rad
const INCIDENZA_PIENA: float = 48.0    ## m/s: di qui in giù tutta
const INCIDENZA_NIENTE: float = 70.0   ## m/s: di qui in su niente
const INCIDENZA_MUSO: float = 0.2      ## rad: salendo, l'incidenza non porta il muso oltre
const INCIDENZA_METTE: float = 0.2     ## rad/s
const INCIDENZA_TOGLIE: float = 0.8    ## rad/s: sparando il muso torna sulla traiettoria, dove vanno i colpi
var incidenza: float = 0.0             ## rad, adesso
var muso_in_linea: bool = false        ## vale un passo: sta sparando da sé (lo dice Secondo)
var accelera_max: float = INF          ## m/s²: dopo lo stacco (Secondo). Vale un passo; INF = il volo di sempre

# risultato di _ruota e assi del volo, per non creare oggetti
var _ox: float = 0.0
var _oy: float = 0.0
var _oz: float = 0.0


## numeri di volo dell'aereo; peso = rallentamento del carico appeso (1 = nessuno)
func imposta_aereo(tipo: StringName, peso: float = 1.0) -> void:
	var f: Array = AEREI.get(String(tipo), AEREI["p51"])
	var k: float = f[0]
	var kb: float = f[1]
	var kv: float = f[2]
	_croc = VEL_CROCIERA * k * motore
	_turbo = VEL_TURBO * k * motore
	_freno = VEL_FRENO * k
	_vmax = VEL_MAX * k * motore
	_beccheggio = RATE_BECCHEGGIO * kb
	_virata = VIRATA * kv
	if peso != 1.0:
		_croc *= peso
		_turbo *= peso
		_freno *= peso
		_vmax *= peso


## la velocità di crociera di questo aereo, col carico che ha, m/s
func crociera() -> float:
	return _croc


## più massa e figure dai comandi. Un aereo agile risponde prima, uno pesante dopo; vale fino alla fine della partita
func accendi_acrobazie(tipo: StringName) -> void:
	var n: Dictionary = Acrobazie.volo()
	var k: float = clampf(float((AEREI.get(String(tipo), AEREI["p51"]) as Array)[1]), 0.7, 1.15)
	acrobazie = Acrobazie.new()
	gravita = n["gravita"]
	_avvio = float(n["avvio"]) * k
	_rilascio = float(n["rilascio"]) * k
	_aderenza = float(n["aderenza"]) * k
	_bancata = float(n["bancata"]) * k
	_stretta = n["stretta"]


## ali danneggiate: 0 = intatta, 1 = fuori uso
func imposta_ali(sinistra: float, destra: float) -> void:
	_ala_sx = sinistra
	_ala_dx = destra


## parte come una partita di oggi: posizione e rotta (angolo attorno a y, 0 = verso −z), alla velocità di crociera.
## Chiamare prima imposta_aereo().
func inizia_in_rotta(x: float, y: float, z: float, rotta: float) -> void:
	_metti(x, y, z, Numeri.coseno(rotta / 2.0), 0.0, Numeri.sen(rotta / 2.0), 0.0, _croc)


## parte dallo stato di un Aereo (posizione, assetto, velocità)
func inizia(a: Aereo, peso: float = 1.0) -> void:
	imposta_aereo(a.tipo, peso)
	var dati: Dictionary = DatiAerei.parte(a.tipo, "volo")
	picchiata_freni = dati.get("picchiata_freni_ms", 0.0)
	salita_vera = dati.get("salita_iniziale_ms", 0.0)
	var cima: Dictionary = DatiAerei.parte(a.tipo, "storico").get("tangenza_m", {})
	tangenza = float(cima["v"]) if cima.get("v") != null else 10000.0
	var q: Quaternion = a.assetto
	_metti(a.pos.x, a.pos.y, a.pos.z, q.w, q.x, q.y, q.z, a.tas)


func _metti(x: float, y: float, z: float, w0: float, x0: float, y0: float, z0: float, v: float) -> void:
	px = x
	py = y
	pz = z
	var l: float = sqrt(w0 * w0 + x0 * x0 + y0 * y0 + z0 * z0)
	# il quaternione di una rotta è già lungo 1: come in JavaScript non lo si ritocca
	if absf(l - 1.0) > 1e-9:
		w0 /= l
		x0 /= l
		y0 /= l
		z0 /= l
	qw = w0
	qx = x0
	qy = y0
	qz = z0
	vw = w0
	vx = x0
	vy = y0
	vz = z0
	vel = v
	_ruota(qw, qx, qy, qz, 0.0, 0.0, -1.0)
	dx = _ox
	dy = _oy
	dz = _oz
	passo_n = 0
	wr = 0.0
	wp = 0.0
	wy = 0.0
	rol = 0.0
	rol_auto = 0
	_storto = 0
	tieni = 0
	manovra = 0
	manovra_da = 0
	manovra_lato = 1
	manovra_prossima = 1
	manovra_pronta = 0
	manovra_tasto = 0
	manovre = 0
	invulnerabile_fino = 0
	rientro = 0.0
	avviso_confine = false
	secco = false
	speso = 0.0
	incidenza = 0.0
	if acrobazie != null:
		acrobazie.azzera()
	_pronto = true


## traduce ComandiVolo nel comando di oggi. Imbardata, manetta e flap qui non esistono.
func passo(a: Aereo, dt: float, mondo: MondoSim) -> void:
	if not _pronto:
		inizia(a)
	var c: ComandiVolo = a.comandi
	var m: Menomazioni = a.menomazioni
	var sx: int = roundi(clampf(c.rollio * m.rollio * m.pilota, -1.0, 1.0) * 100.0)
	var sy: int = roundi(clampf(c.beccheggio * m.beccheggio * m.pilota, -1.0, 1.0) * 100.0)
	var tasti: int = 0
	if c.fuoco:
		tasti |= FUOCO
	if c.emergenza:
		tasti |= TURBO
	if c.freno:
		tasti |= FRENO
	if manovra_chiesta or c.manovra:
		tasti |= MANOVRA
	_ala_sx = clampf(1.0 - m.portanza_sx, 0.0, 1.0)
	_ala_dx = clampf(1.0 - m.portanza_dx, 0.0, 1.0)
	vento_x = mondo.vento.x
	vento_z = mondo.vento.z
	var ax: float = dx * vel
	var ay: float = dy * vel
	var az: float = dz * vel
	_spinta = clampf(m.spinta, 0.0, 1.0)
	freni_aperti = c.freni_picchiata
	passo_grezzo(sx, sy, tasti, dt)
	if _spinta <= 0.02:
		py -= SENZA_MOTORE * dt    # col motore fermo si plana: la quota se ne va da sola
	var suolo: float = maxf(mondo.quota_suolo(px, pz), 0.0)
	urto = py <= suolo + ALT_RUOTE
	if acrobazie != null:
		acrobazie.quota = py - suolo
	_incidi(a, c, dt)
	muso_in_linea = false
	accelera_max = INF
	_copia(a, (dx * vel - ax) / dt, (dy * vel - ay) / dt, (dz * vel - az) / dt)


## quanta incidenza ci vuole adesso, e ci va piano
func _incidi(a: Aereo, c: ComandiVolo, dt: float) -> void:
	var voluta: float = 0.0
	# le ruote fisse sono sempre fuori: per loro conta che siano state chieste, se no alzavano il muso anche in combattimento
	if a.giocatore and manovra == 0 and not (c.fuoco or muso_in_linea) and (a.secondi_carrello > 0.0 or c.carrello):
		voluta = INCIDENZA * a.carrello * clampf((INCIDENZA_NIENTE - vel) / (INCIDENZA_NIENTE - INCIDENZA_PIENA), 0.0, 1.0)
		_ruota(qw, qx, qy, qz, 0.0, 0.0, -1.0)
		voluta = minf(voluta, maxf(0.0, INCIDENZA_MUSO - _oy))
	incidenza = move_toward(incidenza, voluta, (INCIDENZA_TOGLIE if voluta < incidenza else INCIDENZA_METTE) * dt)


## copia lo stato nell'Aereo (ax, ay, az = accelerazione rispetto all'aria, per il fattore di carico)
func _copia(a: Aereo, ax: float, ay: float, az: float) -> void:
	a.pos = Vector3(px, py, pz)
	a.assetto = Quaternion(qx, qy, qz, qw)
	a.assetto_volo = Quaternion(vx, vy, vz, vw)
	if incidenza > 0.0:
		_ruota(vw, vx, vy, vz, 1.0, 0.0, 0.0)     # attorno all'ala senza l'inclinazione di virata: il muso va solo su
		var s: float = Numeri.sen(incidenza * 0.5)
		a.assetto = (Quaternion(_ox * s, _oy * s, _oz * s, Numeri.coseno(incidenza * 0.5)) * a.assetto).normalized()
	a.vel = Vector3(dx * vel + vento_x, dy * vel, dz * vel + vento_z)
	# qui il rollio positivo è «ala destra giù», in Aereo omega.z positivo è «ala destra su»
	a.omega = Vector3(wp, wy, -wr)
	a.tas = vel
	_ruota(qw, qx, qy, qz, 0.0, 1.0, 0.0)
	var sopra_y: float = _oy
	a.carico = (ax * _ox + ay * _oy + az * _oz) / Numeri.G + sopra_y
	_ruota(qw, qx, qy, qz, 1.0, 0.0, 0.0)
	a.bancata = Numeri.arcotan2(-_oy, sopra_y)
	a.alfa = 0.0
	a.beta = 0.0
	a.stallo = 0.0
	a.giri = clampf(_voluta / _turbo, 0.0, 1.0)


func sposta(a: Aereo, di: Vector3) -> void:
	px += di.x
	py += di.y
	pz += di.z
	a.pos = Vector3(px, py, pz)


## un passo di 1/60 s con il comando di oggi: stick −100..100 (sy + = si tira) e tasti a bit. Non tocca nessun Aereo.
func passo_grezzo(cmd_sx: int, cmd_sy: int, tasti: int, dt: float = PASSO) -> void:
	passo_n += 1
	manovra_iniziata = false
	var sx: float = clampf(float(cmd_sx), -100.0, 100.0) / 100.0
	var sy: float = clampf(float(cmd_sy), -100.0, 100.0) / 100.0
	# assi del VOLO (qv): avanti, sopra, destra
	_ruota(vw, vx, vy, vz, 0.0, 0.0, -1.0)
	var fx: float = _ox
	var fy: float = _oy
	var fz: float = _oz
	_ruota(vw, vx, vy, vz, 0.0, 1.0, 0.0)
	var ux: float = _ox
	var uy: float = _oy
	var uz: float = _oz
	_ruota(vw, vx, vy, vz, 1.0, 0.0, 0.0)
	var rx: float = _ox
	var ry: float = _oy
	var rz: float = _oz

	# inclinazione vera delle ali rispetto all'orizzonte (seno), misurata sull'ala destra
	var orizz: float = sqrt(maxf(0.0001, 1.0 - fy * fy))
	var b: float = clampf(-ry / orizz, -1.0, 1.0)
	tieni = tieni + 1 if absf(sx) > 0.9 else 0

	# pulsante delle manovre
	var tasto: int = 1 if (tasti & MANOVRA) != 0 else 0
	if tasto != 0 and manovra_tasto == 0 and manovra == 0 and passo_n >= manovra_pronta:
		_inizia_manovra(sx)
	manovra_tasto = tasto
	if acrobazie != null and manovra == 0:
		var figura: int = acrobazie.riconosci(sx, sy, vel, _croc, fy, uy)
		if figura != 0:
			_inizia_figura(figura, fy)
	if manovra != 0 and manovra < Acrobazie.BOTTE and passo_n - manovra_da >= _durata(manovra):
		manovra = 0
		wr = 0.0

	# comandi diretti
	var danno_ala: float = _ala_sx if _ala_sx > _ala_dx else _ala_dx
	var sbilancio: float = _ala_dx - _ala_sx
	var agile: float = clampf(1.0 + AGILITA * (_croc - vel) / _croc, AGILE_MIN, AGILE_MAX) * (1.0 - 0.22 * danno_ala)
	var beccheggio: float = sy * _beccheggio * agile
	var sxv: float = _rientro_arena(sx, fx, fz, uy) if arena else (sx if muri else _rientro_bordo(sx, fx, fz, uy))
	var rotta: float = -sxv * _virata * agile
	var fermo: bool = absf(sx) < 0.15 and absf(sy) < 0.15
	if rol_auto == 0 and fermo and manovra == 0 and uy < -0.4:
		rol_auto = -1 if b > 0.0 else 1
	if rol_auto != 0 and (not fermo or manovra != 0 or uy > 0.9):
		rol_auto = 0
	var rollio: float = 0.0
	if rol_auto != 0:
		rollio = float(rol_auto) * minf(3.0, 1.0 + 1.5 * (1.0 - uy))
	elif manovra == 0:
		var cedevole: float = clampf((0.55 - absf(sy)) / 0.35, 0.0, 1.0)
		var alto: float = clampf((uy + 0.2) / 0.3, 0.0, 1.0)
		_storto = _storto + 1 if raddrizza and uy < 0.17 and cedevole > 0.0 else 0
		if _storto > STORTO_DA:
			alto = maxf(alto, minf(1.0, float(_storto - STORTO_DA) / 30.0))
		var piano: float = clampf((orizz - 0.3) / 0.25, 0.0, 1.0)
		rollio = clampf(-b * 3.0, -1.5, 1.5) * cedevole * alto * piano
		rollio += sbilancio * 0.8

	_avvisi_confini()

	# le velocità angolari vere inseguono quelle chieste
	wr = _segue(wr, rollio, dt)
	# tirando per uscire da una discesa risponde pronto come senza la massa in più: vicino a terra il ritardo vorrebbe dire non uscirne
	var esce: bool = acrobazie != null and manovra == 0 and sy > 0.3 and fy < 0.0
	wp = wp + (beccheggio - wp) * minf(1.0, maxf(_avvio, AVVIO) * dt) if esce else _segue(wp, beccheggio, dt)
	wy = _segue(wy, rotta, dt)
	if manovra != 0:
		if manovra < Acrobazie.BOTTE:
			_passo_manovra()
		elif not acrobazie.guida(self, sx, sy, _beccheggio * agile, fy, uy):
			manovra = 0

	# senza più slancio e lento, il muso scende da solo finché la salita torna quella che il motore regge
	var regime: float = 0.0
	var stanco: float = 0.0
	var cede: float = 0.0
	if salita_vera > 0.0 and manovra == 0:
		regime = _regime_di_salita((tasti & TURBO) != 0, dt)
		stanco = clampf((speso - SLANCIO_LIBERO) / (1.0 - SLANCIO_LIBERO), 0.0, 1.0)
		if stanco > 0.0:
			var lenta: float = VEL_SALITA * _croc
			var manca: float = clampf((lenta - vel) / (0.25 * lenta), 0.0, 1.0)
			# più è lento, più il muso va sotto la salita che il motore regge: così la velocità torna
			cede = stanco * manca * clampf((dy - regime / vel + 0.3 * manca) * 10.0, 0.0, 1.0)
			if wp > 0.0:
				wp *= 1.0 - cede

	# asse della rotta: a ali dritte la verticale del mondo, capovolti o in verticale il «sopra» dell'aereo
	var wv: float = 0.0 if manovra != 0 else clampf((uy - 0.25) * 2.0, 0.0, 1.0)
	var ax0: float = ux * (1.0 - wv)
	var ay0: float = uy * (1.0 - wv) + wv
	var az0: float = uz * (1.0 - wv)
	var la: float = sqrt(ax0 * ax0 + ay0 * ay0 + az0 * az0)
	if la == 0.0:
		la = 1.0
	ax0 /= la
	ay0 /= la
	az0 /= la
	_gira_mondo(
		fx * wr + rx * wp + ax0 * wy,
		fy * wr + ry * wp + ay0 * wy,
		fz * wr + rz * wp + az0 * wy, dt)
	if cede > 0.0:
		_gira_mondo(fz * CEDE * cede, 0.0, -fx * CEDE * cede, dt)
	# l'inclinazione in virata è solo da vedere
	var piega: float = sxv
	if acrobazie != null:
		piega = sxv * (1.0 + _stretta * acrobazie.stretta) if manovra < Acrobazie.BOTTE else 0.0
	rol += (piega - rol) * minf(1.0, (minf(_bancata, BANCATA_RILASCIO) if (piega * rol >= 0.0 and absf(piega) < absf(rol)) else _bancata) * dt)
	_componi()

	# velocità
	# salendo non si rallenta mai sotto la crociera: servirebbe tutta per richiamare
	var crociera: float = _croc if accanto <= 0.0 else clampf(accanto,
			lerpf(_croc * (ACCANTO_MIN if dy < 0.1 else 1.0), _freno, serrato), _turbo * ACCANTO_MAX)
	var voluta: float = _turbo if ((tasti & TURBO) != 0 or manovra == 2) else (_freno if (tasti & FRENO) != 0 else crociera)
	if (tasti & TURBO) != 0 and manovra != 2 and tetto_turbo < _turbo:
		voluta = maxf(crociera, tetto_turbo)
	voluta = _consuma(tasti, voluta)
	if _spinta < 1.0:
		voluta *= CARB_SECCO_VEL + (1.0 - CARB_SECCO_VEL) * _spinta
	if freni_aperti and picchiata_freni > 0.0:
		voluta *= FRENI_IN_PIANO
	_voluta = voluta
	_ruota(qw, qx, qy, qz, 0.0, 0.0, -1.0)
	var tx: float = _ox
	var ty: float = _oy
	var tz: float = _oz
	var sforzo: float = 0.0 if manovra != 0 and manovra < Acrobazie.LOOPING else wp * wp + wy * wy
	var ripido: float = clampf((-dy - 0.5) * 4.0, 0.0, 1.0) if picchiata_freni > 0.0 else 0.0
	var vel_prima: float = vel
	if ripido > 0.0:
		# solo per i picchiatori: oltre i 30° in giù la velocità la fanno il peso e l'aria, non la manetta
		var limite: float = picchiata_freni if freni_aperti else PICCHIATA_PULITA
		var vera: float = -9.8 * dy * (1.0 - vel * vel / (limite * limite)) - ATTRITO * sforzo
		vel += lerpf((voluta - vel) * SPINTA - 9.8 * dy * gravita - ATTRITO * sforzo, vera, ripido) * dt
		vel = clampf(vel, VEL_MIN, lerpf(_vmax, PICCHIATA_PULITA, ripido))
	else:
		if stanco > 0.0 and dy > 0.0:
			var spinge: float = (voluta - vel) * SPINTA
			var regge: float = 9.8 * regime / vel    # quanto il motore tiene su a questa velocità
			vel += (lerpf(spinge, minf(spinge, regge), stanco) - 9.8 * dy * lerpf(gravita, 1.0, stanco) - ATTRITO * sforzo) * dt
		else:
			vel += ((voluta - vel) * SPINTA - 9.8 * dy * gravita - ATTRITO * sforzo) * dt
		if picchiata_freni <= 0.0 or vel <= _vmax:
			vel = clampf(vel, VEL_MIN, _vmax)
		else:
			vel -= (vel - _vmax) * 1.5 * dt    # uscendo dalla picchiata il di più si perde in un paio di secondi, senza scatti
	if accelera_max < INF:
		vel = minf(vel, vel_prima + accelera_max * dt)
	# la traiettoria segue il muso con un filo di ritardo
	var ad: float = minf(1.0, (maxf(_aderenza, ADERENZA) if esce else _aderenza) * dt)
	dx += (tx - dx) * ad
	dy += (ty - dy) * ad
	dz += (tz - dz) * ad
	var ld: float = sqrt(dx * dx + dy * dy + dz * dz)
	if ld == 0.0:
		ld = 1.0
	dx /= ld
	dy /= ld
	dz /= ld
	# il vento porta l'aereo
	px += (dx * vel + vento_x) * dt
	py += dy * vel * dt
	pz += (dz * vel + vento_z) * dt
	_limiti()


## la salita che il motore regge a questa quota, m/s; intanto tiene il conto dello slancio speso
func _regime_di_salita(emergenza: bool, dt: float) -> float:
	var r: float = salita_vera * (SALITA_EMERGENZA if emergenza else 1.0) * maxf(0.0, 1.0 - py / tangenza) * _spinta
	var su: float = dy * vel
	if su > r:
		speso = minf(1.0, speso + (su - r) / SLANCIO * dt)
	else:
		var piano: float = clampf(1.0 - 2.0 * su / maxf(r, 0.1), 0.0, 1.0)    # chi continua a salire, anche piano, non riposa
		speso = maxf(0.0, speso - ((r - su) / SLANCIO + piano / SLANCIO_RIPRESA) * dt)
	return r


func _segue(att: float, voluta: float, dt: float) -> float:
	var k: float = _rilascio if (voluta * att >= 0.0 and absf(voluta) < absf(att)) else _avvio
	return att + (voluta - att) * minf(1.0, k * dt)


func _durata(m: int) -> int:
	if m == 1:
		return DURATA_TONNEAU
	return DURATA_IMMELMANN if m == 2 else DURATA_SCARTO


func _inizia_manovra(sx: float) -> void:
	manovra = manovra_prossima
	manovra_prossima = manovra_prossima % 3 + 1
	manovra_da = passo_n
	manovra_lato = 1 if sx > 0.2 else (-1 if sx < -0.2 else (-1 if (manovre & 1) != 0 else 1))
	manovre += 1
	manovra_pronta = passo_n + RICARICA
	invulnerabile_fino = maxi(invulnerabile_fino, passo_n + INVULNERABILE)
	manovra_iniziata = true


## una figura chiesta con la leva: niente ricarica e niente riparo dai colpi, è volo
func _inizia_figura(quale: int, muso: float) -> void:
	manovra = quale
	manovra_da = passo_n
	manovre += 1
	manovra_iniziata = true
	rol_auto = 0
	acrobazie.comincia(quale, muso)


func _passo_manovra() -> void:
	var k: int = passo_n - manovra_da
	var lato: float = float(manovra_lato)
	if manovra == 1:
		wr = lato * 2.0 * 3.141592653589793 / 1.1
		wp = 0.35
		wy = 0.0
	elif manovra == 2:
		if k < 100:
			wr = 0.0
			wp = 3.141592653589793 / (100.0 / 60.0)
			wy = 0.0
		else:
			wr = lato * 3.141592653589793 / (40.0 / 60.0)
			wp = 0.0
			wy = 0.0
	else:
		if k < 16:
			wr = lato * 4.5
			wp = 0.3
			wy = 0.0
		elif k < 32:
			wr = 0.0
			wp = 2.4
			wy = 0.0
		else:
			wr = -lato * 4.5
			wp = -0.6
			wy = 0.0


func _rientro_arena(sx: float, f_x: float, f_z: float, u_y: float) -> float:
	var ex: float = px - ARENA_CX
	var ez: float = pz - ARENA_CZ
	var d: float = sqrt(ex * ex + ez * ez)
	var lf: float = sqrt(f_x * f_x + f_z * f_z)
	var forza: float = clampf((d - ARENA_RAGGIO) / ARENA_RIENTRO, 0.0, 1.0) * clampf((lf - 0.25) / 0.25, 0.0, 1.0)
	rientro = forza
	if forza <= 0.0:
		return sx
	var nx: float = f_x / lf
	var nz: float = f_z / lf
	var tx: float = -ex / d
	var tz: float = -ez / d
	var croce: float = nz * tx - nx * tz
	var avanti_c: float = nx * tx + nz * tz
	var lato: float = (1.0 if croce >= 0.0 else -1.0) if avanti_c < 0.0 else clampf(croce * 2.5, -1.0, 1.0)
	if u_y < 0.0:
		lato = -lato
	return sx + (-lato - sx) * forza


## il muro dell'area non deve fermare l'aereo (restava fermo in aria, con la telecamera addosso: collaudo del 23/12). Prima di
## arrivarci lo fa virare di fianco, e lui scorre lungo il bordo finché chi gioca non torna verso il centro. Se sta già virando,
## si vira dalla sua parte; verso l'interno il comando resta tutto suo. Chi resta fuori ha comunque abbandonato (Battaglia)
func _rientro_bordo(sx: float, f_x: float, f_z: float, u_y: float) -> float:
	rientro = 0.0
	var ex: float = px - centro_x
	var ez: float = pz - centro_z
	var d: float = sqrt(ex * ex + ez * ez)
	if raggio_area <= 0.0 or d <= raggio_area - BORDO_DA:
		return sx
	var lf: float = sqrt(f_x * f_x + f_z * f_z)
	if lf <= 0.25:
		return sx
	var nx: float = f_x / lf
	var nz: float = f_z / lf
	var ox: float = ex / d
	var oz: float = ez / d
	var forza: float = clampf((d - (raggio_area - BORDO_DA)) / BORDO_PIENO, 0.0, 1.0) * clampf((nx * ox + nz * oz + 0.1) * 4.0, 0.0, 1.0) \
			* clampf((lf - 0.25) / 0.25, 0.0, 1.0)
	rientro = forza
	if forza <= 0.0:
		return sx
	var lato: float
	if absf(sx) >= 0.2:
		lato = -signf(sx)                              # dalla parte dove sta già virando
	else:
		# la tangente dalla parte dove già guarda, un poco rivolta dentro
		var verso: float = 1.0 if nz * ox - nx * oz >= 0.0 else -1.0
		var tx: float = -oz * verso - ox * 0.3
		var tz: float = ox * verso - oz * 0.3
		lato = clampf((nz * tx - nx * tz) * 2.5, -1.0, 1.0)
	if u_y < 0.0:
		lato = -lato
	return sx + (-lato - sx) * forza


func _consuma(tasti: int, voluta: float) -> float:
	if carb > 0.0:                 # il conto del gioco web (prove di parità). In gioco carb resta −1: il serbatoio è di Benzina, che accende «secco»
		var k: float = CARB_TURBO if (tasti & TURBO) != 0 else (CARB_FRENO if (tasti & FRENO) != 0 else 1.0)
		carb = maxf(0.0, carb - k / CARB_PASSI)
		if carb == 0.0:
			secco = true
	return minf(voluta, _croc * CARB_SECCO_VEL) if secco else voluta


func _avvisi_confini() -> void:
	if not muri:
		var lx: float = px - centro_x
		var lz: float = pz - centro_z
		avviso_confine = raggio_area > 0.0 and lx * lx + lz * lz > (raggio_area - 400.0) * (raggio_area - 400.0)
		return
	var ax: float = px - AREA_CX
	var az: float = pz - AREA_CZ
	avviso_confine = ax * ax + az * az > (AREA_MURO - 400.0) * (AREA_MURO - 400.0)
	if arena:
		var ex: float = px - ARENA_CX
		var ez: float = pz - ARENA_CZ
		if ex * ex + ez * ez > (ARENA_RAGGIO - 250.0) * (ARENA_RAGGIO - 250.0):
			avviso_confine = true
	var i: int = 0
	while i < RILIEVI.size():
		var mx: float = px - RILIEVI[i]
		var mz: float = pz - RILIEVI[i + 1]
		var v: float = RILIEVI[i + 2] + 250.0
		if mx * mx + mz * mz < v * v:
			avviso_confine = true
		i += 3


## i muri: dell'area, delle isole di sfondo, dell'arena; e il tetto
func _limiti() -> void:
	if not muri:
		var lx: float = px - centro_x
		var lz: float = pz - centro_z
		var dist: float = sqrt(lx * lx + lz * lz)
		if raggio_area > 0.0 and dist > raggio_area:
			px = centro_x + lx * raggio_area / dist
			pz = centro_z + lz * raggio_area / dist
		if py > tetto:
			py = tetto
		return
	var bx: float = px - AREA_CX
	var bz: float = pz - AREA_CZ
	var d2: float = sqrt(bx * bx + bz * bz)
	if d2 > AREA_MURO:
		px = AREA_CX + bx * AREA_MURO / d2
		pz = AREA_CZ + bz * AREA_MURO / d2
	var i: int = 0
	while i < RILIEVI.size():
		var mx: float = px - RILIEVI[i]
		var mz: float = pz - RILIEVI[i + 1]
		var dr: float = sqrt(mx * mx + mz * mz)
		var vieto: float = RILIEVI[i + 2]
		if dr < vieto and dr > 1e-6:
			px = RILIEVI[i] + mx * vieto / dr
			pz = RILIEVI[i + 1] + mz * vieto / dr
		i += 3
	if arena:
		var ex: float = px - ARENA_CX
		var ez: float = pz - ARENA_CZ
		var de: float = sqrt(ex * ex + ez * ez)
		var m: float = ARENA_RAGGIO + ARENA_MURO
		if de > m:
			px = ARENA_CX + ex * m / de
			pz = ARENA_CZ + ez * m / de
	var cima: float = ARENA_TETTO if arena else TETTO
	if py > cima:
		py = cima


## ruota il vettore con il quaternione; il risultato resta in _ox, _oy, _oz
func _ruota(w: float, x: float, y: float, z: float, a: float, b: float, c: float) -> void:
	var tx: float = 2.0 * (y * c - z * b)
	var ty: float = 2.0 * (z * a - x * c)
	var tz: float = 2.0 * (x * b - y * a)
	_ox = a + w * tx + (y * tz - z * ty)
	_oy = b + w * ty + (z * tx - x * tz)
	_oz = c + w * tz + (x * ty - y * tx)


## aggiunge a qv una rotazione con velocità angolare in assi del mondo (primo ordine + normalizzazione)
func _gira_mondo(ox: float, oy: float, oz: float, dt: float) -> void:
	var h: float = dt / 2.0
	var w: float = vw
	var x: float = vx
	var y: float = vy
	var z: float = vz
	vw = w + h * (-ox * x - oy * y - oz * z)
	vx = x + h * (ox * w + oy * z - oz * y)
	vy = y + h * (oy * w + oz * x - ox * z)
	vz = z + h * (oz * w + ox * y - oy * x)
	var l: float = sqrt(vw * vw + vx * vx + vy * vy + vz * vz)
	vw /= l
	vx /= l
	vy /= l
	vz /= l


## assetto da disegnare = assetto del volo + inclinazione in virata attorno al muso
func _componi() -> void:
	var a: float = rol * 1.0
	var c: float = Numeri.coseno(a / 2.0)
	var n: float = -Numeri.sen(a / 2.0)
	qw = vw * c - vz * n
	qx = vx * c + vy * n
	qy = vy * c - vx * n
	qz = vz * c + vw * n


## lo stato in 19 numeri, nell'ordine del campione: pos, q, qv, dir, vel, wR, wP, wY, rol
func stato_in(v: PackedFloat64Array) -> void:
	v.resize(19)
	v[0] = px
	v[1] = py
	v[2] = pz
	v[3] = qw
	v[4] = qx
	v[5] = qy
	v[6] = qz
	v[7] = vw
	v[8] = vx
	v[9] = vy
	v[10] = vz
	v[11] = dx
	v[12] = dy
	v[13] = dz
	v[14] = vel
	v[15] = wr
	v[16] = wp
	v[17] = wy
	v[18] = rol
