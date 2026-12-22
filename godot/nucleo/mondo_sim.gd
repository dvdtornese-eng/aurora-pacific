class_name MondoSim
extends RefCounted
## Ciò che il nucleo sa del mondo. Nella prova è mare piatto; nel gioco lo realizza chi fa isole e meteo.

var vento: Vector3 = Vector3.ZERO
## direzione VERSO il sole, versore; (0,0,0) = di notte
var sole: Vector3 = Vector3(0.5, 0.6, 0.62)


## quota del terreno o del mare in un punto, m
func quota_suolo(_x: float, _z: float) -> float:
	return 0.0


## densità dell'aria rispetto al livello del mare (atmosfera standard, troposfera): 1 a quota 0, 0,74 a 3000 m
static func densita_relativa(quota: float) -> float:
	var t: float = 1.0 - 2.25577e-5 * clampf(quota, 0.0, 11000.0)
	# t^4,2559 = t^4 · e^(0,2559·ln t); ln t con la serie dell'arcotangente iperbolica, senza la libreria del sistema
	var y: float = (t - 1.0) / (t + 1.0)
	var y2: float = y * y
	var ln_t: float = 2.0 * y * (1.0 + y2 / 3.0 + y2 * y2 / 5.0 + y2 * y2 * y2 / 7.0 + y2 * y2 * y2 * y2 / 9.0)
	return t * t * t * t * Numeri.espo(0.2559 * ln_t)
