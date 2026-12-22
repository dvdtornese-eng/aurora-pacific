class_name TramaMare
extends RefCounted
## Le onde cotte sono tessere di 523, 89 e 17 metri: viste da 300 m le loro creste (e i puntini di schiuma) stavano a
## griglia. Qui ogni tessera si legge in un punto STORTO da un rumore fisso nel mondo, che non si ripete (celle numerate
## con un hash, nessuna lettura di texture), e la schiuma si accende a chiazze con una soglia che cambia su 1-3 km.
## Gemello di `storto0()`, `storto1()` e `porta_schiuma()` in onde.gdshaderinc: se si cambia uno, si cambia l'altro.

## lato delle celle del rumore e spostamento massimo (m) per la cascata lunga e per le due corte
const CELLA_0: float = 620.0
const QUANTO_0: float = 75.0
const CELLA_1: float = 190.0
const QUANTO_1: float = 24.0
const SFASO_1: float = 31.7
## la porta della schiuma: chiazze di decine di metri e zone di chilometri
const CHIAZZE: float = 61.0
const ZONE: float = 1700.0


## due valori 0..1 di rumore liscio a celle di lato 1
static func rumore2(x: float, y: float) -> Vector2:
	var ix: float = floorf(x)
	var iy: float = floorf(y)
	var fx: float = x - ix
	var fy: float = y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var k: int = ((int(ix) & 0xFFFFFFFF) * 1597 + (int(iy) & 0xFFFFFFFF) * 51749) & 0xFFFFFFFF
	var a: Vector2 = _due(k)
	var b: Vector2 = _due(k + 1597)
	var c: Vector2 = _due(k + 51749)
	var d: Vector2 = _due(k + 53346)
	return a.lerp(b, fx).lerp(c.lerp(d, fx), fy)


static func _due(k: int) -> Vector2:
	var h: int = Fulmini._mescola(k & 0xFFFFFFFF)
	return Vector2(h >> 16, h & 0xFFFF) / 65536.0


## il punto in cui si legge la tessera della cascata `i` per il punto vero `p`
static func storto(i: int, p: Vector2) -> Vector2:
	if i == 0:
		return p + (rumore2(p.x / CELLA_0, p.y / CELLA_0) - Vector2(0.5, 0.5)) * (2.0 * QUANTO_0)
	return p + (rumore2(p.x / CELLA_1 + SFASO_1, p.y / CELLA_1 + SFASO_1) - Vector2(0.5, 0.5)) * (2.0 * QUANTO_1)


## quanto si accendono le creste in questo punto: in media circa 1, a chiazze da niente a molto
static func porta(p: Vector2) -> float:
	var chiazza: float = rumore2(p.x / CHIAZZE + 7.3, p.y / CHIAZZE + 7.3).x
	var zona: float = rumore2(p.x / ZONE + 3.1, p.y / ZONE + 3.1).y
	return smoothstep(0.36, 0.66, chiazza) * 2.0 * lerpf(0.35, 1.45, smoothstep(0.25, 0.75, zona))
