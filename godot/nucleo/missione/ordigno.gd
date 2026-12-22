class_name Ordigno
extends Mezzo
## Una bomba in caduta: parabola pura (la resistenza di una bomba in quel poco tempo sposta di pochi metri [scelta di gioco]).
## Il siluro cade allo stesso modo, poi corre in acqua dritto dove puntava l'aereo.

const PESI: Dictionary[StringName, float] = {     ## kg: le giapponesi portano i chili nel nome, le americane le libbre
	&"bomba_800": 800.0, &"bomba_250": 250.0, &"bomba_60": 60.0, &"bomba_1000": 454.0, &"bomba_500": 227.0, &"bomba_100": 45.0,
}
## i carichi delle missioni: che cosa si stacca a ogni tocco, in ordine
const CARICHI: Dictionary[StringName, Array] = {
	&"bomba_800": [&"bomba_800"], &"bomba_250": [&"bomba_250"], &"bomba_1000": [&"bomba_1000"],
	&"bombe_250_250": [&"bomba_250", &"bomba_250"], &"bombe_500_x4": [&"bomba_500", &"bomba_500", &"bomba_500", &"bomba_500"],
	&"bombe_500_100_100": [&"bomba_500", &"bomba_100", &"bomba_100"], &"bombe_100_100": [&"bomba_100", &"bomba_100"],
	&"bombe_60_x4": [&"bomba_60", &"bomba_60", &"bomba_60", &"bomba_60"],
	&"siluro_mk13": [&"siluro_mk13"], &"siluro_91": [&"siluro_91"],
}
## i siluri: velocità in acqua (m/s: 33,5 nodi il Mk 13 del 1942, 42 il Tipo 91), corsa in m, massima velocità verticale e in avanti
## con cui può toccare l'acqua senza rompersi. Prima di ARMA metri la carica non è innescata [DA VERIFICARE con i manuali]
const SILURI: Dictionary[StringName, Array] = {
	&"siluro_mk13": [17.2, 5000.0, 31.0, 92.0], &"siluro_91": [21.6, 2000.0, 46.0, 105.0],
}
const ARMA: float = 180.0
const PROFONDITA: float = 3.0

var padrone: int = -1               ## id di chi l'ha sganciata
var gruppo: StringName = &""        ## il suo gruppo: chi conta gli ordigni in aria guarda qui
var mirato: Mezzo = null            ## a chi era diretta
var in_acqua: bool = false          ## un siluro che corre
var corsa: float = 0.0              ## m già fatti in acqua
var guasto: bool = false            ## siluro che non scoppia anche se arriva a segno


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
	return Numeri.espo(_ln(peso() / 227.0) / 3.0)


static func _ln(x: float) -> float:
	var y: float = (x - 1.0) / (x + 1.0)
	var y2: float = y * y
	return 2.0 * y * (1.0 + y2 / 3.0 + y2 * y2 / 5.0 + y2 * y2 * y2 / 7.0 + y2 * y2 * y2 * y2 / 9.0)


func cade(dt: float) -> void:
	pos += vel * dt + Vector3(0.0, -0.5 * Numeri.G * dt * dt, 0.0)
	vel.y -= Numeri.G * dt
	# il muso segue la traiettoria
	var f: Vector3 = vel.normalized()
	var r: Vector3 = Vector3(-f.z, 0.0, f.x)
	r = r.normalized() if r.length_squared() > 1e-8 else Vector3.RIGHT
	assetto = Basis(r, r.cross(f), -f).orthonormalized().get_rotation_quaternion()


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
