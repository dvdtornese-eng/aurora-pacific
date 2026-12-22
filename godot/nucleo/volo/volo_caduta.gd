class_name VoloCaduta
extends ModelloVolo
## Come cade un aereo perduto. Legge a.danni.stato a ogni passo: chi comincia in fumo e poi perde un'ala cambia caduta.
##   CADUTA_FUMO  motore fermo o in fiamme: plana storto, sempre più ripido, e si inclina piano da un lato
##   SPIRALE      nessuno ai comandi: l'ala scende, il muso la segue, la velocità cresce
##   VITE         coda persa o ali diverse: gira attorno alla verticale col muso basso, scende lento
##   SMEMBRATO    senza un'ala: rolla in fretta e va giù come un sasso, a cavatappi
## Le forze sono vere (peso, resistenza verso una velocità limite, un resto di portanza); i ritmi sono scelte di gioco
## [DA VERIFICARE]. Una istanza per aereo. Il suolo non è affar suo: allo schianto pensa Danni.passo.

## colonne: velocità limite m/s, portanza rimasta in g, rollio rad/s, quanto in fretta il muso segue la traiettoria (1/s),
## secondi per arrivare a regime
const _FUMO: Array[float] = [150.0, 0.86, 0.10, 1.6, 9.0]
const _SPIRALE: Array[float] = [185.0, 1.7, 0.42, 1.8, 6.0]   # col muso che scende la barra trimmata tira da sola: la spirale si stringe
const _VITE: Array[float] = [62.0, 0.10, 0.0, 2.2, 1.6]
const _SMEMBRATO: Array[float] = [105.0, 0.30, 5.2, 1.1, 0.9]
const GIRO_VITE: float = 2.5        ## rad/s attorno alla verticale: un giro ogni 2,5 s
const MUSO_VITE: float = 0.82       ## seno dell'angolo del muso sotto l'orizzonte in vite (circa 55°)
const BANCATA_SPIRALE: float = 1.27 ## rad: oltre, la spirale smette di chiudersi
const BANCATA_FUMO: float = 0.6

var lato: float = 0.0               ## da che parte cade: -1 sinistra, +1 destra
var _t: float = 0.0
var _stato: int = -1
var _scarto: float = 1.0            ## ognuno cade un po' a modo suo


func _comincia(a: Aereo, stato: int) -> void:
	_stato = stato
	_t = 0.0
	_scarto = 0.85 + 0.3 * Numeri.hash2(a.id, stato, 1942)
	if lato != 0.0 and stato != Danni.Stato.SMEMBRATO:
		return
	var m: Menomazioni = a.menomazioni
	# si cade dalla parte dell'ala che porta meno; ad ali uguali, dalla parte dove si era già inclinati
	if absf(m.portanza_dx - m.portanza_sx) > 0.05:
		lato = 1.0 if m.portanza_dx < m.portanza_sx else -1.0
	elif absf(a.bancata) > 0.1:
		lato = 1.0 if a.bancata > 0.0 else -1.0
	else:
		lato = 1.0 if Numeri.hash2(a.id, 7, 1942) < 0.5 else -1.0


func passo(a: Aereo, dt: float, _mondo: MondoSim) -> void:
	if a.a_terra:
		return
	var d: Danni = a.danni as Danni
	var stato: int = d.stato if d != null else int(Danni.Stato.SPIRALE)
	if stato == Danni.Stato.ESPLOSO or stato == Danni.Stato.SCHIANTATO:
		return
	if stato != _stato:
		_comincia(a, stato)
	_t += dt
	var r: Array[float] = _SPIRALE
	if stato == Danni.Stato.VITE:
		r = _VITE
	elif stato == Danni.Stato.SMEMBRATO:
		r = _SMEMBRATO
	elif stato != Danni.Stato.SPIRALE:
		r = _FUMO    # in fumo, e chi è perduto senza un motivo preciso
	var regime: float = minf(_t / r[4], 1.0)

	var muso: Vector3 = a.assetto * Vector3.FORWARD
	var sopra: Vector3 = a.assetto * Vector3.UP
	var destra: Vector3 = a.assetto * Vector3.RIGHT
	var v: float = maxf(a.vel.length(), 5.0)
	var vv: Vector3 = a.vel / v
	a.bancata = Numeri.arcotan2(-destra.y, sopra.y)

	# ---- forze ----
	# la portanza se ne va piano: nei primi istanti l'aereo sembra ancora volare
	var portanza: float = lerpf(1.0, r[1], regime) * clampf(v / 70.0, 0.0, 1.0)
	if stato == Danni.Stato.CADUTA_FUMO:
		portanza = maxf(0.45, 1.0 - 0.018 * _t) * clampf(v / 70.0, 0.0, 1.0)
	var su: Vector3 = sopra - vv * sopra.dot(vv)
	var limite: float = r[0] * _scarto
	var acc: Vector3 = su * (portanza * Numeri.G) - vv * (Numeri.G * v * v / (limite * limite))
	a.carico = portanza
	acc.y -= Numeri.G

	# ---- rotazione, in assi del mondo ----
	var giro: Vector3 = muso.cross(vv) * r[3]     # la coda (o quel che resta) mette il muso nel vento
	var rollio: float = 0.0                       # + = ala destra giù
	if stato == Danni.Stato.SMEMBRATO:
		rollio = lato * r[2] * _scarto * regime
	elif stato == Danni.Stato.VITE:
		var piano: Vector3 = Vector3(muso.x, 0.0, muso.z)
		piano = piano.normalized() if piano.length_squared() > 0.0004 else Vector3(sopra.x, 0.0, sopra.z).normalized()
		var voluto: Vector3 = piano * sqrt(1.0 - MUSO_VITE * MUSO_VITE) - Vector3.UP * MUSO_VITE
		giro = muso.cross(voluto) * r[3] * regime
		giro.y -= lato * GIRO_VITE * _scarto * regime
		rollio = (lato * 0.45 - a.bancata) * 1.5 * regime
	else:
		var fondo: float = BANCATA_SPIRALE if stato == Danni.Stato.SPIRALE else BANCATA_FUMO
		rollio = clampf((lato * fondo * _scarto - a.bancata) * 0.8, -r[2], r[2]) * (0.3 + 0.7 * regime)
	giro += muso * rollio

	# ---- integrazione ----
	a.vel += acc * dt
	a.pos += a.vel * dt
	var q: Quaternion = Quaternion(giro.x, giro.y, giro.z, 0.0) * a.assetto
	a.assetto = (a.assetto + q * (0.5 * dt)).normalized()
	a.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	a.omega = a.assetto.inverse() * giro
	a.tas = v
	a.alfa = 0.0
	a.beta = 0.0
	a.stallo = 1.0 if stato == Danni.Stato.VITE else 0.0
	a.giri = a.giri * (1.0 - 0.6 * dt)
