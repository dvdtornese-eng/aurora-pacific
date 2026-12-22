class_name MondoSim
extends RefCounted
## Ciò che il nucleo sa del mondo: vento, sole e quote del terreno, lette dagli stessi file che disegna isole/ (CONTRATTI, 6).
## Finché nessuno chiama apri() è mare piatto.

const MAPPE: String = "res://dati/mappe/%s.%s"

var vento: Vector3 = Vector3.ZERO
## direzione VERSO il sole, versore; (0,0,0) = di notte
var sole: Vector3 = Vector3(0.5, 0.6, 0.62)
var mappa: Dictionary = {}          ## il json della mappa (piste, punti, strade); vuoto = mare aperto

## il vento che porta le nuvole, m/s: quello della missione, o quello di sempre se la missione dice zero (come fa la scena)
const VENTO_NUVOLE: Vector2 = Vector2(-5.4, 7.2)
var vento_nuvole: Vector2 = VENTO_NUVOLE
var livello: float = 0.0            ## quanto è brutto il tempo, 0 sereno … 3 temporale

var _terra: GrigliaQuote = null
## la disposizione delle nuvole che si vede in scena, caricata solo se una missione chiede di nascondercisi. Una per tutti
static var _nuvole: RefCounted = null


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
	_terra = GrigliaQuote.di_mappa(mappa)


## lo stesso posto con un altro tempo. Un oggetto nuovo, perché i ritratti di una partita (Copia) condividono il loro mondo
func gemello() -> MondoSim:
	var m: MondoSim = MondoSim.new()
	m.vento = vento
	m.sole = sole
	m.mappa = mappa
	m.vento_nuvole = vento_nuvole
	m.livello = livello
	m._terra = _terra
	return m


## quota del terreno o del mare in un punto, m
func quota_suolo(x: float, z: float) -> float:
	return maxf(_terra.quota(x, z), 0.0) if _terra != null else 0.0


## quanto è fitta la nuvola in un punto, 0 fuori … 1 nel cuore, `secondi` dopo l'inizio: la stessa nuvola che si vede
func nuvola(p: Vector3, secondi: float) -> float:
	if _nuvole == null:
		_nuvole = (load("res://nuvole/meteo.gd") as GDScript).new() as RefCounted
	_nuvole.call(&"genera", livello, vento_nuvole)
	return _nuvole.call(&"densita_meteo", p.x - vento_nuvole.x * secondi, p.y, p.z - vento_nuvole.y * secondi)


## densità dell'aria rispetto al livello del mare (atmosfera standard, troposfera): 1 a quota 0, 0,74 a 3000 m
static func densita_relativa(quota: float) -> float:
	var t: float = 1.0 - 2.25577e-5 * clampf(quota, 0.0, 11000.0)
	# t^4,2559 = t^4 · e^(0,2559·ln t); ln t con la serie dell'arcotangente iperbolica, senza la libreria del sistema
	var y: float = (t - 1.0) / (t + 1.0)
	var y2: float = y * y
	var ln_t: float = 2.0 * y * (1.0 + y2 / 3.0 + y2 * y2 / 5.0 + y2 * y2 * y2 / 7.0 + y2 * y2 * y2 * y2 / 9.0)
	return t * t * t * t * Numeri.espo(0.2559 * ln_t)
