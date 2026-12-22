class_name StatoCampagna
extends RefCounted
## A che punto è la campagna: le dieci operazioni, che cosa si può volare, qual è la prossima missione. I dati vengono da
## dati/campagna/campagna.json (80 missioni), ciò che è fatto dalla carriera. Chi disegna chiede qui e non decide niente.

enum Stato { IN_ARRIVO, CHIUSA, APERTA, FATTA }

const DATI: String = "res://dati/campagna/campagna.json"
const ATTI: Array[String] = ["HOLD ON", "FIGHT BACK", "CLOSE IN"]
## ciò che la carta aggiunge ai dati: il nome da tradurre, i mesi e dove sta la targa (gradi est, gradi nord)
const OPERAZIONI: Array[Dictionary] = [
	{"nome": "THE FIRST DAYS", "da": "1941-12", "a": "1942-02", "punto": Vector2(202.0, 21.3)},
	{"nome": "DOOLITTLE AND THE CORAL SEA", "da": "1942-04", "a": "1942-05", "punto": Vector2(155.5, -15.2)},
	{"nome": "MIDWAY", "da": "1942-06", "a": "1942-06", "punto": Vector2(182.6, 28.2)},
	{"nome": "GUADALCANAL", "da": "1942-08", "a": "1942-11", "punto": Vector2(160.1, -9.4)},
	{"nome": "NEW GUINEA AND THE BISMARCK SEA", "da": "1942-12", "a": "1943-08", "punto": Vector2(147.0, -6.7)},
	{"nome": "THE SOLOMONS AND RABAUL", "da": "1943-02", "a": "1943-11", "punto": Vector2(152.2, -4.2)},
	{"nome": "THE ATOLLS AND TRUK", "da": "1943-11", "a": "1944-02", "punto": Vector2(151.8, 7.4)},
	{"nome": "THE MARIANAS", "da": "1944-06", "a": "1944-08", "punto": Vector2(145.7, 15.1)},
	{"nome": "LEYTE GULF", "da": "1944-10", "a": "1944-12", "punto": Vector2(125.2, 10.9)},
	{"nome": "IWO JIMA AND OKINAWA", "da": "1945-02", "a": "1945-09", "punto": Vector2(127.9, 26.4)},
]
const MESI: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

## L'INTERRUTTORE dell'apertura graduale (GDD, capitolo 8). Spento: tutto ciò che è giocabile resta aperto, finché l'atto non è
## completo. Acceso: ogni missione aspetta quella scritta in «si_apre_dopo».
static var graduale: bool = not FaseProva.CAMPAGNA_APERTA

static var _operazioni: Array = []
static var _indice: Dictionary[StringName, Dictionary] = {}


# ---------------------------------------------------------------- i dati

## le dieci operazioni nell'ordine della guerra, com'è scritto in campagna.json
static func operazioni() -> Array:
	if _operazioni.is_empty():
		usa((JSON.parse_string(FileAccess.get_file_as_string(DATI)) as Dictionary)["operazioni"])
	return _operazioni


## cambia i dati (le prove, con campagne finte); un elenco vuoto fa rileggere quelli veri
static func usa(dati: Array) -> void:
	_operazioni = dati
	_indice.clear()
	for o: Dictionary in dati:
		for m: Dictionary in o["missioni"]:
			_indice[StringName(m["id"])] = m


static func missione(id: StringName) -> Dictionary:
	operazioni()
	return _indice.get(id, {})


## il numero dell'operazione di una missione, 0 se non è della campagna
static func operazione_di(id: StringName) -> int:
	return int(String(id).get_slice("-", 0).trim_prefix("op")) if String(id).begins_with("op") else 0


## le otto missioni di un'operazione: prima le quattro principali, poi secondarie e lato giapponese
static func missioni(operazione: int) -> Array[StringName]:
	var r: Array[StringName] = []
	for m: Dictionary in (operazioni()[operazione - 1] as Dictionary)["missioni"]:
		r.append(StringName(m["id"]))
	return r


static func principali() -> Array[StringName]:
	var r: Array[StringName] = []
	for o: int in operazioni().size():
		r.append_array(missioni(o + 1).filter(func(id: StringName) -> bool: return missione(id)["ruolo"] in ["principale", "finale"]))
	return r


## il titolo nella lingua di chi gioca (la campagna li ha in inglese e italiano)
static func titolo(id: StringName) -> String:
	if TestiMissione.ha(id + ".titolo"):
		return TestiMissione.testo(id + ".titolo")
	var m: Dictionary = missione(id)
	return m.get("titolo_" + Traduzioni.lingua, m.get("titolo_en", ""))


# ---------------------------------------------------------------- a che punto si è

static func fatta(id: StringName) -> bool:
	return int(Archivio.missione(id)["riuscite"]) > 0


static func stato(id: StringName) -> Stato:
	if not SceltaVolo.campagna().has(id):
		return Stato.IN_ARRIVO
	if fatta(id):
		return Stato.FATTA
	return Stato.CHIUSA if graduale and attesa(id) != &"" else Stato.APERTA


static func si_gioca(id: StringName) -> bool:
	return stato(id) in [Stato.APERTA, Stato.FATTA]


## la missione da finire perché questa si apra, o nessuna. Se quella prima non è ancora giocabile non può chiudere la strada:
## si guarda quella prima ancora
static func attesa(id: StringName) -> StringName:
	var prima: StringName = _prima_di(id)
	while prima != &"" and not SceltaVolo.campagna().has(prima):
		prima = _prima_di(prima)
	return &"" if prima == &"" or fatta(prima) else prima


static func _prima_di(id: StringName) -> StringName:
	var v: Variant = missione(id).get("si_apre_dopo")
	return &"" if v == null else StringName(str(v))


## la prossima da volare: la prima principale aperta e non ancora finita, poi una qualunque; nessuna se è tutto fatto
static func prossima() -> StringName:
	for id: StringName in principali() + SceltaVolo.campagna():
		if stato(id) == Stato.APERTA:
			return id
	return &""


## dopo aver finito `id`: la principale che viene dopo; da una secondaria o dal lato giapponese si torna alla strada maestra
static func dopo(id: StringName) -> StringName:
	var strada: Array[StringName] = principali()
	var i: int = strada.find(id)
	if i < 0:
		return prossima()
	for successiva: StringName in strada.slice(i + 1):
		if si_gioca(successiva):
			return successiva
	return &""


static func stelle(operazione: int) -> int:
	var n: int = 0
	for id: StringName in missioni(operazione):
		n += (Archivio.missione(id)["stelle"] as Array).count(1)
	return n


static func stelle_in_tutto() -> int:
	var n: int = 0
	for o: int in operazioni().size():
		n += stelle(o + 1)
	return n


## finita quando le quattro principali sono riuscite
static func finita(operazione: int) -> bool:
	return missioni(operazione).all(func(id: StringName) -> bool: return fatta(id) or not missione(id)["ruolo"] in ["principale", "finale"])


## almeno una missione dell'operazione si può volare
static func pronta(operazione: int) -> bool:
	return missioni(operazione).any(func(id: StringName) -> bool: return stato(id) != Stato.IN_ARRIVO)


# ---------------------------------------------------------------- le date

## «1942-06» → «JUN 1942», nell'ordine della lingua
static func mese(anno_mese: String) -> String:
	var nome: String = Traduzioni.t(MESI[int(anno_mese.get_slice("-", 1)) - 1])
	var anno: String = anno_mese.get_slice("-", 0)
	return "%s年%s" % [anno, nome] if Traduzioni.lingua == "ja" else "%s %s" % [nome, anno]


static func periodo(operazione: int) -> String:
	var o: Dictionary = OPERAZIONI[operazione - 1]
	return mese(o["da"]) if o["da"] == o["a"] else mese(o["da"]) + " – " + mese(o["a"])


## «1942-06-04» → «JUN 4, 1942», nell'ordine della lingua
static func giorno(data: String) -> String:
	var pezzi: PackedStringArray = data.split("-")
	var nome: String = Traduzioni.t(MESI[int(pezzi[1]) - 1])
	var g: int = int(pezzi[2])
	match Traduzioni.lingua:
		"en":
			return "%s %d, %s" % [nome, g, pezzi[0]]
		"ja":
			return "%s年%s%d日" % [pezzi[0], nome, g]
		"de":
			return "%d. %s %s" % [g, nome, pezzi[0]]
	return "%d %s %s" % [g, nome, pezzi[0]]
