class_name Numeri
extends RefCounted
## Matematica deterministica: copia esatta, bit per bit, di src/sim/numeri.js (float di GDScript = double IEEE 754).
## Nel nucleo si usano solo queste funzioni al posto di sin, cos, atan2, exp, pow e randf del motore: quelle passano
## dalla libreria del sistema e possono dare un ultimo bit diverso da un dispositivo all'altro.

const PIG: float = 3.141592653589793
const DUE_PI: float = 6.283185307179586
const MEZZO_PI: float = 1.5707963267948966
const GRADI: float = PIG / 180.0
const G: float = 9.8
const M32: int = 0xFFFFFFFF


static func sen(x0: float) -> float:
	var x: float = x0 - DUE_PI * floorf((x0 + PIG) / DUE_PI)
	if x > MEZZO_PI:
		x = PIG - x
	elif x < -MEZZO_PI:
		x = -PIG - x
	var x2: float = x * x
	return x * (1.0 - x2 / 6.0 * (1.0 - x2 / 20.0 * (1.0 - x2 / 42.0 * (1.0 - x2 / 72.0 * (1.0 - x2 / 110.0 * (1.0 - x2 / 156.0 * (1.0 - x2 / 210.0)))))))


static func coseno(x: float) -> float:
	return sen(x + MEZZO_PI)


static func arcotan2(y: float, x: float) -> float:
	if x == 0.0 and y == 0.0:
		return 0.0
	var ax: float = absf(x)
	var ay: float = absf(y)
	var scambia: bool = ay > ax
	var t: float = ax / ay if scambia else ay / ax
	var base: float = 0.0
	if t > 0.2679491924311227:
		base = PIG / 6.0
		t = (t * 1.7320508075688772 - 1.0) / (t + 1.7320508075688772)
	var t2: float = t * t
	var a: float = base + t * (1.0 - t2 * (1.0 / 3.0 - t2 * (1.0 / 5.0 - t2 * (1.0 / 7.0 - t2 * (1.0 / 9.0 - t2 * (1.0 / 11.0 - t2 / 13.0))))))
	if scambia:
		a = MEZZO_PI - a
	if x < 0.0:
		a = PIG - a
	return -a if y < 0.0 else a


## e^x senza la libreria del sistema: riduzione a [-0,35, 0,35] e serie di Taylor (errore relativo < 1e-12). Serve all'atmosfera.
static func espo(x: float) -> float:
	var k: float = floorf(x / 0.6931471805599453 + 0.5)
	var r: float = x - k * 0.6931471805599453
	var s: float = 1.0
	var t: float = 1.0
	for i: int in range(1, 14):
		t = t * r / float(i)
		s += t
	var n: int = int(k)
	while n > 0:
		s *= 2.0
		n -= 1
	while n < 0:
		s *= 0.5
		n += 1
	return s


## prodotto a 32 bit con segno perso (Math.imul >>> 0): gli int di GDScript sono a 64 bit e vanno a capo da soli
static func imul(a: int, b: int) -> int:
	return ((a & M32) * (b & M32)) & M32


## mescola due interi in un numero in [0,1)
static func hash2(x: int, y: int, seme: int) -> float:
	var h: int = imul(x, 374761393) ^ imul(y, 668265263) ^ imul(seme, 2246822519)
	h = imul(h ^ (h >> 13), 1274126177)
	h ^= h >> 16
	return float(h & M32) / 4294967296.0


## un passo di mulberry32 sullo stato (intero a 32 bit). Ritorna [stato nuovo, numero in [0,1)]: vedi Caso
static func mulberry(stato: int) -> int:
	var t: int = stato
	t = imul(t ^ (t >> 15), t | 1)
	t ^= (t + imul(t ^ (t >> 7), t | 61)) & M32
	return (t ^ (t >> 14)) & M32


## impronta FNV-1a sui byte dei double: due partite uguali danno lo stesso numero, e lo stesso di impronta() in JavaScript
static func impronta(numeri: PackedFloat64Array, h0: int = 2166136261) -> int:
	var h: int = h0
	var b: PackedByteArray = numeri.to_byte_array()
	for k: int in b.size():
		h = ((h ^ b[k]) * 16777619) & M32
	return h
