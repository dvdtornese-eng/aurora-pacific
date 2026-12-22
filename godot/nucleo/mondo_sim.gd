class_name MondoSim
extends RefCounted
## Ciò che il nucleo sa del mondo: vento, sole e quote del terreno, lette dagli stessi file che disegna isole/ (CONTRATTI, 6).
## Finché nessuno chiama apri() è mare piatto.

const MAPPE: String = "res://dati/mappe/%s.%s"

var vento: Vector3 = Vector3.ZERO
## direzione VERSO il sole, versore; (0,0,0) = di notte
var sole: Vector3 = Vector3(0.5, 0.6, 0.62)
var mappa: Dictionary = {}          ## il json della mappa (piste, punti, strade); vuoto = mare aperto

var _terra: GrigliaQuote = null


static func leggi_mappa(id: String) -> Dictionary:
	var via: String = MAPPE % [id, "json"]
	if not FileAccess.file_exists(via):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(via))


## carica il terreno di un teatro. Un nome senza mappa («mare») vuol dire mare aperto
func apri(id: String) -> void:
	mappa = leggi_mappa(id)
	_terra = null
	if mappa.is_empty():
		return
	var r: Array = mappa["rettangolo"]
	var lati: Array = mappa["lati"]
	_terra = GrigliaQuote.new(r[0], r[1], mappa["passo"], int(lati[0]), int(lati[1]), mappa["quota_min"], mappa["quota_max"],
			FileAccess.get_file_as_bytes(MAPPE % [id, "bin"]))


## quota del terreno o del mare in un punto, m
func quota_suolo(x: float, z: float) -> float:
	return maxf(_terra.quota(x, z), 0.0) if _terra != null else 0.0


## densità dell'aria rispetto al livello del mare (atmosfera standard, troposfera): 1 a quota 0, 0,74 a 3000 m
static func densita_relativa(quota: float) -> float:
	var t: float = 1.0 - 2.25577e-5 * clampf(quota, 0.0, 11000.0)
	# t^4,2559 = t^4 · e^(0,2559·ln t); ln t con la serie dell'arcotangente iperbolica, senza la libreria del sistema
	var y: float = (t - 1.0) / (t + 1.0)
	var y2: float = y * y
	var ln_t: float = 2.0 * y * (1.0 + y2 / 3.0 + y2 * y2 / 5.0 + y2 * y2 * y2 / 7.0 + y2 * y2 * y2 * y2 / 9.0)
	return t * t * t * t * Numeri.espo(0.2559 * ln_t)
