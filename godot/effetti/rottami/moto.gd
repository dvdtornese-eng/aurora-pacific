class_name MotoPezzi
extends RefCounted
## Il moto dei pezzi che volano, in GDScript: le stesse formule di moto.gdshaderinc. Serve a sapere dove un pezzo tocca l'acqua e a
## provare che lo shader fa la stessa cosa. Se cambi qui, cambia lì.


static func seme(seme_scoppio: int, pezzo: int) -> int:
	return seme_scoppio * 97 + pezzo


static func caso(s: int, k: int) -> float:
	var x: int = (s * 0x9e3779b9 + k) & 0xffffffff
	x ^= x >> 16
	x = (x * 0x7feb352d) & 0xffffffff
	x ^= x >> 15
	x = (x * 0x846ca68b) & 0xffffffff
	x ^= x >> 16
	return float(x >> 8) / 16777216.0


static func attrito(s: int) -> float:
	return 0.28 + 0.45 * caso(s, 5)


## da dove parte: velocità dell'aereo più la spinta dello scoppio
static func partenza(s: int, fuori: Vector3, raggio: float, vel: Vector3, spinta: float) -> Vector3:
	return vel + verso(s, fuori) * lerpf(5.0, 19.0, caso(s, 4)) * (1.3 - clampf(raggio / 3.0, 0.0, 0.8)) * spinta


static func verso(s: int, fuori: Vector3) -> Vector3:
	var mosso: Vector3 = Vector3(caso(s, 1), caso(s, 2), caso(s, 3)) - Vector3.ONE * 0.5
	return (fuori / maxf(fuori.length(), 0.001) + mosso * 0.9 + Vector3(0.0, 0.25, 0.0)).normalized()


## spostamento dopo t secondi: partenza v0, attrito dell'aria k (1/s), gravità
static func spostamento(v0: Vector3, k: float, t: float) -> Vector3:
	var limite: Vector3 = Vector3(0.0, -9.81, 0.0) / k
	return limite * t + (v0 - limite) * ((1.0 - exp(-k * t)) / k)


## dove si è spostato il centro di un pezzo dopo t secondi
static func pezzo(s: int, fuori: Vector3, raggio: float, vel: Vector3, spinta: float, t: float) -> Vector3:
	var d: Vector3 = spostamento(partenza(s, fuori, raggio, vel, spinta), attrito(s), t)
	var dir: Vector3 = verso(s, fuori)
	var lato: Vector3 = (Vector3(-dir.z, 0.0, dir.x) + Vector3(0.001, 0.0, 0.0)).normalized()
	var ampio: float = 0.7 * clampf(raggio - 0.6, 0.0, 1.5) * spinta
	var fase: float = TAU * caso(s, 6)
	return d + lato * (ampio * (sin(t * (2.0 + 2.5 * caso(s, 7)) + fase) - sin(fase)) * (1.0 - exp(-t)))


## fra quanti secondi il pezzo scende di `sotto` metri; -1 se non ci arriva entro `entro`
static func quando_scende(s: int, fuori: Vector3, raggio: float, vel: Vector3, spinta: float, sotto: float, entro: float) -> float:
	var v0: Vector3 = partenza(s, fuori, raggio, vel, spinta)
	var k: float = attrito(s)
	if spostamento(v0, k, entro).y > -sotto:
		return -1.0
	var da: float = 0.0
	var a: float = entro
	for i: int in 12:
		var t: float = (da + a) * 0.5
		if spostamento(v0, k, t).y > -sotto:
			da = t
		else:
			a = t
	return a


## quanto ha girato dopo t secondi: asse (xyz) e angolo (w)
static func giro(s: int, raggio: float, spinta: float, t: float) -> Vector4:
	var a: Vector3 = (Vector3(caso(s, 8), caso(s, 9), caso(s, 10)) - Vector3.ONE * 0.5 + Vector3.ONE * 0.0001).normalized()
	var w: float = lerpf(3.0, 11.0, caso(s, 11)) / (1.0 + raggio * 0.45) * (0.4 + 0.6 * spinta)
	return Vector4(a.x, a.y, a.z, w * (0.35 * t + 0.65 * (1.0 - exp(-1.2 * t)) / 1.2))


## fra quanti secondi, scendendo, il pezzo passa la quota che sta `sotto` metri più giù (negativi: più su); chi parte già più basso
## passa quando smette di salire. -1 se non ci arriva entro `entro`
static func quando_passa(s: int, fuori: Vector3, raggio: float, vel: Vector3, spinta: float, sotto: float, entro: float) -> float:
	var v0: Vector3 = partenza(s, fuori, raggio, vel, spinta)
	var k: float = attrito(s)
	var cima: float = maxf(log(1.0 + v0.y * k / 9.81) / k, 0.0) if v0.y > 0.0 else 0.0
	if spostamento(v0, k, cima).y <= -sotto:
		return cima
	if spostamento(v0, k, entro).y > -sotto:
		return -1.0
	var da: float = cima
	var a: float = entro
	for i: int in 12:
		var t: float = (da + a) * 0.5
		if spostamento(v0, k, t).y > -sotto:
			da = t
		else:
			a = t
	return a
