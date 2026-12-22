extends RefCounted
## Il mouse come una cloche: porta fedele di src/mira.js del gioco di oggi. Misure in punti dello schermo.

const CORSA: float = 0.3       ## frazione del lato corto dello schermo per avere lo stick pieno
const ZONA_MORTA: float = 0.05 ## al centro, in questo cerchietto, l'aereo va dritto

var x: float = 0.0   ## posizione della cloche, -1..1 (x destra, y giù)
var y: float = 0.0
var media: float = 0.0


func muovi(dx: float, dy: float, larg: float, alt: float) -> void:
	dx = clampf(dx, -120.0, 120.0)
	dy = clampf(dy, -120.0, 120.0)
	var passo: float = absf(dx) + absf(dy)
	var salto: bool = passo > 40.0 and passo > 8.0 * (media + 2.0)
	media += (minf(passo, 60.0) - media) * 0.3
	if salto:
		return
	var r: float = maxf(120.0, minf(larg, alt) * CORSA)
	x = clampf(x + dx / r, -1.0, 1.0)
	y = clampf(y + dy / r, -1.0, 1.0)


func centra() -> void:
	x = 0.0
	y = 0.0


## lo stick: x + = a destra, y + = muso su (mouse in alto)
func stick() -> Vector2:
	var d: float = sqrt(x * x + y * y)
	if d < ZONA_MORTA:
		return Vector2.ZERO
	var k: float = (d - ZONA_MORTA) / (1.0 - ZONA_MORTA) / d
	return Vector2(clampf(x * k, -1.0, 1.0), clampf(-y * k, -1.0, 1.0))
