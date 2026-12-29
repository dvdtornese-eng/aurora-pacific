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
## lato delle caselle di `_alti`, m
const CELLA_ALTA: float = 320.0
## per casella, la quota più alta che `quota_suolo` può dare lì dentro (0 = solo acqua), -1 = non ancora contata: si conta quando
## serve. Colpi, aerei lontani e mezzi chiedono il terreno migliaia di volte a fotogramma, quasi sempre in mare aperto
var _alti: PackedFloat32Array = PackedFloat32Array()
var _alti_x: float = 0.0
var _alti_z: float = 0.0
var _alti_colonne: int = 0
## le isole che stanno attorno al teatro (ambiente.contorno: oggi la Battaglia aperta di Midway), o niente
var _attorno: GrigliaQuote = null
## la disposizione delle nuvole che si vede in scena, caricata solo se una missione chiede di nascondercisi. Una per tutti
static var _nuvole: RefCounted = null


static func leggi_mappa(id: String) -> Dictionary:
	var via: String = MAPPE % [id, "json"]
	if not FileAccess.file_exists(via):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(via))


## carica il terreno di un teatro. Un nome senza mappa («mare») vuol dire mare aperto. Il `contorno` è una seconda mappa di
## isole che si posa sopra la prima: le sue piste e i suoi punti si aggiungono (una voce con lo stesso nome non si sostituisce)
func apri(id: String, contorno: String = "") -> void:
	mappa = leggi_mappa(id)
	_terra = null
	_attorno = null
	_prepara_alti()
	if mappa.is_empty():
		return
	_terra = GrigliaQuote.di_mappa(mappa)
	_prepara_alti()
	var sopra: Dictionary = leggi_mappa(contorno) if contorno != "" else {}
	if sopra.is_empty():
		return
	_attorno = GrigliaQuote.di_mappa(sopra)
	_prepara_alti()
	mappa["contorno"] = contorno
	mappa["piste"] = (mappa.get("piste", []) as Array) + (sopra.get("piste", []) as Array)
	mappa["punti"] = (mappa.get("punti", {}) as Dictionary).merged(sopra.get("punti", {}) as Dictionary)


## lo stesso posto con un altro tempo. Un oggetto nuovo, perché i ritratti di una partita (Copia) condividono il loro mondo
func gemello() -> MondoSim:
	var m: MondoSim = MondoSim.new()
	m.vento = vento
	m.sole = sole
	m.mappa = mappa
	m.vento_nuvole = vento_nuvole
	m.livello = livello
	m._terra = _terra
	m._attorno = _attorno
	m._prepara_alti()
	return m


## le caselle coprono tutte le mappe aperte, da rifare quando cambiano
func _prepara_alti() -> void:
	var x0: float = INF
	var z0: float = INF
	var x1: float = -INF
	var z1: float = -INF
	for g: GrigliaQuote in [_terra, _attorno]:
		if g != null:
			x0 = minf(x0, g.x0)
			z0 = minf(z0, g.z0)
			x1 = maxf(x1, g.x0 + g.nx * g.passo)
			z1 = maxf(z1, g.z0 + g.nz * g.passo)
	_alti_x = x0 if x0 < x1 else 0.0
	_alti_z = z0 if z0 < z1 else 0.0
	_alti_colonne = ceili(maxf(x1 - x0, z1 - z0) / CELLA_ALTA) if x0 < x1 else 0
	_alti.resize(_alti_colonne * _alti_colonne)
	_alti.fill(-1.0)


## mai meno di `quota_suolo(x, z)`, e molto più svelta: in mare aperto risponde 0 senza leggere le mappe
func tetto_suolo(x: float, z: float) -> float:
	var i: int = floori((x - _alti_x) / CELLA_ALTA)
	var j: int = floori((z - _alti_z) / CELLA_ALTA)
	if i < 0 or j < 0 or i >= _alti_colonne or j >= _alti_colonne:
		return 0.0                     # fuori dalle mappe c'è solo mare
	var h: float = _alti[j * _alti_colonne + i]
	if h < 0.0:
		var ax: float = _alti_x + i * CELLA_ALTA
		var az: float = _alti_z + j * CELLA_ALTA
		h = 0.0
		for g: GrigliaQuote in [_terra, _attorno]:
			if g != null:
				h = maxf(h, g.massimo(ax - 1.0, az - 1.0, ax + CELLA_ALTA + 1.0, az + CELLA_ALTA + 1.0))
		if h > 0.0:
			h += 0.01                  # il numero tenuto ha meno cifre di quelli veri: mai per difetto
		_alti[j * _alti_colonne + i] = h
	return h


## quota del terreno o del mare in un punto, m
func quota_suolo(x: float, z: float) -> float:
	if tetto_suolo(x, z) <= 0.0:
		return 0.0
	var q: float = maxf(_terra.quota(x, z), 0.0) if _terra != null else 0.0
	return maxf(q, _attorno.quota(x, z)) if _attorno != null else q


func ha_fondale() -> bool:
	return _attorno != null


## come `quota_suolo`, ma sott'acqua dice quanto è fondo, col segno meno. Solo dove il fondale c'è: nelle mappe con le isole attorno
func fondale(x: float, z: float) -> float:
	return maxf(_terra.quota(x, z), _attorno.quota(x, z)) if _attorno != null else (0.0 if quota_suolo(x, z) > 0.0 else -INF)


## il rilievo più alto delle isole attorno sulla rotta, a qualche secondo: un vulcano va visto da lontano, i due secondi e mezzo
## di chi pilota bastano alle colline ma non a lui. Senza contorno non c'è niente (0)
func monte_davanti(x: float, z: float, vx: float, vz: float) -> float:
	if _attorno == null:
		return 0.0
	var alto: float = 0.0
	for s: float in [4.5, 7.0, 10.0]:
		if tetto_suolo(x + vx * s, z + vz * s) > alto:
			alto = maxf(alto, _attorno.quota(x + vx * s, z + vz * s))
	return alto


## da che parte girare attorno a un monte delle isole attorno: la virata più piccola con la strada libera per 12 secondi, a
## destra o a sinistra. Zero = avanti così (niente monte, o niente di meglio: allora si sale). Il giro si prova ogni 30 gradi
func aggira(x: float, y: float, z: float, fx: float, fz: float, v: float) -> Vector2:
	if _attorno == null:
		return Vector2.ZERO
	var lungo: float = sqrt(fx * fx + fz * fz)
	if lungo < 0.3 or _libera(x, y, z, fx / lungo * v, fz / lungo * v):
		return Vector2.ZERO
	for passo: int in range(1, 5):
		var c: float = Numeri.coseno(passo * PI / 6.0)
		var s: float = Numeri.sen(passo * PI / 6.0)
		for lato: float in [1.0, -1.0]:
			var d: Vector2 = Vector2(fx * c - fz * s * lato, fz * c + fx * s * lato) / lungo
			if _libera(x, y, z, d.x * v, d.y * v):
				return d
	return Vector2.ZERO


func _libera(x: float, y: float, z: float, vx: float, vz: float) -> bool:
	var soglia: float = maxf(1.0, y - 90.0)
	for i: int in range(1, 13):
		if tetto_suolo(x + vx * i, z + vz * i) > soglia and _attorno.quota(x + vx * i, z + vz * i) > soglia:
			return false
	return true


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
