class_name SceltaVolo
extends RefCounted
## Il volo scelto nel menu: lo riempie il menu prima di chiedere «gioca», lo legge chi prepara la partita.
## Resta in memoria fra un menu e l'altro, così tornando dal volo si ritrova la stessa scelta.

const MODALITA: Array[StringName] = [&"campagna", &"dogfight", &"libera"]
const CARICHI: Array[StringName] = [&"pulito", &"razzi", &"bombe", &"entrambi"]
## la frase inglese di ogni carico (è anche la chiave di traduzione)
const NOMI_CARICHI: Dictionary[StringName, String] = {&"pulito": "CLEAN", &"razzi": "ROCKETS", &"bombe": "BOMBS", &"entrambi": "BOTH"}
const NOMI_MODALITA: Dictionary[StringName, String] = {&"campagna": "CAMPAIGN", &"dogfight": "DOGFIGHT", &"libera": "OPEN BATTLE"}
static var modalita: StringName = &"campagna"
static var missione: StringName = &"op3-m1"   ## chiave in dati/campagna/missioni/: opN-mN, «dogfight» o «libera»
static var aereo: StringName = &""             ## chiave in mezzi/aerei/; vuota = lo decide chi prepara la partita
static var livrea: StringName = &""            ## id di una livrea della scheda; vuota = quella di fabbrica
static var carico: StringName = &"pulito"
static var missione_campagna: StringName = &"op3-m1"   ## l'ultima scelta in campagna, anche mentre si fa altro
## dove stanno i dati del volo libero: finché dogfight.json e libera.json non ci sono, quei due modi non si vedono
static var cartella_libera: String = Campagna.CARTELLA + "missioni/"
static var _pronte: Array[StringName] = []


static func disponibile(quale: StringName) -> bool:
	return quale == &"campagna" or FileAccess.file_exists(cartella_libera + quale + ".json")


static func modi() -> Array[StringName]:
	return MODALITA.filter(disponibile)


## le missioni della campagna che si possono giocare davvero, in ordine. Si cercano una volta sola: leggono tutti i dati
static func campagna() -> Array[StringName]:
	if _pronte.is_empty():
		_pronte = AmbienteMissione.giocabili().filter(func(id: StringName) -> bool: return String(id).begins_with("op"))
	return _pronte


## la missione giocabile che viene dopo, o nessuna
static func dopo(id: StringName) -> StringName:
	var tutte: Array[StringName] = campagna()
	var i: int = tutte.find(id)
	return tutte[i + 1] if i >= 0 and i + 1 < tutte.size() else &""


## titolo e luogo nella lingua di chi gioca (la campagna li ha in inglese e italiano)
static func missioni() -> Array[Dictionary]:
	var elenco: Array[Dictionary] = []
	for id: StringName in campagna():
		var giocatore: Dictionary = Campagna.missione(id).get("giocatore", {})
		elenco.append({"id": id, "nome": TestiMissione.testo(id + ".titolo"), "luogo": TestiMissione.testo(id + ".luogo"), "attacco": giocatore.has("carico")})
	return elenco


static func dati_missione(id: StringName) -> Dictionary:
	var tutte: Array[Dictionary] = missioni()
	for m: Dictionary in tutte:
		if m["id"] == id:
			return m
	return tutte[0] if not tutte.is_empty() else {"id": &"", "nome": "", "luogo": "", "attacco": false}


static func scegli(nuova_modalita: StringName, id_missione: StringName = &"") -> void:
	assert(MODALITA.has(nuova_modalita), "modalità sconosciuta: " + nuova_modalita)
	modalita = nuova_modalita if disponibile(nuova_modalita) else &"campagna"
	if id_missione != &"":
		missione_campagna = id_missione
	missione = dati_missione(missione_campagna)["id"] if modalita == &"campagna" else modalita
	if modalita == &"campagna":
		missione_campagna = missione
	if not carico_previsto():
		carico = &"pulito"


## razzi e bombe: solo nelle missioni d'attacco della campagna e nella battaglia libera, mai nel dogfight
static func carico_previsto() -> bool:
	return modalita == &"libera" or (modalita == &"campagna" and bool(dati_missione(missione_campagna)["attacco"]))


static func prossimo_carico() -> void:
	if carico_previsto():
		carico = CARICHI[(CARICHI.find(carico) + 1) % CARICHI.size()]
