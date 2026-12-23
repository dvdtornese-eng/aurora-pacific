class_name Ordigno
extends Mezzo
## Una bomba in caduta: parabola pura (la resistenza di una bomba in quel poco tempo sposta di pochi metri [scelta di gioco]).
## Il siluro cade allo stesso modo, poi corre in acqua dritto dove puntava l'aereo.
## Il razzo parte dove guarda il muso, spinge per un secondo e poi cade come una bomba, ma va dieci volte più dritto.
## Una bomba con la spoletta ritardata, lasciata bassa e veloce, rimbalza sul mare come un sasso piatto finché trova una fiancata.
## Una bomba frenata (bomba_par_23) apre un paracadutino appena lasciata: si ferma in aria, scende dritta, e scoppia quando chi l'ha lanciata è già via.

const PESI: Dictionary[StringName, float] = {     ## kg: le giapponesi portano i chili nel nome, le americane le libbre
	&"bomba_800": 800.0, &"bomba_250": 250.0, &"bomba_60": 60.0, &"bomba_1000": 454.0, &"bomba_500": 227.0, &"bomba_100": 45.0,
	&"razzo_127": 45.0,      ## l'effetto, non il peso (61 kg): poca carica, ma arriva a quattrocento metri al secondo [scelta di gioco]
	&"bomba_par_23": 10.4,
}
## i carichi delle missioni: che cosa si stacca a ogni tocco, in ordine
const CARICHI: Dictionary[StringName, Array] = {
	&"bomba_800": [&"bomba_800"], &"bomba_250": [&"bomba_250"], &"bomba_1000": [&"bomba_1000"],
	&"bombe_250_250": [&"bomba_250", &"bomba_250"], &"bombe_500_x4": [&"bomba_500", &"bomba_500", &"bomba_500", &"bomba_500"],
	&"bombe_500_100_100": [&"bomba_500", &"bomba_100", &"bomba_100"], &"bombe_100_100": [&"bomba_100", &"bomba_100"],
	&"bomba_500": [&"bomba_500"], &"bombe_500_500": [&"bomba_500", &"bomba_500"], &"bombe_60_60": [&"bomba_60", &"bomba_60"],
	&"bombe_500_rit_x4": [&"bomba_500", &"bomba_500", &"bomba_500", &"bomba_500"],
	&"bombe_60_x4": [&"bomba_60", &"bomba_60", &"bomba_60", &"bomba_60"],
	&"siluro_mk13": [&"siluro_mk13"], &"siluro_91": [&"siluro_91"], &"parafrag_x35": [&"bomba_par_23"],
	&"razzi_x6": [&"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127"],
	&"razzi_x8": [&"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127", &"razzo_127"],
}
## i carichi di tante bombe uguali: quante sono, se non sono scritte una per una
const TANTE: Dictionary[StringName, int] = {&"parafrag_x35": 35}
## i siluri: velocità in acqua (m/s: 33,5 nodi il Mk 13 del 1942, 42 il Tipo 91), corsa in m, massima velocità verticale e in avanti
## con cui può toccare l'acqua senza rompersi. Prima di ARMA metri la carica non è innescata [DA VERIFICARE con i manuali]
const SILURI: Dictionary[StringName, Array] = {
	&"siluro_mk13": [17.2, 5000.0, 31.0, 92.0], &"siluro_91": [21.6, 2000.0, 46.0, 105.0],
}
## i razzi: spinta in m/s² e per quanti secondi. Quello americano da 5 pollici (HVAR, dal luglio 1944) aggiunge 1375 piedi al secondo,
## 419 m/s, alla velocità dell'aereo (U.S. Rocket Ordnance: Development and Use in World War II, 1946)
const RAZZI: Dictionary[StringName, Array] = {&"razzo_127": [350.0, 1.2]}
const SOTTO_L_ALA: float = 3.9         ## m dalla mezzeria, a metà dei loro attacchi (punti.razzi): metà a sinistra e metà a destra
## i carichi con la spoletta ritardata: 3 marzo 1943, bombe da 500 libbre con cinque secondi di ritardo (Rodman, A War of Their Own)
const RITARDATI: Array[StringName] = [&"bombe_500_rit_x4"]
## il rimbalzo [scelta di gioco, attorno a ciò che facevano: sgancio fra 10 e 60 m di quota, 400 m prima della nave]
const RIPIDA: float = 0.36             ## tangente dell'angolo con l'acqua: più ripida di così entra e basta (da 75 m di quota in giù rimbalza)
const LENTA: float = 45.0              ## m/s in avanti: sotto non rimbalza più
const RESTA_SU: float = 0.42           ## quanto le resta della velocità in giù, girata in su
const RESTA_AVANTI: float = 0.84
const TOCCHI: int = 4                  ## al quinto va a fondo
const RITARDO: float = 3.0             ## s fra la fiancata e lo scoppio: il tempo di saltare gli alberi [scelta di gioco, erano 5]
const ARMA: float = 180.0
## i carichi con il paracadutino: da ottobre 1942 bombe a frammentazione da 23 libbre, trentacinque per B-25 a Wewak (campagna.json, F14).
## Un tocco lascia una fila intera [scelta di gioco]
const FRENATE: Array[StringName] = [&"parafrag_x35"]
const A_FILA: int = 9                  ## bombe per tocco: quattro file
const OGNI: int = 12                   ## passi fra una e l'altra: 21 m a 105 m/s
const APRE: float = 0.5                ## s prima che la calotta prenda aria
const FRENA: float = 0.35              ## s in cui la calotta toglie quasi due terzi della velocità
const SCENDE: float = 14.0             ## m/s sotto la calotta [scelta di gioco: abbastanza da vederle appese, non da annoiarsi]
const SCHEGGE: float = 16.0            ## m: più in là del suo centro un bersaglio non cade, anche se è grande
const PROFONDITA: float = 3.0

var padrone: int = -1               ## id di chi l'ha sganciata
var gruppo: StringName = &""        ## il suo gruppo: chi conta gli ordigni in aria guarda qui
var mirato: Mezzo = null            ## a chi era diretta
var in_acqua: bool = false          ## un siluro che corre
var corsa: float = 0.0              ## m già fatti in acqua
var guasto: bool = false            ## siluro che non scoppia anche se arriva a segno
var ritardata: bool = false         ## bomba che rimbalza sull'acqua e scoppia dopo
var tocchi: int = 0                 ## rimbalzi già fatti
var potenza: float = 1.0            ## bombe o razzi migliori di chi l'ha lasciato (Dotazione)
var spinta: float = 0.0             ## razzo: secondi di motore che gli restano
var contro: Nave = null             ## la nave che ha preso: aspetta lì di scoppiare
var attesa: float = 0.0             ## s allo scoppio
var frenata: bool = false           ## bomba col paracadutino
var eta: float = 0.0                ## s da quando è stata lasciata
var deriva: Vector3 = Vector3.ZERO  ## m/s: dove la porta l'aria una volta aperta la calotta


func siluro() -> bool:
	return SILURI.has(tipo)


## il siluro tocca l'acqua. Falso se si è rotto: troppo in alto o troppo veloce
func entra_in_acqua() -> bool:
	var s: Array = SILURI[tipo]
	if -vel.y > float(s[2]) or Vector2(vel.x, vel.z).length() > float(s[3]):
		return false
	in_acqua = true
	var h: Vector3 = Vector3(vel.x, 0.0, vel.z).normalized()
	vel = h * float(s[0])
	pos.y = -PROFONDITA
	var r: Vector3 = Vector3(-h.z, 0.0, h.x)
	assetto = Basis(r, Vector3.UP, -h).orthonormalized().get_rotation_quaternion()
	return true


## un passo in acqua. Falso quando ha finito la corsa
func corre(dt: float) -> bool:
	pos += vel * dt
	corsa += vel.length() * dt
	return corsa < float(SILURI[tipo][1])


func peso() -> float:
	return PESI.get(tipo, 227.0)


## quanto è grosso lo scoppio: 1 = una bomba da 227 kg, le altre con la radice cubica del peso
func scala() -> float:
	return Numeri.espo(_ln(peso() / 227.0) / 3.0) * potenza


static func _ln(x: float) -> float:
	var y: float = (x - 1.0) / (x + 1.0)
	var y2: float = y * y
	return 2.0 * y * (1.0 + y2 / 3.0 + y2 * y2 / 5.0 + y2 * y2 * y2 / 7.0 + y2 * y2 * y2 * y2 / 9.0)


func razzo() -> bool:
	return RAZZI.has(tipo)


## secondi che un razzo lasciato a `v` m/s mette a fare `m` metri
static func tempo_di_razzo(quale: StringName, v: float, m: float) -> float:
	var a: float = RAZZI[quale][0]
	var brucia: float = RAZZI[quale][1]
	var a_fine: float = v * brucia + 0.5 * a * brucia * brucia
	if m >= a_fine:
		return brucia + (m - a_fine) / (v + a * brucia)
	return (sqrt(v * v + 2.0 * a * m) - v) / a


## quanti metri è già sceso, rispetto alla linea su cui è partito, dopo `t` secondi
static func calo_del_razzo(quale: StringName, t: float) -> float:
	var cade_da: float = maxf(t - float(RAZZI[quale][1]), 0.0)
	return 0.5 * Numeri.G * cade_da * cade_da


func cade(dt: float) -> void:
	eta += dt
	if frenata and eta > APRE:
		_appesa(dt)
		return
	if spinta > 0.0:                       # finché il motore spinge va dritto; il peso si sente dopo [scelta di gioco]
		vel += avanti() * (float(RAZZI[tipo][0]) * minf(spinta, dt))
		spinta -= dt
		pos += vel * dt
		return
	pos += vel * dt + Vector3(0.0, -0.5 * Numeri.G * dt * dt, 0.0)
	vel.y -= Numeri.G * dt
	punta(vel)                             # il muso segue la traiettoria


## gira il muso da quella parte
func punta(v: Vector3) -> void:
	var f: Vector3 = v.normalized()
	var r: Vector3 = Vector3(-f.z, 0.0, f.x)
	r = r.normalized() if r.length_squared() > 1e-8 else Vector3.RIGHT
	assetto = Basis(r, r.cross(f), -f).orthonormalized().get_rotation_quaternion()


## sotto la calotta la velocità va verso quella dell'aria e della discesa
func _appesa(dt: float) -> void:
	vel += (Vector3(deriva.x, -SCENDE, deriva.z) - vel) * (dt / FRENA)
	pos += vel * dt
	var f: Vector3 = (vel - deriva).normalized()       # il muso guarda dove va rispetto all'aria: alla fine a terra
	var r: Vector3 = Vector3(-f.z, 0.0, f.x)
	if r.length_squared() > 1e-12:
		r = r.normalized()
		assetto = Basis(r, r.cross(f), -f).orthonormalized().get_rotation_quaternion()


## dove tocca una bomba col paracadutino lasciata in `da`: gli stessi conti di `cade`, chiusi in una riga. Li leggono il mirino e i compagni
static func dove_frenata(da: Vector3, v: Vector3, aria: Vector3, suolo: float) -> Vector3:
	var h: float = maxf(da.y - suolo, 0.0)
	var libera: float = tempo_di_caduta(h, v.y)
	var r: Vector3 = da + v * minf(libera, APRE)
	if libera > APRE:
		var giu: float = Numeri.G * APRE - v.y         # a che velocità scende quando la calotta si apre
		h -= (giu - Numeri.G * APRE * 0.5) * APRE
		var resta: float = 1.0
		var t: float = 0.0
		for i: int in 3:
			t = maxf((h - (giu - SCENDE) * FRENA * (1.0 - resta)) / SCENDE, 0.0)
			resta = Numeri.espo(-t / FRENA)
		r += aria * t + (v - aria) * (FRENA * (1.0 - resta))
	r.y = suolo
	return r


## fin dove dal suo centro un bersaglio cade: le schegge di una bomba piccola non coprono un deposito intero
func arriva_a(raggio: float) -> float:
	return minf(raggio, SCHEGGE) if frenata else raggio


## tocca il mare. Vero se rimbalza, falso se va a fondo
func rimbalza() -> bool:
	if not ritardata or tocchi >= TOCCHI:
		return false
	# il passo finisce già sott'acqua: si torna al momento del tocco e da lì si riparte, se no ogni salto perde un metro
	var dopo: float = clampf(pos.y / minf(vel.y, -0.1), 0.0, 0.05)
	var v: Vector3 = _di_piatto(vel + Vector3(0.0, Numeri.G * dopo, 0.0))
	if v == Vector3.ZERO:
		return false
	pos += (v - vel) * dopo
	pos.y = maxf(pos.y, 0.0)
	vel = v - Vector3(0.0, Numeri.G * dopo, 0.0)
	tocchi += 1
	return true


## la velocità dopo un tocco sull'acqua; zero se è troppo ripida o troppo lenta
static func _di_piatto(v: Vector3) -> Vector3:
	var avanti: float = Vector2(v.x, v.z).length()
	if avanti < LENTA or -v.y > avanti * RIPIDA:
		return Vector3.ZERO
	return Vector3(v.x * RESTA_AVANTI, -v.y * RESTA_SU, v.z * RESTA_AVANTI)


## la strada di una bomba ritardata sul mare aperto, un arco dopo l'altro: [quando comincia, da dove, con che velocità]. L'ultimo è dove
## va a fondo. La legge il mirino di caduta: sono gli stessi conti di `rimbalza`
static func archi(da: Vector3, v: Vector3) -> Array[Array]:
	var r: Array[Array] = [[0.0, da, v]]
	var quando: float = 0.0
	for i: int in TOCCHI + 1:
		var t: float = tempo_di_caduta(da.y, v.y)
		da += v * t
		da.y = 0.0
		v.y -= Numeri.G * t
		quando += t
		v = _di_piatto(v) if i < TOCCHI else Vector3.ZERO
		r.append([quando, da, v])
		if v == Vector3.ZERO:
			break
	return r


## la correzione di chi sgancia basso: solo di lato, perché la bomba che rimbalza trovi la nave davanti
static func mira_di_lato(da: Vector3, v: Vector3, a: Vector3, quanto: float) -> Vector3:
	var h: Vector3 = Vector3(v.x, 0.0, v.z)
	var corre: float = h.length()
	if corre < 1.0:
		return v
	h /= corre
	var d: Vector3 = Vector3(a.x - da.x, 0.0, a.z - da.z)
	var lato: Vector3 = d - h * d.dot(h)
	var serve: Vector3 = lato * (corre / maxf(d.dot(h), 1.0))
	return v + serve.limit_length(quanto)


## secondi per scendere di `h` metri con velocità verticale vy (+ = in su)
static func tempo_di_caduta(h: float, vy: float) -> float:
	return (vy + sqrt(maxf(0.0, vy * vy + 2.0 * Numeri.G * maxf(h, 0.0)))) / Numeri.G


## la velocità di sgancio che porta la bomba dal punto `da` sul punto `a`: quella dell'aereo, corretta al massimo di `quanto` m/s.
## Il puntatore ha già fatto il suo: se l'aereo era nel posto giusto la correzione è piccola, se non lo era la bomba manca
static func mira(da: Vector3, v: Vector3, a: Vector3, quanto: float) -> Vector3:
	var t: float = maxf(tempo_di_caduta(da.y - a.y, v.y), 0.1)
	var manca: Vector3 = (a - (da + v * t)) / t
	manca.y = 0.0
	var l: float = manca.length()
	return v + (manca * (quanto / l) if l > quanto else manca)
